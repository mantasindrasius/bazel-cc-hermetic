"""The `cc` module extension: compiler archives and targets in, registered C++ toolchains out."""

HOSTS = ["linux-x86_64", "linux-aarch64", "macos-x86_64", "macos-aarch64"]

_archive = tag_class(
    doc = "A compiler or sysroot archive. Same `name` with a different `host` declares a host variant; `host = \"\"` means any host.",
    attrs = {
        "name": attr.string(mandatory = True),
        "host": attr.string(default = "", values = [""] + HOSTS),
        "urls": attr.string_list(mandatory = True),
        "sha256": attr.string(mandatory = True),
        "strip_prefix": attr.string(default = ""),
        "type": attr.string(default = ""),
    },
)

_compiler = tag_class(
    doc = "A compiler: one archive (with its host variants) and a family that sets default tools and args.",
    attrs = {
        "name": attr.string(mandatory = True),
        "archive": attr.string(mandatory = True),
        "family": attr.string(mandatory = True),
        "tools": attr.string_dict(default = {}),
        "env": attr.string_dict(default = {}),
    },
)

_target = tag_class(
    doc = "A target platform for a compiler. One toolchain is generated per (target, host of its compiler).",
    attrs = {
        "name": attr.string(mandatory = True),
        "compiler": attr.string(mandatory = True),
        "triple": attr.string(mandatory = True),
        "target_compatible_with": attr.string_list(mandatory = True),
        "sysroot": attr.string(default = ""),
        "copts": attr.string_list(default = []),
        "cxxopts": attr.string_list(default = []),
        "linkopts": attr.string_list(default = []),
        "include_dirs": attr.string_list(default = []),
        "lib_dirs": attr.string_list(default = []),
        "freestanding": attr.bool(default = False),
        "static_cxx_runtime": attr.bool(default = True),
    },
)

def _cc_impl(module_ctx):
    fail("not implemented")  # TODO(pr-2): implement

cc = module_extension(
    implementation = _cc_impl,
    tag_classes = {
        "archive": _archive,
        "compiler": _compiler,
        "target": _target,
    },
    doc = "Declare compiler archives and targets; use_repo(cc, \"cc_toolchains\") and register_toolchains(\"@cc_toolchains//:all\").",
)
