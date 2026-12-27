"""The hub repository `@cc_toolchains`: rule-based toolchains for every (target, host).

`hub_build_file` renders the whole `BUILD` file of the hub from the validated
tag model of the `cc` extension. Target and compiler names arrive already
module-scoped (`<module>__<name>` for a non-root module's tags, bare for the
root's), so the hub needs no knowledge of modules:

- one `cc_tool` per (compiler, host, tool role) — per (target, host, tool
  role) for a family whose tool paths carry a `{prefix}` placeholder (the
  gcc family names its tools after the target) — whose `src` lives in the
  archive repository of that host variant — toolchain resolution picks the
  host, so only the matching archive is ever fetched;
- one `zig_launcher` per tool role of a zig compiler on a Windows host, which
  cannot start the `sh` launchers of the archive repository;
- one `cc_tool_map` per (compiler, host), or per (target, host) for such a
  prefixed family;
- per-target `cc_args` that are pure strings: the `-target` triple,
  freestanding linking, and the user's `copts`, `cxxopts` and `linkopts`;
- the family's default args, one `cc_args` per (compiler, host), and the
  family's static C++ runtime flags per (target, host);
- per-(target, host) `cc_args` that point into a host's archive: archive
  relative include and library directories, and the `--sysroot` when the
  target declares a sysroot; clang's `--gcc-install-dir` and a `--sysroot`
  pointing inside the sysroot archive (`sysroot_dir`) when the target names
  them;
- shared `cc_args` for the compilation modes (`fastbuild` gets no extra
  flags, `dbg` gets `-g -O0`, `opt` gets `-O2 -DNDEBUG
  -ffunction-sections -fdata-sections` and `--gc-sections` at link), selected
  on `--compilation_mode`;
- a per-(target, host) `cc_args` that carries the headers and runtimes of a
  MinGW-w64 target, for an archive that keeps them per architecture;
- for a family that targets the MSVC ABI, none of the GNU-style args above but
  the ones of the `@cc_msvc` repository (`msvc.bzl`);
- for a family whose tools are Python scripts (emscripten), per (compiler,
  host): the environment that names the `python` and `node` archives, the
  sysroot inside the compiler's archive, and the link args of each mode;
- shared `cc_artifact_name_pattern`s for the targets whose system names linked
  files its own way (`.exe` and `.dll` on Windows);
- a `cc_toolchain` and a `toolchain()` per (target, host), with
  `exec_compatible_with` from the host and `target_compatible_with` from the
  target;
- per-target selection machinery: a `constraint_setting` `target` with a
  `constraint_value` per `cc.target` (`target_<name>`, plus the
  `default_constraint_value` `target_any` for platforms that name no
  target), a `platform()` named after each `cc.target` (its
  `target_compatible_with` and its `target_<name>` value),
  `config_setting`s on the `@bazel_cc_hermetic//cc:toolchain` string flag
  (one for the empty value — matched only by platforms that name no target
  value — one per target, and one per target on the target's constraint
  value, combined per target into a `selects.config_setting_group` of
  `match_any`), and a `targets.bzl` exporting the known target names.
- per-target `objcopy_<target>` aliases: the host's `cc_tool` for the
  objcopy role, selected by the exec constraints of the host, for the rules
  that run the target toolchain's own objcopy (rules outside this module,
  e.g. the image formats of `bazel_arduino_framework`).

The static C++ runtime is the family's business: the zig family links its
libc++ statically by itself, and the clang and gcc families render their
`static_cxx_flags` for a target that asks for it.

All targets are emitted in sorted order so the generated file is stable.
"""

load("//cc/private:artifacts.bzl", "artifact_name_patterns")
load("//cc/private:families.bzl", "FAMILIES", "family_needs_prefix")
load("//cc/private:hosts.bzl", "HOSTS", "HOST_EXEC_COMPATIBLE_WITH", "host_executable", "host_repo_suffix", "is_windows_host")
load("//cc/private:mingw.bzl", "mingw_arch", "mingw_files_target")
load("//cc/private:msvc.bzl", "msvc_toolchain_attrs")

visibility(["//cc:__subpackages__"])

_COMPILE = "@rules_cc//cc/toolchains/actions:compile_actions"
_C_COMPILE = "@rules_cc//cc/toolchains/actions:c_compile"
_CPP_COMPILE = "@rules_cc//cc/toolchains/actions:cpp_compile_actions"
_ASSEMBLY = "@rules_cc//cc/toolchains/actions:assembly_actions"
_LINK = "@rules_cc//cc/toolchains/actions:link_actions"
_AR = "@rules_cc//cc/toolchains/actions:ar_actions"
_OBJCOPY = "@rules_cc//cc/toolchains/actions:objcopy_embed_data"
_STRIP = "@rules_cc//cc/toolchains/actions:strip"

# The actions each tool role serves. Roles come from the family tables
# (`cc`, `cxx`, `ar`). The sets are kept disjoint: the C compiler takes the
# single `c_compile` action and the assembly actions, the C++ compiler takes
# the cpp compile set (C++ compile, header parsing, modules, LTO backend) and
# the link actions. A family that lacks a role simply never maps its actions
# (Bazel fails only if such an action is actually run) — except that the C++
# compiler links for a family without a `link` role.
_ROLE_ACTIONS = {
    "ar": [_AR],
    "cc": [_ASSEMBLY, _C_COMPILE],
    "cxx": [_CPP_COMPILE],
    "link": [_LINK],
    "objcopy": [_OBJCOPY],
    "strip": [_STRIP],
}

# The feature set that replaces Bazel's legacy action-config features with the
# rule-based args: compile and link flags, PIC and force-PIC, static libgcc,
# sysroot handling, libraries to link, and so on.
_REPLACE_LEGACY_FEATURE = "@rules_cc//cc/toolchains/args:experimental_replace_legacy_action_config_features"

