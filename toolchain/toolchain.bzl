HOST_TARGET = "macosx"

def _sysroot_repository_impl(rctx):
    rctx.file("wrappers/BUILD", """filegroup(
    name = "all",
    srcs = [
        "gcc",
    ],
    visibility = ["//visibility:public"],
)
""")

    rctx.symlink(rctx.path(Label("@bazel_hermetic//toolchain:wrappers/gcc")), 'wrappers/gcc')
    rctx.template(
        "BUILD",
        Label("//toolchain:BUILD.sysroot.bazel"),
        executable = False,
        substitutions = {
            "{architecture}": _quote(HOST_TARGET),
        },
    )

_sysroot_repository = repository_rule(
    implementation = _sysroot_repository_impl,
    attrs = {
      "architecture": attr.string(mandatory=True),
    },
    doc = "A repository rule for a sysroot.",
)

def register_cc_toolchain():
    sysroot_name = _format_toolchain_repo_name(HOST_TARGET)

    _sysroot_repository(
      name = sysroot_name,
      architecture = HOST_TARGET,
    )

    native.register_toolchains("@%s//:toolchain" % sysroot_name)

def _format_toolchain_repo_name(sysroot_name):
  return "cc_sysroot_{}".format(sysroot_name)

def _quote(s):
    return "'" + s.replace("'", "'\\''") + "'"
