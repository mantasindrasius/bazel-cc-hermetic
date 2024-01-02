workspace(name = "bazel_hermetic")

load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive", "http_file")

HERMETIC_CC_TOOLCHAIN_VERSION = "v2.1.2"

http_archive(
    name = "hermetic_cc_toolchain",
    sha256 = "28fc71b9b3191c312ee83faa1dc65b38eb70c3a57740368f7e7c7a49bedf3106",
    urls = [
        "https://mirror.bazel.build/github.com/uber/hermetic_cc_toolchain/releases/download/{0}/hermetic_cc_toolchain-{0}.tar.gz".format(HERMETIC_CC_TOOLCHAIN_VERSION),
        "https://github.com/uber/hermetic_cc_toolchain/releases/download/{0}/hermetic_cc_toolchain-{0}.tar.gz".format(HERMETIC_CC_TOOLCHAIN_VERSION),
    ],
)

load("@hermetic_cc_toolchain//toolchain:defs.bzl", zig_toolchains = "toolchains")

load("//toolchain:toolchain.bzl",
    "cc_toolchain_config",
    "cc_toolchain_targets",
    "cc_include_target_selectors",
    "register_cc_toolchain",
    "cc_libs_target_selectors",
)

# # Plain zig_toolchains() will pick reasonable defaults. See
# # toolchain/defs.bzl:toolchains on how to change the Zig SDK version and
# # download URL.
# zig_toolchains()

# register_toolchains(
#     "@zig_sdk//toolchain:linux_amd64_gnu.2.28",
#     "@zig_sdk//toolchain:linux_arm64_gnu.2.28",
#     "@zig_sdk//toolchain:darwin_amd64",
#     "@zig_sdk//toolchain:darwin_arm64",
#     "@zig_sdk//toolchain:windows_amd64",
#     "@zig_sdk//toolchain:windows_arm64",
# )

# TOOL_PREFIX = "x86_64-linux-"

# http_archive(
#     name = "gcc_glibc_x86_64",
#     sha256 = "6fe812add925493ea0841365f1fb7ca17fd9224bab61a731063f7f12f3a621b0",
#     strip_prefix = "x86-64--glibc--stable-2021.11-5",
#     url = "https://toolchains.bootlin.com/downloads/releases/toolchains/x86-64/tarballs/x86-64--glibc--stable-2021.11-5.tar.bz2",
#     build_file_content = """package(default_visibility = ["//visibility:public"])

# filegroup(
#     name = "all",
#     srcs = glob(["**"]),
# )

# filegroup(
#     name = "includes",
#     srcs = glob([
#         "x86_64-buildroot-linux-gnu/include/c++/10.3.0/**",
#         "x86_64-buildroot-linux-gnu/sysroot/usr/include/**",
#         "x86_64-buildroot-linux-gnu/include/c++/10.3.0/x86_64-buildroot-linux-gnu/**",
#         "lib/gcc/x86_64-buildroot-linux-gnu/10.3.0/include/**",
#         "lib/gcc/x86_64-buildroot-linux-gnu/10.3.0/include-fixed/**",
#     ]),
# )

# filegroup(
#   name = "compiler_files",
#   srcs = [
#     ":includes",
#     ":bin/{tool_prefix}gcc",
#     ":bin/{tool_prefix}g++",
#     ":bin/{tool_prefix}cpp",
#   ],
# )

# filegroup(
#     name = "linker_files",
#     srcs = [
#         ":bin/{tool_prefix}ar",
#         ":bin/{tool_prefix}gcc",
#         ":bin/{tool_prefix}ld",
#     ],
# )

# filegroup(
#     name = "libtool_files",
#     srcs = [
#         ":bin/libtool",
#     ],
# )

# filegroup(
#     name = "nm_files",
#     srcs = [
#         ":bin/nm",
#     ],
# )
#     """.format(tool_prefix = TOOL_PREFIX)
# )

