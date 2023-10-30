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

    copts_quoted = []
    extra_compiler_files_quoted = []
    cxx_builtin_include_directories_quoted = []

    for copt in rctx.attr.copts:
        copts_quoted.append(_quote(copt))

    for file in rctx.attr.extra_compiler_files:
        extra_compiler_files_quoted.append(_quote(file))

    for path in rctx.attr.cxx_builtin_include_directories:
        cxx_builtin_include_directories_quoted.append(_quote(path))

    rctx.template(
        "BUILD",
        Label("//toolchain:BUILD.sysroot.bazel"),
        executable = False,
        substitutions = {
            "{architecture}": _quote(HOST_TARGET),
            "{copts}": ", ".join(copts_quoted),
            "{cxx_builtin_include_directories}": ", ".join(cxx_builtin_include_directories_quoted),
            "{extra_compiler_files}": ", ".join(extra_compiler_files_quoted),
        },
    )

_sysroot_repository = repository_rule(
    implementation = _sysroot_repository_impl,
    attrs = {
      "architecture": attr.string(mandatory=True),
      "copts": attr.string_list(mandatory=False, default=[]),
      "cxx_builtin_include_directories": attr.string_list(mandatory=False, default=[]),
      "extra_compiler_files": attr.string_list(mandatory=False, default=[]),
    },
    doc = "A repository rule for a sysroot.",
)

def register_cc_toolchain(copts = [], cxx_builtin_include_directories = [], extra_compiler_files = []):
    sysroot_name = _format_toolchain_repo_name(HOST_TARGET)

    _sysroot_repository(
      name = sysroot_name,
      architecture = HOST_TARGET,
      copts = copts,
      extra_compiler_files = extra_compiler_files,
      cxx_builtin_include_directories = cxx_builtin_include_directories,
    )

    native.register_toolchains("@%s//:toolchain" % sysroot_name)

def _format_toolchain_repo_name(sysroot_name):
  return "cc_sysroot_{}".format(sysroot_name)

def _quote(s):
    return "'" + s.replace("'", "'\\''") + "'"
