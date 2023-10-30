load("@rules_cc//cc:defs.bzl", "cc_toolchain")
load("//toolchain:toolchain_config.bzl", "cc_toolchain_config")

def declare_cc_toolchain(architecture, cxx_builtin_include_directories = [], extra_includes = [], copts = [], extra_compiler_files = []):
    native.filegroup(name = "all", srcs = native.glob(["**"]))
    native.filegroup(name = "empty")
    native.filegroup(name = "compiler_files", srcs = [
      "//wrappers:all",
      "@bazel_hermetic//clang:compiler_files",
    ] + extra_compiler_files)
    native.filegroup(name = "linker_files", srcs = [
      "//wrappers:all",
      "@bazel_hermetic//clang:linker_files",
    ])

    cc_toolchain(
        name = "hermetic_cc",
        toolchain_identifier = "hermetic-sysroot-toolchain",
        toolchain_config = ":hermetic_cc_config",
        all_files = ":all",
        compiler_files = ":compiler_files",
        linker_files = ":linker_files",
        ar_files = "@bazel_hermetic//clang:ar_files",
        dwp_files = "@bazel_hermetic//clang:empty",
        objcopy_files = "@bazel_hermetic//clang:empty",
        strip_files = "@bazel_hermetic//clang:empty",
        supports_param_files = 0,
        visibility = ["//visibility:private"],
    )

    cc_toolchain_config(
        name = "hermetic_cc_config",
        archiver = "@bazel_hermetic//clang:bin/llvm-ar",
        c_compiler = "@bazel_hermetic//clang:bin/clang",
        cc_compiler = "@bazel_hermetic//clang:bin/clang-cpp",
        cxx_builtin_include_directories = cxx_builtin_include_directories,
        # compiler_features = [
            # Hermetic libraries feature required before import.
            # "//cc_toolchain/features:hermetic_libraries",
            # "//cc_toolchain/features:toolchain_import",

            # Toolchain configuration
            # "//cc_toolchain/features:garbage_collect_symbols",
            # "//cc_toolchain/features:warnings",
            # "//cc_toolchain/features:errors",
            # "//cc_toolchain/features:reproducible",
            # "//cc_toolchain/features:language",
            # "//cc_toolchain/features:use_lld",
            # "//cc_toolchain/features:sysroot",
            # "//cc_toolchain/features:dbg",
            # "//cc_toolchain/features:opt",
            # "//cc_toolchain/features:fastbuild",
            # "//cc_toolchain/features:position_independent_code",
            # "//cc_toolchain/features:supports_pic",
            # "//cc_toolchain/features:startup_libs",
            # "//cc_toolchain/features:coverage",

            # C++ standard configuration
            # "//cc_toolchain/features:c++11",
            # "//cc_toolchain/features:c++14",
            # "//cc_toolchain/features:c++17",
            # "//cc_toolchain/features:c++20",
        # ],
        linker = "@bazel_hermetic//clang:bin/ld.lld",
        object_dump_tool = "@bazel_hermetic//clang:bin/llvm-objdump",
        symbol_list_tool = "@bazel_hermetic//clang:bin/llvm-nm",
        copts = copts,
    )

    native.toolchain(
        name = "toolchain",
        exec_compatible_with = [
            "@platforms//cpu:aarch64",
            "@platforms//os:macos",
        ],
        target_compatible_with = [
            "@platforms//cpu:aarch64",
            "@platforms//os:macos",
        ],
        toolchain = ":hermetic_cc",
        toolchain_type = "@rules_cc//cc:toolchain_type",
    )
