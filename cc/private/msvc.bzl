"""The CL-dialect half of the hub: the arguments of toolchains that target the MSVC ABI.

`cl.exe` and `link.exe`, and clang and lld in their place (`clang-cl`, `lld-link`), take `/O2`, `/Fo` and
`/OUT:` where every other family takes `-O2` and `-o`,
so these toolchains share no flag with the GNU-style arguments of `hub_repo.bzl`, and they switch off
Bazel's own GNU-style defaults (`no_legacy_features`).

The arguments live in a repository of their own, `@cc_msvc`. It is the only way to Microsoft's headers
and libraries (`@msvc_runtime` and `@windows_sdk`, of the `windows_support` module), and creating it
fails until the user accepts both licenses, so nothing is downloaded from Microsoft before that.
"""

visibility(["//cc:__subpackages__"])

# The environment variables that accept Microsoft's licenses. windows_support checks the first one itself.
VISUAL_STUDIO_LICENSE = "BAZEL_MSVC_RUNTIME_VISUAL_STUDIO_EULA"
_LICENSES = {
    VISUAL_STUDIO_LICENSE: "Visual Studio, for the compiler and the C and C++ runtime: https://visualstudio.microsoft.com/license-terms",
    "BAZEL_WINDOWS_SDK_EULA": "Windows SDK: https://learn.microsoft.com/legal/windows-sdk/license",
}

_ACCEPTED = ["1", "yes", "y", "true"]

# The CPU of a target triple -> Microsoft's name for it.
_ARCHS = {
    "aarch64": "arm64",
    "x86_64": "x64",
}

_ACTIONS = "@rules_cc//cc/toolchains/actions:"
_ARTIFACTS = "@rules_cc//cc/toolchains/artifacts:"
_VARIABLES = "@rules_cc//cc/toolchains/variables:"

_COMPILE = _ACTIONS + "compile_actions"
_SOURCE_COMPILE = _ACTIONS + "source_compile_actions"
_LINK = _ACTIONS + "link_actions"
_ARCHIVE = _ACTIONS + "cpp_link_static_library"

# Microsoft's header directories, in search order.
_INCLUDES = [
    "@msvc_runtime//:msvc_include",
    "@windows_sdk//:winsdk_ucrt_include",
    "@windows_sdk//:winsdk_shared_include",
    "@windows_sdk//:winsdk_um_include",
    "@windows_sdk//:winsdk_winrt_include",
]

# MSVC's names for built files.
_NAME_PATTERNS = {
    "alwayslink_static_library": ".lo.lib",
    "interface_library": ".if.lib",
    "object_file": ".obj",
    "static_library": ".lib",
}

# Bazel reads these by name: no built-in GNU-style flags; `--force_pic` is accepted and adds nothing, as
# Windows code is always position-independent; long archiver command lines go into a file, as the linker's
# do, quoted the way the tools read it.
_FEATURES = [
    "archive_param_file",
    "no_legacy_features",
    "supports_pic",
    "windows_quoting_for_param_files",
]

# cl.exe writes no .d file: Bazel reads the headers from its output (`/showIncludes`).
_CL_FEATURE = "parse_showincludes"

# Declares the .pdb file the linker writes in a debug build.
_DBG_FEATURE = "generate_pdb_file"

def msvc_arch(triple):
    """Returns Microsoft's name of the architecture of an MSVC target triple.

    Args:
        triple: the `triple` of a `cc.target`, such as `x86_64-pc-windows-msvc`.

    Returns:
        `x64` or `arm64`, or None when the triple is not a supported MSVC target.
    """
    cpu, _, system = triple.partition("-")
    return _ARCHS.get(cpu) if system in ["pc-windows-msvc", "windows-msvc"] else None

def _rule(kind, name, **attrs):
    """Renders one target; a string value is written as it is, other values as literals."""
    lines = [kind + "(", "    name = \"%s\"," % name]
    for key in sorted(attrs):
        value = attrs[key]
        lines.append("    %s = %s," % (key, value if type(value) == "string" else repr(value)))
    return lines + [")", ""]

