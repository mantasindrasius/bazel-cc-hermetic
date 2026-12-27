"""The `cc` module extension: compiler archives and targets in, registered C++ toolchains out.

Declare archives, compilers and targets in any module's `MODULE.bazel`,
then `use_repo(cc, "cc_toolchains")` and
`register_toolchains("@cc_toolchains//:all")`. One repository is generated per
`(archive, host)` and one hub repository `@cc_toolchains` per extension, with
one registered toolchain per `(target, host of its compiler)`; see
`cc/private/hub_repo.bzl`. The root module's names stay bare; a non-root
module's names are scoped `<module>__<name>`, and its references
(`compiler.archive`, `target.compiler`, `target.sysroot`) resolve inside its
own module. `__` is reserved for that scoping: no declared name may contain
it. The root module may drop a non-root module's tags with
`cc.exclude_module`.
"""

load("//cc/private:archive_repo.bzl", "cc_archive")
load("//cc/private:families.bzl", "FAMILIES", "family", "family_needs_prefix")
load("//cc/private:hosts.bzl", "HOSTS", "host_executable", "host_label", "host_repo_suffix", "is_windows_host")
load("//cc/private:hub_repo.bzl", "cc_toolchains_hub", "hub_build_file", "hub_targets_file")
load("//cc/private:msvc.bzl", "cc_msvc", "msvc_arch", "msvc_build_file")
load("//cc/private:msvc_compiler.bzl", "MSVC_COMPILER_ARCHIVE", "MSVC_COMPILER_HOSTS", "cc_msvc_compiler")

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
        "archive": attr.string(
            default = "",
            doc = "The `cc.archive` that holds the compiler. Required, except for the `msvc` family, which downloads Microsoft's compiler itself.",
        ),
        "family": attr.string(mandatory = True),
        "tools": attr.string_dict(default = {}),
        "python": attr.string(
            default = "",
            doc = "The `cc.archive` of the Python that runs the compiler, `bin/python3` at its root. Required by the `emscripten` family, for no other.",
        ),
        "node": attr.string(
            default = "",
            doc = "The `cc.archive` of the Node.js the compiler runs, `bin/node` at its root. Required by the `emscripten` family, for no other.",
        ),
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

_exclude_module = tag_class(
    doc = "Root only: drops every `cc` tag of the named non-root module, as if it declared none.",
    attrs = {
        "name": attr.string(mandatory = True),
    },
)

def _declared_archives(archives):
    return ", ".join(sorted(archives.keys()))

def _qualifier(mod):
    """The name prefix of a module's tags: a non-root module scopes its names `<module>__<name>`."""
    return "" if mod.is_root else mod.name + "__"

def _check_name(kind, tag_name):
    """`__` separates a module from its tag's name, so a declared name may not contain it."""
    if "__" in tag_name:
        fail("cc: {} '{}' has '__' in its name, which is reserved for module-scoped names".format(kind, tag_name))

def _collect_excluded(modules):
    """Validates the `cc.exclude_module` tags and returns the set of module names to drop."""
    excluded = {}
    for mod in modules:
        for tag in mod.tags.exclude_module:
            if not mod.is_root:
                fail("cc: module '{}' uses cc.exclude_module; only the root module may use cc.exclude_module".format(mod.name))
            excluded[tag.name] = True
    if excluded:
        declarers = sorted([
            mod.name
            for mod in modules
            if not mod.is_root and (mod.tags.archive or mod.tags.compiler or mod.tags.target)
        ])
        for name in excluded.keys():
            if name not in declarers:
                fail("cc: cc.exclude_module names unknown module '{}'; modules that declare cc tags: {}".format(
                    name,
                    ", ".join(declarers) or "none",
                ))
    return excluded