# register_cc_toolchain(
#     name = "linux_gcc_x86_64_cc_toolchain",
#     c_compiler = {
#         "executable": "@gcc_glibc_x86_64//:bin/{}gcc".format(TOOL_PREFIX),
#         "files": [
#             "@gcc_glibc_x86_64//:compiler_files",
#         ],
#     },
#     cc_compiler = {
#         "executable": "@gcc_glibc_x86_64//:bin/{}g++".format(TOOL_PREFIX),
#         "files": [
#             "@gcc_glibc_x86_64//:compiler_files",
#         ],
#     },
#     libtool = {
#         "executable": "@gcc_glibc_x86_64//:bin/libtool",
#         "files": [
#             "@gcc_glibc_x86_64//:libtool_files"
#         ],
#     },
#     ar = {
#         "executable": "@gcc_glibc_x86_64//:bin/{}ar".format(TOOL_PREFIX),
#         "files": [
#             "@gcc_glibc_x86_64//:linker_files",
#         ],
#     },
#     linker = {
#         "executable": "@gcc_glibc_x86_64//:bin/{}ld".format(TOOL_PREFIX),
#         "files": [
#             "@gcc_glibc_x86_64//:linker_files",
#         ],
#     },
#     symbol_list = {
#         "executable": "@gcc_glibc_x86_64//:bin/{}nm".format(TOOL_PREFIX),
#         "files": [
#             "@gcc_glibc_x86_64//:nm_files",
#         ],
#     },
#     copts = [
#         # "-v",
#         # "-framework", "CoreFoundation",
#         # "-F", "external/macosx_sdk/System/Library/Frameworks",
#     ],
#     linkopts = [
#         # "-v",
#         # "-framework", "CoreFoundation",
#     ],
#     cxx_builtin_include_directories = [
#         "external/gcc_glibc_x86_64/x86_64-buildroot-linux-gnu/include/c++/10.3.0",
#         "external/gcc_glibc_x86_64/x86_64-buildroot-linux-gnu/sysroot/usr/include",
#         "external/gcc_glibc_x86_64/x86_64-buildroot-linux-gnu/include/c++/10.3.0/x86_64-buildroot-linux-gnu",
#         "external/gcc_glibc_x86_64/lib/gcc/x86_64-buildroot-linux-gnu/10.3.0/include",
#         "external/gcc_glibc_x86_64/lib/gcc/x86_64-buildroot-linux-gnu/10.3.0/include-fixed",
#         # "external/macosx_sdk/usr/include/c++/v1",
#         # "external/macosx_sdk/usr/include/",
#         # "external/macosx_sdk/System/Library/Frameworks/Kernel.framework/Versions/A/Headers/",
#         # "external/llvm_project/lib/clang/14.0.3/include/"
#     ],
#     builtin_library_directories = [
#         # ".",
#         # "external/macosx_sdk/usr/lib/",
#     ],
# )

# http_archive(
#   name = "zig_cc",
#   url = "https://ziglang.org/download/0.11.0/zig-linux-x86_64-0.11.0.tar.xz",
#   sha256 = "2d00e789fec4f71790a6e7bf83ff91d564943c5ee843c5fd966efc474b423047",
#   strip_prefix = "zig-linux-x86_64-0.11.0",
#   build_file_content = """package(default_visibility = ["//visibility:public"])


# filegroup(
#     name = "includes",
#     srcs = glob([
#       "lib/libcxx/include/**",
#       "lib/libcxxabi/include/**",
#       "lib/include/**",
#       "lib/libc/include/x86_64-linux-gnu/**",
#       "lib/libc/include/generic-glibc/**",
#       "lib/libc/include/x86-linux-any/**",
#       "lib/libc/include/any-linux-any/**",
#     ]),
# )

# filegroup(
#   name = "all",
#   srcs = glob(["**"]),
# )
# """
# )

