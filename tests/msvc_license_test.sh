#!/bin/sh
# Without the license opt-ins, building for the MSVC ABI must fail and name both variables to set
# (examples/windows_msvc). Nothing is downloaded from Microsoft, so it runs anywhere.
#
# Usage: tests/msvc_license_test.sh
# Env:   BAZEL (default: bazel), BAZEL_STARTUP_OPTS (e.g. --nohome_rc).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
bazel=${BAZEL:-bazel}
startup=${BAZEL_STARTUP_OPTS:-}
cd "$root/examples/windows_msvc"

failed=""
# shellcheck disable=SC2086
if out=$($bazel $startup build --repo_env=BAZEL_MSVC_RUNTIME_VISUAL_STUDIO_EULA=0 --repo_env=BAZEL_WINDOWS_SDK_EULA=0 -k //:hello_msvc_x86_64 2>&1); then
  echo "FAIL license: the build passes without the opt-ins"; exit 1
fi
for name in BAZEL_MSVC_RUNTIME_VISUAL_STUDIO_EULA BAZEL_WINDOWS_SDK_EULA; do
  if printf '%s\n' "$out" | grep -E 'ERROR|Error' | grep -q -F "$name"; then
    echo "ok   $name is named"
  else
    echo "FAIL $name is not named:"; printf '%s\n' "$out" | grep -E 'ERROR|Error' | head -3; failed="$failed $name"
  fi
done
[ -z "$failed" ] || { echo "not named:$failed"; exit 1; }
echo "the build names both licenses"
