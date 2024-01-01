load(
    "@rules_cc//cc:cc_toolchain_config_lib.bzl",
    "FeatureInfo",
    "tool_path",
    "feature",
    "env_set",
    "env_entry",
    "flag_set",
    "flag_group",
    "action_config",
)

load(
    "@rules_cc//cc:action_names.bzl",
    "ACTION_NAMES",
)

load("@bazel_tools//tools/build_defs/cc:action_names.bzl", "LLVM_COV")

load(
    "@bazel_tools//tools/cpp:cc_toolchain_config_lib.bzl",
    # "feature",
    # "feature_set",
    # "flag_group",
    # "flag_set",
    "tool",
    # "tool_path",
)

COMPILE_ACTIONS = [
    ACTION_NAMES.c_compile,
    ACTION_NAMES.cpp_compile,
]

EXECUTABLE_LINK_ACTIONS = [
    ACTION_NAMES.cpp_link_executable,
]

LIBRARY_LINK_ACTIONS = [
    ACTION_NAMES.cpp_link_dynamic_library,
    ACTION_NAMES.cpp_link_nodeps_dynamic_library,
    ACTION_NAMES.cpp_link_static_library,
]

LINK_ACTIONS = [] + EXECUTABLE_LINK_ACTIONS + LIBRARY_LINK_ACTIONS

ALL_ACTIONS = [
    ACTION_NAMES.c_compile,
    ACTION_NAMES.cpp_compile,
    ACTION_NAMES.linkstamp_compile,
    ACTION_NAMES.cc_flags_make_variable,
    ACTION_NAMES.cpp_module_codegen,
    ACTION_NAMES.cpp_header_parsing,
    ACTION_NAMES.cpp_module_compile,
    ACTION_NAMES.assemble,
    ACTION_NAMES.preprocess_assemble,
    ACTION_NAMES.lto_indexing,
    ACTION_NAMES.lto_backend,
    ACTION_NAMES.lto_index_for_executable,
    ACTION_NAMES.lto_index_for_dynamic_library,
    ACTION_NAMES.lto_index_for_nodeps_dynamic_library,
    ACTION_NAMES.cpp_link_executable,
    ACTION_NAMES.cpp_link_dynamic_library,
    ACTION_NAMES.cpp_link_nodeps_dynamic_library,
    ACTION_NAMES.cpp_link_static_library,
    ACTION_NAMES.strip,
    ACTION_NAMES.objc_archive,
    ACTION_NAMES.objc_compile,
    ACTION_NAMES.objc_executable,
    ACTION_NAMES.objc_fully_link,
    ACTION_NAMES.objcpp_compile,
    ACTION_NAMES.objcpp_executable,
    ACTION_NAMES.clif_match,
    LLVM_COV,
]

ATTR_TO_TOOL = {
    "gcc": "c",
    "cpp": "cc",
    "ld": "ld",
    "ar": "ar",
    "nm": "nm",
    "objdump": "objdump",
    "strip": "strip",
}

