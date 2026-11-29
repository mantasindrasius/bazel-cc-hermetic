"""The `cc` module extension: compiler archives and targets in, registered C++ toolchains out.

Declare archives, compilers and targets in the root module's `MODULE.bazel`,
then `use_repo(cc, "cc_toolchains")` and
`register_toolchains("@cc_toolchains//:all")`. One repository is generated per
`(archive, host)` and one hub repository `@cc_toolchains` per extension, with
one registered toolchain per `(target, host of its compiler)`; see
`cc/private/hub_repo.bzl`. Only the root module may declare tags.
"""

load("//cc/private:archive_repo.bzl", "cc_archive")
load("//cc/private:families.bzl", "FAMILIES", "family", "family_needs_prefix")
load("//cc/private:hosts.bzl", "HOSTS", "host_label", "host_repo_suffix")
load("//cc/private:hub_repo.bzl", "cc_toolchains_hub", "hub_build_file", "hub_targets_file")

_archive = tag_class(
    doc = "A compiler or sysroot archive. Same `name` with a different `host` declares a host variant; `host = \"\"` means any host.",
    attrs = {
        "name": attr.string(mandatory = True),
        "host": attr.string(default = "", values = [""] + HOSTS),
        "urls": attr.string_list(mandatory = True),
        "sha256": attr.string(mandatory = True),
        "strip_prefix": attr.string(default = ""),
        "type": attr.string(default = ""),
        "keep": attr.string_list(
            default = [],
            doc = "Archive-relative path prefixes (after strip_prefix) to keep; everything else is pruned. Empty keeps the whole archive.",
        ),
    },
)

_compiler = tag_class(
    doc = "A compiler: one archive (with its host variants) and a family that sets default tools and args.",
    attrs = {
        "name": attr.string(mandatory = True),
        "archive": attr.string(mandatory = True),
        "family": attr.string(mandatory = True),
        "tools": attr.string_dict(default = {}),
        "env": attr.string_dict(
            default = {},
            doc = "Environment variables set for every action of the compiler's tools. A value may use the `{archive_root}` placeholder, which stands for the archive's execroot-relative root (`external/<module>++cc+cc_archive_…`); such a value is rendered as a `cc_args` that substitutes the archive root's directory label, so no repository path is ever hardcoded (e.g. `env = {{\"GCC_EXEC_PREFIX\": \"{{archive_root}}/lib/gcc/\"}}` for the esp gcc dynconfig compilers, whose depfiles must record archive-relative paths).",
        ),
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
        "sysroot_include_dirs": attr.string_list(
            default = [],
            doc = "Include directories relative to the root of the target's `sysroot` archive (`-isystem`). `include_dirs` stays relative to the compiler archive.",
        ),
        "sysroot_lib_dirs": attr.string_list(
            default = [],
            doc = "Library directories relative to the root of the target's `sysroot` archive (`-L`). `lib_dirs` stays relative to the compiler archive.",
        ),
        "sysroot_framework_dirs": attr.string_list(
            default = [],
            doc = "Framework directories relative to the root of the target's `sysroot` archive (a macOS SDK's `System/Library/Frameworks`): `-iframework` on compile actions, so `#include <Name/header.h>` resolves to `<Name>.framework/Headers/header.h`, and `-F` on link actions.",
        ),
        "sysroot_dir": attr.string(
            default = "",
            doc = "The directory relative to the root of the target's `sysroot` archive that is passed to every action as `--sysroot`; empty means the archive root itself. Set it when the sysroot archive is a whole toolchain tree that carries the glibc sysroot as a subdirectory (a crosstool-NG gcc archive), so the archive can also name the C++ runtime around the sysroot (`gcc_install_dir`, `sysroot_include_dirs`, `sysroot_lib_dirs`).",
        ),
        "gcc_install_dir": attr.string(
            default = "",
            doc = "The directory relative to the root of the target's `sysroot` archive that is passed to every compile and link action as clang's `--gcc-install-dir`. It makes clang resolve the gcc install's own surface — the crt objects, libgcc and the libstdc++ headers it derives from the install — from the archive instead of a host gcc installation. Only the clang family supports the flag.",
        ),
        "freestanding": attr.bool(default = False),
        "static_cxx_runtime": attr.bool(default = True),
        "tool_prefix": attr.string(
            default = "",
            doc = "The prefix of the tools of a gcc-family compiler inside its archive (`x86_64-linux-`); empty means the target's triple.",
        ),
    },
)