def _labels(labels):
    """Renders a list of label strings as a Starlark list literal."""
    return "[" + ", ".join(["\"%s\"" % l for l in labels]) + "]"

def _tool_lines(cname, tname, host, repo, fam, tools, env, prefix):
    """Renders one `cc_tool` per tool role of a compiler on one host.

    A family whose tool paths carry a `{prefix}` placeholder (the gcc
    family) resolves its tools per target — the prefix is the target's
    `tool_prefix` — so its `cc_tool`s are named after `tname`; the other
    families resolve theirs once per compiler and share them (`tname` is
    empty). The paths — the compiler's `tools` overrides or the family
    defaults — are formatted with `prefix`, which is empty for a family
    without the placeholder.
    """
    owner = tname or cname
    hostsuffix = host_repo_suffix(host)
    lines = []
    for role in sorted(fam.tools):
        binary = host_executable(tools.get(role, fam.tools[role]).format(prefix = prefix), host)
        if fam.subcommands.get(role, "") and is_windows_host(host):
            # A Windows host cannot start the archive repo's `sh` launchers:
            # the hub builds a native one with the archive's own binary, on
            # the host the binary runs on.
            src = ":launcher_%s_%s_%s" % (owner, hostsuffix, role)
            lines.append("zig_launcher(")
            lines.append("    name = \"%s\"," % src[1:])
            lines.append("    compiler = \"@%s//:%s\"," % (repo, binary))
            lines.append("    compiler_files = [\"@%s//:compiler_files\"]," % repo)
            lines.append("    exec_compatible_with = %s," % _labels(HOST_EXEC_COMPATIBLE_WITH[host]))
            lines.append("    role = \"%s\"," % role)
            lines.append("    tags = [\"manual\"],")
            lines.append("    tool = \"@%s//:%s\"," % (repo, binary))
            lines.append(")")
            lines.append("")
        elif fam.subcommands.get(role, ""):
            # The family runs a subcommand: the tool is the launcher the
            # archive repo wrote for it. Launchers are named after the
            # compiler, never the target.
            src = "@%s//:%s-%s" % (repo, cname, role)
        elif role in getattr(fam, "script_roles", []):
            src = "@%s//:%s-%s" % (repo, cname, role)
        else:
            # The tool is the binary itself.
            src = "@%s//:%s" % (repo, binary)
        if family_needs_prefix(fam):
            # A gcc toolchain keeps its headers under its target directory —
            # the C++ headers in <triple>/include, the libc ones in the
            # sysroot it carries (<triple>/sysroot) and finds relative to its
            # own install — so the tool runs with the whole archive as its
            # data and the archive root as its include allowlist.
            data = ["@%s//:all_files" % repo]
            allowlist = ["@%s//:root" % repo]
        elif role in getattr(fam, "script_roles", []):
            # The script's program and its sysroot are outside bin/ and lib/.
            data = ["@%s//:all_files" % repo]
            allowlist = ["@%s//:root" % repo]
        else:
            data = ["@%s//:compiler_files" % repo]
            allowlist = ["@%s//:toolchain_root" % repo]
        lines.append("cc_tool(")
        lines.append("    name = \"tool_%s_%s_%s\"," % (owner, hostsuffix, role))
        lines.append("    src = \"%s\"," % src)
        lines.append("    data = %s," % repr(data))
        lines.append("    allowlist_include_directories = %s," % repr(allowlist))
        if env:
            lines.append("    env = %s," % repr(env))
        lines.append("    tags = [\"manual\"],")
        lines.append(")")
        lines.append("")
    return lines

def _tool_map_lines(owner, hostsuffix, fam):
    """Renders the `cc_tool_map` of one compiler or target on one host."""
    lines = ["cc_tool_map("]
    lines.append("    name = \"tools_%s_%s\"," % (owner, hostsuffix))
    lines.append("    tools = {")
    for role in sorted(fam.tools):
        actions = _ROLE_ACTIONS[role]
        if role == "cxx" and "link" not in fam.tools:
            actions = actions + _ROLE_ACTIONS["link"]
        for action in actions:
            lines.append("        \"%s\": \":tool_%s_%s_%s\"," % (action, owner, hostsuffix, role))
    lines.append("    },")
    lines.append(")")
    lines.append("")
    return lines

def _cc_args_lines(name, actions, args_attrs):
    """Renders one `cc_args`; `args_attrs` holds the already-rendered attribute lines."""
    lines = ["cc_args("]
    lines.append("    name = \"%s\"," % name)
    lines.append("    actions = %s," % _labels(actions))
    lines.extend(args_attrs)
    lines.append(")")
    lines.append("")
    return lines

# The placeholder an `cc.compiler` env value may use to name the archive it
# belongs to. A plain env value is a static string, and the archive's
# execroot-relative path is a generated repository name (`external/<module>++cc+cc_archive_…`)
# that no example may hardcode. An env value carrying `{archive_root}` is
# therefore rendered as a `cc_args` whose `env` substitutes a directory label
# (the archive repo's root) at analysis time — the same mechanism the
# `--sysroot` args use — and the path stays a label in the generated file.
_ARCHIVE_ROOT_PLACEHOLDER = "{archive_root}"

def _split_compiler_env(env):
    """Splits a compiler's `env` into static values and `{archive_root}` values.

    Returns (static, dynamic): the values without the placeholder stay a
    `cc_tool` env; the values with it become `cc_args` with a format
    substitution. Inert for compilers that use neither.
    """
    static = {}
    dynamic = {}
    for k, v in env.items():
        if _ARCHIVE_ROOT_PLACEHOLDER in v:
            dynamic[k] = v.replace(_ARCHIVE_ROOT_PLACEHOLDER, "{dir}")
        else:
            static[k] = v
    return static, dynamic