cc_toolchain_config(
    name = "zig_cc",
    os_archives = {
        "mac os x:aarch64": {
            "url": "https://ziglang.org/download/0.11.0/zig-macos-aarch64-0.11.0.tar.xz",
            "sha256": "c6ebf927bb13a707d74267474a9f553274e64906fd21bf1c75a20bde8cadf7b2",
            "strip_prefix": "zig-macos-aarch64-0.11.0",
        },
        "mac os x:x86_64": {
            "url": "https://ziglang.org/download/0.11.0/zig-macos-x86_64-0.11.0.tar.xz",
            "sha256": "1c1c6b9a906b42baae73656e24e108fd8444bb50b6e8fd03e9e7a3f8b5f05686",
            "strip_prefix": "zig-macos-x86_64-0.11.0",
        },
        "linux:x86_64": {
            "url": "https://ziglang.org/download/0.11.0/zig-linux-x86_64-0.11.0.tar.xz",
            "sha256": "2d00e789fec4f71790a6e7bf83ff91d564943c5ee843c5fd966efc474b423047",
            "strip_prefix": "zig-linux-x86_64-0.11.0",
        },
    },
    c = {
        "executable": "zig",
        "args": ["cc"],
    },
    cc = {
        "executable": "zig",
        "args": ["c++"],
    },
    ar = {
        "executable": "zig",
        "args": ["ar"],
    },
    directories = {
        "XDG_DATA_HOME": "$TMPDIR/$TOOLCHAIN_NAME/xdg_data_home",
        "ZIG_LOCAL_CACHE_DIR": "$TMPDIR/$TOOLCHAIN_NAME/zig_cache",
        "ZIG_GLOBAL_CACHE_DIR": "$TMPDIR/$TOOLCHAIN_NAME/zig_global_cache",
    },
    env = {
        "ZIG_LIB_DIR": "$OS_TOOLCHAIN_PATH/lib",
        "GCC_INSTALL_PREFIX": "$OS_TOOLCHAIN_PATH",
    },
    targets = [
        cc_include_target_selectors(),
    ],
    export_targets = [
        "x86_64-linux-gnu_includes",
    ],
)

register_cc_toolchain(
    name = "cc_target_linux_x86_64",
    target = "x86_64-linux-gnu",
    target_compatible_with = [
        "@platforms//cpu:x86_64",
        "@platforms//os:linux",
    ],
    toolchain = "@zig_cc",
    include_files = ["@zig_cc//:x86_64-linux-gnu_includes"],
    cxx_builtin_include_directories = [
        # "external/zig_cc/lib/libcxx/include",
        # "external/zig_cc/lib/libcxxabi/include",
        # "external/zig_cc/lib/include",
        # "external/zig_cc/lib/libc/include/x86_64-linux-gnu",
        # "external/zig_cc/lib/libc/include/generic-glibc",
        # "external/zig_cc/lib/libc/include/x86-linux-any",
        # "external/zig_cc/lib/libc/include/any-linux-any",
    ],
    builtin_library_directories = [],
    # linkopts = ['-v'],
)

cc_toolchain_config(
    name = "llvm_cc",
    os_archives = {
        "mac os x:aarch64": {
            "url": "https://github.com/llvm/llvm-project/releases/download/llvmorg-17.0.6/clang+llvm-17.0.6-arm64-apple-darwin22.0.tar.xz",
            "sha256": "1264eb3c2a4a6d5e9354c3e5dc5cb6c6481e678f6456f36d2e0e566e9400fcad",
            "strip_prefix": "clang+llvm-17.0.6-arm64-apple-darwin22.0",
        },
    },
    c = {
        "executable": "bin/clang",
    },
    cc = {
        "executable": "bin/clang++",
    },
    ar = {
        "executable": "bin/llvm-ar",
    },
    targets = [
        cc_libs_target_selectors(),
    ],
    export_targets = [
        "libraries",
    ],
)

register_cc_toolchain(
    name = "cc_target_wasm64",
    target = "wasm64",
    target_compatible_with = [
        "@platforms//cpu:wasm64",
    ],
    toolchain = "@llvm_cc",
    # include_files = ["@zig_cc//:x86_64-linux-gnu_includes"],
    linker_files = ["@llvm_cc//:libraries"],
    cxx_builtin_include_directories = [],
    builtin_library_directories = [],
    copts = ['-v', '-Os'],
    linkopts = ['-v', '-nostdlib', '-Wl,--no-entry'],
    # linkopts = ['-lc++', '-lc++abi', '-lc', '-lm', '-lcrt1.o'],
)

