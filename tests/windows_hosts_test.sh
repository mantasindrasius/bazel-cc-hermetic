#!/bin/sh
# End-to-end test of Windows archive variants, runnable on any host: a scratch workspace declares
# cc.archive(host = "windows-x86_64") on a tarball built here that holds bin/*.exe.
#
#   register:       the hub generates a toolchain that runs on Windows x86_64 only.
#   exe:            the clang family's tools resolve to the archive's .exe files.
#   lld_link:       the clang-cl family's linker exists although the archive has it as ld.lld.exe only.
#   no_posix_tools: fetching and pruning an archive runs no find, rm or chmod (a Windows machine has
#                   none): they are shadowed by programs that fail.
#   zig:            a zig compiler with a Windows archive uses native launchers, one per tool role.
#
# Usage: tests/windows_hosts_test.sh
# Env:   BAZEL (default: bazel), BAZEL_STARTUP_OPTS (e.g. --nohome_rc).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
bazel=${BAZEL:-bazel}
startup=${BAZEL_STARTUP_OPTS:-}
work=$(mktemp -d "${TMPDIR:-/tmp}/windows_hosts_test.XXXXXX")
trap 'cd /; for w in ws zig msvc; do (cd "$work/$w" 2>/dev/null && $bazel $startup clean --expunge >/dev/null 2>&1); done; rm -rf "$work"' EXIT

mkdir -p "$work/src/fx/bin" "$work/src/fx/include" "$work/src/fx/man" "$work/src/fx/lib/empty" "$work/shims"
for tool in clang clang++ llvm-ar llvm-strip llvm-objcopy ld.lld; do echo 'MZ' > "$work/src/fx/bin/$tool.exe"; done
echo '/* fixture */' > "$work/src/fx/include/ok.h"
echo 'x' > "$work/src/fx/man/page.1"
(cd "$work/src" && tar -czf "$work/fx.tar.gz" fx)
if command -v sha256sum >/dev/null 2>&1; then
  sha=$(sha256sum "$work/fx.tar.gz" | cut -d' ' -f1)
else
  sha=$(shasum -a 256 "$work/fx.tar.gz" | cut -d' ' -f1)
fi

for tool in find rm chmod; do
  printf '#!/bin/sh\necho "the archive repository ran %s" >&2\nexit 97\n' "$tool" > "$work/shims/$tool"
  chmod +x "$work/shims/$tool"
done

workspace() { # <directory> <family> <triple>
  mkdir -p "$work/$1"
  cp "$root/.bazelversion" "$work/$1/.bazelversion"
  echo 'common --repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1' > "$work/$1/.bazelrc"
  : > "$work/$1/BUILD.bazel"
  cat > "$work/$1/MODULE.bazel" <<MOD
module(name = "windows_hosts_test")

bazel_dep(name = "bazel_cc_hermetic", version = "0.0.0")
local_path_override(module_name = "bazel_cc_hermetic", path = "$root")

cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")
cc.archive(name = "fx", host = "windows-x86_64", keep = ["bin", "include", "lib"], sha256 = "$sha", strip_prefix = "fx", urls = ["file://$work/fx.tar.gz"])
cc.compiler(name = "fx", archive = "fx", family = "$2")
cc.target(name = "win", compiler = "fx", target_compatible_with = ["@platforms//cpu:x86_64", "@platforms//os:windows"], triple = "$3")
use_repo(cc, "cc_toolchains")
MOD
}

failed=""
fail() { # <case> <message> <output>
  echo "FAIL $1: $2"; printf '%s\n' "$3" | grep -E 'ERROR|Error|ran (find|rm|chmod)' | head -4; failed="$failed $1"
}

workspace ws clang x86_64-w64-windows-gnu
cd "$work/ws"

# First, while the archive is not fetched yet: a later case would find it already there.
# shellcheck disable=SC2086
if out=$(PATH="$work/shims:$PATH" $bazel $startup query 'labels(srcs, @@bazel_cc_hermetic++cc+cc_archive_fx_windows_x86_64//:all_files)' 2>&1) &&
  printf '%s\n' "$out" | grep -q -F 'include/ok.h' && printf '%s\n' "$out" | grep -q -F 'lib/empty/' && ! printf '%s\n' "$out" | grep -q -F 'man/page.1'; then
  echo "ok   no_posix_tools: the archive is pruned and its empty directory kept without them"
else
  fail no_posix_tools "the archive does not load without find, rm and chmod:" "$out"
fi

# shellcheck disable=SC2086
if out=$($bazel $startup query --output=build 'kind("^toolchain rule$", @cc_toolchains//:all)' 2>&1) &&
  printf '%s\n' "$out" | grep 'exec_compatible_with' | grep -F '//os:windows' | grep -q -F '//cpu:x86_64'; then
  echo "ok   register: the toolchain runs on Windows x86_64"
else
  fail register "no toolchain with Windows x86_64 exec constraints:" "$out"
fi

# shellcheck disable=SC2086
if out=$($bazel $startup query 'labels(src, kind("cc_tool rule", @cc_toolchains//:all))' 2>&1) &&
  printf '%s\n' "$out" | grep -q -F 'bin/clang.exe' && ! printf '%s\n' "$out" | grep -q -E 'bin/(clang|llvm)[a-z+-]*$'; then
  echo "ok   exe: every tool is a .exe file"
else
  fail exe "the tools are not the archive's .exe files:" "$out"
fi

workspace msvc clang-cl x86_64-pc-windows-msvc
cd "$work/msvc"
# shellcheck disable=SC2086
if out=$($bazel $startup query 'labels(srcs, @@bazel_cc_hermetic++cc+cc_archive_fx_windows_x86_64//:all_files)' 2>&1) &&
  printf '%s\n' "$out" | grep -q -F 'bin/lld-link.exe'; then
  echo "ok   lld_link: the archive's ld.lld.exe is also there as lld-link.exe"
else
  fail lld_link "the archive has no bin/lld-link.exe:" "$out"
fi

workspace zig zig x86_64-w64-windows-gnu
cd "$work/zig"
# shellcheck disable=SC2086
if out=$($bazel $startup query 'kind("zig_launcher rule", deps(kind("cc_tool rule", @cc_toolchains//:all), 1))' 2>&1) &&
  [ "$(printf '%s\n' "$out" | grep -c '^@.*//')" = 3 ]; then
  echo "ok   zig: ar, cc and cxx each run through a native launcher"
else
  fail zig "expected three zig_launcher targets behind the zig tools:" "$out"
fi

[ -z "$failed" ] || { echo "windows host cases failed:$failed"; exit 1; }
echo "all windows host cases pass"
