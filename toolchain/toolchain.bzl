
def _cc_toolchain_repository_impl(rctx):
    result = rctx.download_and_extract(
        url = rctx.attr.url,
        sha256 = rctx.attr.sha256,
        stripPrefix = rctx.attr.strip_prefix,
    )

    if rctx.attr.sha256 == None and result.success:
        print("No sha256 provided for %s. Downloaded hash: $s" % (rctx.attr.name, result.sha256))

    toolchain_dir = rctx.attr.toolchain_dir_name
    toolchain_wrappers = []
    export_files = []

    toolchain_wrappers.append("""sh_binary(
    name = "setup",
    srcs = ["{toolchain_dir}/setup"],
)""".format(
    toolchain_dir = toolchain_dir,
))

    export_files.append("%s/setup" % (toolchain_dir))

    for tool in ['objdump', 'strip']:
        script_path = "%s/%s" % (toolchain_dir, tool)

        _write_unconfigured_command(rctx, script_path, tool)

        _append_tool_wrappers(toolchain_wrappers, export_files, toolchain_dir, tool, script_path)

    for tool in ['c', 'cc', 'ar', 'ld', 'nm']:
        script_path = "%s/%s" % (toolchain_dir, tool)

        _write_command_wrapper(rctx, script_path,
            _enrich_with_run_before_script(getattr(rctx.attr, tool), ". $(dirname $0)/setup"),
            script_dir = "external/%s/%s" % (rctx.attr.name, toolchain_dir))

        _append_tool_wrappers(toolchain_wrappers, export_files, toolchain_dir, tool, script_path)

    toolchain_wrappers.extend(_resolve_selected_targets(rctx))

    toolchain_wrappers.append("""
filegroup(
    name = "all_include_files",
    srcs = glob(["lib/**/*"]),
)

filegroup(
    name = "libcxxabi_include_files",
    srcs = glob(["lib/libcxxabi/include/**/*"]),
)

filegroup(
    name = "libcxx_include_files",
    srcs = glob(["lib/libcxx/include/**/*"]),
)

filegroup(
    name = "include_files",
    srcs = glob(["lib/include/**/*"]),
)

# filegroup(
#     name = "generic-glibc_include_files",
#     srcs = glob(["lib/libc/include/generic-glibc/**/*"]),
# )

# filegroup(
#     name = "x86-linux-any_include_files",
#     srcs = glob(["lib/libc/include/x86-linux-any/**/*"]),
# )

# filegroup(
#     name = "any-linux-any_include_files",
#     srcs = glob(["lib/libc/include/any-linux-any/**/*"]),
# )

# filegroup(
#     name = "x86_64-linux-gnu_include",
#     srcs = [
#         ":include_files",
#         ":libcxx_include_files",
#         ":libcxxabi_include_files",
#         ":x86_64-linux-gnu_include_files",
#         ":generic-glibc_include_files",
#         # ":x86-linux-any_include_files",
#         # ":any-linux-any_include_files",
#     ],
# )

filegroup(
    name = "compiler_files",
    srcs = [
        ":c_files",
        ":cc_files",
    ],
)

filegroup(
    name = "linker_files",
    srcs = [
        ":c_files",
        ":cc_files",
        ":ar_files",
        ":ld_files",
        ":all_include_files",
    ],
)
""")

    directories = rctx.attr.directories.values()
    env = {}

    env.update({
        'OS_TOOLCHAIN_PATH': 'external/%s' % rctx.attr.name,
    })
    env.update(rctx.attr.directories)
    env.update(rctx.attr.env)

    rctx.file("%s/setup" % toolchain_dir, """#!/bin/bash

directories=({directories})

if [ ${{#directories[@]}} -gt 0 ]; then
    for directory in "${{directories[@]}}"; do
        mkdir -p "$directory"
    done
fi

export TOOLCHAIN_NAME="${{TOOLCHAIN_NAME:-{name}}}"

{env_exports}
""".format(
        directories = " ".join(_quote_list(directories)),
        env_exports = "\n".join(_mk_env_export_list(env)),
        name = rctx.attr.name,
    ), executable = True)

    export_files.append("%s/setup" % toolchain_dir)

    toolchain_wrappers.append("""exports_files([%s])""" % _comma_separated_quoted_list(export_files))

    rctx.template(
        "BUILD",
        Label("//toolchain:BUILD.cc_toolchain.bazel"),
        executable = False,
        substitutions = {
            "{toolchain_wrappers}": '\n'.join(toolchain_wrappers),
        },
    )