# http_archive(
#     name = "toolchains_llvm",
#     sha256 = "b7cd301ef7b0ece28d20d3e778697a5e3b81828393150bed04838c0c52963a01",
#     strip_prefix = "toolchains_llvm-0.10.3",
#     canonical_id = "0.10.3",
#     url = "https://github.com/grailbio/bazel-toolchain/releases/download/0.10.3/toolchains_llvm-0.10.3.tar.gz",
# )

# load("@toolchains_llvm//toolchain:deps.bzl", "bazel_toolchain_dependencies")

# bazel_toolchain_dependencies()

# load("@toolchains_llvm//toolchain:rules.bzl", "llvm_toolchain")

# llvm_toolchain(
#     name = "llvm_toolchain",
#     llvm_version = "16.0.0",
# )

# load("@llvm_toolchain//:toolchains.bzl", "llvm_register_toolchains")

# llvm_register_toolchains()

# register_toolchains(
#     "//toolchain:hermetic_cc_toolchain",
# )

http_archive(
    name = "rules_foreign_cc",
    strip_prefix = "rules_foreign_cc-0.9.0",
    sha256 = "2a4d07cd64b0719b39a7c12218a3e507672b82a97b98c6a89d38565894cf7c51",
    url = "https://github.com/bazelbuild/rules_foreign_cc/archive/refs/tags/0.9.0.tar.gz",
)

load("@rules_foreign_cc//foreign_cc:repositories.bzl", "rules_foreign_cc_dependencies")

# Workspace initialization function; includes repositories needed by rules_foreign_cc,
# and creates some utilities for the host operating system
rules_foreign_cc_dependencies()

RULES_PYTHON_VERSION = '0.26.0'
RULES_PYTHON_DIGEST = '9d04041ac92a0985e344235f5d946f71ac543f1b1565f2cdbc9a2aaee8adf55b'

http_archive(
    name = "rules_python",
    sha256 = RULES_PYTHON_DIGEST,
    strip_prefix = "rules_python-{}".format(RULES_PYTHON_VERSION),
    url = "https://github.com/bazelbuild/rules_python/releases/download/{version}/rules_python-{version}.tar.gz".format(
        version = RULES_PYTHON_VERSION
    ),
)

load("@rules_python//python:repositories.bzl", "py_repositories")

py_repositories()

load("@rules_python//python:pip.bzl", "pip_parse")

pip_parse(
    name = "pip",
    requirements_lock = "//:requirements.txt",
)

load("@pip//:requirements.bzl", "install_deps")

install_deps()

http_archive(
    name = "io_bazel",
    sha256 = "09704f53cb92b09694e82338e8717f97e9821ce44b945c913f0b2a669ea71738",
    strip_prefix = "bazel-6.4.0",
    url = "https://github.com/bazelbuild/bazel/archive/refs/tags/6.4.0.tar.gz",
)

http_archive(
    name = "com_google_protobuf",
    sha256 = "2a2c4d5f3a750e83ed5c3a99c12e7059f4fc66f8b0533f21b9f5ddc3cf8135e9",
    strip_prefix = "protobuf-4.24.4",
    url = "https://github.com/protocolbuffers/protobuf/archive/refs/tags/v4.24.4.tar.gz",
)

load("@com_google_protobuf//:protobuf_deps.bzl", "protobuf_deps")

protobuf_deps()

http_archive(
    name = "opencv_opencv",
    sha256 = "62f650467a60a38794d681ae7e66e3e8cfba38f445e0bf87867e2f2cdc8be9d5",
    urls = [
        "https://github.com/opencv/opencv/archive/refs/tags/4.8.1.tar.gz",
    ],
    strip_prefix = "opencv-4.8.1",
    build_file_content = """package(default_visibility = ["//visibility:public"])
load("@rules_foreign_cc//foreign_cc:defs.bzl", "cmake")

filegroup(
    name = "all_srcs",
    srcs = glob(["**/*"]),
)

cmake(
   name = "opencv_opencv",
   lib_source = "@opencv_opencv//:all_srcs",

   # We are selecting the resulting static library to be passed in C/C++ provider
   # as the result of the build;
   # However, the cmake_external dependants could use other artifacts provided by the build,
   # according to their CMake script
   out_static_libs = [
        "libopencv_core.a",
        "libopencv_highgui.a",
        "libopencv_imgcodecs.a",
        "libopencv_imgproc.a",
#        "libopencv_tracker.a",
   ],
   deps = [
        # "@madler_zlib",
   ]
)
"""
)

