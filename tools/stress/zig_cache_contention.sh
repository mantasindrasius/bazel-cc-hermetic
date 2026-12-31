#!/bin/sh
# Stress test: do concurrent Bazel servers that link with `zig c++` stall on a shared zig cache?
#
# Starts N Bazel servers, each on its own copy of a small workspace (so each has its own output
# base and its own copy of zig), from a cold zig cache, all building M C++ targets at once. While
# they run it samples every process below the servers: a `zig` process whose whole process tree
# used no CPU for STALL seconds is a stall (a link waiting on a lock). Each stalled tree is
# reported and then killed by PID, so the run finishes. The report gives the stalls, each server's
# exit status and the wall time.
#
# Usage: tools/stress/zig_cache_contention.sh
# Env:   N=3        number of Bazel servers (workspace copies)
#        M=20       C++ targets per workspace (every fourth is a cc_test)
#        JOBS=16    --jobs of every server
#        STALL=300  seconds without CPU in a zig process tree that count as a stall
#        TIMEOUT=1800  seconds after which the run gives up and kills what is still running
#        REPO=<this repository>  the bazel_cc_hermetic checkout under test (a path)
#        WORK=<dir> scratch directory (default: a new one under TMPDIR); NOT removed, see below
#        BAZEL      (default: bazel)
# The zig cache is cold: the servers run with TMPDIR=$WORK/tmp, the folder the launcher puts the
# cache under. No disk cache is used, so every compile and link is real. The workspaces build for
# the host; this test needs the host to be macOS or Linux with a zig archive in the template.
#
# On exit the servers are shut down, but $WORK (about 1 GiB per server) is left on disk and its
# path is printed: delete it afterwards, outside any lock the run was started under. Removing
# four output bases takes minutes on a busy machine, and a caller that serialises Bazel runs with
# a lock would hold it all that time.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
N=${N:-3}; M=${M:-20}; JOBS=${JOBS:-16}; STALL=${STALL:-300}; TIMEOUT=${TIMEOUT:-1800}
REPO=${REPO:-$(cd "$here/../.." && pwd)}
bazel=${BAZEL:-bazel}
WORK=${WORK:-$(mktemp -d "${TMPDIR:-/tmp}/zig_cache_contention.XXXXXX")}
mkdir -p "$WORK/tmp"
export TMPDIR="$WORK/tmp"

log() { printf '%s %s\n' "$(date +%H:%M:%S)" "$*"; }
servers=""

cleanup() {
  for i in $(seq 1 "$N"); do
    [ -d "$WORK/ws$i" ] || continue
    (cd "$WORK/ws$i" && $bazel --output_base="$WORK/ob$i" --nohome_rc shutdown >/dev/null 2>&1) || true
  done
  echo "delete when done: rm -rf '$WORK'"
}
trap cleanup EXIT

# One copy of the workspace: M targets, each with a source of its own.
make_workspace() {
  ws=$1
  mkdir -p "$ws/src"
  sed "s|@REPO@|$REPO|" "$here/zig_cache_contention/MODULE.bazel.tmpl" > "$ws/MODULE.bazel"
  cp "$REPO/.bazelversion" "$ws/.bazelversion"
  echo "common --repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1" > "$ws/.bazelrc"
  {
    echo 'load("@rules_cc//cc:cc_binary.bzl", "cc_binary")'
    echo 'load("@rules_cc//cc:cc_test.bzl", "cc_test")'
    for t in $(seq 1 "$M"); do
      if [ $((t % 4)) -eq 0 ]; then rule=cc_test; else rule=cc_binary; fi
      printf '%s(name = "t%s", srcs = ["src/t%s.cc"])\n' "$rule" "$t" "$t"
      cat > "$ws/src/t$t.cc" <<SRC
#include <algorithm>
#include <iostream>
#include <map>
#include <string>
#include <vector>
int main() {
  std::vector<std::string> words = {"zig", "cache", "$t"};
  std::map<std::string, int> counts;
  for (const auto& w : words) counts[w] += static_cast<int>(w.size()) + $t;
  std::sort(words.begin(), words.end());
  std::cout << words.front() << counts.size() << std::endl;
  return 0;
}
SRC
    done
  } > "$ws/BUILD.bazel"
}

