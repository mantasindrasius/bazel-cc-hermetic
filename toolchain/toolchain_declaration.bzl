load("@rules_cc//cc:defs.bzl", "cc_toolchain")
load("//toolchain:toolchain_config.bzl", "cc_toolchain_config")

def declare_cc_toolchain(
  name,
  c_compiler_files = [],
  linker_files = [],
  libtool_files = [],
  ar_files = [],
  symbol_list_files = [],
  cxx_builtin_include_directories = [],
  copts = [],
  linkopts = [],
  builtin_library_directories = [],
  targets = {},
):
    native.filegroup(name = "all", srcs = native.glob(["**"]))
    native.filegroup(name = "empty")
    native.filegroup(name = "compiler_files", srcs = [
      "//bin:c_compiler", "//bin:cc_compiler",
    ] + c_compiler_files)
    native.filegroup(name = "libtool_files", srcs = [
      "//bin:libtool",
    ] + libtool_files)
    native.filegroup(name = "linker_files", srcs = [
      "//bin:ld",
      ":libtool_files",
      ":compiler_files",
    ] + linker_files)
    native.filegroup(name = "ar_files", srcs = [
      "//bin:ar",
      ":linker_files",
    ] + ar_files)

    cc_toolchain(
        name = "cc_toolchain",
        toolchain_identifier = name,
        toolchain_config = ":toolchain_config",
        all_files = ":all",
        compiler_files = ":compiler_files",
        linker_files = ":linker_files",
        ar_files = ":ar_files",
        dwp_files = ":empty",
        objcopy_files = ":empty",
        strip_files = ":empty",
        supports_param_files = 0,
        visibility = ["//visibility:private"],
    )

    cc_toolchain_config(
        name = "toolchain_config",
        archiver = "//bin:ar",
        c_compiler = "//bin:c_compiler",
        cc_compiler = "//bin:cc_compiler",
        cxx_builtin_include_directories = cxx_builtin_include_directories,
        builtin_library_directories = builtin_library_directories,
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
        linker = "//bin:ld",
        # object_dump_tool = "@llvm_project//:bin/llvm-objdump",
        symbol_list_tool = "//bin:symbol_list",
        libtool = "//bin:libtool",
        copts = copts,
        linkopts = linkopts,
        targets = targets,
    )

    native.toolchain(
        name = "toolchain",
        exec_compatible_with = [
            "@platforms//cpu:x86_64",
            "@platforms//os:linux",
        ],
        target_compatible_with = [
            "@platforms//cpu:x86_64",
            "@platforms//os:linux",
        ],
        toolchain = ":cc_toolchain",
        toolchain_type = "@rules_cc//cc:toolchain_type",
    )