http_archive(
    name = "qemu_qemu",
    sha256 = "1bc54c5ad56e992eaf005123b64816646580ca751d2a37d10c20c73cec622045",
    urls = [
        "https://github.com/qemu/qemu/archive/refs/tags/v8.1.1.tar.gz",
    ],
    strip_prefix = "qemu-8.1.1",
    build_file_content = """package(default_visibility = ["//visibility:public"])
load("@rules_foreign_cc//foreign_cc:defs.bzl", "configure_make")

filegroup(
    name = "all_srcs",
    srcs = glob(["**/*"]),
)

configure_make(
    name = "qemu_qemu",
    lib_source = ":all_srcs",
    out_binaries = [
          "qemu-system-x86_64",
    ],
)
"""
)

http_file(
    name = "debian-12-nocloud-amd64",
    sha256 = "af5c322b273709c2e0926667a820235f5002a47f760fd4e20f3849505e62f784",
    urls = ["https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-nocloud-amd64.qcow2"],
    downloaded_file_path = "debian-12-nocloud-amd64.qcow2",
)

load("//qemu:qemu.bzl", "virtual_machine")

virtual_machine(
    name = "debian-12-nocloud-amd64-vm",
    ram_mb = 2048,
    architecture = "amd64",
    drives = [
        "@debian-12-nocloud-amd64//file",
    ],
)

http_archive(
    name = "macosx_sdk",
    url = "https://www.dropbox.com/scl/fi/zj20r7leojqoo02tlyzn1/MaxOSX.sdk.tar.gz?rlkey=v3so7opncykji95p2xilb23ht&dl=1",
    sha256 = "e8cf06d607e8b908bfadb6082a971ff9603736fea1a0c328c370afe887696dad",
    build_file_content = """package(default_visibility = ["//visibility:public"])

filegroup(
    name = "includes",
    srcs = glob([
        "usr/include/**/*",
        "System/Library/Frameworks/Kernel.framework/Versions/A/Headers/**/*",
    ]),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "lib",
    srcs = glob([
        "usr/lib/**/*",
    ]),
    visibility = ["//visibility:public"],
)
""",
)


# http_archive(
#     name = "aspect_gcc_toolchain",
#     url = "https://github.com/aspect-build/gcc-toolchain/archive/refs/tags/0.4.2.tar.gz",
#     sha256 = "3341394b1376fb96a87ac3ca01c582f7f18e7dc5e16e8cf40880a31dd7ac0e1e",
#     strip_prefix = "gcc-toolchain-0.4.2",
# )

# load("@aspect_gcc_toolchain//toolchain:repositories.bzl", "gcc_toolchain_dependencies")

# gcc_toolchain_dependencies()

# load("@aspect_gcc_toolchain//toolchain:defs.bzl", "gcc_register_toolchain")

# gcc_register_toolchain(
#    name = "gcc_toolchain_amd64",
#    target_arch = "x86_64",
#    extra_cxxflags = ["-std=c++14", "-v"],
#    extra_ldflags = ["-v"],
# )


