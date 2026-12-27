"""Unit tests of `artifact_name_patterns`."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//cc/private:artifacts.bzl", "artifact_name_patterns")

def _names(patterns):
    return {p.category.split(":")[-1]: p.prefix + "NAME" + p.extension for p in patterns}

def _windows_test_impl(ctx):
    env = unittest.begin(ctx)
    for cpu in ["x86_64", "aarch64"]:
        names = _names(artifact_name_patterns(["@platforms//cpu:" + cpu, "@platforms//os:windows"]))
        asserts.equals(env, "NAME.exe", names.get("executable"))
        asserts.equals(env, "NAME.dll", names.get("dynamic_library"))
    return unittest.end(env)

windows_test = unittest.make(_windows_test_impl)

def _constraint_order_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(
        env,
        _names(artifact_name_patterns(["@platforms//cpu:x86_64", "@platforms//os:windows"])),
        _names(artifact_name_patterns(["@platforms//os:windows", "@@//:custom", "@platforms//cpu:x86_64"])),
    )
    asserts.true(env, artifact_name_patterns(["@platforms//os:windows"]) != [])
    return unittest.end(env)

constraint_order_test = unittest.make(_constraint_order_test_impl)

def _other_systems_test_impl(ctx):
    env = unittest.begin(ctx)
    for os in ["linux", "macos", "none", "wasi"]:
        asserts.equals(env, [], artifact_name_patterns(["@platforms//cpu:x86_64", "@platforms//os:" + os]))
    asserts.equals(env, [], artifact_name_patterns([]))
    return unittest.end(env)

other_systems_test = unittest.make(_other_systems_test_impl)

def artifacts_test_suite(name):
    unittest.suite(name, windows_test, constraint_order_test, other_systems_test)