def _compiler_env_args_lines(cname, hostsuffix, repo, dynamic_env):
    """Renders the `cc_args` that set a compiler's `{archive_root}` env values.

    One per (compiler, host): every toolchain whose target compiles with
    that compiler adds it to its args, so the env reaches every action of
    every tool of the compiler on that host.
    """
    if not dynamic_env:
        return []
    return _cc_args_lines("compiler_env_%s%s" % (cname, hostsuffix), [_COMPILE, _LINK], [
        "    args = [],",
        "    env = %s," % repr(dynamic_env),
        "    format = {\"dir\": \"@%s//:root\"}," % repo,
        "    data = [\"@%s//:root\"]," % repo,
    ])

def _family_args_lines(cname, hostsuffix, fam):
    """Renders the family's default args, per (compiler, host).

    The `args` field covers every compile, assemble and link action; the
    `link_args` field is link-only. Both are optional: a family without the
    field simply renders none.
    """
    lines = []
    args = getattr(fam, "args", [])
    if args:
        lines.extend(_cc_args_lines("family_args_%s%s" % (cname, hostsuffix), [_COMPILE, _LINK], [
            "    args = %s," % repr(args),
        ]))
    link_args = getattr(fam, "link_args", [])
    if link_args:
        lines.extend(_cc_args_lines("family_link_args_%s%s" % (cname, hostsuffix), [_LINK], [
            "    args = %s," % repr(link_args),
        ]))
    return lines

def _script_family_args_lines(cname, hostsuffix, repo, host, fam, c, archives):
    """Renders the `cc_args` of a family whose tools are scripts, per (compiler, host).

    The launchers find the interpreters of the `python` and `node` archives in the environment. The paths
    are labels here, so no repository name is written into a launcher.
    """
    if not getattr(fam, "script_roles", []):
        return []
    lines = []
    for attribute, program in [("python", "bin/python3"), ("node", "bin/node")]:
        interpreter_repo = _archive_repo_label("compiler '%s' %s" % (cname, attribute), getattr(c, attribute), host, archives)
        lines.extend(_cc_args_lines("%s_%s%s" % (attribute, cname, hostsuffix), [_COMPILE, _LINK], [
            "    args = [],",
            "    env = {\"CC_%s\": \"{dir}/%s\"}," % (attribute.upper(), program),
            "    format = {\"dir\": \"@%s//:root\"}," % interpreter_repo,
            "    data = [\"@%s//:root\"]," % interpreter_repo,
        ]))
    lines.extend([
        "subdirectory(",
        "    name = \"archive_sysroot_dir_%s%s\"," % (cname, hostsuffix),
        "    parent = \"@%s//:root\"," % repo,
        "    path = \"%s\"," % fam.archive_sysroot,
        ")",
        "",
        "cc_sysroot(",
        "    name = \"archive_sysroot_%s%s\"," % (cname, hostsuffix),
        "    sysroot = \":archive_sysroot_dir_%s%s\"," % (cname, hostsuffix),
        ")",
        "",
    ])
    lines.extend(_cc_args_lines("family_mode_link_args_%s%s" % (cname, hostsuffix), [_LINK], [
        "    args = select({",
    ] + [
        "        \":mode_%s\": %s," % (mode, repr(fam.mode_link_args[mode]))
        for mode in sorted(fam.mode_link_args)
    ] + [
        "        \"//conditions:default\": [],",
        "    }),",
    ]))
    return lines

def _script_family_args(cname, hostsuffix, fam):
    """The labels of the args `_script_family_args_lines` renders."""
    if not getattr(fam, "script_roles", []):
        return []
    return [
        ":%s_%s%s" % (name, cname, hostsuffix)
        for name in ("python", "node", "archive_sysroot", "family_mode_link_args")
    ]

def _static_cxx_args_lines(tname, hostsuffix, fam, t):
    """Renders the static C++ runtime link flags of one (target, host).

    The flags are the family's `static_cxx_flags` (empty for a family that
    links the C++ runtime statically by itself, like zig). Freestanding
    targets link nothing by default (`-nostdlib`), so they get no runtime
    flags either.
    """
    flags = getattr(fam, "static_cxx_flags", [])
    if not t.static_cxx_runtime or t.freestanding or not flags:
        return []
    return _cc_args_lines("static_cxx_%s%s" % (tname, hostsuffix), [_LINK], [
        "    args = %s," % repr(flags),
    ])

def _mingw_args_lines(tname, hostsuffix, repo, fam, t):
    """Renders the `cc_args` that make a MinGW-w64 target's headers and runtimes inputs of its actions.

    clang finds the directory by itself, from the triple, so there is no flag to pass. A prefixed family
    (gcc) already runs with its whole archive.
    """
    arch = mingw_arch(t.triple)
    if not arch or family_needs_prefix(fam):
        return []
    return _cc_args_lines("mingw_files_%s%s" % (tname, hostsuffix), [_COMPILE, _LINK], [
        "    data = [\"@%s//:%s\"]," % (repo, mingw_files_target(arch)),
    ])

def _plain_target_args_lines(tname, t):
    """Renders the per-target `cc_args` that are pure strings."""
    lines = []

    # `-target <triple>` is how the clang and zig families select the target.
    # A prefixed family (gcc) needs no triple flag: its driver is named after
    # the target (`x86_64-linux-gcc`), which is the selection itself.
    # The linker of an MSVC family runs without a driver and takes no triple.
    fam = FAMILIES[t.compiler_family]
    if not family_needs_prefix(fam):
        actions = [_COMPILE] if getattr(fam, "msvc", False) else [_COMPILE, _LINK]
        lines.extend(_cc_args_lines("target_args_%s" % tname, actions, [
            "    args = [\"-target\", \"%s\"]," % t.triple,
        ]))

    if t.freestanding:
        # No startfiles and no default libraries for freestanding targets
        # (wasm32-freestanding and friends); the sanitizer runtime is one of
        # the default libraries, so it is switched off at compile time too.
        lines.extend(_cc_args_lines("freestanding_%s" % tname, [_COMPILE, _LINK], [
            "    args = [\"-nostdlib\", \"-fno-sanitize=undefined\"],",
        ]))

    if t.copts:
        lines.extend(_cc_args_lines("copts_%s" % tname, [_COMPILE], [
            "    args = %s," % repr(t.copts),
        ]))

    if t.cxxopts:
        lines.extend(_cc_args_lines("cxxopts_%s" % tname, [_CPP_COMPILE], [
            "    args = %s," % repr(t.cxxopts),
        ]))

    if t.linkopts:
        lines.extend(_cc_args_lines("linkopts_%s" % tname, [_LINK], [
            "    args = %s," % repr(t.linkopts),
        ]))

    return lines

