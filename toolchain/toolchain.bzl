
def _sysroot_repository_impl(rctx):
    rctx.file("bin/BUILD", """filegroup(
    name = "all",
    srcs = [
        "c_compiler",
        "cc_compiler",
        "ar",
        "libtool",
        "symbol_list",
    ],
    visibility = ["//visibility:public"],
)

exports_files(["c_compiler", "cc_compiler", "ar", "libtool", "ld", "symbol_list"])
""")

    # rctx.symlink(rctx.path(Label("@llvm_project//:bin/llvm-ar")), 'bin/ar')

    rctx.file("bin/c_compiler", """#!/bin/bash

set -euo pipefail
{} {} $@
""".format(rctx.path(Label(rctx.attr.c_compiler)), ' '.join(rctx.attr.c_compiler_args)), executable=True)

    rctx.file("bin/cc_compiler", """#!/bin/bash

set -euo pipefail
{} {} $@
""".format(rctx.path(Label(rctx.attr.cc_compiler)), ' '.join(rctx.attr.cc_compiler_args)), executable=True)

    rctx.file("bin/ar", """#!/bin/bash

set -euo pipefail
{} $@
""".format(rctx.path(Label(rctx.attr.ar))))

    rctx.file("bin/libtool", """#!/bin/bash

set -euo pipefail
{} $@
""".format(rctx.path(Label(rctx.attr.libtool))))

    rctx.file("bin/symbol_list", """#!/bin/bash

set -euo pipefail
{} $@
""".format(rctx.path(Label(rctx.attr.symbol_list))))

    rctx.file("bin/ld", """#!/bin/bash
args=()

# Iterate through the arguments passed to this script
for arg in "$@"; do
  # Check if the argument is "-Wl,-S"
  if [ "$arg" == "-Wl,-S" ]; then
    # Skip this argument (remove it)
    continue
  fi
  # Add the argument to the modified argument list
  args+=("$arg")
done

set -euo pipefail
{} "${{args[@]}}"
""".format(rctx.path(Label(rctx.attr.linker))))

    rctx.template(
        "BUILD",
        Label("//toolchain:BUILD.sysroot.bazel"),
        executable = False,
        substitutions = {
          "{name}": _quote(rctx.attr.name),
          "{copts}": ", ".join(_quote_list(rctx.attr.copts)),
          "{linkopts}": ", ".join(_quote_list(rctx.attr.copts)),
          "{cxx_builtin_include_directories}": ", ".join(_quote_list(rctx.attr.cxx_builtin_include_directories)),
          "{builtin_library_directories}": ", ".join(_quote_list(rctx.attr.builtin_library_directories)),
          "{c_compiler_files}": ", ".join(_quote_list(depset([rctx.attr.c_compiler, rctx.attr.cc_compiler] + rctx.attr.c_compiler_files).to_list())),
          "{libtool_files}": ", ".join(_quote_list(depset([rctx.attr.libtool] + rctx.attr.libtool_files).to_list())),
          "{linker_files}": ", ".join(_quote_list(depset([rctx.attr.linker] + rctx.attr.linker_files).to_list())),
          "{ar_files}": ", ".join(_quote_list(depset([rctx.attr.ar] + rctx.attr.ar_files).to_list())),
          "{symbol_list_files}": ", ".join(_quote_list([rctx.attr.symbol_list])),
        },
    )

_sysroot_repository = repository_rule(
    implementation = _sysroot_repository_impl,
    attrs = {
      "c_compiler": attr.string(mandatory=True),
      "c_compiler_args": attr.string_list(mandatory=False, default=[]),
      "cc_compiler": attr.string(mandatory=True),
      "cc_compiler_args": attr.string_list(mandatory=False, default=[]),
      "libtool": attr.string(mandatory=True),
      "ar": attr.string(mandatory=True),
      "linker": attr.string(mandatory=True),
      "symbol_list": attr.string(mandatory=True),
      "c_compiler_files": attr.string_list(mandatory=False, default = []),
      "libtool_files": attr.string_list(mandatory=False, default = []),
      "linker_files": attr.string_list(mandatory=False, default = []),
      "ar_files": attr.string_list(mandatory=False, default = []),
      "copts": attr.string_list(mandatory=False, default=[]),
      "linkopts": attr.string_list(mandatory=False, default=[]),
      "cxx_builtin_include_directories": attr.string_list(mandatory=False, default=[]),
      "builtin_library_directories": attr.string_list(mandatory=False, default=[]),
      "extra_compiler_files": attr.string_list(mandatory=False, default=[]),
      "extra_linker_files": attr.string_list(mandatory=False, default=[]),
    },
    doc = "A repository rule for a sysroot.",
)

def register_cc_toolchain(
  name,
  c_compiler,
  cc_compiler,
  linker,
  libtool,
  ar,
  symbol_list,
  copts = [],
  linkopts = [],
  cxx_builtin_include_directories = [],
  builtin_library_directories = [],
):
  _sysroot_repository(
    name = name,
    c_compiler = c_compiler['executable'],
    c_compiler_args = c_compiler.get('args') or [],
    cc_compiler = cc_compiler['executable'],
    cc_compiler_args = cc_compiler.get('args') or [],
    linker = linker['executable'],
    libtool = libtool['executable'],
    ar = ar['executable'],
    symbol_list = symbol_list['executable'],
    c_compiler_files = c_compiler.get('files') or [],
    libtool_files = libtool.get('files') or [],
    linker_files = linker.get('files') or [],
    ar_files = ar.get('files') or [],
    copts = copts,
    linkopts = linkopts,
    cxx_builtin_include_directories = cxx_builtin_include_directories,
    builtin_library_directories = builtin_library_directories,
  )

  native.register_toolchains("@%s//:toolchain" % name)

def _quote_list(list):
  quoted = []

  for item in list:
    quoted.append(_quote(item))

  return quoted

def _quote(s):
    return "'" + s.replace("'", "'\\''") + "'"