def _collect_archives(modules):
    archives = {}
    for mod in modules:
        prefix = _qualifier(mod)
        for tag in mod.tags.archive:
            _check_name("archive", tag.name)
            name = prefix + tag.name
            if not tag.sha256:
                fail("cc: archive '{}' must be pinned with sha256".format(name))
            variants = archives.setdefault(name, {})
            if tag.host in variants:
                fail("cc: archive '{}' is declared twice for host '{}'".format(name, host_label(tag.host)))
            variants[tag.host] = struct(
                urls = tag.urls,
                sha256 = tag.sha256,
                strip_prefix = tag.strip_prefix,
                type = tag.type,
                keep = tag.keep,
            )
    return archives

def _check_interpreters(name, fam, prefix, tag, archives):
    """Validates a compiler's `python` and `node`; returns the scoped archive name of each, or ""."""
    interpreters = {}
    for attribute in ("python", "node"):
        value = getattr(tag, attribute)
        interpreters[attribute] = prefix + value if value else ""
        if not getattr(fam, "script_roles", []):
            if value:
                fail("cc: compiler '{}' sets {}, which the '{}' family does not use".format(name, attribute, tag.family))
            continue
        if not value:
            fail("cc: compiler '{}' names no {} archive; the '{}' family needs one".format(name, attribute, tag.family))
        if interpreters[attribute] not in archives:
            fail("cc: compiler '{}' references unknown {} archive '{}'; declared archives: {}".format(
                name,
                attribute,
                interpreters[attribute],
                _declared_archives(archives),
            ))
    if getattr(fam, "script_roles", []):
        for host in archives[prefix + tag.archive]:
            if is_windows_host(host):
                fail("cc: compiler '{}': the '{}' family does not run on Windows hosts, but its archive has a variant for '{}'".format(name, tag.family, host))
    return interpreters

def _collect_compilers(modules, archives):
    compilers = {}
    for mod in modules:
        prefix = _qualifier(mod)
        for tag in mod.tags.compiler:
            _check_name("compiler", tag.name)
            name = prefix + tag.name
            if name in compilers:
                fail("cc: compiler '{}' is declared twice".format(name))
            fam = family(tag.family, name)
            archive = prefix + tag.archive
            if getattr(fam, "microsoft_compiler", False):
                if tag.archive:
                    fail("cc: compiler '{}' sets archive '{}', but the '{}' family downloads Microsoft's compiler itself".format(name, tag.archive, tag.family))
                archive = MSVC_COMPILER_ARCHIVE
            elif not tag.archive:
                fail("cc: compiler '{}' names no archive; the '{}' family needs one".format(name, tag.family))
            elif archive not in archives:
                fail("cc: compiler '{}' references unknown archive '{}'; declared archives: {}".format(
                    name,
                    archive,
                    ", ".join(sorted(archives.keys())) or "none",
                ))
            interpreters = _check_interpreters(name, fam, prefix, tag, archives)
            for role in tag.tools.keys():
                if role not in fam.tools:
                    fail("cc: compiler '{}' sets unknown tool '{}'; the '{}' family knows: {}".format(
                        name,
                        role,
                        tag.family,
                        ", ".join(sorted(fam.tools.keys())),
                    ))
            compilers[name] = struct(
                archive = archive,
                family = tag.family,
                tools = tag.tools,
                env = tag.env,
                python = interpreters["python"],
                node = interpreters["node"],
            )
    return compilers

# The target attributes that only make sense with GNU-style flags.
_NOT_FOR_MSVC = [
    "freestanding",
    "gcc_install_dir",
    "include_dirs",
    "lib_dirs",
    "sysroot",
]

def _check_msvc_target(name, family, tag):
    """Rejects a target its MSVC family cannot build for, or with attributes it does not support."""
    if not msvc_arch(tag.triple):
        fail("cc: target '{}': the '{}' family builds for x86_64-pc-windows-msvc and aarch64-pc-windows-msvc, not for '{}'".format(name, family, tag.triple))
    unsupported = [attribute for attribute in _NOT_FOR_MSVC if getattr(tag, attribute)]
    if unsupported:
        fail("cc: target '{}' sets {}, which the '{}' family does not support".format(name, " and ".join(unsupported), family))