def _dir_args_lines(tname, hostsuffix, repo, t, sysroot_repo):
    """Renders the per-(target, host) `cc_args` that point into a host's archive.

    `include_dirs` and `lib_dirs` resolve against the compiler's archive;
    `sysroot_include_dirs`, `sysroot_lib_dirs` and `sysroot_framework_dirs`
    against the target's sysroot archive (`sysroot_repo`, rendered by
    `_sysroot_repo_label`).
    """
    lines = []

    for i, d in enumerate(t.include_dirs):
        sub = "include_%s%s_%d" % (tname, hostsuffix, i)
        lines.append("subdirectory(")
        lines.append("    name = \"%s\"," % sub)
        lines.append("    parent = \"@%s//:root\"," % repo)
        lines.append("    path = \"%s\"," % d)
        lines.append(")")
        lines.append("")
        lines.extend(_cc_args_lines(
            "include_args_%s%s_%d" % (tname, hostsuffix, i),
            [_COMPILE],
            [
                "    args = [\"-isystem\", \"{dir}\"],",
                "    format = {\"dir\": \":%s\"}," % sub,
                "    data = [\":%s\"]," % sub,
                "    allowlist_include_directories = [\":%s\"]," % sub,
            ],
        ))

    for i, d in enumerate(t.lib_dirs):
        sub = "libdir_%s%s_%d" % (tname, hostsuffix, i)
        lines.append("subdirectory(")
        lines.append("    name = \"%s\"," % sub)
        lines.append("    parent = \"@%s//:root\"," % repo)
        lines.append("    path = \"%s\"," % d)
        lines.append(")")
        lines.append("")
        lines.extend(_cc_args_lines(
            "lib_dir_args_%s%s_%d" % (tname, hostsuffix, i),
            [_LINK],
            [
                "    args = [\"-L{dir}\"],",
                "    format = {\"dir\": \":%s\"}," % sub,
                "    data = [\":%s\"]," % sub,
            ],
        ))

    if sysroot_repo:
        for i, d in enumerate(t.sysroot_include_dirs):
            sub = "sysroot_include_%s%s_%d" % (tname, hostsuffix, i)
            lines.append("subdirectory(")
            lines.append("    name = \"%s\"," % sub)
            lines.append("    parent = \"@%s//:root\"," % sysroot_repo)
            lines.append("    path = \"%s\"," % d)
            lines.append(")")
            lines.append("")
            lines.extend(_cc_args_lines(
                "sysroot_include_args_%s%s_%d" % (tname, hostsuffix, i),
                [_COMPILE],
                [
                    "    args = [\"-isystem\", \"{dir}\"],",
                    "    format = {\"dir\": \":%s\"}," % sub,
                    "    data = [\":%s\"]," % sub,
                    "    allowlist_include_directories = [\":%s\"]," % sub,
                ],
            ))

        for i, d in enumerate(t.sysroot_lib_dirs):
            sub = "sysroot_libdir_%s%s_%d" % (tname, hostsuffix, i)
            lines.append("subdirectory(")
            lines.append("    name = \"%s\"," % sub)
            lines.append("    parent = \"@%s//:root\"," % sysroot_repo)
            lines.append("    path = \"%s\"," % d)
            lines.append(")")
            lines.append("")
            lines.extend(_cc_args_lines(
                "sysroot_lib_dir_args_%s%s_%d" % (tname, hostsuffix, i),
                [_LINK],
                [
                    "    args = [\"-L{dir}\"],",
                    "    format = {\"dir\": \":%s\"}," % sub,
                    "    data = [\":%s\"]," % sub,
                ],
            ))

        for i, d in enumerate(t.sysroot_framework_dirs):
            sub = "sysroot_framework_%s%s_%d" % (tname, hostsuffix, i)
            lines.append("subdirectory(")
            lines.append("    name = \"%s\"," % sub)
            lines.append("    parent = \"@%s//:root\"," % sysroot_repo)
            lines.append("    path = \"%s\"," % d)
            lines.append(")")
            lines.append("")
            lines.extend(_cc_args_lines(
                "sysroot_framework_include_args_%s%s_%d" % (tname, hostsuffix, i),
                [_COMPILE],
                [
                    "    args = [\"-iframework\", \"{dir}\"],",
                    "    format = {\"dir\": \":%s\"}," % sub,
                    "    data = [\":%s\"]," % sub,
                    "    allowlist_include_directories = [\":%s\"]," % sub,
                ],
            ))
            lines.extend(_cc_args_lines(
                "sysroot_framework_link_args_%s%s_%d" % (tname, hostsuffix, i),
                [_LINK],
                [
                    "    args = [\"-F{dir}\"],",
                    "    format = {\"dir\": \":%s\"}," % sub,
                    "    data = [\":%s\"]," % sub,
                ],
            ))

    return lines