def _append_tool_wrappers(toolchain_wrappers, export_files, toolchain_dir, tool, script_path):
    export_files.append(script_path)

    toolchain_wrappers.append("""sh_binary(
    name = "{tool}",
    srcs = ["{script_path}"],
    data = [":setup"],
)
""".format(
    tool = tool,
    script_path = script_path,
    # toolchain_dir = toolchain_dir,
))

    toolchain_wrappers.append("""
filegroup(
    name = "{tool}_files",
    srcs = ["{script_path}", "{toolchain_dir}/setup"],
)
    """.format(
        tool = tool,
        script_path = script_path,
        toolchain_dir = toolchain_dir,
    ))


def _enrich_with_run_before_script(command_desc, script):
    return {
        "executable": command_desc["executable"],
        "run_before": "%s && %s" % (command_desc.get("run_before") or ':', script),
        "args": command_desc.get("args") or "",
    }

_cc_toolchain_repository = repository_rule(
    implementation = _cc_toolchain_repository_impl,
    attrs = {
        "c": attr.string_dict(mandatory = True),
        "cc": attr.string_dict(mandatory = True),
        "ar": attr.string_dict(mandatory = True),
        "ld": attr.string_dict(mandatory = True),
        "nm": attr.string_dict(mandatory = True),
        "directories": attr.string_dict(mandatory = False, default = {}),
        "env": attr.string_dict(mandatory = False, default = {}),
        "url": attr.string(mandatory = True),
        "sha256": attr.string(mandatory = False),
        "strip_prefix": attr.string(mandatory = False, default = ""),
        "toolchain_dir_name": attr.string(mandatory = True),
        "targets": attr.string_list(mandatory = False, default = []),
    },
    doc = "A repository rule for a sysroot.",
)

def cc_toolchain_config(
    name,
    c,
    cc,
    ar,
    os_archives = [],
    targets = [],
    env = {},
    directories = {},
    export_targets = [],
):
    os_repos = {}
    toolchain_dir_name = "%s_bin" % name

    serialized_targets = []

    for target in _flatten_extend(targets):
        serialized_targets.append(target.to_json())

    for os_name in os_archives:
        os_archive = os_archives[os_name]
        os_repo_name = _format_os_repo_name(name, os_name)

        os_repos.update({
            os_name: os_repo_name,
        })

        _cc_toolchain_repository(
            name = os_repo_name,
            toolchain_dir_name = toolchain_dir_name,
            c = _mk_command_desc(c),
            cc = _mk_command_desc(cc),
            ar = _mk_command_desc(ar),
            ld = _mk_failing_desc('ld'),
            nm = _mk_failing_desc('nm'),
            url = os_archive['url'],
            sha256 = os_archive.get('sha256'),
            strip_prefix = os_archive.get('strip_prefix'),
            directories = directories,
            env = env,
            targets = serialized_targets,
        )

    _cc_toolchain_select_host(
        name = name,
        os_repos = os_repos,
        toolchain_dir_name = toolchain_dir_name,
        export_targets = export_targets,
    )

def _flatten_extend(matrix):
    flat_list = []

    for row in matrix:
        flat_list.extend(row)

    return flat_list