def _declared_archives(archives):
    return ", ".join(sorted(archives.keys()))

def _collect_archives(modules):
    archives = {}
    for mod in modules:
        for tag in mod.tags.archive:
            if not tag.sha256:
                fail("cc: archive '{}' must be pinned with sha256".format(tag.name))
            variants = archives.setdefault(tag.name, {})
            if tag.host in variants:
                fail("cc: archive '{}' is declared twice for host '{}'".format(tag.name, host_label(tag.host)))
            variants[tag.host] = struct(
                urls = tag.urls,
                sha256 = tag.sha256,
                strip_prefix = tag.strip_prefix,
                type = tag.type,
                keep = tag.keep,
            )
    return archives

def _collect_compilers(modules, archives):
    compilers = {}
    for mod in modules:
        for tag in mod.tags.compiler:
            if tag.name in compilers:
                fail("cc: compiler '{}' is declared twice".format(tag.name))
            if tag.archive not in archives:
                fail("cc: compiler '{}' references unknown archive '{}'; declared archives: {}".format(
                    tag.name,
                    tag.archive,
                    ", ".join(sorted(archives.keys())) or "none",
                ))
            fam = family(tag.family, tag.name)
            for role in tag.tools.keys():
                if role not in fam.tools:
                    fail("cc: compiler '{}' sets unknown tool '{}'; the '{}' family knows: {}".format(
                        tag.name,
                        role,
                        tag.family,
                        ", ".join(sorted(fam.tools.keys())),
                    ))
            compilers[tag.name] = struct(
                archive = tag.archive,
                family = tag.family,
                tools = tag.tools,
                env = tag.env,
            )
    return compilers

def _collect_targets(modules, archives, compilers):
    targets = {}
    for mod in modules:
        for tag in mod.tags.target:
            if tag.name in targets:
                fail("cc: target '{}' is declared twice".format(tag.name))
            if tag.name == "any":
                fail("cc: target 'any' would collide with the hub's default target constraint value '@cc_toolchains//:target_any'; name it differently")
            if tag.compiler not in compilers:
                fail("cc: target '{}' references unknown compiler '{}'; declared compilers: {}".format(
                    tag.name,
                    tag.compiler,
                    ", ".join(sorted(compilers.keys())) or "none",
                ))
            if tag.sysroot and tag.sysroot not in archives:
                fail("cc: target '{}' has unknown sysroot '{}'; declared archives: {}".format(
                    tag.name,
                    tag.sysroot,
                    _declared_archives(archives),
                ))
            fam = FAMILIES[compilers[tag.compiler].family]
            if family_needs_prefix(fam):
                # A prefixed family names its tools after the target; the
                # triple is the prefix when none is declared explicitly.
                tool_prefix = tag.tool_prefix or tag.triple + "-"
            elif tag.tool_prefix:
                fail("cc: target '{}' sets tool_prefix but the family '{}' of its compiler does not name its tools with a prefix".format(
                    tag.name,
                    compilers[tag.compiler].family,
                ))
            else:
                tool_prefix = ""
            if (tag.sysroot_include_dirs or tag.sysroot_lib_dirs or tag.sysroot_framework_dirs) and not tag.sysroot:
                dirs = [
                    a
                    for a in ("sysroot_include_dirs", "sysroot_lib_dirs", "sysroot_framework_dirs")
                    if getattr(tag, a)
                ]
                fail("cc: target '{}' sets {} but declares no sysroot".format(
                    tag.name,
                    " and ".join(dirs),
                ))
            if (tag.sysroot_dir or tag.gcc_install_dir) and not tag.sysroot:
                dirs = [
                    a
                    for a in ("sysroot_dir", "gcc_install_dir")
                    if getattr(tag, a)
                ]
                fail("cc: target '{}' sets {} but declares no sysroot".format(
                    tag.name,
                    " and ".join(dirs),
                ))
            if tag.gcc_install_dir and not getattr(fam, "gcc_install_dir", False):
                fail("cc: target '{}' sets gcc_install_dir but the family '{}' of its compiler has no --gcc-install-dir flag".format(
                    tag.name,
                    compilers[tag.compiler].family,
                ))
            targets[tag.name] = struct(
                compiler = tag.compiler,
                compiler_family = compilers[tag.compiler].family,
                triple = tag.triple,
                target_compatible_with = tag.target_compatible_with,
                sysroot = tag.sysroot,
                sysroot_dir = tag.sysroot_dir,
                gcc_install_dir = tag.gcc_install_dir,
                copts = tag.copts,
                cxxopts = tag.cxxopts,
                linkopts = tag.linkopts,
                include_dirs = tag.include_dirs,
                lib_dirs = tag.lib_dirs,
                sysroot_include_dirs = tag.sysroot_include_dirs,
                sysroot_lib_dirs = tag.sysroot_lib_dirs,
                sysroot_framework_dirs = tag.sysroot_framework_dirs,
                freestanding = tag.freestanding,
                static_cxx_runtime = tag.static_cxx_runtime,
                tool_prefix = tool_prefix,
            )
    return targets

