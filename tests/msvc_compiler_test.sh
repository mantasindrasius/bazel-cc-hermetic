#!/bin/sh
# Microsoft's compiler (examples/windows_msvc_cl) on any host, without downloading it:
#
#   hosts:         its toolchains run on Windows x86_64 and arm64 only.
#   no_toolchain:  on another host a build for its target fails for want of a toolchain; no other
#                  compiler takes over.
#   license:       without the opt-in the compiler is not downloaded, and the error names the variable.
#
# Usage: tests/msvc_compiler_test.sh
# Env:   BAZEL (default: bazel), BAZEL_STARTUP_OPTS (e.g. --nohome_rc).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
bazel=${BAZEL:-bazel}
startup=${BAZEL_STARTUP_OPTS:-}
cd "$root/examples/windows_msvc_cl"

failed=""
fail() { # <case> <message> <output>
  echo "FAIL $1: $2"; printf '%s\n' "$3" | grep -E 'ERROR|Error' | head -4; failed="$failed $1"
}

# shellcheck disable=SC2086
if out=$($bazel $startup query --output=build 'kind("^toolchain rule$", @cc_toolchains//:all)' 2>&1) &&
  [ "$(printf '%s\n' "$out" | grep -c 'exec_compatible_with')" = 6 ] &&
  [ "$(printf '%s\n' "$out" | grep 'exec_compatible_with' | grep -c '//os:windows')" = 6 ]; then
  echo "ok   hosts: all six toolchains run on Windows only"
else
  fail hosts "not two Windows hosts for each of the three targets:" "$out"
fi

case $(uname -s) in
  Linux | Darwin)
    # shellcheck disable=SC2086
    if out=$($bazel $startup build --platforms=@cc_toolchains//:cl_x86_64 //:hello 2>&1); then
      fail no_toolchain "the build passes on a host that cannot run cl.exe" "$out"
    elif printf '%s\n' "$out" | grep -q 'No matching toolchains found'; then
      echo "ok   no_toolchain: no toolchain for a build on this host"
    else
      fail no_toolchain "the build fails for another reason:" "$out"
    fi
    ;;
esac

# shellcheck disable=SC2086
if out=$($bazel $startup query --repo_env=BAZEL_MSVC_RUNTIME_VISUAL_STUDIO_EULA=0 '@@bazel_cc_hermetic++cc+cc_archive_microsoft__compiler_windows_x86_64//:all_files' 2>&1); then
  fail license "the compiler is downloaded without the opt-in" "$out"
elif printf '%s\n' "$out" | grep -E 'ERROR|Error' | grep -q -F 'BAZEL_MSVC_RUNTIME_VISUAL_STUDIO_EULA is not set'; then
  echo "ok   license: BAZEL_MSVC_RUNTIME_VISUAL_STUDIO_EULA is named"
else
  fail license "the error does not name the variable:" "$out"
fi

[ -z "$failed" ] || { echo "failed:$failed"; exit 1; }
echo "all Microsoft compiler cases pass"