def _cc_toolchain_select_host_impl(rctx):
    os_repo_name = None
    os_name = '%s:%s' % (rctx.os.name, rctx.os.arch)
    toolchain_dir_name = rctx.attr.toolchain_dir_name

    if os_name in rctx.attr.os_repos:
        os_repo_name = rctx.attr.os_repos[os_name]
    elif rctx.os.name in rctx.attr.os_repos:
        os_repo_name = rctx.attr.os_repos[rctx.os.name]
    else:
        fail("No os archive found for %s" % os_name)

    rctx.file("BUILD", """package(default_visibility = ["//visibility:public"])

alias(
    name = "c",
    actual = "@{os_repo_name}//:c",
)

alias(
    name = "cc",
    actual = "@{os_repo_name}//:cc",
)

alias(
    name = "ar",
    actual = "@{os_repo_name}//:ar",
)

alias(
    name = "ld",
    actual = "@{os_repo_name}//:ld",
)

alias(
    name = "nm",
    actual = "@{os_repo_name}//:nm",
)

alias(
    name = "objdump",
    actual = "@{os_repo_name}//:objdump",
)

alias(
    name = "strip",
    actual = "@{os_repo_name}//:strip",
)

alias(
    name = "compiler_files",
    actual = "@{os_repo_name}//:compiler_files",
)

alias(
    name = "ar_files",
    actual = "@{os_repo_name}//:ar_files",
)

alias(
    name = "linker_files",
    actual = "@{os_repo_name}//:linker_files",
)

alias(
    name = "{toolchain_dir_name}/ar",
    actual = "@{os_repo_name}//:{toolchain_dir_name}/ar",
)

alias(
    name = "{toolchain_dir_name}/c",
    actual = "@{os_repo_name}//:{toolchain_dir_name}/c",
)

alias(
    name = "{toolchain_dir_name}/cc",
    actual = "@{os_repo_name}//:{toolchain_dir_name}/cc",
)

alias(
    name = "{toolchain_dir_name}/ld",
    actual = "@{os_repo_name}//:{toolchain_dir_name}/ld",
)

alias(
    name = "{toolchain_dir_name}/nm",
    actual = "@{os_repo_name}//:{toolchain_dir_name}/nm",
)

alias(
    name = "all_include_files",
    actual = "@{os_repo_name}//:all_include_files",
)

{export_targets}
""".format(
    os_repo_name = os_repo_name,
    toolchain_dir_name = toolchain_dir_name,
    export_targets = '\n'.join([_format_alias(target, '@{os_repo_name}//:{target}'.format(
        os_repo_name = os_repo_name,
        target = target,
    )) for target in rctx.attr.export_targets]),
))

def _format_alias(target, actual):
    return """alias(
    name = "{target}",
    actual = "{actual}",
)""".format(
    target = target,
    actual = actual,
)

def _format_os_repo_name(name, os_name):
    return "%s_%s" % (name, os_name.replace(' ', '_').replace(":", "_"))

_cc_toolchain_select_host = repository_rule(
    implementation = _cc_toolchain_select_host_impl,
    attrs = {
        "os_repos": attr.string_dict(mandatory = True),
        "toolchain_dir_name": attr.string(mandatory = True),
        "export_targets": attr.string_list(mandatory = False, default = [])
    },
    doc = "A repository rule for a sysroot.",
)

def cc_toolchain_targets(c = None, cc = None, ar = None, env = {}):
    pass

def cc_include_target_selectors():
    return [
        struct(
            name = "generic_includes",
            glob = [
                "lib/include/**",
                "lib/libcxx/include/**",
                "lib/libcxxabi/include/**",
                "lib/libc/include/generic-glibc/**",
            ],
        ),
        struct(
            ls = "lib/libc/include",
            name = "{matched_value}_include_files",
        ),
        struct(
            ls = "lib/libc/include",
            name_suffix = "_includes",
            srcs = [
                ":{matched_value}_include_files",
                ":generic_includes",
            ],
        )
    ]

def cc_libs_target_selectors():
    return [
        struct(
            name = "libraries",
            glob = [
                "lib/**/*.a",
            ],
        ),
    ]

def _resolve_selected_targets(rctx):
    parts = []

    for target_selector_json in rctx.attr.targets:
        target_selector = json.decode(target_selector_json)

        if 'ls' in target_selector:
            stdout = rctx.execute(["ls", "-A1", target_selector['ls']]).stdout

            for target_name in stdout.strip().split('\n'):
                parts.append(_format_target(target_selector, {
                    'selector_path': target_selector['ls'],
                    'matched_value': target_name,
                }))

        else:
            parts.append(_format_target(target_selector, {
                'name': target_selector['name'],
            }))

    return parts

