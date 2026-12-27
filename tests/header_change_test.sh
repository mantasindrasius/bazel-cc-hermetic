#!/bin/sh
# Editing a header must rebuild the programs that include it. cl.exe reports headers in its output
# (/showIncludes) instead of a .d file, so this checks that Bazel reads that. Windows only: it runs cl.exe, and
# needs the Microsoft license opt-ins.
#
# Usage: tests/header_change_test.sh <cc.target of examples/windows_msvc_cl>
# Env:   BAZEL (default: bazel), BAZEL_STARTUP_OPTS (e.g. --nohome_rc).
set -eu

target=$1
root=$(cd "$(dirname "$0")/.." && pwd)
bazel=${BAZEL:-bazel}
startup=${BAZEL_STARTUP_OPTS:-}
work=$(mktemp -d "${TMPDIR:-/tmp}/header_change_test.XXXXXX")
trap 'cd /; (cd "$work/ws" 2>/dev/null && $bazel $startup shutdown >/dev/null 2>&1); rm -rf "$work"' EXIT

mkdir -p "$work/ws"
# A path Bazel on Windows understands.
module=$(cygpath -m "$root" 2>/dev/null || echo "$root")
cp "$root/.bazelversion" "$root/examples/windows_msvc_cl/.bazelrc" "$work/ws/"
sed "s|path = \"../..\"|path = \"$module\"|" "$root/examples/windows_msvc_cl/MODULE.bazel" > "$work/ws/MODULE.bazel"
cat > "$work/ws/BUILD.bazel" <<'B'
load("@rules_cc//cc:cc_binary.bzl", "cc_binary")
load("@rules_cc//cc:cc_library.bzl", "cc_library")

cc_library(
    name = "value",
    hdrs = [
        "unused.h",
        "value.h",
    ],
)

cc_binary(
    name = "print",
    srcs = ["print.c"],
    deps = [":value"],
)
B
printf '#include <stdio.h>\n#include "value.h"\nint main(void) { return puts(VALUE) < 0; }\n' > "$work/ws/print.c"
echo '#define VALUE "first"' > "$work/ws/value.h"
echo '#define UNUSED 1' > "$work/ws/unused.h"
cd "$work/ws"

build() { # <expected output> — builds and runs the program; the build's log is in $work/log
  # shellcheck disable=SC2086
  $bazel $startup build "--platforms=@cc_toolchains//:$target" //:print > "$work/log" 2>&1 || { cat "$work/log"; exit 1; }
  out=$(./bazel-bin/print.exe | tr -d '\r')
  [ "$out" = "$1" ] || { echo "FAIL the program prints '$out', expected '$1'"; exit 1; }
}

build first
echo '#define VALUE "second"' > value.h
build second
echo "ok   changed header: the program is rebuilt"

# Bazel drops the headers a compile did not read from what the action depends on.
echo '#define UNUSED 2' > unused.h
build second
if grep -q ' 1 process: .*internal\|0 processes' "$work/log" && ! grep -q 'local' "$work/log"; then
  echo "ok   unused header: nothing is compiled again"
else
  echo "FAIL a header the program does not include caused a rebuild:"; tail -3 "$work/log"; exit 1
fi
