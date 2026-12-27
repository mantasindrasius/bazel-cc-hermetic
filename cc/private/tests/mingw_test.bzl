"""Unit tests of the MinGW-w64 archive layout."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//cc/private:mingw.bzl", "mingw_arch")

def _mingw_arch_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(env, "x86_64", mingw_arch("x86_64-w64-windows-gnu"))
    asserts.equals(env, "aarch64", mingw_arch("aarch64-w64-mingw32"))
    for triple in [
        "",
        "aarch64-linux-gnu",
        "riscv64-w64-mingw32",
        "wasm32-wasi",
        "x86_64-pc-windows-msvc",
        "x86_64-windows-gnu",
    ]:
        asserts.equals(env, None, mingw_arch(triple))
    return unittest.end(env)

mingw_arch_test = unittest.make(_mingw_arch_test_impl)

def mingw_test_suite(name):
    unittest.suite(name, mingw_arch_test)