def _for_each(name, action, variable, args, optional = False):
    """Renders arguments repeated for each value of a list variable, which `{value}` stands for."""
    attrs = {"requires_not_none": repr(_VARIABLES + variable)} if optional else {}
    return _rule(
        "cc_args",
        name,
        actions = [action],
        args = args,
        format = {"value": _VARIABLES + variable},
        iterate_over = repr(_VARIABLES + variable),
        **attrs
    )

def _if_set(name, action, variable, args):
    """Renders arguments passed when a variable has a value, which `{value}` stands for."""
    return _rule(
        "cc_args",
        name,
        actions = [action],
        args = args,
        format = {"value": _VARIABLES + variable},
        requires_not_none = repr(_VARIABLES + variable),
    )

def _output_lines(name, clang):
    """Renders the compiler's output argument: an assembly listing, preprocessed source or an object."""
    listing = _VARIABLES + "output_assembly_file"
    preprocessed = _VARIABLES + "output_preprocess_file"
    output = {"value": _VARIABLES + "output_file"}
    lines = _rule("cc_args", name + "_output", actions = [_COMPILE], nested = [
        ":%s_output_%s" % (name, kind)
        for kind in ["listing", "preprocessed", "other"]
    ], requires_not_none = repr(_VARIABLES + "output_file"))
    lines += _rule("cc_nested_args", name + "_output_listing", args = ["/clang:-S", "/clang:-o{value}"] if clang else ["/c", "/FA", "/Fa{value}"], format = output, requires_not_none = repr(listing))
    lines += _rule("cc_nested_args", name + "_output_preprocessed", args = ["/P", "/Fi{value}"], format = output, requires_not_none = repr(preprocessed))
    lines += _rule("cc_nested_args", name + "_output_other", nested = [":%s_output_object" % name], requires_none = repr(listing))
    lines += _rule("cc_nested_args", name + "_output_object", args = ["/c", "/Fo{value}"], format = output, requires_none = repr(preprocessed))
    return lines

def _libraries_lines(name, action):
    """Renders the objects and libraries that go into a program or a static library."""
    libraries = _VARIABLES + "libraries_to_link"
    kinds = ["object_file", "object_file_group", "static_library", "interface_library", "dynamic_library"]
    lines = _rule("cc_args", name, actions = [action], nested = [":%s_each" % name], requires_not_none = repr(libraries))
    lines += _rule("cc_nested_args", name + "_each", iterate_over = repr(libraries), nested = [":%s_%s" % (name, kind) for kind in kinds])
    for kind in kinds:
        selected = dict(requires_equal = repr(libraries + ".type"), requires_equal_value = repr(kind))
        if kind == "object_file_group":
            members = libraries + ".object_files"
            lines += _rule("cc_nested_args", "%s_%s" % (name, kind), args = ["{value}"], format = {"value": members}, iterate_over = repr(members), **selected)
        elif kind == "static_library":
            lines += _rule("cc_nested_args", "%s_%s" % (name, kind), nested = [":%s_part" % name, ":%s_whole" % name], **selected)
            path = {"value": libraries + ".name"}
            whole = repr(libraries + ".is_whole_archive")
            lines += _rule("cc_nested_args", name + "_part", args = ["{value}"], format = path, requires_false = whole)
            lines += _rule("cc_nested_args", name + "_whole", args = ["/WHOLEARCHIVE:{value}"], format = path, requires_true = whole)
        else:
            lines += _rule("cc_nested_args", "%s_%s" % (name, kind), args = ["{value}"], format = {"value": libraries + ".name"}, **selected)
    return lines