def _gcc_install_args_lines(tname, hostsuffix, sysroot_repo, t):
    """Renders clang's `--gcc-install-dir` of one (target, host).

    The directory is relative to the root of the sysroot archive: a gcc
    toolchain archive carries the gcc install whose runtime a static C++
    link needs (crt objects, libgcc) next to the glibc sysroot. The flag
    makes clang's driver resolve that install from the archive instead of
    scanning the host.
    """
    if not t.gcc_install_dir:
        return []
    sub = "gcc_install_%s%s" % (tname, hostsuffix)
    lines = ["subdirectory("]
    lines.append("    name = \"%s\"," % sub)
    lines.append("    parent = \"@%s//:root\"," % sysroot_repo)
    lines.append("    path = \"%s\"," % t.gcc_install_dir)
    lines.append(")")
    lines.append("")
    lines.extend(_cc_args_lines(
        "gcc_install_args_%s%s" % (tname, hostsuffix),
        [_COMPILE, _LINK],
        [
            "    args = [\"--gcc-install-dir={dir}\"],",
            "    format = {\"dir\": \":%s\"}," % sub,
            "    data = [\":%s\"]," % sub,
        ],
    ))
    return lines

def _sysroot_repo_label(sysroot_name, host, archives):
    """Returns the `@cc_archive_...` label of the sysroot variant for `host`."""
    return _archive_repo_label("target sysroot", sysroot_name, host, archives)

def _archive_repo_label(what, archive_name, host, archives):
    """Returns the `@cc_archive_...` label of an archive's variant for `host`.

    `what` names the archive's role in the error message. A sysroot is data, not a tool: an archive declared for the compiler's
    host is used directly, otherwise the archive's any-host variant is. A
    archive that covers neither fails with a clear message instead of
    rendering a repository reference that cannot load.
    """
    variants = archives[archive_name]
    if host in variants:
        suffix = host_repo_suffix(host)
    elif "" in variants:
        suffix = host_repo_suffix("")
    else:
        fail("cc: {} '{}' has no variant for host '{}' and no any-host variant; declared hosts: {}".format(
            what,
            archive_name,
            host or "any host",
            ", ".join(sorted(variants.keys())) or "none",
        ))
    return "cc_archive_%s%s" % (archive_name, suffix)

def _artifact_name_pattern_lines(targets):
    """Renders the `cc_artifact_name_pattern`s the targets use, each one once."""
    patterns = {}
    for t in targets.values():
        for pattern in artifact_name_patterns(t.target_compatible_with):
            patterns[pattern.name] = pattern
    lines = []
    for name in sorted(patterns.keys()):
        pattern = patterns[name]
        lines.append("cc_artifact_name_pattern(")
        lines.append("    name = \"%s\"," % name)
        lines.append("    category = \"%s\"," % pattern.category)
        lines.append("    extension = \"%s\"," % pattern.extension)
        lines.append("    prefix = \"%s\"," % pattern.prefix)
        lines.append(")")
        lines.append("")
    return lines

def _toolchain_lines(tname, t, host, hostsuffix, repo, fam, archives, tool_owner, c):
    """Renders the `cc_toolchain` and `toolchain()` of one (target, host).

    `tool_owner` names the tool map to use: the target for a prefixed
    family (its tools are per target), the compiler otherwise.
    """
    tc = tname + hostsuffix
    args = [] if getattr(fam, "msvc", False) else [
        ":mode_args",
        ":mode_link_args",
    ]
    if not family_needs_prefix(fam):
        args.append(":target_args_%s" % tname)
    if getattr(fam, "args", []):
        args.append(":family_args_%s%s" % (t.compiler, hostsuffix))
    if getattr(fam, "link_args", []):
        args.append(":family_link_args_%s%s" % (t.compiler, hostsuffix))
    args.extend(_script_family_args(t.compiler, hostsuffix, fam))
    has_archive_root_env = False
    for v in c.env.values():
        if _ARCHIVE_ROOT_PLACEHOLDER in v:
            has_archive_root_env = True
    if has_archive_root_env:
        # The compiler's env names the archive with `{archive_root}`; the
        # cc_args that set it are per (compiler, host) and shared by every
        # target of the compiler.
        args.append(":compiler_env_%s%s" % (t.compiler, hostsuffix))
    if _static_cxx_args_lines(tname, hostsuffix, fam, t):
        args.append(":static_cxx_%s%s" % (tname, hostsuffix))
    if _mingw_args_lines(tname, hostsuffix, repo, fam, t):
        args.append(":mingw_files_%s%s" % (tname, hostsuffix))
    if t.freestanding:
        args.append(":freestanding_%s" % tname)
    for i in range(len(t.include_dirs)):
        args.append(":include_args_%s%s_%d" % (tname, hostsuffix, i))
    for i in range(len(t.lib_dirs)):
        args.append(":lib_dir_args_%s%s_%d" % (tname, hostsuffix, i))
    for i in range(len(t.sysroot_include_dirs)):
        args.append(":sysroot_include_args_%s%s_%d" % (tname, hostsuffix, i))
    for i in range(len(t.sysroot_lib_dirs)):
        args.append(":sysroot_lib_dir_args_%s%s_%d" % (tname, hostsuffix, i))
    for i in range(len(t.sysroot_framework_dirs)):
        args.append(":sysroot_framework_include_args_%s%s_%d" % (tname, hostsuffix, i))
        args.append(":sysroot_framework_link_args_%s%s_%d" % (tname, hostsuffix, i))
    if t.gcc_install_dir:
        args.append(":gcc_install_args_%s%s" % (tname, hostsuffix))
    if t.copts:
        args.append(":copts_%s" % tname)
    if t.cxxopts:
        args.append(":cxxopts_%s" % tname)
    if t.linkopts:
        args.append(":linkopts_%s" % tname)
    msvc = None
    if getattr(fam, "msvc", False):
        msvc = msvc_toolchain_attrs(t.triple, t.static_cxx_runtime, args, clang = not getattr(fam, "microsoft_compiler", False))
        args = msvc.args

    lines = []
    if t.sysroot:
        # The sysroot is an archive declared with `cc.archive`; its root
        # directory is passed to every compile, assemble and link action.
        # `cc_sysroot` puts the sysroot's files into the data of those
        # actions, so the compiler and linker read the sysroot's headers and
        # libraries hermetically, never the host's.
        #
        # With `sysroot_dir` set, the `--sysroot` points at a directory
        # inside the archive instead of the archive root — a toolchain
        # archive that carries its glibc sysroot as a subdirectory (a
        # crosstool-NG gcc archive) keeps the rest of the tree nameable for
        # `gcc_install_dir` and the sysroot-relative dirs, which stay
        # relative to the archive root.
        sysroot_repo = _sysroot_repo_label(t.sysroot, host, archives)
        if t.sysroot_dir:
            lines.append("subdirectory(")
            lines.append("    name = \"sysroot_dir_%s\"," % tc)
            lines.append("    parent = \"@%s//:root\"," % sysroot_repo)
            lines.append("    path = \"%s\"," % t.sysroot_dir)
            lines.append(")")
            lines.append("")
            lines.append("cc_sysroot(")
            lines.append("    name = \"sysroot_%s\"," % tc)
            lines.append("    sysroot = \":sysroot_dir_%s\"," % tc)
            lines.append(")")
        else:
            lines.append("cc_sysroot(")
            lines.append("    name = \"sysroot_%s\"," % tc)
            lines.append("    sysroot = \"@%s//:root\"," % sysroot_repo)
            lines.append(")")
        lines.append("")
        args.append(":sysroot_%s" % tc)

    lines.append("cc_toolchain(")
    lines.append("    name = \"%s\"," % tc)
    lines.append("    tool_map = \":tools_%s_%s\"," % (tool_owner, hostsuffix))
    lines.append("    args = %s," % _labels(args))
    name_patterns = [":" + p.name for p in artifact_name_patterns(t.target_compatible_with)]
    if msvc:
        name_patterns = name_patterns + msvc.name_patterns
    if name_patterns:
        lines.append("    artifact_name_patterns = %s," % _labels(name_patterns))
    if msvc:
        lines.append("    known_features = %s," % _labels(msvc.features + msvc.dbg_features))
        lines.append("    enabled_features = %s + select({" % _labels(msvc.features))
        lines.append("        \":mode_dbg\": %s," % _labels(msvc.dbg_features))
        lines.append("        \"//conditions:default\": [],")
        lines.append("    }),")

        # Windows limits a command line to 32,767 characters.
        lines.append("    supports_param_files = True,")
    else:
        lines.append("    known_features = [\"%s\"]," % _REPLACE_LEGACY_FEATURE)
        lines.append("    enabled_features = [\"%s\"]," % _REPLACE_LEGACY_FEATURE)
    lines.append("    compiler = \"%s\"," % t.compiler_family)
    lines.append("    target_system_name = \"%s\"," % t.triple)
    lines.append(")")
    lines.append("")
    lines.append("toolchain(")
    lines.append("    name = \"%s_toolchain\"," % tc)
    lines.append("    toolchain = \":%s\"," % tc)
    lines.append("    toolchain_type = \"@bazel_tools//tools/cpp:toolchain_type\",")
    lines.append("    exec_compatible_with = %s," % _labels(HOST_EXEC_COMPATIBLE_WITH.get(host, [])))
    lines.append("    target_compatible_with = %s," % _labels(t.target_compatible_with))
    lines.append("    target_settings = [\":toolchain_match_%s\"]," % tname)
    lines.append(")")
    lines.append("")
    return lines

