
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

exports_files(["c_compiler", "cc_compiler", "ar", "libtool", "linker", "symbol_list"])
""")

    # rctx.symlink(rctx.path(Label("@llvm_project//:bin/llvm-ar")), 'bin/ar')

    rctx.file("bin/c_compiler", """#!/bin/bash

set -euo pipefail
{} $@
""".format(rctx.path(Label(rctx.attr.c_compiler)), executable=True))

    rctx.file("bin/cc_compiler", """#!/bin/bash

set -euo pipefail
{} $@
""".format(rctx.path(Label(rctx.attr.cc_compiler)), executable=True))

    rctx.file("bin/ar", """#!/bin/bash

exit(1)
""".format(rctx.attr.ar))

    rctx.file("bin/libtool", """#!/bin/bash

set -euo pipefail
{} $@
""".format(rctx.path(Label(rctx.attr.libtool))))

    rctx.file("bin/symbol_list", """#!/bin/bash

exit(1)
""")

    rctx.file("bin/linker", """#!/bin/bash

exit(1)
""")

    rctx.template(
        "BUILD",
        Label("//toolchain:BUILD.sysroot.bazel"),
        executable = False,
        substitutions = {
          "{name}": _quote(rctx.attr.name),
          "{copts}": ", ".join(_quote_list(rctx.attr.copts)),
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
      "cc_compiler": attr.string(mandatory=True),
      "libtool": attr.string(mandatory=True),
      "ar": attr.string(mandatory=True),
      "linker": attr.string(mandatory=True),
      "symbol_list": attr.string(mandatory=True),
      "c_compiler_files": attr.string_list(mandatory=False, default = []),
      "libtool_files": attr.string_list(mandatory=False, default = []),
      "linker_files": attr.string_list(mandatory=False, default = []),
      "ar_files": attr.string_list(mandatory=False, default = []),
      "copts": attr.string_list(mandatory=False, default=[]),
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
  linker,
  libtool,
  ar,
  symbol_list,
  copts = [],
  cxx_builtin_include_directories = [],
  builtin_library_directories = [],
):
  _sysroot_repository(
    name = name,
    c_compiler = c_compiler['c'],
    cc_compiler = c_compiler['cpp'],
    linker = linker['linker'],
    libtool = libtool['libtool'],
    ar = ar['ar'],
    symbol_list = symbol_list['symbol_list'],
    c_compiler_files = c_compiler.get('files') or [],
    libtool_files = libtool.get('files') or [],
    linker_files = linker.get('files') or [],
    ar_files = ar.get('files') or [],
    copts = copts,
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