# The compiler's fixed flags. In both lists the dates are redacted, as in every family.
_REDACTED_DATES = [
    "/D__DATE__=\"redacted\"",
    "/D__TIME__=\"redacted\"",
    "/D__TIMESTAMP__=\"redacted\"",
]
_CLANG_FLAGS = [
    "-no-canonical-prefixes",
    "-ffile-compilation-dir=.",
    "-Wno-builtin-macro-redefined",
] + _REDACTED_DATES
_CL_FLAGS = [
    # /Brepro makes the dates `1` and ignores the definitions, unless the macros are not built in.
    "/d1nodatetime",
    # "macro name is reserved": the definitions.
    "/wd4117",
    # No warnings from the headers of /external:I.
    "/external:W0",
] + _REDACTED_DATES

def msvc_toolchain_lines(name, static_crt, clang = True):
    """Renders the BUILD targets that hold an MSVC toolchain's arguments.

    `<name>_first` comes before a target's own flags and `<name>_last` after them.

    Args:
        name: the prefix of the rendered targets' names.
        static_crt: True links the C runtime into the program (`/MT`), False uses its DLLs (`/MD`).
        clang: True for clang and lld-link, False for Microsoft's cl.exe and link.exe.

    Returns:
        A list of BUILD file lines.
    """
    system_include = "/imsvc{value}" if clang else "/external:I{value}"
    link_debug = ["/DEBUG", "/PDBALTPATH:%_PDB%"] if clang else ["/DEBUG", "/INCREMENTAL:NO", "/PDBALTPATH:%_PDB%"]
    first = {
        # /X: no header of a Visual Studio installed on the machine.
        # /Brepro: no timestamps, so equal inputs give equal files.
        "compile": _rule("cc_args", name + "_compile", actions = [_COMPILE], args = (["--driver-mode=cl"] if clang else []) + [
            "/nologo",
            "/X",
            "/EHsc",
            "/Brepro",
            "/MT" if static_crt else "/MD",
        ] + (_CLANG_FLAGS if clang else _CL_FLAGS)),
        "mode": _rule(
            "cc_args",
            name + "_mode",
            actions = [_COMPILE],
            args = "select({\":mode_opt\": [\"/O2\", \"/DNDEBUG\", \"/Gy\", \"/Gw\"], \":mode_dbg\": [\"/Od\", \"/Z7\"], \"//conditions:default\": []})",
        ),
        "link": _rule("cc_args", name + "_link", actions = [_LINK], args = ["/nologo", "/Brepro"]),
        "link_mode": _rule(
            "cc_args",
            name + "_link_mode",
            actions = [_LINK],
            args = "select({\":mode_opt\": [\"/OPT:REF\"], \":mode_dbg\": " + repr(link_debug) + ", \"//conditions:default\": []})",
        ),
        "archive": _rule("cc_args", name + "_archive", actions = [_ARCHIVE], args = ["/nologo"]),
        "shared": _rule("cc_args", name + "_shared", actions = [_ACTIONS + "dynamic_library_link_actions"], args = ["/DLL"]),
    }

    last = {
        "defines": _for_each(name + "_defines", _SOURCE_COMPILE, "preprocessor_defines", ["/D{value}"]),
        "forced_includes": _for_each(name + "_forced_includes", _SOURCE_COMPILE, "includes", ["/FI{value}"], optional = True),
        "quote_includes": _for_each(name + "_quote_includes", _SOURCE_COMPILE, "quote_include_paths", ["/I{value}"]),
        "includes": _for_each(name + "_includes", _SOURCE_COMPILE, "include_paths", ["/I{value}"]),
        "system_includes": _for_each(name + "_system_includes", _SOURCE_COMPILE, "system_include_paths", [system_include]),
        "dependency_file": _if_set(name + "_dependency_file", _COMPILE, "dependency_file", ["/clang:-MD", "/clang:-MF{value}"]) if clang else _rule(
            "cc_args",
            name + "_dependency_file",
            actions = [_SOURCE_COMPILE],
            args = ["/showIncludes"],
            env = {"VSLANG": "1033"},  # English, which Bazel expects
        ),
        "user_compile_flags": _for_each(name + "_user_compile_flags", _COMPILE, "user_compile_flags", ["{value}"], optional = True),
        "output": _output_lines(name, clang),
        # clang: `--` keeps a path that starts with a slash from being read as an option.
        "source": _if_set(name + "_source", _COMPILE, "source_file", ["--", "{value}"] if clang else ["{value}"]),
        "archive_output": _if_set(name + "_archive_output", _ARCHIVE, "output_execpath", ["/OUT:{value}"]),
        "archive_members": _libraries_lines(name + "_archive_members", _ARCHIVE),
        "archive_params": _if_set(name + "_archive_params", _ARCHIVE, "linker_param_file", ["@{value}"]),
        "link_output": _if_set(name + "_link_output", _LINK, "output_execpath", ["/OUT:{value}"]),
        "libraries": _libraries_lines(name + "_libraries", _LINK),
        "user_link_flags": _for_each(name + "_user_link_flags", _LINK, "user_link_flags", ["{value}"], optional = True),
        "link_params": _if_set(name + "_link_params", _LINK, "linker_param_file", ["@{value}"]),
    }

    lines = []
    for position, groups in [("first", first), ("last", last)]:
        for group in groups.values():
            lines += group
        lines += _rule("cc_args_list", "%s_%s" % (name, position), args = [":%s_%s" % (name, group) for group in groups])
    return lines