def _cc_toolchain_config_impl(ctx):
    tools = {}
    script_paths = {}

    for attr in ATTR_TO_TOOL:
        tool_name = ATTR_TO_TOOL[attr]
        script_path = "%s/%s" % (ctx.attr.toolchain_dir_name, tool_name)

        original_file = _resolve_original_file(getattr(ctx.files, attr), tool_name)

        tools.update({
            attr: original_file
        })

        script_paths.update({
            attr: script_path,
        })

    tool_paths = [
        tool_path(name = name, path = wrapper_file.path)
        for name, wrapper_file in tools.items()
        # [
        #     ["gcc", ctx.file.c_compiler.path],
        #     ["cpp", ctx.file.cc_compiler.path],
        #     ["ld", ctx.file.ld.path],
        #     ["ar", ctx.file.ar.path],
        #     # ["gcov", "bin/posix/gcov"],
        #     # ["llvm-cov", "bin/posix/llvm-cov"],
        #     ["nm", ctx.file.nm.path],
        #     ["objdump", "bin/posix/objdump"],
        #     ["strip", "bin/posix/strip"],
        #     # ["libtool", ctx.file.libtool.path],
        # ]
    ]

    features = []

    features.append(feature(
        name = "compile_flags",
        enabled = True,
        flag_sets = [
            flag_set(
                actions = COMPILE_ACTIONS,
                flag_groups = [
                    flag_group(
                        flags = ["-target", ctx.attr.target],
                    ),
                    flag_group(
                        flags = [
                            "-isystem" + d
                            for d in ctx.attr.cxx_builtin_include_directories
                        ] + [
                            "-no-canonical-prefixes",
                            "-Wno-builtin-macro-redefined",
                            "-D__DATE__=\"redacted\"",
                            "-D__TIMESTAMP__=\"redacted\"",
                            "-D__TIME__=\"redacted\"",
                        ]
                        + ctx.attr.copts
                    ),
                ],
            ),
        ],
    ))

    features.append(feature(
        name = "link_flags",
        enabled = True,
        flag_sets = [
            flag_set(
                actions = EXECUTABLE_LINK_ACTIONS,
                flag_groups = [
                    flag_group(
                        flags = ['-target', ctx.attr.target] + ctx.attr.linkopts,
                    ),
                ],
            ),
        ],
    ))

    if len(ctx.attr.builtin_library_directories) > 0:
        features.append(feature(
            name = "executable_link_flags",
            enabled = True,
            flag_sets = [
                flag_set(
                    actions = EXECUTABLE_LINK_ACTIONS,
                    flag_groups = [
                        # flag_group(flags = ["-arch", "x86_64", "-platform_version", "macos", "13.3", "13.3"]),
                        flag_group(flags = [
                            "-L" + d
                            for d in ctx.attr.builtin_library_directories]
                        ),
                        # flag_group(flags = ["-o", "%{output_execpath}"]),
                        # flag_group (
                        #     iterate_over = "libraries_to_link",
                        #     flags = ["-l%{libraries_to_link.name}"],
                        # )
                    ],
                ),
            ],
        ))

    features.append(feature(
        name = "library_link_flags",
        enabled = True,
        flag_sets = [
            flag_set(
                actions = LIBRARY_LINK_ACTIONS,
                flag_groups = [
                    flag_group(flags = ["r"]),
                    flag_group(flags = ["%{output_execpath}"]),
                    flag_group (
                        iterate_over = "libraries_to_link",
                        flags = ["%{libraries_to_link.name}"],
                    )
                ],
            ),
        ],
    ))

    action_configs = [
        action_config(
            action_name = ACTION_NAMES.c_compile,
            tools = [
                tool(path = script_paths['gcc']),
            ],
        ),
        action_config(
            action_name = ACTION_NAMES.cpp_compile,
            tools = [
                tool(path = script_paths['cpp']),
            ],
        ),
        action_config(
            action_name = ACTION_NAMES.cpp_link_executable,
            tools = [
                tool(path = script_paths['cpp']),
            ],
        ),
        action_config(
            action_name = ACTION_NAMES.cpp_link_static_library,
            tools = [
                tool(path = script_paths['ar']),
            ],
        ),
    ]

    features.append(feature(
        name = "__toolchain_environment_vars",
        enabled = True,
        env_sets = [env_set(
            # All relevant actions.
            actions = ALL_ACTIONS,
            env_entries = [
                env_entry(name, value)
                for name, value in ctx.attr.env.items()
            ],
        )],
    ))

    return cc_common.create_cc_toolchain_config_info(
        ctx = ctx,
        toolchain_identifier = "hermetic_cc_toolchain",
        host_system_name = "local",
        target_system_name = "xx",
        target_cpu = "xx",
        target_libc = ctx.attr.target_libc,
        compiler = "bin/clang++",
        abi_version = "unknown",
        abi_libc_version = "unknown",
        tool_paths = tool_paths,
        cxx_builtin_include_directories = ctx.attr.cxx_builtin_include_directories,
        action_configs = action_configs,
        features = features[:] + [
            # [label[FeatureInfo]
            # for label in ctx.attr.compiler_features]
        ] + [_label_to_tool_path_feature(tools)],
    )

