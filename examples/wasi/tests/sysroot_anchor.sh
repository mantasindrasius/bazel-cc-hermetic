#!/bin/sh
# Checks that the wasi_sysroot archive's empty include/c++/v1 directory exists
# in the test's runfiles, next to the non-empty noeh libc++ include directory.
set -eu
root=${RUNFILES_DIR:-${TEST_SRCDIR:-$0.runfiles}}
repo=$(find -L "$root" -maxdepth 1 -type d -name '*cc_archive_wasi_sysroot_any' | head -n 1)
[ -n "$repo" ] || { echo "FAIL: the wasi_sysroot archive is not in the runfiles"; exit 1; }
[ -d "$repo/include/wasm32-wasip1/noeh/c++/v1" ] || { echo "FAIL: $repo has no include/wasm32-wasip1/noeh/c++/v1"; exit 1; }
[ -d "$repo/include/c++/v1" ] || { echo "FAIL: $repo/include/c++/v1 (empty in the release) is missing from the runfiles"; exit 1; }
echo "ok: include/c++/v1 exists in $repo"