def _microsoft_files_lines():
    """Renders the arguments that point the compiler and the linker at Microsoft's files."""
    lines = _rule(
        "cc_args",
        "compatibility_version",
        actions = [_COMPILE],
        args = "[\"-fms-compatibility-version=\" + MSVC_COMPATIBILITY_VERSION]",
    )
    for i, directory in enumerate(_INCLUDES):
        lines += _rule(
            "cc_args",
            "headers_%d" % i,
            actions = [_COMPILE],
            allowlist_include_directories = [directory],
            args = ["/imsvc{directory}"],
            data = [directory],
            format = {"directory": directory},
        )
        lines += _rule(
            "cc_args",
            "cl_headers_%d" % i,
            actions = [_COMPILE],
            allowlist_include_directories = [directory],
            args = ["/external:I{directory}"],
            data = [directory],
            format = {"directory": directory},
        )
    lines += _rule("cc_args_list", "headers", args = [":compatibility_version"] + [":headers_%d" % i for i in range(len(_INCLUDES))])
    lines += _rule("cc_args_list", "cl_headers", args = [":cl_headers_%d" % i for i in range(len(_INCLUDES))])

    # LIB repeats the first directory: without it lld-link also looks for an installed Visual Studio.
    # /MACHINE: a program whose objects are all in libraries does not say which CPU it is for.
    for arch in _ARCHS.values():
        directories = {
            "crt": "@msvc_runtime//:msvc_lib_" + arch,
            "ucrt": "@windows_sdk//:winsdk_ucrt_lib_" + arch,
            "um": "@windows_sdk//:winsdk_um_lib_" + arch,
        }
        lines += _rule(
            "cc_args",
            "libraries_" + arch,
            actions = [_LINK],
            args = ["/MACHINE:" + arch.upper()] + ["/LIBPATH:{%s}" % name for name in directories],
            data = directories.values(),
            env = {"LIB": "{crt}"},
            format = directories,
        )
    return lines