http_archive(
    name = "llvm_project",
    sha256 = "6b45be6c0483b7ee3f63981678093b731fd9f4ea6987b4ceb6efde21890ffca7",
    url = "https://github.com/llvm/llvm-project/releases/download/llvmorg-17.0.4/clang+llvm-17.0.4-x86_64-linux-gnu-ubuntu-22.04.tar.xz",
    strip_prefix = "clang+llvm-17.0.4-x86_64-linux-gnu-ubuntu-22.04",
    build_file_content = """package(default_visibility = ["//visibility:public"])

filegroup(
  name = "bin",
  srcs = glob(["bin/*"]),
)

filegroup(
  name = "libcxx",
  srcs = glob(["lib/**/*"]),
)

filegroup(
  name = "includes",
  srcs = glob([
    "include/c++/v1/**",
    "include/x86_64-unknown-linux-gnu/c++/v1/**",
    "lib/clang/17/include/**",
  ])
)

filegroup(
  name = "compiler_files",
  srcs = [
    ":bin/clang",
    ":bin/clang++",
    # ":includes",
    # cxx_tool_label,
  ],
)

filegroup(
  name = "libtool_files",
  srcs = [
    ":bin/llvm-libtool-darwin",
  ],
)

filegroup(
  name = "linker_files",
  srcs = [
    ":bin/clang",
    ":bin/clang++",
    # ":zig",
    # ":{}_includes".format(target_config.zigtarget),
    # cxx_tool_label,
  ] + glob([
    # "lib/libc/{}/**".format(target_config.libc),
    # "lib/libcxx/**",
    # "lib/libcxxabi/**",
    # "lib/libunwind/**",
    # "lib/compiler_rt/**",
    # "lib/std/**",
    # "lib/*.zig",
    # "lib/*.h",
  ]),
)

filegroup(
  name = "ar_files",
  srcs = [":bin/llvm-ar"],
)

filegroup(
  name = "empty",
)
"""
)

# register_cc_toolchain(
#     name = "darwin_aarch64_cc_toolchain",
#     c_compiler = {
#         "executable": "@llvm_project//:bin/clang",
#         "files": [
#             "@llvm_project//:libcxx",
#             "@macosx_sdk//:lib",
#             "@macosx_sdk//:includes",
#         ],
#     },
#     cc_compiler = {
#         "executable": "@llvm_project//:bin/clang++",
#         "files": [
#             "@llvm_project//:libcxx",
#             "@macosx_sdk//:lib",
#             "@macosx_sdk//:includes",
#         ],
#     },
#     libtool = {
#         "executable": "@llvm_project//:bin/llvm-libtool-darwin",
#     },
#     ar = {
#         "executable": "@llvm_project//:bin/llvm-ar",
#     },
#     linker = {
#         "executable": "@llvm_project//:bin/ld64.lld",
#     },
#     symbol_list = {
#         "executable": "@llvm_project//:bin/llvm-nm",
#     },
#     copts = [
#         "-v",
#         # "-framework", "CoreFoundation",
#         "-F", "external/macosx_sdk/System/Library/Frameworks",
#     ],
#     linkopts = [
#         "-v",
#         "-framework", "CoreFoundation",
#     ],
#     cxx_builtin_include_directories = [
#         "external/macosx_sdk/usr/include/c++/v1",
#         "external/macosx_sdk/usr/include/",
#         "external/macosx_sdk/System/Library/Frameworks/Kernel.framework/Versions/A/Headers/",
#         "external/llvm_project/lib/clang/14.0.3/include/"
#     ],
#     builtin_library_directories = [
#         ".",
#         "external/macosx_sdk/usr/lib/",
#     ],
# )