def _format_target(target_selector, values):
    if 'name' in target_selector:
        return _format_filegroup(target_selector['name'].format(**values), _format_srcs(target_selector, values))
    elif 'name_suffix' in target_selector:
        return _format_filegroup("{matched_value}{name_suffix}".format(
            matched_value = values['matched_value'],
            name_suffix = target_selector['name_suffix'],
        ), _format_srcs(target_selector, values))

    fail("Either name or name_suffix must be defined for target: %s" % target_selector)

def _format_srcs(target_selector, values):
    if 'srcs' in target_selector:
        return "[%s]" % _comma_separated_quoted_list(_formatted_str_list(target_selector['srcs'], values))
    elif 'glob' in target_selector:
        return "glob([%s])" % _comma_separated_quoted_list(_formatted_str_list(target_selector['glob'], values))

    return "glob(['{selector_path}/{matched_value}/**'])".format(**values)

def _formatted_str_list(list, values):
    formatted = []

    for item in list:
        formatted.append(item.format(**values))

    return formatted

def _format_filegroup(name, srcs):
    return """
filegroup(
    name = {name},
    srcs = {srcs},
)
""".format(
            name = _quote(name),
            srcs = srcs,
        )

###########

TOOL_TO_ENV = {
    "c": "GCC_TOOL_PATH",
    "cc": "CPP_TOOL_PATH",
    "ld": "LD_TOOL_PATH",
    "ar": "AR_TOOL_PATH",
    "nm": "NN_TOOL_PATH",
    "objdump": "OBJDUMP_TOOL_PATH",
    "strip": "STRIP_TOOL_PATH",
}

def _sysroot_repository_impl(rctx):
    toolchain = rctx.attr.toolchain
    toolchain_dir_name = rctx.attr.toolchain_dir_name

    for tool in ['c', 'cc', 'ar', 'ld', 'nm', 'objdump', 'strip']:
        script_path = "%s/%s" % (toolchain_dir_name, tool)

        _write_command_invoker(rctx, script_path, TOOL_TO_ENV[tool])

    rctx.template(
        "BUILD",
        Label("//toolchain:BUILD.sysroot.bazel"),
        executable = False,
        substitutions = {
            "{name}": _quote(rctx.attr.name),
            "{toolchain_dir_name}": rctx.attr.toolchain_dir_name,
            "{target}": rctx.attr.target,
            "{copts}": _comma_separated_quoted_list(rctx.attr.copts),
            "{linkopts}": _comma_separated_quoted_list(rctx.attr.linkopts),
            "{cxx_builtin_include_directories}": _comma_separated_quoted_list(rctx.attr.cxx_builtin_include_directories),
            "{builtin_library_directories}": _comma_separated_quoted_list(rctx.attr.builtin_library_directories),
            "{c}": "%s//:c" % (toolchain),
            "{cc}": "%s//:cc" % (toolchain),
            "{ar}": "%s//:ar" % (toolchain),
            "{ld}": "%s//:ld" % (toolchain),
            "{nm}": "%s//:nm" % (toolchain),
            "{objdump}": "%s//:objdump" % (toolchain),
            "{strip}": "%s//:strip" % (toolchain),
            "{compiler_files}": _comma_separated_quoted_list([
                ":%s/%s" % (toolchain_dir_name, 'c'),
                ":%s/%s" % (toolchain_dir_name, 'cc'),
                "%s//:compiler_files" % toolchain,
            ] + rctx.attr.include_files),
            # "{libtool_files}": ", ".join(_quote_list(depset([toolchain_files, rctx.attr.libtool["executable"]] + rctx.attr.libtool_files).to_list())),
            "{linker_files}": _comma_separated_quoted_list([
                ":%s/%s" % (toolchain_dir_name, 'c'),
                ":%s/%s" % (toolchain_dir_name, 'cc'),
                "%s//:linker_files" % rctx.attr.toolchain,
            ] + rctx.attr.linker_files),
            "{ar_files}": _comma_separated_quoted_list(["%s//:ar_files" % rctx.attr.toolchain]),
            # "{symbol_list_files}": ", ".join(_quote_list([toolchain_files, rctx.attr.symbol_list["executable"]])),
            "{target_compatible_with}": _comma_separated_quoted_list(rctx.attr.target_compatible_with),
            "{toolchain_name}": _quote(rctx.attr.toolchain.lstrip('@')),
        },
    )

