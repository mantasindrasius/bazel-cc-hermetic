"""Unit tests of the `msvc` family: Microsoft's own compiler and its pinned packages."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//cc/private:families.bzl", "FAMILIES", "family_needs_prefix")
load("//cc/private:msvc.bzl", "msvc_toolchain_lines")
load("//cc/private:msvc_compiler.bzl", "MSVC_COMPILER_HOSTS", "msvc_compiler_packages")

def _family_test_impl(ctx):
    env = unittest.begin(ctx)
    fam = FAMILIES.get("msvc")
    asserts.true(env, fam != None, "no 'msvc' family")
    if fam:
        # The compiler is another program for each target CPU.
        asserts.true(env, family_needs_prefix(fam), "the tools do not depend on the target")
        for role, tool in {"ar": "lib", "cc": "cl", "cxx": "cl", "link": "link"}.items():
            asserts.equals(env, "bin/{prefix}/" + tool, fam.tools.get(role))
    return unittest.end(env)

family_test = unittest.make(_family_test_impl)

def _flags_test_impl(ctx):
    env = unittest.begin(ctx)
    text = "\n".join(msvc_toolchain_lines("win", static_crt = True, clang = False))
    for flag in ["/O2", "/Z7", "/MT", "/showIncludes", "/Brepro", "/d1nodatetime"]:
        asserts.true(env, "\"%s\"" % flag in text, "no " + flag)
    for clang in ["--driver-mode", "/clang:", "/imsvc", "-Wno-", "-ffile-", "-no-canonical", "\"--\""]:
        asserts.false(env, clang in text, "cl.exe does not know " + clang)
    asserts.false(env, "/showIncludes" in "\n".join(msvc_toolchain_lines("win", static_crt = True)), "clang writes .d files")
    return unittest.end(env)

flags_test = unittest.make(_flags_test_impl)

def _packages_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(env, ["windows-aarch64", "windows-x86_64"], sorted(MSVC_COMPILER_HOSTS))
    seen = {}
    for host in MSVC_COMPILER_HOSTS:
        for arch in ["arm64", "x64"]:
            packages = msvc_compiler_packages(host, arch)
            asserts.equals(env, 2, len(packages), "the compiler and its messages")
            for package in packages:
                asserts.equals(env, 64, len(package.sha256))
                asserts.true(env, package.url.startswith("https://download.visualstudio.microsoft.com/"), package.url)
                asserts.false(env, package.sha256 in seen, "listed twice: " + package.url)
                seen[package.sha256] = True
    return unittest.end(env)

packages_test = unittest.make(_packages_test_impl)

def msvc_compiler_test_suite(name):
    unittest.suite(name, family_test, flags_test, packages_test)