# register_cc_toolchain(
#     name = "clang_linux_gnu_ubuntu_cc_toolchain",
#     c_compiler = {
#         "executable": "@llvm_project//:bin/clang",
#         "files": [
#             "@llvm_project//:libcxx",
#             "@llvm_project//:includes",
#             # "@macosx_sdk//:lib",
#             # "@macosx_sdk//:includes",
#         ],
#     },
#     cc_compiler = {
#         "executable": "@llvm_project//:bin/clang++",
#         # "args": ["--gcc-install-dir", "external/gcc_glibc_x86_64"],
#         "files": [
#             # "@gcc_glibc_x86_64//:all",
#             "@llvm_project//:libcxx",
#             "@llvm_project//:includes",
#             # "@macosx_sdk//:lib",
#             # "@macosx_sdk//:includes",
#         ],
#     },
#     libtool = {
#         "executable": "@llvm_project//:bin/llvm-libtool-darwin",
#     },
#     ar = {
#         "executable": "@llvm_project//:bin/llvm-ar",
#     },
#     linker = {
#         "executable": "@llvm_project//:bin/ld64.lld",
#     },
#     symbol_list = {
#         "executable": "@llvm_project//:bin/llvm-nm",
#     },
#     copts = [
#         # "-nostdinc++",
#         # "-isysroot", "external/llvm_project",
#         # "-gcc-install-dir", "external/llvm_project",
#         "-cxx-isystem", "external/llvm_project",
#         # "-v",
#         # "-framework", "CoreFoundation",
#         # "-F", "external/macosx_sdk/System/Library/Frameworks",
#     ],
#     linkopts = [
#         # "-v",
#         "-framework", "CoreFoundation",
#     ],
#     cxx_builtin_include_directories = [
#         # "external/macosx_sdk/usr/include/c++/v1",
#         # "external/macosx_sdk/usr/include/",
#         # "external/macosx_sdk/System/Library/Frameworks/Kernel.framework/Versions/A/Headers/",
#         "external/llvm_project/lib/clang/17/include",
#         "external/llvm_project/include/c++/v1",
#         "external/llvm_project/include/x86_64-unknown-linux-gnu/c++/v1",
#     ],
#     builtin_library_directories = [
#         # ".",
#         # "external/macosx_sdk/usr/lib/",
#     ],
# )


http_archive(
    name = "esp32_core",
    url = "https://github.com/espressif/arduino-esp32/releases/download/1.0.6/esp32-1.0.6.zip",
    sha256 = "982da9aaa181b6cb9c692dd4c9622b022ecc0d1e3aa0c5b70428ccc3c1b4556b",
    strip_prefix = "esp32-1.0.6",
    build_file_content = """package(default_visibility = ["//visibility:public"])

filegroup(
    name = "all",
    srcs = glob(["**"]),
)
""",
)

ESP32_TOOL_PREFIX = "xtensa-esp32-elf-"

http_archive(
    name = "xtensa_esp32_elg_gcc",
    url = "https://github.com/espressif/arduino-esp32/releases/download/1.0.5-rc5/xtensa-esp32-elf-linux64-1.22.0-97-gc752ad5-5.2.0.tar.gz",
    strip_prefix = "xtensa-esp32-elf",
    sha256 = "96f5f6e7611a0ed1dc47048c54c3113fc5cebffbf0ba90d8bfcd497afc7ef9f3",
    build_file_content = """package(default_visibility = ["//visibility:public"])

filegroup(
    name = "includes",
    srcs = glob([
        "lib/gcc/xtensa-esp32-elf/5.2.0/include/**",
        "lib/gcc/xtensa-esp32-elf/5.2.0/include-fixed/**",
        "xtensa-esp32-elf/include/c++/5.2.0/xtensa-esp32-elf/bits/**",
        "xtensa-esp32-elf/include/**",
    ])
)

filegroup(
    name = "compiler_files",
    srcs = [
        ":includes",
        ":bin/{tool_prefix}gcc",
        ":bin/{tool_prefix}g++",
        ":bin/{tool_prefix}cpp",
        "@esp32_core//:all",
    ],
)

filegroup(
    name = "linker_files",
    srcs = [
        ":bin/{tool_prefix}ar",
        ":bin/{tool_prefix}gcc",
        ":bin/{tool_prefix}ld",
        "@esp32_core//:all",
    ],
)

filegroup(
    name = "libtool_files",
    srcs = [
        ":bin/{tool_prefix}gcc-ranlib",
    ],
)

filegroup(
    name = "nm_files",
    srcs = [
        ":bin/nm",
    ],
)""".format(tool_prefix = ESP32_TOOL_PREFIX)
)

