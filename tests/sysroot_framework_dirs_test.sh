#!/bin/sh
# End-to-end test of cc.target's sysroot_framework_dirs (issue #45): a scratch workspace declares a
# sysroot archive built here that holds a Darwin framework the way a macOS SDK does
# (System/Library/Frameworks/Foo.framework/Headers/foo.h), and a zig aarch64-macos target with
# sysroot_framework_dirs = ["System/Library/Frameworks"].
#
#   compile:   a cc_binary whose main.c does `#include <Foo/foo.h>` builds for aarch64-macos — the
#              framework include resolves through <Name>.framework/Headers.
#   link_flag: the link action of that binary passes -F with the sysroot's framework directory.
#
# Usage: tests/sysroot_framework_dirs_test.sh
# Env:   BAZEL (default: bazel), BAZEL_STARTUP_OPTS (e.g. --nohome_rc).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
bazel=${BAZEL:-bazel}
startup=${BAZEL_STARTUP_OPTS:-}
work=$(mktemp -d "${TMPDIR:-/tmp}/sysroot_framework_dirs_test.XXXXXX")
trap 'cd /; (cd "$work/ws" 2>/dev/null && $bazel $startup clean --expunge >/dev/null 2>&1); rm -rf "$work"' EXIT

fw="$work/src/sdk/System/Library/Frameworks/Foo.framework/Headers"
mkdir -p "$fw"
cat > "$fw/foo.h" <<'H'
#pragma once
static inline int foo_answer(void) { return 42; }
H
(cd "$work/src" && tar -czf "$work/sdk.tar.gz" sdk)
if command -v sha256sum >/dev/null 2>&1; then
  sha=$(sha256sum "$work/sdk.tar.gz" | cut -d' ' -f1)
else
  sha=$(shasum -a 256 "$work/sdk.tar.gz" | cut -d' ' -f1)
fi

mkdir -p "$work/ws"
cp "$root/.bazelversion" "$work/ws/.bazelversion"
echo 'common --repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1' > "$work/ws/.bazelrc"
cat > "$work/ws/MODULE.bazel" <<MOD
module(name = "sysroot_framework_dirs_test")

bazel_dep(name = "bazel_cc_hermetic", version = "0.0.0")
local_path_override(module_name = "bazel_cc_hermetic", path = "$root")
bazel_dep(name = "platforms", version = "1.1.0")
bazel_dep(name = "rules_cc", version = "0.2.28")

cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")
cc.archive(
    name = "zig",
    host = "linux-x86_64",
    sha256 = "3581863e3cbcfd0fce0efc682ce7e9e93da96668a977791d356a26d2a7e9b17a",
    strip_prefix = "zig-x86_64-linux-0.17.1",
    urls = ["https://ziglang.org/download/0.17.1/zig-x86_64-linux-0.17.1.tar.xz"],
)
cc.archive(
    name = "zig",
    host = "macos-aarch64",
    sha256 = "75f1bc7a1e9852f17ec9a0c1895f767c4ec56d46bc8a834920eece1d0359dd8d",
    strip_prefix = "zig-aarch64-macos-0.17.1",
    urls = ["https://ziglang.org/download/0.17.1/zig-aarch64-macos-0.17.1.tar.xz"],
)
cc.archive(name = "sdk", sha256 = "$sha", strip_prefix = "sdk", urls = ["file://$work/sdk.tar.gz"])
cc.compiler(name = "zig", archive = "zig", family = "zig")
cc.target(
    name = "macos_aarch64",
    compiler = "zig",
    sysroot = "sdk",
    sysroot_framework_dirs = ["System/Library/Frameworks"],
    target_compatible_with = ["@platforms//cpu:aarch64", "@platforms//os:macos"],
    triple = "aarch64-macos",
)
use_repo(cc, "cc_toolchains")
register_toolchains("@cc_toolchains//:all")
MOD
cat > "$work/ws/BUILD.bazel" <<'BUILD'
load("@rules_cc//cc:cc_binary.bzl", "cc_binary")

platform(
    name = "macos_aarch64",
    constraint_values = ["@platforms//cpu:aarch64", "@platforms//os:macos"],
)

cc_binary(
    name = "uses_foo",
    srcs = ["main.c"],
)
BUILD
cat > "$work/ws/main.c" <<'C'
#include <Foo/foo.h>
int main(void) { return foo_answer() == 42 ? 0 : 1; }
C

failed=""
# shellcheck disable=SC2086
if out=$(cd "$work/ws" && $bazel $startup build --platforms=//:macos_aarch64 //:uses_foo 2>&1); then
  echo "ok   compile: <Foo/foo.h> resolves through Foo.framework/Headers for aarch64-macos"
else
  echo "FAIL compile: the binary does not build:"; printf '%s\n' "$out" | grep -E 'error|ERROR' | head -3; failed="$failed compile"
fi

# shellcheck disable=SC2086
if out=$(cd "$work/ws" && $bazel $startup aquery --platforms=//:macos_aarch64 'mnemonic("CppLink", //:uses_foo)' 2>&1); then
  if printf '%s\n' "$out" | grep -E -q -- '(^| |")-F[^ "]*System/Library/Frameworks'; then
    echo "ok   link_flag: the link passes -F with the sysroot's System/Library/Frameworks"
  else
    echo "FAIL link_flag: no -F…System/Library/Frameworks in the link arguments:"; printf '%s\n' "$out" | grep -E 'Arguments|-F' | head -3; failed="$failed link_flag"
  fi
else
  echo "FAIL link_flag: aquery failed:"; printf '%s\n' "$out" | grep -E 'ERROR' | head -3; failed="$failed link_flag"
fi

[ -z "$failed" ] || { echo "sysroot_framework_dirs cases failed:$failed"; exit 1; }
echo "all sysroot_framework_dirs cases pass"
