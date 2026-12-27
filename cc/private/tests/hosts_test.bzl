"""Unit tests of the host table and `host_executable`."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//cc/private:hosts.bzl", "HOSTS", "HOST_EXEC_COMPATIBLE_WITH", "host_executable", "host_repo_suffix")

def _windows_hosts_test_impl(ctx):
    env = unittest.begin(ctx)
    for cpu in ["x86_64", "aarch64"]:
        key = "windows-" + cpu
        asserts.true(env, key in HOSTS, "no host key " + key)
        asserts.equals(
            env,
            ["@platforms//os:windows", "@platforms//cpu:" + cpu],
            HOST_EXEC_COMPATIBLE_WITH.get(key),
        )
        asserts.equals(env, "_windows_" + cpu, host_repo_suffix(key))
    return unittest.end(env)

windows_hosts_test = unittest.make(_windows_hosts_test_impl)

def _every_host_constrained_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(env, sorted(HOSTS), sorted(HOST_EXEC_COMPATIBLE_WITH.keys()))
    return unittest.end(env)

every_host_constrained_test = unittest.make(_every_host_constrained_test_impl)

def _windows_executable_test_impl(ctx):
    env = unittest.begin(ctx)
    for host in ["windows-x86_64", "windows-aarch64"]:
        asserts.equals(env, "bin/clang.exe", host_executable("bin/clang", host))
        asserts.equals(env, "bin/clang++.exe", host_executable("bin/clang++", host))

        # A dot in a tool's name or directory is not an extension.
        asserts.equals(env, "bin/ld.lld.exe", host_executable("bin/ld.lld", host))
        asserts.equals(env, "gcc-15.2/bin/gcc.exe", host_executable("gcc-15.2/bin/gcc", host))

        # A path that already names the file is kept.
        asserts.equals(env, "bin/clang.exe", host_executable("bin/clang.exe", host))
    return unittest.end(env)

windows_executable_test = unittest.make(_windows_executable_test_impl)

def _other_executable_test_impl(ctx):
    env = unittest.begin(ctx)
    for host in ["", "linux-x86_64", "linux-aarch64", "macos-x86_64", "macos-aarch64"]:
        asserts.equals(env, "bin/clang", host_executable("bin/clang", host))
    return unittest.end(env)

other_executable_test = unittest.make(_other_executable_test_impl)

def hosts_test_suite(name):
    unittest.suite(name, windows_hosts_test, every_host_constrained_test, windows_executable_test, other_executable_test)
