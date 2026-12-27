#!/bin/sh
# Test of the native zig launcher (`zig_launcher`), runnable on any host with a zig archive below: the
# launchers are built with the real zig, and run a fake zig that records what it receives.
#
#   args:       the subcommand comes first; every other argument arrives unchanged, in order.
#   link_flags: cxx drops -pie, -Wl,-pie, -Wl,-S and -Wl,--strip-debug, and nothing else.
#   cc_flags:   cc drops nothing.
#   ar:         llvm-ar style arguments pass; llvm-libtool-darwin style ones become `rcsD <archive>`.
#   env:        the cache directories and ZIG_LIB_DIR are set.
#   cache:      each copy of the tool has its own cache directory, the same one through a symlink.
#   exit_code:  the tool's exit code is the launcher's.
#
# Usage: tests/zig_launcher_test.sh
# Env:   BAZEL (default: bazel), BAZEL_STARTUP_OPTS (e.g. --nohome_rc).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
bazel=${BAZEL:-bazel}
startup=${BAZEL_STARTUP_OPTS:-}
work=$(mktemp -d "${TMPDIR:-/tmp}/zig_launcher_test.XXXXXX")
trap 'cd /; (cd "$work/ws" 2>/dev/null && $bazel $startup clean --expunge >/dev/null 2>&1); rm -rf "$work"' EXIT

case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) host=linux-x86_64 dist=zig-x86_64-linux-0.17.1 sha=3581863e3cbcfd0fce0efc682ce7e9e93da96668a977791d356a26d2a7e9b17a ;;
  *) echo "no zig archive for $(uname -s) $(uname -m) in this test" >&2; exit 2 ;;
esac
repo=cc_archive_zig_$(echo "$host" | tr - _)

mkdir -p "$work/ws"
cd "$work/ws"
cp "$root/.bazelversion" .bazelversion
echo 'common --repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1' > .bazelrc
cat > MODULE.bazel <<MOD
module(name = "zig_launcher_test")

bazel_dep(name = "bazel_cc_hermetic", version = "0.0.0")
local_path_override(module_name = "bazel_cc_hermetic", path = "$root")

cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")
cc.archive(name = "zig", host = "$host", sha256 = "$sha", strip_prefix = "$dist", urls = ["https://ziglang.org/download/0.17.1/$dist.tar.xz"])
cc.compiler(name = "zig", archive = "zig", family = "zig")
use_repo(cc, "cc_toolchains")
MOD
cat > BUILD.bazel <<BUILD
load("@bazel_cc_hermetic//cc/private:zig_launcher.bzl", "zig_launcher")

[zig_launcher(
    name = "launch_" + role,
    compiler = "@@bazel_cc_hermetic++cc+$repo//:zig",
    compiler_files = ["@@bazel_cc_hermetic++cc+$repo//:all_files"],
    role = role,
    tool = "fake_zig.sh",
) for role in ["ar", "cc", "cxx"]]
BUILD
cat > fake_zig.sh <<'FAKE'
#!/bin/sh
for arg in "$@"; do printf '<%s>\n' "$arg"; done > "$RECORD"
printf 'local=%s\nglobal=%s\nlib=%s\n' "${ZIG_LOCAL_CACHE_DIR:-}" "${ZIG_GLOBAL_CACHE_DIR:-}" "${ZIG_LIB_DIR:-}" > "$RECORD.env"
exit "${FAKE_EXIT:-0}"
FAKE
chmod +x fake_zig.sh

# shellcheck disable=SC2086
if ! out=$($bazel $startup build //:all 2>&1); then
  echo "FAIL build: the launchers do not build:"; printf '%s\n' "$out" | grep -E 'ERROR|Error' | head -4
  exit 1
fi
# shellcheck disable=SC2086
execroot=$($bazel $startup info execution_root 2>/dev/null)
# shellcheck disable=SC2086
bin=$($bazel $startup info bazel-bin 2>/dev/null)
export RECORD="$work/record"

failed=""
expect() { # <case> <role> <expected arguments, one <arg> per line> <argument>...
  case_name=$1 role=$2 expected=$3; shift 3
  rm -f "$RECORD"
  # Bazel runs tools from the execution root, with paths relative to it.
  (cd "$execroot" && "${bin#"$execroot"/}/launch_$role" "$@") || { echo "FAIL $case_name: the launcher failed"; failed="$failed $case_name"; return; }
  if [ "$(cat "$RECORD")" = "$expected" ]; then
    echo "ok   $case_name"
  else
    echo "FAIL $case_name: expected"; printf '%s\n' "$expected"; echo "got"; cat "$RECORD"; failed="$failed $case_name"
  fi
}

expect args cc '<cc>
<-c>
<a b.c>
<-DX="q">
<>
<-DP=%PATH%\>' -c 'a b.c' '-DX="q"' '' '-DP=%PATH%\'
expect link_flags cxx '<c++>
<-o>
<out>
<-Wl,-Sx>
<a.o>' -o out -pie -Wl,-pie -Wl,-S -Wl,--strip-debug -Wl,-Sx a.o
expect cc_flags cc '<cc>
<-pie>
<-Wl,-S>' -pie -Wl,-S
expect ar_llvm ar '<ar>
<rcsD>
<lib.a>
<a.o>' rcsD lib.a a.o
expect ar_darwin ar '<ar>
<rcsD>
<lib.a>
<a.o>
<b.o>' -D -no_warning_for_no_symbols -static -o lib.a a.o b.o

if grep -q '^local=..*zig-cache' "$RECORD.env" && grep -q '^global=..*zig-cache' "$RECORD.env" && grep -q '^lib=..*lib$' "$RECORD.env"; then
  echo "ok   env"
else
  echo "FAIL env:"; cat "$RECORD.env"; failed="$failed env"
fi

cache_of() { # <directory with a fake_zig.sh> — the cache the launcher picks when run there
  (cd "$1" && "$bin/launch_cc" && sed -n 's/^local=//p' "$RECORD.env")
}
mkdir "$work/copy" "$work/link"
cp fake_zig.sh "$work/copy/"
ln -s "$PWD/fake_zig.sh" "$work/link/"
if [ "$(cache_of .)" = "$(cache_of "$work/link")" ] && [ "$(cache_of .)" != "$(cache_of "$work/copy")" ]; then
  echo "ok   cache"
else
  echo "FAIL cache: original $(cache_of .), link $(cache_of "$work/link"), copy $(cache_of "$work/copy")"; failed="$failed cache"
fi

code=0
(cd "$execroot" && FAKE_EXIT=7 "${bin#"$execroot"/}/launch_cc" -c a.c) || code=$?
if [ "$code" = 7 ]; then echo "ok   exit_code"; else echo "FAIL exit_code: expected 7, got $code"; failed="$failed exit_code"; fi

[ -z "$failed" ] || { echo "zig launcher cases failed:$failed"; exit 1; }
echo "all zig launcher cases pass"
