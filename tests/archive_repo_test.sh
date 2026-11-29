#!/bin/sh
# End-to-end test of the cc extension's archive repositories (issue #36): a scratch workspace
# declares cc.archive on a tarball built here, and the archive repository must load.
#
#   names: an archive with file names that hold glob characters — `man/[.1` (a macOS SDK ships
#          usr/share/man/man1/[.1), `man/w**:v` (a `**` inside a name is a glob loading error if it
#          reaches an exclude pattern) and `man/s*:t` — loads; include/ok.h and man/[.1 are files
#          of the repository, the two unnameable files are not.
#   keep:  cc.archive(keep = ["include"]) gives a repository with include/ok.h and no man/ files.
#
# Usage: tests/archive_repo_test.sh
# Env:   BAZEL (default: bazel), BAZEL_STARTUP_OPTS (e.g. --nohome_rc).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
bazel=${BAZEL:-bazel}
startup=${BAZEL_STARTUP_OPTS:-}
work=$(mktemp -d "${TMPDIR:-/tmp}/archive_repo_test.XXXXXX")
trap 'cd /; (cd "$work/ws" 2>/dev/null && $bazel $startup clean --expunge >/dev/null 2>&1); rm -rf "$work"' EXIT

mkdir -p "$work/src/fx/include" "$work/src/fx/man"
echo '/* fixture */' > "$work/src/fx/include/ok.h"
echo '.TH [' > "$work/src/fx/man/[.1"
echo 'x' > "$work/src/fx/man/w**:v"
echo 'x' > "$work/src/fx/man/s*:t"
(cd "$work/src" && tar -czf "$work/fx.tar.gz" fx)
if command -v sha256sum >/dev/null 2>&1; then
  sha=$(sha256sum "$work/fx.tar.gz" | cut -d' ' -f1)
else
  sha=$(shasum -a 256 "$work/fx.tar.gz" | cut -d' ' -f1)
fi

mkdir -p "$work/ws"
cp "$root/.bazelversion" "$work/ws/.bazelversion"
cat > "$work/ws/MODULE.bazel" <<MOD
module(name = "archive_repo_test")

bazel_dep(name = "bazel_cc_hermetic", version = "0.0.0")
local_path_override(module_name = "bazel_cc_hermetic", path = "$root")

cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")
cc.archive(name = "fx", sha256 = "$sha", strip_prefix = "fx", urls = ["file://$work/fx.tar.gz"])
cc.archive(name = "fx_kept", keep = ["include"], sha256 = "$sha", strip_prefix = "fx", urls = ["file://$work/fx.tar.gz"])
use_repo(cc, "cc_toolchains")
MOD
: > "$work/ws/BUILD.bazel"

failed=""
files() { # <repo> — the files of the repo's all_files filegroup, one label per line
  (cd "$work/ws" && $bazel $startup query "labels(srcs, @@bazel_cc_hermetic++cc+$1//:all_files)" 2>&1)
}

# shellcheck disable=SC2086
if out=$(files cc_archive_fx_any); then
  if printf '%s\n' "$out" | grep -q -F 'include/ok.h' && printf '%s\n' "$out" | grep -q -F 'man/[.1'; then
    echo "ok   names: the archive loads; include/ok.h and man/[.1 are files of the repository"
  else
    echo "FAIL names: include/ok.h or man/[.1 missing:"; printf '%s\n' "$out" | tail -5; failed="$failed names"
  fi
else
  echo "FAIL names: the archive does not load:"; printf '%s\n' "$out" | grep -E 'ERROR|Error' | head -3; failed="$failed names"
fi

# shellcheck disable=SC2086
if out=$(files cc_archive_fx_kept_any); then
  if printf '%s\n' "$out" | grep -q -F 'include/ok.h' && ! printf '%s\n' "$out" | grep -q -F '/man/'; then
    echo "ok   keep: only include/ is kept"
  else
    echo "FAIL keep: expected include/ok.h and no man/ files:"; printf '%s\n' "$out" | tail -5; failed="$failed keep"
  fi
else
  echo "FAIL keep: the kept archive does not load:"; printf '%s\n' "$out" | grep -E 'ERROR|Error' | head -3; failed="$failed keep"
fi

[ -z "$failed" ] || { echo "archive repo cases failed:$failed"; exit 1; }
echo "all archive repo cases pass"