_sysroot_repository = repository_rule(
    implementation = _sysroot_repository_impl,
    attrs = {
        "target": attr.string(mandatory = True),
        "toolchain": attr.string(mandatory = True),
        "toolchain_dir_name": attr.string(mandatory = True),
        "include_files": attr.string_list(mandatory = False, default = []),
        "linker_files": attr.string_list(mandatory = False, default = []),
        "copts": attr.string_list(mandatory = False, default = []),
        "linkopts": attr.string_list(mandatory = False, default = []),
        "cxx_builtin_include_directories": attr.string_list(mandatory = False, default = []),
        "builtin_library_directories": attr.string_list(mandatory = False, default = []),
        "target_compatible_with": attr.label_list(mandatory = False, default = []),
    },
    doc = "A repository rule for a sysroot.",
)

def register_cc_toolchain(
    name,
    target,
    toolchain,
    target_compatible_with,
    include_files = [],
    linker_files = [],
    copts = [],
    linkopts = [],
    cxx_builtin_include_directories = [],
    builtin_library_directories = [],
):
    toolchain_dir_name = "%s_bin" % toolchain.lstrip('@')

    _sysroot_repository(
        name = name,
        toolchain = toolchain,
        toolchain_dir_name = toolchain_dir_name,
        copts = copts,
        linkopts = linkopts,
        cxx_builtin_include_directories = cxx_builtin_include_directories,
        builtin_library_directories = builtin_library_directories,
        target = target,
        target_compatible_with = target_compatible_with,
        include_files = include_files,
        linker_files = linker_files,
    )

    native.register_toolchains("@%s//:toolchain" % name)

def _write_command_invoker(rctx, filepath, env_var):
    rctx.file(filepath, """#!/bin/bash

set -euo pipefail

# echo "== Running {command_env} $@"

{command_env} $@""".format(
    command_env = "$%s" % env_var,
))

def _write_command_wrapper(rctx, filepath, command_desc, script_dir = ""):
    run_before = ""

    if "run_before" in command_desc:
        run_before = "{} &&".format(run_before)

    rctx.file(filepath, """#!/bin/bash

EXECUTABLE={executable}

# echo "== Running" $EXECUTABLE "{args} $@" "from" $PWD
# echo "== Script" $(dirname $0)

set -euo pipefail

{run_before} && $EXECUTABLE {args} $@
""".format(
        executable = rctx.path(command_desc["executable"]),
        run_before = command_desc["run_before"],
        args = command_desc.get("args") or "",
        script_dir = script_dir,
    ), executable = True)

def _write_unconfigured_command(rctx, filepath, command, script_dir = ""):
    rctx.file(filepath, """#!/bin/bash

echo "No {command} command configured"

exit 1
""".format(
        command = command,
    ), executable = True)

def _write_command_label_wrapper(rctx, filepath, command_desc):
    run_before = ""

    if "run_before" in command_desc:
        run_before = "{} &&".format(run_before)

    rctx.file(filepath, """#!/bin/bash

SCRIPT_DIR=$(dirname $0)
. $SCRIPT_DIR/setup.sh

EXECUTABLE={executable}

set -euo pipefail

{run_before} && $EXECUTABLE {args} $@
""".format(
        executable = rctx.path(Label(command_desc["executable"])),
        run_before = command_desc["run_before"],
        args = command_desc.get("args") or "",
    ), executable = True)

def _mk_command_desc(command_input):
    return {
        "executable": command_input["executable"],
        "run_before": command_input.get("run_before") or ":",
        "args": " ".join(command_input.get("args") or []),
    }

def _mk_failing_desc(name):
    return {
        "executable": name,
        "run_before": "echo 'No %s command configured'" % name,
    }

def _mk_env_export_list(env):
    result = []

    for name in env:
        result.append('export %s="%s"' % (name, env[name]))

    return result

def _comma_separated_quoted_list(list):
  return ", ".join(_quoted_label_list(list))

def _quoted_label_list(list):
    quoted = []

    for item in list:
        quoted.append(_quote(str(item)))

    return quoted

def _quote_list(list):
    quoted = []

    for item in list:
        quoted.append(_quote(item))

    return quoted

def _quote(s):
    return "'" + s.replace("'", "'\\''") + "'"