def msvc_build_file():
    """Renders the BUILD file of `@cc_msvc`."""
    lines = [
        "# Generated by bazel_cc_hermetic's cc extension; do not edit.",
        "",
        "load(\"@msvc_runtime//:versions.bzl\", \"MSVC_COMPATIBILITY_VERSION\")",
        "load(\"@rules_cc//cc/toolchains:args.bzl\", \"cc_args\")",
        "load(\"@rules_cc//cc/toolchains:args_list.bzl\", \"cc_args_list\")",
        "load(\"@rules_cc//cc/toolchains:artifacts.bzl\", \"cc_artifact_name_pattern\")",
        "load(\"@rules_cc//cc/toolchains:feature.bzl\", \"cc_feature\")",
        "load(\"@rules_cc//cc/toolchains:nested_args.bzl\", \"cc_nested_args\")",
        "",
        "package(default_visibility = [\"//visibility:public\"])",
        "",
    ]
    for mode in ["dbg", "opt"]:
        lines += _rule("config_setting", "mode_" + mode, values = {"compilation_mode": mode})
    for feature in _FEATURES + [_CL_FEATURE, _DBG_FEATURE]:
        lines += _rule("cc_feature", feature, feature_name = repr(feature))
    for category in sorted(_NAME_PATTERNS):
        lines += _rule(
            "cc_artifact_name_pattern",
            category + "_name",
            category = repr(_ARTIFACTS + category),
            extension = repr(_NAME_PATTERNS[category]),
            prefix = repr(""),
        )
    lines += _microsoft_files_lines()
    lines += msvc_toolchain_lines("static_crt", static_crt = True)
    lines += msvc_toolchain_lines("dynamic_crt", static_crt = False)
    lines += msvc_toolchain_lines("cl_static_crt", static_crt = True, clang = False)
    lines += msvc_toolchain_lines("cl_dynamic_crt", static_crt = False, clang = False)
    return "\n".join(lines)

def msvc_toolchain_attrs(triple, static_crt, target_args, clang = True):
    """Returns the attributes of a `cc_toolchain` for the MSVC ABI that differ from the other families'.

    Args:
        triple: the target's triple.
        static_crt: as in `msvc_toolchain_lines`.
        target_args: the labels of the target's own arguments.
        clang: as in `msvc_toolchain_lines`.

    Returns:
        A struct of `args`, `name_patterns` and `features` (label lists) and `dbg_features`, the features
        only a debug build enables.
    """
    prefix = "@cc_msvc//:" if clang else "@cc_msvc//:cl_"
    crt = prefix + ("static_crt" if static_crt else "dynamic_crt")
    return struct(
        args = [
            crt + "_first",
            prefix + "headers",
            "@cc_msvc//:libraries_" + msvc_arch(triple),
        ] + target_args + [
            crt + "_last",
        ] + (
            # llvm-strip takes GNU-style flags for every target.
            ["@rules_cc//cc/toolchains/args/strip_flags"] if clang else []
        ),
        name_patterns = ["@cc_msvc//:%s_name" % category for category in sorted(_NAME_PATTERNS)],
        features = ["@cc_msvc//:" + feature for feature in _FEATURES + ([] if clang else [_CL_FEATURE])],
        dbg_features = ["@cc_msvc//:" + _DBG_FEATURE],
    )

def require_licenses(rctx, names):
    """Fails unless the user accepted Microsoft's licenses.

    Args:
        rctx: the context of the repository rule that needs them.
        names: the variables that accept them.
    """
    missing = [name for name in names if rctx.getenv(name, "") not in _ACCEPTED]
    if missing:
        fail("cc: building for the MSVC ABI downloads files from Microsoft. If you accept these licenses, set the variable of each to 1, for example with --repo_env=%s=1:\n%s" % (
            missing[0],
            "\n".join(["  Error: %s is not set (%s)" % (name, _LICENSES[name]) for name in missing]),
        ))

def _cc_msvc_impl(rctx):
    require_licenses(rctx, _LICENSES.keys())
    rctx.file("BUILD.bazel", rctx.attr.build_file_content)

cc_msvc = repository_rule(
    implementation = _cc_msvc_impl,
    attrs = {
        "build_file_content": attr.string(
            mandatory = True,
            doc = "The rendered BUILD file.",
        ),
    },
    doc = "The arguments of the MSVC ABI toolchains; exists only once both of Microsoft's licenses are accepted.",
)
