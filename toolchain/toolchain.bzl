HOST_TARGET = "macosx"

def _sysroot_repository_impl(rctx):
    rctx.file("bin/BUILD", """filegroup(
    name = "all",
    srcs = [
        "gcc",
        "cpp",
        "ar",
        "libtool",
    ],
    visibility = ["//visibility:public"],
)
""")

    rctx.symlink(rctx.path(Label("@llvm_project//:bin/clang")), 'bin/gcc')
    rctx.symlink(rctx.path(Label("@llvm_project//:bin/clang++")), 'bin/cpp')
    rctx.symlink(rctx.path(Label("@llvm_project//:bin/llvm-ar")), 'bin/ar')

    rctx.file("bin/gcc", """#!/bin/bash

set -euo pipefail
$GCC_TOOL_PATH $@
""")

    rctx.file("bin/cpp", """#!/bin/bash

set -euo pipefail
$CPP_TOOL_PATH $@
""")

    rctx.file("bin/ar", """#!/bin/bash

set -euo pipefail
$AR_TOOL_PATH $@
""")

    rctx.file("bin/libtool", """#!/bin/bash

set -euo pipefail
$LIBTOOL_TOOL_PATH $@
""")

    copts_quoted = []
    extra_compiler_files_quoted = []
    extra_linker_files_quoted = []
    cxx_builtin_include_directories_quoted = []
    builtin_library_directories_quoted = []

    for copt in rctx.attr.copts:
        copts_quoted.append(_quote(copt))

    for file in rctx.attr.extra_compiler_files:
        extra_compiler_files_quoted.append(_quote(file))

    for file in rctx.attr.extra_linker_files:
        extra_linker_files_quoted.append(_quote(file))

    for path in rctx.attr.cxx_builtin_include_directories:
        cxx_builtin_include_directories_quoted.append(_quote(path))

    for path in rctx.attr.builtin_library_directories:
        builtin_library_directories_quoted.append(_quote(path))

    rctx.template(
        "BUILD",
        Label("//toolchain:BUILD.sysroot.bazel"),
        executable = False,
        substitutions = {
            "{architecture}": _quote(HOST_TARGET),
            "{copts}": ", ".join(copts_quoted),
            "{cxx_builtin_include_directories}": ", ".join(cxx_builtin_include_directories_quoted),
            "{builtin_library_directories}": ", ".join(builtin_library_directories_quoted),
            "{extra_compiler_files}": ", ".join(extra_compiler_files_quoted),
            "{extra_linker_files}": ", ".join(extra_linker_files_quoted),
        },
    )

_sysroot_repository = repository_rule(
    implementation = _sysroot_repository_impl,
    attrs = {
      "architecture": attr.string(mandatory=True),
      "cc_compiler": attr.string(mandatory=False, default=[]),
      "copts": attr.string_list(mandatory=False, default=[]),
      "cxx_builtin_include_directories": attr.string_list(mandatory=False, default=[]),
      "builtin_library_directories": attr.string_list(mandatory=False, default=[]),
      "extra_compiler_files": attr.string_list(mandatory=False, default=[]),
      "extra_linker_files": attr.string_list(mandatory=False, default=[]),
    },
    doc = "A repository rule for a sysroot.",
)

def register_cc_toolchain(
  cc_compiler,
  copts = [],
  cxx_builtin_include_directories = [],
  builtin_library_directories = [],
  extra_compiler_files = [],
  extra_linker_files = [],
):
    sysroot_name = _format_toolchain_repo_name(HOST_TARGET)

    _sysroot_repository(
      name = sysroot_name,
      cc_compiler = cc_compiler,
      architecture = HOST_TARGET,
      copts = copts,
      extra_compiler_files = extra_compiler_files,
      extra_linker_files = extra_linker_files,
      cxx_builtin_include_directories = cxx_builtin_include_directories,
      builtin_library_directories = builtin_library_directories,
    )

    native.register_toolchains("@%s//:toolchain" % sysroot_name)

def _format_toolchain_repo_name(sysroot_name):
  return "cc_sysroot_{}".format(sysroot_name)

def _quote(s):
    return "'" + s.replace("'", "'\\''") + "'"