def _toolchain_selection_lines(targets):
    """Renders the per-target selection machinery of the hub.
    The `@bazel_cc_hermetic//cc:toolchain` string flag picks a toolchain by
    its target's name: a `config_setting` for the empty value (the default,
    every toolchain matches, as before) and one per target (only that
    target's toolchains match), combined per target into a
    `selects.config_setting_group` of `match_any`. Every generated
    `toolchain()` carries its target's group as its `target_settings`, so a
    named target excludes every other toolchain — including ones that match
    the same platform.

    Each target also gets a constraint value of its own on the `target`
    constraint setting (`@cc_toolchains//:target_<name>`). Its `platform()`
    carries the value, and so does a `config_setting` per target that joins
    the same `match_any` group: a build with `--platforms=<the target's
    platform>` resolves that target's toolchains even though the flag is
    empty — two targets with the same cpu and os (esp32 and esp8266) each
    resolve their own. The group's flag-empty clause matches only a platform
    that names no target value at all: the setting's
    `default_constraint_value` (`target_any`) applies to every platform that
    does not carry a `target_<name>` value (the default host platform, a
    custom platform of only cpu/os), so plain builds and custom platforms
    keep matching every toolchain of their platform, as before. A platform
    that names a target value matches only that target's toolchains.
    """
    flag = "@bazel_cc_hermetic//cc:toolchain"
    lines = [
        "constraint_setting(",
        "    name = \"target\",",
        "    default_constraint_value = \":target_any\",",
        ")",
        "",
        "constraint_value(",
        "    name = \"target_any\",",
        "    constraint_setting = \":target\",",
        ")",
        "",
        "config_setting(",
        "    name = \"toolchain_unset\",",
        "    flag_values = {\"%s\": \"\"}," % flag,
        "    constraint_values = [\":target_any\"],",
        ")",
        "",
    ]
    for tname in sorted(targets.keys()):
        lines.extend([
            "constraint_value(",
            "    name = \"target_%s\"," % tname,
            "    constraint_setting = \":target\",",
            ")",
            "",
            "config_setting(",
            "    name = \"platform_target_%s\"," % tname,
            "    constraint_values = [\":target_%s\"]," % tname,
            ")",
            "",
            "config_setting(",
            "    name = \"toolchain_named_%s\"," % tname,
            "    flag_values = {\"%s\": \"%s\"}," % (flag, tname),
            ")",
            "",
            "selects.config_setting_group(",
            "    name = \"toolchain_match_%s\"," % tname,
            "    match_any = [",
            "        \":toolchain_unset\",",
            "        \":toolchain_named_%s\"," % tname,
            "        \":platform_target_%s\"," % tname,
            "    ],",
            ")",
            "",
            "platform(",
            "    name = \"%s\"," % tname,
            "    constraint_values = %s," % _labels(targets[tname].target_compatible_with + [":target_%s" % tname]),
            ")",
            "",
        ])
    return lines