cc_toolchain_config = rule(
    implementation = _cc_toolchain_config_impl,
    attrs = {
        # "compiler_features": attr.label_list(
        #     providers = [FeatureInfo],
        #     doc = "A list of features that are used by the toolchain.",
        #     mandatory = True,
        # ),
        "gcc": attr.label(
            doc = "The c compiler e.g. clang/gcc. Maps to tool path 'gcc'.",
            allow_files = True,
            mandatory = True,
        ),
        # "gcc_wrapper": attr.output(
        #     mandatory = True,
        # ),
        "cpp": attr.label(
            doc = "The c++ compiler e.g. clang/gcc. Maps to tool path 'cpp'.",
            allow_files = True,
            mandatory = True,
        ),
        # "cpp_wrapper": attr.output(
        #     mandatory = True,
        # ),
        "ld": attr.label(
            doc = "The linker e.g. ld/lld. Maps to tool path 'ld'.",
            allow_files = True,
            mandatory = True,
        ),
        # "ld_wrapper": attr.output(
        #     mandatory = True,
        # ),
        "ar": attr.label(
            doc = "The archiver e.g. ar/llvm-ar. Maps to tool path 'ar'.",
            allow_files = True,
            mandatory = True,
        ),
        # "ar_wrapper": attr.output(
        #     mandatory = True,
        # ),
        "objdump": attr.label(
            doc = "The object dump tool e.g. objdump.",
            allow_files = True,
            mandatory = True,
        ),
        # "objdump_wrapper": attr.output(
        #     mandatory = True,
        # ),
        "strip": attr.label(
            doc = "The strip tool e.g. strip. Maps to tool path 'strip'.",
            allow_files = True,
            mandatory = True,
        ),
        # "strip_wrapper": attr.output(
        #     mandatory = True,
        # ),
#         "test_coverage_tool": attr.label(
#             doc = "The test coverage tool e.g. gcov/llvm-profdata.\
#  Maps to tool path 'gcov'.",
#             allow_single_file = True,
#         ),
#         "binary_coverage_tool": attr.label(
#             doc = "The binary test coverage tool e.g. llvm-cov. Maps to tool \
# path 'llvm-cov'.",
#             allow_single_file = True,
#         ),
        "nm": attr.label(
            doc = "The symbol list tool e.g. nm. Maps to tool path 'nm'.",
            allow_files = True,
            mandatory = True,
        ),
        # "nm_wrapper": attr.output(
        #     mandatory = True,
        # ),
#         "object_dump_tool": attr.label(
#             doc = "The object dump tool e.g. objdump. Maps to tool path \
# 'objdump'.",
#             allow_single_file = True,
#             mandatory = True,
#         ),
#         "strip_tool": attr.label(
#             doc = "The strip tool e.g. strip. Maps to tool path 'strip'.",
#             allow_single_file = True,
#         ),
        # "libtool": attr.label(
        #     doc = "Compile static library.",
        #     allow_single_file = True,
        # ),
        # "target_architecture": attr.label(
        #     doc = "Target architecture to compile to.",
        #     allow_single_file = True,
        # ),
        "env": attr.string_dict(default = {}),
        "toolchain_dir_name": attr.string(mandatory = True),
        "target": attr.string(),
        "target_libc": attr.string(),
        "copts": attr.string_list(default = []),
        "linkopts": attr.string_list(default = []),
        "cxx_builtin_include_directories": attr.string_list(default = []),
        "builtin_library_directories": attr.string_list(default = []),
        # "targets": attr.string_dict(default = {}),
    },
    provides = [CcToolchainConfigInfo],
)

def _label_to_tool_path_feature(tool_mapping = {}):
    """Creates a feature with an env variable pointing to the label.

    Creates an always enabled feature that sets an environment variable in the
    format '<name:capitalised>_TOOL_PATH'. This can then be used by the
    execution wrapper, which has to remain relative to the toolchain
    instantiation.

    Args:
        tool_mapping (Dict[str,File]): A mapping between the tool name and the
            executable file for that tool.
    """
    return feature(
        name = "__tool_paths_as_environment_vars",
        enabled = True,
        env_sets = [env_set(
            # All relevant actions.
            actions = ALL_ACTIONS,
            env_entries = [
                env_entry(name.upper() + "_TOOL_PATH", file.path)
                for name, file in tool_mapping.items()
                if file
            ],
        )],
    )

def _resolve_original_file(files, tool):
    for file in files:
        if file.path.endswith('/' + tool):
            return file

    fail("Could not find file for tool %s" % tool)

def _relative_path(base_path, path):
    if base_path != "" and path.startswith(base_path):
        c = 1

        if base_path.endswith("/"):
            c = 0

        return path[len(base_path) + c:]
    else:
        return path