# "[[dd-]hh:]mm:ss.cc" -> seconds
# Per poll: every `zig` process tree (a zig process whose parent is no zig process), the CPU its
# tree used in total, and how long that total has not moved. Prints `pid idle_seconds` for each
# tree idle for STALL seconds or more. State between polls lives in $WORK/state.
sample() {
  ps -axo pid=,ppid=,cputime=,command= | awk -v now="$(date +%s)" -v stall="$STALL" \
      -v roots="$1" -v state="$WORK/state" '
    function secs(t,   n, p, s) {
      n = split(t, p, /[:-]/); s = 0
      for (i = 1; i <= n; i++) s = s * 60 + p[i]
      return s
    }
    BEGIN {
      nr = split(roots, r, " "); for (i = 1; i <= nr; i++) under[r[i]] = 1
      while ((getline line < state) > 0) { split(line, f, " "); lastsum[f[1]] = f[2]; since[f[1]] = f[3] }
    }
    { pid[NR] = $1; ppid[$1] = $2; cpu[$1] = secs($3); cmd[$1] = $0; sub(/^ *[0-9]+ +[0-9]+ +[^ ]+ +/, "", cmd[$1]) }
    END {
      # which processes are below a server
      for (p in ppid) { q = p; d = 0; while (q in ppid && d < 60) { if (q in under) { below[p] = 1; break } q = ppid[q]; d++ } }
      for (p in ppid) if (p in below && cmd[p] ~ /(^|\/)zig( |$)/) { isz[p] = 1 }
      for (p in isz) {
        top = p; d = 0
        while ((ppid[top] in isz) && d < 60) { top = ppid[top]; d++ }
        istop[top] = 1
      }
      for (p in below) {                        # sum CPU over each zig tree
        q = p; d = 0; root = ""
        while (q in ppid && d < 60) { if (q in istop) { root = q; break } q = ppid[q]; d++ }
        if (root != "") sum[root] += cpu[p]
      }
      for (t in istop) {
        if (!(t in lastsum) || lastsum[t] != sum[t]) since[t] = now
        print t, sum[t], since[t] > (state ".new")
        if (now - since[t] >= stall) print t, now - since[t], cmd[t]
      }
      close(state ".new")
    }'
  [ -f "$WORK/state.new" ] && mv "$WORK/state.new" "$WORK/state" || :
}

log "N=$N M=$M JOBS=$JOBS STALL=${STALL}s TIMEOUT=${TIMEOUT}s REPO=$REPO WORK=$WORK"
for i in $(seq 1 "$N"); do make_workspace "$WORK/ws$i"; done

start=$(date +%s)
for i in $(seq 1 "$N"); do
  (
    cd "$WORK/ws$i"
    s=$(date +%s)
    rc=0
    $bazel --output_base="$WORK/ob$i" --nohome_rc build //... --jobs="$JOBS" --disk_cache= \
        --keep_going --color=no --curses=no --show_progress_rate_limit=30 \
        > "$WORK/build$i.log" 2>&1 || rc=$?
    echo "$rc $(( $(date +%s) - s ))" > "$WORK/done$i"
  ) &
done
log "started $N servers"

stalled=0; killed=""
while :; do
  sleep 5
  alldone=1
  for i in $(seq 1 "$N"); do [ -f "$WORK/done$i" ] || alldone=0; done
  [ "$alldone" = 1 ] && break
  now=$(date +%s)
  if [ $((now - start)) -ge "$TIMEOUT" ]; then
    log "TIMEOUT after ${TIMEOUT}s: servers still running"
    break
  fi
  roots=""
  for i in $(seq 1 "$N"); do
    p=$(cat "$WORK/ob$i/server/server.pid.txt" 2>/dev/null || true)
    [ -n "$p" ] && roots="$roots $p"
  done
  [ -n "$roots" ] || continue
  sample "$roots" | while read -r a b rest; do
    [ -n "$rest" ] || continue
    echo "$a $b $rest"
  done > "$WORK/stalls" || true
  while read -r pid idle cmd; do
    [ -n "$pid" ] || continue
    log "STALL pid=$pid idle=${idle}s: $(printf '%s' "$cmd" | cut -c1-200)"
    stalled=$((stalled + 1)); killed="$killed $pid"
    # The tree's own processes only: the servers' zig process tree, by PID.
    for k in $(ps -axo pid=,ppid= | awk -v r="$pid" '{pp[$1]=$2} END{for(p in pp){q=p;d=0;while(q in pp&&d<60){if(q==r){print p;break}q=pp[q];d++}}}'); do
      kill "$k" 2>/dev/null || true
    done
  done < "$WORK/stalls"
  if [ $(( (now - start) % 60 )) -lt 5 ]; then
    log "running: $(for i in $(seq 1 "$N"); do [ -f "$WORK/done$i" ] && printf 'done ' || printf 'run '; done)"
  fi
done

end=$(date +%s)
echo
log "report: wall time $((end - start))s, N=$N, M=$M, JOBS=$JOBS"
for i in $(seq 1 "$N"); do
  if [ -f "$WORK/done$i" ]; then
    read -r rc secs < "$WORK/done$i"
    log "server $i: exit $rc in ${secs}s ($(grep -c 'Compiling\|Linking' "$WORK/build$i.log" || true) compile/link lines)"
  else
    log "server $i: still running at the timeout"
  fi
done
log "stalled zig trees (idle >= ${STALL}s): $stalled${killed:+ — pids$killed}"
for i in $(seq 1 "$N"); do tail -3 "$WORK/build$i.log" | sed "s/^/  [server $i] /"; done
log "zig cache folders under \$TMPDIR/zig-cache: $(ls "$WORK/tmp/zig-cache" 2>/dev/null | tr '\n' ' ')"
rc=0
[ "$stalled" -eq 0 ] || rc=1
for i in $(seq 1 "$N"); do [ -f "$WORK/done$i" ] && [ "$(cut -d' ' -f1 "$WORK/done$i")" = 0 ] || rc=1; done
if [ $rc -eq 0 ]; then log "PASS: no stall, every server built"; else log "FAIL"; fi
exit $rc