def _host_selection_lines():
    """Renders the `config_setting` per host key of the hub.

    The `objcopy_<target>` aliases select the tool of the host the build
    runs on: a `config_setting` per host key carries the host's exec
    constraints, and the alias's `select` matches the target platform of
    the configuration the alias is resolved in — the host configuration
    the image rules run their actions in. The empty host key (an archive
    variant for any host) matches everything, so it becomes the select's
    `//conditions:default` in the alias, not a `config_setting` of its own.
    """
    lines = []
    for host in HOSTS:
        lines.append("config_setting(")
        lines.append("    name = \"host_%s\"," % host.replace("-", "_"))
        lines.append("    constraint_values = %s," % _labels(HOST_EXEC_COMPATIBLE_WITH[host]))
        lines.append(")")
        lines.append("")
    return lines

def _objcopy_alias_lines(targets, compilers, hosts_of):
    """Renders the per-target `objcopy_<target>` alias of the hub.

    A rule that runs the target toolchain's own objcopy (rules outside this
    module, e.g. the image formats of `bazel_arduino_framework`) cannot spell
    the `cc_tool`'s label at load time: it names the
    host of the compiler's archive (`tool_<owner>_<host>_objcopy`, the
    owner being the target for a prefixed family, the compiler otherwise).
    Each target whose family's tool table carries an `objcopy` role gets an
    alias that selects the right host's tool by the exec constraints. A
    family without the role (zig) gets no alias: its consumer fails with a
    clear message instead of a missing label.
    """
    lines = []
    for tname in sorted(targets.keys()):
        t = targets[tname]
        fam = FAMILIES[t.compiler_family]
        if "objcopy" not in fam.tools:
            continue
        owner = tname if family_needs_prefix(fam) else t.compiler
        conditions = {}
        for host in hosts_of[compilers[t.compiler].archive]:
            if not host:
                # The any-host variant matches every host: the select's default.
                conditions["//conditions:default"] = ":tool_%s_%s_objcopy" % (owner, host_repo_suffix(host))
            else:
                conditions[":host_%s" % host.replace("-", "_")] = ":tool_%s_%s_objcopy" % (owner, host_repo_suffix(host))
        lines.append("alias(")
        lines.append("    name = \"objcopy_%s\"," % tname)
        lines.append("    actual = select({")
        for condition in sorted(conditions.keys()):
            lines.append("        \"%s\": \"%s\"," % (condition, conditions[condition]))
        lines.append("    }),")
        lines.append(")")
        lines.append("")
    return lines

def hub_targets_file(targets):
    """Renders the `targets.bzl` file of the `@cc_toolchains` hub repository.

    Exposes the known `cc.target` names so consumers (and the
    `cc_target_binary`/`cc_target_test` wrappers) can validate a `target`
    name without building anything, plus the compiler family of each target
    and the families whose tool table carries an `objcopy` role (rendered
    from the family tables, so the two cannot drift) — the image formats of
    `bazel_arduino_framework`, outside this module, read both.

    Args:
      targets: target name -> struct with the target tag attributes.

    Returns:
      The targets.bzl file content as a string.
    """
    lines = [
        "\"\"\"The `cc.target` names the `cc` extension of this hub knows.\"\"\"",
        "",
        "TARGETS = [",
    ]
    for name in sorted(targets.keys()):
        lines.append("    \"%s\"," % name)
    lines.append("]")
    lines.append("")
    lines.append("# The compiler family of each target: the family decides which tool")
    lines.append("# roles the target's toolchain serves.")
    lines.append("TARGET_FAMILIES = {")
    for name in sorted(targets.keys()):
        lines.append("    \"%s\": \"%s\"," % (name, targets[name].compiler_family))
    lines.append("}")
    lines.append("")
    lines.append("# The families whose tool table carries an `objcopy` role. Rendered from")
    lines.append("# the family tables, so it cannot drift from them.")
    lines.append("FAMILIES_WITH_OBJCOPY = [")
    for family_name in sorted(FAMILIES.keys()):
        if "objcopy" in FAMILIES[family_name].tools:
            lines.append("    \"%s\"," % family_name)
    lines.append("]")
    return "\n".join(lines) + "\n"