# register_cc_toolchain(
#     name = "xtensa_esp32_elg_gcc_cc_toolchain",
#     c_compiler = {
#         "executable": "@xtensa_esp32_elg_gcc//:bin/{}gcc".format(ESP32_TOOL_PREFIX),
#         "files": [
#             "@xtensa_esp32_elg_gcc//:compiler_files",
#         ],
#     },
#     cc_compiler = {
#         "executable": "@xtensa_esp32_elg_gcc//:bin/{}g++".format(ESP32_TOOL_PREFIX),
#         "files": [
#             "@xtensa_esp32_elg_gcc//:compiler_files",
#             "@esp32_core//:all",
#         ],
#     },
#     libtool = {
#         "executable": "@xtensa_esp32_elg_gcc//:bin/{}gcc-ranlib".format(ESP32_TOOL_PREFIX),
#         "files": [
#             "@xtensa_esp32_elg_gcc//:libtool_files"
#         ],
#     },
#     ar = {
#         "executable": "@xtensa_esp32_elg_gcc//:bin/{}ar".format(ESP32_TOOL_PREFIX),
#         "files": [
#             "@xtensa_esp32_elg_gcc//:linker_files",
#         ],
#     },
#     linker = {
#         "executable": "@xtensa_esp32_elg_gcc//:bin/{}ld".format(ESP32_TOOL_PREFIX),
#         "files": [
#             "@xtensa_esp32_elg_gcc//:linker_files",
#         ],
#     },
#     symbol_list = {
#         "executable": "@xtensa_esp32_elg_gcc//:bin/{}nm".format(ESP32_TOOL_PREFIX),
#         "files": [
#             "@xtensa_esp32_elg_gcc//:nm_files",
#         ],
#     },
#     copts = [
#         # "-I external/xtensa_esp32_elg_gcc/lib/gcc/xtensa-esp32-elf/5.2.0/include",
#         # "-v",
#         # "-framework", "CoreFoundation",
#         # "-F", "external/macosx_sdk/System/Library/Frameworks",
#     ],
#     linkopts = [
#         # "-v",
#         # "-framework", "CoreFoundation",
#     ],
#     cxx_builtin_include_directories = [
#         "external/xtensa_esp32_elg_gcc/lib/gcc/xtensa-esp32-elf/5.2.0/include",
#         "external/xtensa_esp32_elg_gcc/lib/gcc/xtensa-esp32-elf/5.2.0/include-fixed",
#         "external/xtensa_esp32_elg_gcc/xtensa-esp32-elf/include",
#         "external/xtensa_esp32_elg_gcc/xtensa-esp32-elf/include/c++/5.2.0",
#         "external/xtensa_esp32_elg_gcc/xtensa-esp32-elf/include/c++/5.2.0/xtensa-esp32-elf",
#         "external/esp32_core/cores/esp32",
#         "external/esp32_core/tools/sdk/include/freertos",
#         "external/esp32_core/tools/sdk/include/config",
#         "external/esp32_core/tools/sdk/include/esp32",
#         "external/esp32_core/tools/sdk/include/soc",
#         "external/esp32_core/tools/sdk/include/heap",
#         "external/esp32_core/tools/sdk/include/driver",
#         "external/esp32_core/tools/sdk/include/log",
#         "external/esp32_core/tools/sdk/include/spi_flash",
#         "external/esp32_core/variants/esp32",
#         # "external/gcc_glibc_x86_64/x86_64-buildroot-linux-gnu/include/c++/10.3.0",
#         # "external/gcc_glibc_x86_64/x86_64-buildroot-linux-gnu/sysroot/usr/include",
#         # "external/gcc_glibc_x86_64/x86_64-buildroot-linux-gnu/include/c++/10.3.0/x86_64-buildroot-linux-gnu",
#         # "external/gcc_glibc_x86_64/lib/gcc/x86_64-buildroot-linux-gnu/10.3.0/include",
#         # "external/gcc_glibc_x86_64/lib/gcc/x86_64-buildroot-linux-gnu/10.3.0/include-fixed",
#         # "external/macosx_sdk/usr/include/c++/v1",
#         # "external/macosx_sdk/usr/include/",
#         # "external/macosx_sdk/System/Library/Frameworks/Kernel.framework/Versions/A/Headers/",
#         # "external/llvm_project/lib/clang/14.0.3/include/"
#     ],
#     builtin_library_directories = [
#         # ".",
#         "external/esp32_core/tools/sdk/lib",
#     ],
# )