# emcc brings its own sysroot and links its own runtime.
_NOT_FOR_EMSCRIPTEN = ["freestanding", "sysroot"]

def _check_emscripten_target(name, tag):
    if tag.triple not in ("wasm32-unknown-emscripten", "wasm64-unknown-emscripten"):
        fail("cc: target '{}': the 'emscripten' family builds for wasm32-unknown-emscripten and wasm64-unknown-emscripten, not for '{}'".format(name, tag.triple))
    unsupported = [attribute for attribute in _NOT_FOR_EMSCRIPTEN if getattr(tag, attribute)]
    if unsupported:
        fail("cc: target '{}' sets {}, which the 'emscripten' family does not support".format(name, " and ".join(unsupported)))

def _collect_targets(modules, archives, compilers):
    targets = {}
    for mod in modules:
        prefix = _qualifier(mod)
        for tag in mod.tags.target:
            _check_name("target", tag.name)
            name = prefix + tag.name
            if name in targets:
                fail("cc: target '{}' is declared twice".format(name))
            if name == "any":
                fail("cc: target 'any' would collide with the hub's default target constraint value '@cc_toolchains//:target_any'; name it differently")
            compiler = prefix + tag.compiler
            if compiler not in compilers:
                fail("cc: target '{}' references unknown compiler '{}'; declared compilers: {}".format(
                    name,
                    compiler,
                    ", ".join(sorted(compilers.keys())) or "none",
                ))
            sysroot = prefix + tag.sysroot if tag.sysroot else ""
            if sysroot and sysroot not in archives:
                fail("cc: target '{}' has unknown sysroot '{}'; declared archives: {}".format(
                    name,
                    sysroot,
                    _declared_archives(archives),
                ))
            fam = FAMILIES[compilers[compiler].family]
            if getattr(fam, "msvc", False):
                _check_msvc_target(name, compilers[compiler].family, tag)
            if compilers[compiler].family == "emscripten":
                _check_emscripten_target(name, tag)
            if family_needs_prefix(fam) and not getattr(fam, "microsoft_compiler", False):
                # A prefixed family names its tools after the target; the
                # triple is the prefix when none is declared explicitly.
                tool_prefix = tag.tool_prefix or tag.triple + "-"
            elif tag.tool_prefix:
                fail("cc: target '{}' sets tool_prefix but the family '{}' of its compiler does not name its tools with a prefix".format(
                    name,
                    compilers[compiler].family,
                ))
            else:
                # Microsoft's tools are in a directory per target CPU.
                tool_prefix = msvc_arch(tag.triple) if family_needs_prefix(fam) else ""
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
                    name,
                    compilers[compiler].family,
                ))
            targets[name] = struct(
                compiler = compiler,
                compiler_family = compilers[compiler].family,
                triple = tag.triple,
                target_compatible_with = tag.target_compatible_with,
                sysroot = sysroot,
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

def _archive_tool_attrs(archive_name, host, compilers, targets):
    """Computes the tool and launcher attributes the archive repo of one host needs.

    Returns (tools, launchers, subcommands, launcher_env, launcher_preambles,
    script_launchers, files):
    the tool binaries to export (`tools`: role -> the paths, one per distinct
    target prefix for a prefixed family), and — for every compiler of this
    archive whose family runs a subcommand — the launcher script to write,
    the subcommand it passes, the environment lines it sets and the extra
    shell it runs before the exec line. A Windows archive gets no scripts:
    the hub builds native launchers for it (`zig_launcher`). The last two are
    the launchers of a family's Python scripts and the files it adds to the archive.
    """
    tools = {}
    launchers = {}
    subcommands = {}
    launcher_env = {}
    launcher_preambles = {}
    script_launchers = {}
    files = {}
    for cname in sorted(compilers.keys()):
        c = compilers[cname]
        for role, archive, program in [("node", c.node, "bin/node"), ("python", c.python, "bin/python3")]:
            if archive == archive_name:
                tools[role] = [program]
        if c.archive != archive_name:
            continue
        fam = FAMILIES[c.family]
        files.update(getattr(fam, "files", {}))
        for role in getattr(fam, "script_roles", []):
            launcher = "{}-{}".format(cname, role)
            script_launchers[launcher] = c.tools.get(role, fam.tools[role])
            launcher_env[launcher] = "\n".join(fam.launcher_env)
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
                    path = host_executable(c.tools.get(role, fam.tools[role]).format(prefix = prefix), host)
                    if path not in paths:
                        paths.append(path)
        else:
            for role in sorted(fam.tools):
                paths = tools.setdefault(role, [])
                path = host_executable(c.tools.get(role, fam.tools[role]), host)
                if path not in paths:
                    paths.append(path)
                subcommand = fam.subcommands.get(role, "")
                if subcommand and not is_windows_host(host):
                    script = "{}-{}".format(cname, role)
                    launchers[script] = path
                    subcommands[script] = subcommand
                    launcher_env[script] = "\n".join(fam.launcher_env)
                    launcher_preambles[script] = fam.launcher_preambles.get(role, "")
    return tools, launchers, subcommands, launcher_env, launcher_preambles, script_launchers, files

def _archive_aliases(archive_name, host, compilers):
    """Returns the `aliases` of the archive repo of one host, from the families of its compilers."""
    return {
        host_executable(alias, host): host_executable(program, host)
        for c in compilers.values()
        if c.archive == archive_name
        for alias, program in getattr(FAMILIES[c.family], "aliases", {}).items()
    }

def _cc_impl(module_ctx):
    modules = module_ctx.modules

    # An excluded module's tags are skipped before validation, as if it declared none.
    excluded = _collect_excluded(modules)
    modules = [mod for mod in modules if mod.name not in excluded]

    archives = _collect_archives(modules)
    compilers = _collect_compilers(modules, archives)
    targets = _collect_targets(modules, archives, compilers)

    for aname in sorted(archives.keys()):
        for host in sorted(archives[aname].keys()):
            tools, launchers, subcommands, launcher_env, launcher_preambles, script_launchers, files = _archive_tool_attrs(aname, host, compilers, targets)
            tag = archives[aname][host]
            cc_archive(
                name = "cc_archive_{}{}".format(aname, host_repo_suffix(host)),
                urls = tag.urls,
                sha256 = tag.sha256,
                strip_prefix = tag.strip_prefix,
                type = tag.type,
                keep = tag.keep,
                aliases = _archive_aliases(aname, host, compilers),
                tools = tools,
                launchers = launchers,
                subcommands = subcommands,
                launcher_env = launcher_env,
                launcher_preambles = launcher_preambles,
                script_launchers = script_launchers,
                files = files,
            )

    if [c for c in compilers.values() if c.archive == MSVC_COMPILER_ARCHIVE]:
        # The hub sees the compiler as one more archive with a variant for each host.
        archives[MSVC_COMPILER_ARCHIVE] = {host: None for host in MSVC_COMPILER_HOSTS}
        archs = sorted({t.tool_prefix: True for t in targets.values() if compilers[t.compiler].archive == MSVC_COMPILER_ARCHIVE})
        for host in MSVC_COMPILER_HOSTS:
            tools = _archive_tool_attrs(MSVC_COMPILER_ARCHIVE, host, compilers, targets)[0]
            cc_msvc_compiler(
                name = "cc_archive_{}{}".format(MSVC_COMPILER_ARCHIVE, host_repo_suffix(host)),
                archs = archs,
                host = host,
                tools = {path: True for paths in tools.values() for path in paths}.keys(),
            )

    cc_msvc(
        name = "cc_msvc",
        build_file_content = msvc_build_file(),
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
        "exclude_module": _exclude_module,
        "target": _target,
    },
    doc = "Declare compiler archives and targets — from the root module or any non-root module (a non-root module's names are scoped `<module>__<name>`, and the root may drop a module's tags with `cc.exclude_module`); use_repo(cc, \"cc_toolchains\") and register_toolchains(\"@cc_toolchains//:all\").",
)
