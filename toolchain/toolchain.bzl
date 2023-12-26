
def _sysroot_repository_impl(rctx):
    rctx.file("bin/BUILD", """filegroup(
    name = "all",
    srcs = [
        "c_compiler",
        "cc_compiler",
        "ar",
        "libtool",
        "symbol_list",
        "setup.sh",
    ],
    visibility = ["//visibility:public"],
)

exports_files(["c_compiler", "cc_compiler", "ar", "libtool", "ld", "symbol_list"])
""")

    # rctx.symlink(rctx.path(Label("@llvm_project//:bin/llvm-ar")), 'bin/ar')

    rctx.file("bin/setup.sh", """#!/bin/bash

directories=({directories})

for directory in "${{directories[@]}}"; do
  mkdir -p "$directory"
done

{env_exports}
""".format(
  directories = ' '.join(_quote_list(rctx.attr.directories)),
  env_exports = '\n'.join(_mk_env_export_list(rctx.attr.env))
), executable=True)

    _write_command_wrapper(rctx, "bin/c_compiler", rctx.attr.c_compiler)
    _write_command_wrapper(rctx, "bin/cc_compiler", rctx.attr.cc_compiler)
    _write_command_wrapper(rctx, "bin/ar", rctx.attr.ar)
    _write_command_wrapper(rctx, "bin/libtool", rctx.attr.libtool)
    _write_command_wrapper(rctx, "bin/symbol_list", rctx.attr.symbol_list)
    _write_command_wrapper(rctx, "bin/ld", rctx.attr.linker)

    toolchain_files = "@%s//bin:all" % rctx.attr.name

    rctx.template(
        "BUILD",
        Label("//toolchain:BUILD.sysroot.bazel"),
        executable = False,
        substitutions = {
          "{name}": _quote(rctx.attr.name),
          "{copts}": ", ".join(_quote_list(rctx.attr.copts)),
          "{linkopts}": ", ".join(_quote_list(rctx.attr.linkopts)),
          "{cxx_builtin_include_directories}": ", ".join(_quote_list(rctx.attr.cxx_builtin_include_directories)),
          "{builtin_library_directories}": ", ".join(_quote_list(rctx.attr.builtin_library_directories)),
          "{c_compiler_files}": ", ".join(_quote_list(depset([toolchain_files, rctx.attr.c_compiler['executable'], rctx.attr.cc_compiler['executable']] + rctx.attr.c_compiler_files).to_list())),
          "{libtool_files}": ", ".join(_quote_list(depset([toolchain_files, rctx.attr.libtool['executable']] + rctx.attr.libtool_files).to_list())),
          "{linker_files}": ", ".join(_quote_list(depset([toolchain_files, rctx.attr.linker['executable']] + rctx.attr.linker_files).to_list())),
          "{ar_files}": ", ".join(_quote_list(depset([toolchain_files, rctx.attr.ar['executable']] + rctx.attr.ar_files).to_list())),
          "{symbol_list_files}": ", ".join(_quote_list([toolchain_files, rctx.attr.symbol_list['executable']])),
          "{targets}": str(rctx.attr.targets),
        },
    )

_sysroot_repository = repository_rule(
    implementation = _sysroot_repository_impl,
    attrs = {
      "c_compiler": attr.string_dict(mandatory=True),
      "cc_compiler": attr.string_dict(mandatory=True),
      "libtool": attr.string_dict(mandatory=True),
      "ar": attr.string_dict(mandatory=True),
      "linker": attr.string_dict(mandatory=True),
      "symbol_list": attr.string_dict(mandatory=True),

      "c_compiler_files": attr.string_list(mandatory=False, default = []),
      "libtool_files": attr.string_list(mandatory=False, default = []),
      "linker_files": attr.string_list(mandatory=False, default = []),
      "ar_files": attr.string_list(mandatory=False, default = []),

      "copts": attr.string_list(mandatory=False, default=[]),
      "linkopts": attr.string_list(mandatory=False, default=[]),

      "cxx_builtin_include_directories": attr.string_list(mandatory=False, default=[]),
      "builtin_library_directories": attr.string_list(mandatory=False, default=[]),

      "directories": attr.string_list(mandatory=False, default=[]),
      "env": attr.string_dict(mandatory=False, default={}),
      "targets": attr.string_dict(mandatory=False, default={}),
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
  directories = [],
  env = {},
  targets = {},
):
  _sysroot_repository(
    name = name,
    c_compiler = _mk_command_desc(c_compiler),
    cc_compiler = _mk_command_desc(cc_compiler),
    ar = _mk_command_desc(ar),
    linker = _mk_command_desc(linker),
    libtool = _mk_command_desc(libtool),
    symbol_list = _mk_command_desc(symbol_list),
    c_compiler_files = c_compiler.get('files') or [],
    libtool_files = libtool.get('files') or [],
    linker_files = linker.get('files') or [],
    ar_files = ar.get('files') or [],
    copts = copts,
    linkopts = linkopts,
    cxx_builtin_include_directories = cxx_builtin_include_directories,
    builtin_library_directories = builtin_library_directories,
    directories = directories,
    env = env,
    targets = targets,
  )

  native.register_toolchains("@%s//:toolchain" % name)

def _write_command_wrapper(rctx, filepath, command_desc):
    run_before = ''

    if 'run_before' in command_desc:
        run_before = "{} &&".format(run_before)

    rctx.file(filepath, """#!/bin/bash

SCRIPT_DIR=$(dirname $0)
. $SCRIPT_DIR/setup.sh

EXECUTABLE={executable}

set -euo pipefail

{run_before} && $EXECUTABLE {args} $@
""".format(
  executable = rctx.path(Label(command_desc['executable'])),
  run_before = command_desc['run_before'],
  args = command_desc.get('args') or '',
), executable=True)

def _mk_command_desc(command_input):
  return  {
    'executable': command_input['executable'],
    'run_before': command_input.get('run_before') or ':',
    'args': ' '.join(command_input.get('args') or []),
  }

def _mk_env_export_list(env):
  result = []

  for name in env:
      result.append('export %s="%s"' % (name, env[name]))

  return result

def _quote_list(list):
  quoted = []

  for item in list:
    quoted.append(_quote(item))

  return quoted

def _quote(s):
    return "'" + s.replace("'", "'\\''") + "'"
