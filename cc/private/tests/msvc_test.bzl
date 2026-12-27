"""Unit tests of the `clang-cl` family and its CL-dialect arguments."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//cc/private:families.bzl", "FAMILIES")
load("//cc/private:msvc.bzl", "msvc_toolchain_lines")

def _family_test_impl(ctx):
    env = unittest.begin(ctx)
    fam = FAMILIES.get("clang-cl")
    asserts.true(env, fam != None, "no 'clang-cl' family")
    if fam:
        for role in ["ar", "cc", "cxx"]:
            asserts.true(env, role in fam.tools, "the family has no tool for " + role)
        for arg in fam.args:
            asserts.false(env, arg.startswith("-Wl,"), "GNU linker flag in the family's args: " + arg)
    return unittest.end(env)

family_test = unittest.make(_family_test_impl)

def _modes_test_impl(ctx):
    env = unittest.begin(ctx)
    text = "\n".join(msvc_toolchain_lines("win", static_crt = True))
    for flag in ["/O2", "/Od", "/Z7", "/DNDEBUG"]:
        asserts.true(env, "\"%s\"" % flag in text, "no " + flag)
    for gnu in ["-Wl,", "--gc-sections", "-fPIC", "\"-O2\""]:
        asserts.false(env, gnu in text, "GNU-style flag " + gnu)
    return unittest.end(env)

modes_test = unittest.make(_modes_test_impl)

def _crt_test_impl(ctx):
    env = unittest.begin(ctx)
    static = "\n".join(msvc_toolchain_lines("win", static_crt = True))
    dynamic = "\n".join(msvc_toolchain_lines("win", static_crt = False))
    asserts.true(env, "\"/MT\"" in static, "the static runtime is not /MT")
    asserts.false(env, "\"/MD\"" in static, "the static runtime also passes /MD")
    asserts.true(env, "\"/MD\"" in dynamic, "the dynamic runtime is not /MD")
    asserts.false(env, "\"/MT\"" in dynamic, "the dynamic runtime also passes /MT")
    return unittest.end(env)

crt_test = unittest.make(_crt_test_impl)

def msvc_test_suite(name):
    unittest.suite(name, family_test, modes_test, crt_test)