def _archive_tool_attrs(archive_name, compilers, targets):
    """Computes the tool and launcher attributes one archive repo needs.

    Returns (tools, launchers, subcommands, launcher_env, launcher_preambles):
    the tool binaries to export (`tools`: role -> the paths, one per distinct
    target prefix for a prefixed family), and — for every compiler of this
    archive whose family runs a subcommand — the launcher script to write,
    the subcommand it passes, the environment lines it sets and the extra
    shell it runs before the exec line.
    """
    tools = {}
    launchers = {}
    subcommands = {}
    launcher_env = {}
    launcher_preambles = {}
    for cname in sorted(compilers.keys()):
        c = compilers[cname]
        if c.archive != archive_name:
            continue
        fam = FAMILIES[c.family]
        if family_needs_prefix(fam):
            # A prefixed family names its tools per target: export every
            # distinct prefixed path of every target of this compiler.
            prefixes = []
            for t in targets.values():
                if t.compiler == cname and t.tool_prefix not in prefixes:
                    prefixes.append(t.tool_prefix)
            prefixes = sorted(prefixes)
            for role in sorted(fam.tools):
                paths = tools.setdefault(role, [])
                for prefix in prefixes:
                    path = c.tools.get(role, fam.tools[role]).format(prefix = prefix)
                    if path not in paths:
                        paths.append(path)
        else:
            for role in sorted(fam.tools):
                paths = tools.setdefault(role, [])
                path = c.tools.get(role, fam.tools[role])
                if path not in paths:
                    paths.append(path)
                subcommand = fam.subcommands.get(role, "")
                if subcommand:
                    script = "{}-{}".format(cname, role)
                    launchers[script] = path
                    subcommands[script] = subcommand
                    launcher_env[script] = "\n".join(fam.launcher_env)
                    launcher_preambles[script] = fam.launcher_preambles.get(role, "")
    return tools, launchers, subcommands, launcher_env, launcher_preambles

def _cc_impl(module_ctx):
    modules = module_ctx.modules
    for mod in modules:
        if mod.is_root:
            continue
        if mod.tags.archive or mod.tags.compiler or mod.tags.target:
            fail("cc: module '{}' is not the root module; only the root module may declare toolchains with cc tags".format(mod.name))

    archives = _collect_archives(modules)
    compilers = _collect_compilers(modules, archives)
    targets = _collect_targets(modules, archives, compilers)

    for aname in sorted(archives.keys()):
        tools, launchers, subcommands, launcher_env, launcher_preambles = _archive_tool_attrs(aname, compilers, targets)
        for host in sorted(archives[aname].keys()):
            tag = archives[aname][host]
            cc_archive(
                name = "cc_archive_{}{}".format(aname, host_repo_suffix(host)),
                urls = tag.urls,
                sha256 = tag.sha256,
                strip_prefix = tag.strip_prefix,
                type = tag.type,
                keep = tag.keep,
                tools = tools,
                launchers = launchers,
                subcommands = subcommands,
                launcher_env = launcher_env,
                launcher_preambles = launcher_preambles,
            )

    cc_toolchains_hub(
        name = "cc_toolchains",
        build_file_content = hub_build_file(archives, compilers, targets),
        targets_file_content = hub_targets_file(targets),
    )

    return module_ctx.extension_metadata(reproducible = True)

cc = module_extension(
    implementation = _cc_impl,
    tag_classes = {
        "archive": _archive,
        "compiler": _compiler,
        "target": _target,
    },
    doc = "Declare compiler archives and targets; use_repo(cc, \"cc_toolchains\") and register_toolchains(\"@cc_toolchains//:all\").",
)