def hub_build_file(archives, compilers, targets):
    """Renders the `BUILD` file of the `@cc_toolchains` hub repository.

    Args:
      archives: archive name -> host -> archive tag attributes.
      compilers: compiler name -> struct(archive, family, tools, env, python, node).
      targets: target name -> struct with the target tag attributes and
        `compiler_family` (the family of its compiler).

    Returns:
      The BUILD file content as a string.
    """
    hosts_of = {}
    for aname in sorted(archives.keys()):
        hosts_of[aname] = sorted(archives[aname].keys())

    lines = [
        "# Generated by bazel_cc_hermetic's cc extension; do not edit.",
        "#",
        "# One registered C++ toolchain per (target, host of its compiler), built",
        "# with the rules_cc rule-based API. Bazel picks the host archive with",
        "# toolchain resolution, so only the archive of the current host downloads.",
        "",
        "load(\"@rules_cc//cc/toolchains:args.bzl\", \"cc_args\")",
        "load(\"@rules_cc//cc/toolchains:artifacts.bzl\", \"cc_artifact_name_pattern\")",
        "load(\"@rules_cc//cc/toolchains:tool.bzl\", \"cc_tool\")",
        "load(\"@rules_cc//cc/toolchains:tool_map.bzl\", \"cc_tool_map\")",
        "load(\"@rules_cc//cc/toolchains:toolchain.bzl\", \"cc_toolchain\")",
        "load(\"@rules_cc//cc/toolchains/args:sysroot.bzl\", \"cc_sysroot\")",
        "load(\"@bazel_cc_hermetic//cc/private:zig_launcher.bzl\", \"zig_launcher\")",
        "load(\"@bazel_skylib//lib:selects.bzl\", \"selects\")",
        "load(\"@bazel_skylib//rules/directory:subdirectory.bzl\", \"subdirectory\")",
        "",
        "package(default_visibility = [\"//visibility:public\"])",
        "",
        "# Compilation modes: fastbuild gets no extra flags, dbg gets -g -O0, and",
        "# opt gets -O2 -DNDEBUG -ffunction-sections -fdata-sections plus",
        "# -Wl,--gc-sections at link.",
        "config_setting(",
        "    name = \"mode_opt\",",
        "    values = {\"compilation_mode\": \"opt\"},",
        ")",
        "",
        "config_setting(",
        "    name = \"mode_dbg\",",
        "    values = {\"compilation_mode\": \"dbg\"},",
        ")",
        "",
        "cc_args(",
        "    name = \"mode_args\",",
        "    actions = [\"%s\"]," % _COMPILE,
        "    args = select({",
        "        \":mode_opt\": [\"-O2\", \"-DNDEBUG\", \"-ffunction-sections\", \"-fdata-sections\"],",
        "        \":mode_dbg\": [\"-g\", \"-O0\"],",
        "        \"//conditions:default\": [],",
        "    }),",
        ")",
        "",
        "cc_args(",
        "    name = \"mode_link_args\",",
        "    actions = [\"%s\"]," % _LINK,
        "    args = select({",
        "        \":mode_opt\": [\"-Wl,--gc-sections\"],",
        "        \"//conditions:default\": [],",
        "    }),",
        ")",
        "",
    ]

    # The toolchain-selection machinery: the per-target platforms and the
    # config settings on the //cc:toolchain flag.
    lines.extend(_toolchain_selection_lines(targets))
    lines.extend(_host_selection_lines())
    lines.extend(_artifact_name_pattern_lines(targets))
    lines.extend(_objcopy_alias_lines(targets, compilers, hosts_of))

    # Per (compiler, host): the family's default args, the compiler's
    # `{archive_root}` env values, and — for a family that resolves its
    # tools once — the tools, shared by every target of that compiler. A
    # prefixed family (its tool paths carry a `{prefix}` placeholder)
    # resolves its tools per target instead, in the loop below.
    for cname in sorted(compilers.keys()):
        c = compilers[cname]
        fam = FAMILIES[c.family]
        for host in hosts_of[c.archive]:
            hostsuffix = host_repo_suffix(host)
            repo = "cc_archive_%s%s" % (c.archive, hostsuffix)
            static_env, dynamic_env = _split_compiler_env(c.env)
            lines.extend(_compiler_env_args_lines(cname, hostsuffix, repo, dynamic_env))
            lines.extend(_family_args_lines(cname, hostsuffix, fam))
            lines.extend(_script_family_args_lines(cname, hostsuffix, repo, host, fam, c, archives))
            if family_needs_prefix(fam):
                continue
            lines.extend(_tool_lines(cname, "", host, repo, fam, c.tools, static_env, ""))
            lines.extend(_tool_map_lines(cname, hostsuffix, fam))

    # Per (target, host): the tools of a prefixed family — the target's
    # `tool_prefix` names them inside the archive.
    for tname in sorted(targets.keys()):
        t = targets[tname]
        c = compilers[t.compiler]
        fam = FAMILIES[c.family]
        if not family_needs_prefix(fam):
            continue
        for host in hosts_of[c.archive]:
            hostsuffix = host_repo_suffix(host)
            repo = "cc_archive_%s%s" % (c.archive, hostsuffix)
            static_env, _ = _split_compiler_env(c.env)
            lines.extend(_tool_lines(t.compiler, tname, host, repo, fam, c.tools, static_env, t.tool_prefix))
            lines.extend(_tool_map_lines(tname, hostsuffix, fam))

    # Per target: the args that are pure strings, independent of the host.
    for tname in sorted(targets.keys()):
        lines.extend(_plain_target_args_lines(tname, targets[tname]))

    # Per (target, host): the archive-relative args, the toolchain and the
    # toolchain() declaration.
    for tname in sorted(targets.keys()):
        t = targets[tname]
        c = compilers[t.compiler]
        for host in hosts_of[c.archive]:
            hostsuffix = host_repo_suffix(host)
            repo = "cc_archive_%s%s" % (c.archive, hostsuffix)
            sysroot_repo = _sysroot_repo_label(t.sysroot, host, archives) if t.sysroot else ""
            lines.extend(_dir_args_lines(tname, hostsuffix, repo, t, sysroot_repo))
            lines.extend(_gcc_install_args_lines(tname, hostsuffix, sysroot_repo, t))
            lines.extend(_static_cxx_args_lines(tname, hostsuffix, FAMILIES[c.family], t))
            lines.extend(_mingw_args_lines(tname, hostsuffix, repo, FAMILIES[c.family], t))
            tool_owner = tname if family_needs_prefix(FAMILIES[c.family]) else t.compiler
            lines.extend(_toolchain_lines(tname, t, host, hostsuffix, repo, FAMILIES[c.family], archives, tool_owner, c))

    return "\n".join(lines)

def _hub_impl(rctx):
    rctx.file("BUILD.bazel", rctx.attr.build_file_content)
    rctx.file("targets.bzl", rctx.attr.targets_file_content)

cc_toolchains_hub = repository_rule(
    implementation = _hub_impl,
    attrs = {
        "build_file_content": attr.string(
            mandatory = True,
            doc = "The rendered BUILD file of the hub.",
        ),
        "targets_file_content": attr.string(
            mandatory = True,
            doc = "The rendered targets.bzl file of the hub (the known cc.target names).",
        ),
    },
    doc = "The hub repository holding the generated rule-based toolchains.",
)
