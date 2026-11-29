#!/usr/bin/env python3
"""The exporter of the Zephyr generator (#cortexm n3).

Reads the configured Zephyr build tree (CMake's compile_commands.json and
ninja's build.ninja) and writes the checked-in export:

- ``zephyr.generated.BUILD`` — the BUILD file installed as the ``@zephyr``
  repository's BUILD: one ``cc_library`` per (archive, compile-flag vector)
  that the final link consumed, in link order, with the per-vector flags and
  the Zephyr-relative include directories; ``alwayslink`` where the link used
  ``--whole-archive``; the objects the links consume directly; and two top
  targets — ``zephyr_pre0`` (the preliminary link, whose image the ISR table
  is generated from) and ``zephyr`` (the final link, which adds the ISR
  table). Every path it emits is repository-relative or a bare
  include-resolved name — no ``external/<repo>`` path is ever written.
- ``generated/`` — the build tree's generated headers, every build-tree
  source the export references, and both links' scripts, with every absolute
  path of the machine that produced them rewritten to a stable placeholder,
  so a regeneration in another directory reproduces the same bytes.
- ``generated/app_flags.bzl`` — the flags of the steps the example's BUILD
  drives around the export: the app's compile flags (``APP_COPTS``, from the
  compile command of the app's ``main.c``), the ISR table's compile flags
  (``ISR_COPTS``) and the ``gen_isr_tables`` invocation (``ISR_GEN_ARGS``).

The generated ISR tables of the configuring build are deliberately NOT
exported: ``gen_isr_tables.py`` bakes the ISR handlers' and arguments'
addresses of the link it read, and those addresses belong to no other link.
"""

import argparse
import json
import os
import re
import shlex
import shutil
import sys

# Flags that name a path of the configuring machine or that Bazel's cc rules
# own. `-I`, `-isystem`, `-include` and `-imacros` are re-emitted mapped; the
# rest is dropped.
_DROP_WITH_VALUE = {"-o", "-c", "-MF", "-MT", "-MQ", "-I", "-isystem", "-include", "-imacros"}
_DROP_FLAGS = {"-MD", "-MMD", "-pipe", "-fdiagnostics-color=always"}
_DROP_PREFIXES = ("--sysroot=", "-fmacro-prefix-map=", "-ffile-prefix-map=")

# Where the generated files' text mentions an absolute path of the producing
# machine (the generators' provenance comments), the stable replacement.
_PLACEHOLDERS = {
    "build": "zephyr-build",
    "zephyr": "zephyr",
    "module": None,  # the module's own name
    "gcc": "arm-gcc",
    "app": "app",
}

# The include libraries the example declares in its module repositories, by
# module name; the exporter references them by label.
_MODULE_INCLUDE_LABELS = {
    "hal_nordic": "@zephyr_hal_nordic//:includes",
    "cmsis_6": "@zephyr_cmsis_6//:includes",
    "cmsis": "@zephyr_cmsis//:includes",
}


def fail(msg):
    print("zephyr_export: " + msg, file=sys.stderr)
    sys.exit(1)


class Mapper:
    """Maps absolute paths of the configuring machine to stable exports.

    The roots are matched by real path (the configure ran through symlinks),
    longest first. A path under a root becomes its root-relative path; the
    generated files' text gets a placeholder for the root instead.
    """

    def __init__(self, build_dir, zephyr_dir, modules, gcc_dir, app_dir,
                 repo_markers):
        self.roots = [
            (os.path.realpath(build_dir), "build", None),
            (os.path.realpath(zephyr_dir), "zephyr", None),
            (os.path.realpath(app_dir), "app", None),
        ]
        for name, d in sorted(modules.items()):
            self.roots.append((os.path.realpath(d), "module", name))
        self.roots.append((os.path.realpath(gcc_dir), "gcc", None))
        self.roots.sort(key=lambda r: -len(r[0]))
        # The repositories' canonical names, as path components: the tools
        # spell the same repository's paths differently in one run (a runfiles
        # path, the execroot's external/ path, a fully resolved one), but the
        # repository's own name is in all of them. Matched first; the real
        # paths above remain the fallback.
        self.markers = repo_markers  # {marker: (kind, name)}

    def map(self, path):
        normal = path.replace(os.sep, "/")
        for marker, (kind, name) in sorted(self.markers.items(),
                                           key=lambda kv: -len(kv[0])):
            idx = normal.find("/" + marker + "/")
            if idx >= 0:
                rel = normal[idx + len(marker) + 2:]
                return (kind, rel, name)
        real = os.path.realpath(path)
        for root, kind, name in self.roots:
            if real == root:
                return (kind, "", name)
            if real.startswith(root + os.sep):
                rel = os.path.relpath(real, root).replace(os.sep, "/")
                return (kind, rel, name)
        # The tools sometimes spell a repository's path through a different
        # materialization of the same pinned content (a content-addressed
        # cache directory with an anonymous name): locate the path inside a
        # root by its longest suffix that exists there.
        parts = normal.split("/")
        # From i=1 on: the suffixes after the first component (the full path
        # itself is absolute and os.path.join would discard the root for it).
        best = None
        for root, kind, name in self.roots:
            if kind not in ("zephyr", "module", "gcc"):
                continue
            for i in range(1, len(parts)):
                candidate = "/".join(parts[i:])
                if candidate and os.path.exists(os.path.join(root, candidate)):
                    if best is None or len(candidate) > len(best[1]):
                        best = (kind, candidate, name)
                    break
        if best is not None:
            return best
        return None

    def describe(self):
        return "; ".join("{}={}{}".format(kind, root, "/" + name if name else "")
                         for root, kind, name in self.roots) + \
            " | markers: " + ", ".join(
                "{}={}".format(marker, kind if name is None else kind + ":" + name)
                for marker, (kind, name) in sorted(self.markers.items()))
    def placeholder(self, text):
        for root, kind, name in self.roots:
            text = text.replace(root, _PLACEHOLDERS[kind] or name)
        # The repositories' paths appear under whatever prefix the run spelled
        # them with (a runfiles tree, the execroot's external/, a different
        # materialization of the same pinned content under an anonymous name);
        # strip the prefix up to the root's own parent directory.
        for root, kind, name in self.roots:
            replacement = _PLACEHOLDERS[kind] or name or kind
            parent = os.path.dirname(root)
            if parent and parent != "/":
                text = re.sub(r"[^\s\"']*" + re.escape(parent + "/") + r"[^/\s\"']*/",
                              replacement + "/", text)
        # The repositories' paths also appear with the repository's canonical
        # name as a component; strip the prefix up to it.
        for marker, (kind, name) in self.markers.items():
            replacement = _PLACEHOLDERS[kind] or name or kind
            text = re.sub(r"[^\s\"']*/" + re.escape(marker) + "/",
                          replacement + "/", text)
        return text


def parse_compile_commands(path, mapper, app_source=None):
    """Returns {real object path: entry} for every compile command.

    entry: {"source": (kind, rel, name), "copts": [...], "includes": [...]}.
    The include directories are mapped to (kind, dir, module name) triples —
    `dir` is the include directory itself, repository-relative; the
    -imacros/-include files become bare names, resolved through the include
    path, so no repository path is ever written.
    """
    objects = {}
    app_real = os.path.realpath(app_source) if app_source else None
    for entry in json.load(open(path)):
        args = shlex.split(entry["command"])
        rest = args[1:]
        out = None
        copts = []
        includes = []
        header_files = []  # (copts list, flag, mapped path) resolved later
        skip = 0
        for i, arg in enumerate(rest):
            if skip:
                skip = 0
                continue
            if arg in _DROP_WITH_VALUE:
                if arg == "-o" and i + 1 < len(rest):
                    out = os.path.normpath(os.path.join(entry["directory"], rest[i + 1]))
                elif arg in ("-imacros", "-include") and i + 1 < len(rest):
                    mapped = mapper.map(rest[i + 1])
                    if mapped is None:
                        fail("unmappable {} path: {}".format(arg, rest[i + 1]))
                    header_files.append((copts, arg, mapped))
                elif arg in ("-I", "-isystem") and i + 1 < len(rest):
                    mapped = mapper.map(rest[i + 1])
                    if mapped is None:
                        fail("unmappable include path: {} {} (mapped roots: {})".format(
                        arg, rest[i + 1], mapper.describe()))
                    includes.append((mapped[0], os.path.normpath(mapped[1]), mapped[2]))
                if i + 1 < len(rest):
                    skip = 1
                continue
            if arg in _DROP_FLAGS or any(arg.startswith(p) for p in _DROP_PREFIXES):
                continue
            if arg.startswith("-I") and len(arg) > 2:
                mapped = mapper.map(arg[2:])
                if mapped is None:
                    fail("unmappable include path: {} (mapped roots: {})".format(arg, mapper.describe()))
                includes.append((mapped[0], os.path.normpath(mapped[1]), mapped[2]))
                continue
            if arg.startswith("-isystem") and len(arg) > 8:
                mapped = mapper.map(arg[8:])
                if mapped is None:
                    fail("unmappable isystem path: {} (mapped roots: {})".format(arg, mapper.describe()))
                includes.append((mapped[0], os.path.normpath(mapped[1]), mapped[2]))
                continue
            copts.append(arg)
        source_arg = rest[-1] if rest else ""
        if app_real and os.path.realpath(source_arg) == app_real:
            # The app's own source, known by path: its compile command is the
            # APP_COPTS of the export, whatever the run spelled its path as.
            mapped_src = ("app", os.path.basename(app_real), None)
        else:
            mapped_src = mapper.map(source_arg)
        if mapped_src is None:
            fail("unmappable source: {} (mapped roots: {})".format(
                source_arg, mapper.describe()))
        if out is None:
            fail("compile command without -o for " + (rest[-1] if rest else ""))
        objects[os.path.realpath(out)] = {
            "source": mapped_src,
            "copts": copts,
            "includes": includes,
            "header_files": header_files,
        }
    # The -imacros/-include files are emitted as bare names resolved through
    # the include path: relative to the nearest include directory that was
    # mapped for the same root kind (the Zephyr tree's `include`, the build
    # tree's generated directory, ...), so no repository path is written and
    # the file is found wherever that include directory comes from.
    include_dirs = sorted(
        {(kind, d) for e in objects.values() for kind, d, _ in e["includes"]},
        key=lambda kd: -kd[1].count("/"),
    )
    for e in objects.values():
        for copts, flag, mapped in e["header_files"]:
            kind, rel, _ = mapped
            bare = None
            for dkind, d in include_dirs:
                if dkind != kind or not d:
                    continue
                if rel == d or rel.startswith(d + "/"):
                    bare = rel[len(d) + 1:] if rel != d else rel
                    break
            if bare is None and kind == "zephyr":
                # A header file with no include directory covering it (a
                # compile that only -include's its headers): the file's own
                # directory becomes one, so the bare name resolves.
                d = os.path.dirname(rel)
                if d and d != ".":
                    bare = rel[len(d) + 1:]
                    if (kind, d) not in include_dirs:
                        include_dirs.append((kind, d))
                    if (kind, d) not in [(k, dd) for k, dd, _ in e["includes"]]:
                        e["includes"].append((kind, d, None))
            if bare is None:
                fail("no mapped include directory covers {} {} (mapped as {}; "
                     "include dirs: {})".format(
                         flag, rel, mapped,
                         sorted(set((k, d) for k, d, _ in e["includes"]))[:8]))
            copts.extend([flag, bare])
    for e in objects.values():
        del e["header_files"]
    return objects


def parse_build_ninja(path):
    """Returns (archives, link) from a CMake-ninja build.ninja.

    archives: {archive path: [object paths]}; link: the final ELF's directly
    linked objects, its (archive, whole-archive state) list in link order, and
    the link's own flags.
    """
    text = open(path).read()
    archives = {}
    for m in re.finditer(r"^build (.+): (\S+) (.+)$", text, re.M):
        outs = m.group(1).split()
        lib = next((o for o in outs if o.endswith(".a")), None)
        if lib is None:
            continue
        objs = [i for i in m.group(3).split() if i.endswith(".obj")]
        if objs:
            archives[lib] = objs
    links = {}
    for m in re.finditer(r"^build (.+): (\S+) (.+)$", text, re.M):
        if not m.group(2).startswith("C_EXECUTABLE_LINKER"):
            continue
        elf = next((o for o in m.group(1).split() if o.endswith(".elf")), None)
        if elf is None:
            continue
        block = text[m.start():text.find("\n\n", m.start())]
        flags = {}
        for var in ("LINK_FLAGS", "LINK_LIBRARIES"):
            vm = re.search(r"^  {} = (.*)$".format(var), block, re.M)
            flags[var] = shlex.split(vm.group(1)) if vm else []
        whole = False
        archives_in_order = []
        linker_script = None
        linked_objs = []
        for i, tok in enumerate(flags["LINK_LIBRARIES"]):
            if tok == "-T" and i + 1 < len(flags["LINK_LIBRARIES"]):
                linker_script = flags["LINK_LIBRARIES"][i + 1]
            if tok in ("--whole-archive", "-Wl,--whole-archive"):
                whole = True
            elif tok in ("--no-whole-archive", "-Wl,--no-whole-archive"):
                whole = False
            elif tok.endswith(".obj"):
                linked_objs.append(tok)
            elif tok.endswith(".a") and not tok.startswith("-"):
                archives_in_order.append((tok, whole))
        # The objects linked directly are the build line's inputs before the
        # order-only separator plus the link line's own object tokens; the
        # order-only ones are not linked at all.
        direct = linked_objs + [
            t for t in m.group(3).split(" | ")[0].split() if t.endswith(".obj")]
        # Deduplicated, in order.
        seen = set()
        direct = [t for t in direct if not (t in seen or seen.add(t))]
        links[os.path.basename(elf)] = {
            "archives": archives_in_order, "direct": direct, "elf": elf,
            "script": linker_script, **flags}
    if not links:
        fail("no executable link rules found in build.ninja")
    # The ISR table generation: gen_isr_tables.py over the preliminary link.
    gen = None
    for m in re.finditer(r"^  COMMAND = .*gen_isr_tables\.py (.+)$", text, re.M):
        gen = shlex.split(m.group(1))
    return archives, links, gen


def _slug(name):
    return re.sub(r"[^a-zA-Z0-9_]", "_", name).strip("_").lower()


def _str(s):
    """A Starlark string literal that survives Bazel's copts tokenization."""
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("$", "$$") + '"'


def _source_label(source):
    """The srcs label of a mapped source."""
    kind, rel, name = source
    if kind == "zephyr":
        return rel
    if kind == "build":
        return "@example_nrf52_zephyr//:generated/" + rel
    if kind == "module":
        return "@zephyr_{}//:{}".format(name, rel)
    fail("unexpected source kind: " + kind)


def _include_deps_and_dirs(entry_includes):
    """Splits mapped include entries into (dep labels, zephyr-relative dirs).

    The GCC archive's include directories come from the registered toolchain
    (the cc.target's include_dirs) and the build tree's generated headers from
    the main repo's zephyr_generated dependency; neither is re-emitted here.
    """
    deps = []
    dirs = []
    for kind, rel, name in entry_includes:
        if kind in ("gcc", "build", "app"):
            continue
        if kind == "module":
            label = _MODULE_INCLUDE_LABELS.get(name)
            if label is None:
                fail("no include library declared for module " + name)
            if label not in deps:
                deps.append(label)
        elif kind == "zephyr":
            if rel and rel != "." and rel not in dirs:
                dirs.append(rel)
        else:
            fail("unexpected include kind: " + kind)
    return deps, dirs


def _emit_group(name, group, alwayslink, all_includes, all_srcdirs):
    """One cc_library for the members of one (archive, flag vector)."""
    deps = []
    includes = []
    srcdirs = set()
    for entry in group:
        group_deps, group_dirs = _include_deps_and_dirs(entry["includes"])
        for d in group_deps:
            if d not in deps:
                deps.append(d)
        all_includes.update(group_dirs)
        for d in group_dirs:
            if d not in includes:
                includes.append(d)
        for e in group:
            kind, rel, _ = e["source"]
            if kind == "zephyr" and "/" in rel:
                srcdirs.add(rel.rsplit("/", 1)[0])
    all_srcdirs.update(srcdirs)
    deps.append("@example_nrf52_zephyr//:zephyr_generated")
    return {
        "name": name,
        "srcs": sorted({_source_label(e["source"]) for e in group}),
        # The headers the compiles read: their include directories and the
        # headers that sit next to their sources — the tree as a whole is far
        # too big to hand to every compile action.
        "header_globs": sorted({"*"} | {d + "/**" for d in sorted(set(includes) | srcdirs)}),
        "includes": sorted(includes),
        "copts": list(group[0]["copts"]),
        "alwayslink": alwayslink,
        "deps": deps,
    }


def render(libs, isr_entry, top_includes, top_linkopts, pre0_linkopts, all_srcdirs):
    lines = [
        'load("@rules_cc//cc:cc_library.bzl", "cc_library")',
        "",
        "# Generated by zephyr_export (the `bazel run //:zephyr_gen` of #cortexm",
        "# n3); do not edit.",
        "#",
        "# One cc_library per (archive, compile-flag vector) of the Zephyr link,",
        "# in link order; `alwayslink = True` marks the archives CMake linked",
        "# with --whole-archive. Every path is repository-relative; the include",
        "# directories of the modules and of the generated headers arrive through",
        "# the dependencies, and those of the compiler archive through the",
        "# registered toolchain.",
        "",
        'package(default_visibility = ["//visibility:public"])',
        "",
        'exports_files(["CMakeLists.txt"])',
        "",
        "# The ISR table generator, which the example's build re-runs over its",
        "# own preliminary link.",
        'exports_files(["scripts/build/gen_isr_tables.py"])',
        "",
        "# The whole Zephyr tree: the generator reads it.",
        "filegroup(",
        '    name = "sources",',
        '    srcs = glob(["**"]),',
        ")",
        "",
    ]
    # The ISR table, generated by the example's build from its own
    # preliminary link (the export's own table would carry the configuring
    # build's baked ISR addresses) and compiled with the ISR compile's flags.
    isr_deps, isr_dirs = _include_deps_and_dirs(isr_entry["includes"])
    isr_deps.append("@example_nrf52_zephyr//:zephyr_generated")
    lines.extend([
        "cc_library(",
        '    name = "isr_tables",',
        '    srcs = ["@example_nrf52_zephyr//:isr_tables.c"],',
        '    hdrs = [":headers"],',
        "    includes = [",
    ])
    lines.extend("        {},".format(_str(d)) for d in sorted(set(isr_dirs)))
    lines.extend([
        "    ],",
        "    copts = [",
    ])
    lines.extend("        {},".format(_str(c)) for c in isr_entry["copts"])
    lines.extend([
        "    ],",
        "    alwayslink = True,",
        "    deps = [",
    ])
    lines.extend("        {},".format(_str(d)) for d in isr_deps)
    lines.extend([
        "    ],",
        ")",
        "",
    ])
    for lib in libs:
        lines.extend([
            "filegroup(",
            "    name = {},".format(_str(lib["name"] + "_headers")),
            "    srcs = glob([",
        ])
        lines.extend("        {},".format(_str(g)) for g in lib["header_globs"])
        lines.extend([
            "    ]),",
            ")",
            "",
            "cc_library(",
            "    name = {},".format(_str(lib["name"])),
            "    srcs = [",
        ])
        lines.extend("        {},".format(_str(s)) for s in lib["srcs"])
        lines.extend([
            "    ],",
            '    hdrs = [":{}_headers"],'.format(lib["name"]),
        ])
        if lib["includes"]:
            lines.append("    includes = [")
            lines.extend("        {},".format(_str(i)) for i in lib["includes"])
            lines.append("    ],")
        if lib["copts"]:
            lines.append("    copts = [")
            lines.extend("        {},".format(_str(c)) for c in lib["copts"])
            lines.append("    ],")
        if lib["alwayslink"]:
            lines.append("    alwayslink = True,")
        if lib["deps"]:
            lines.append("    deps = [")
            lines.extend("        {},".format(_str(d)) for d in lib["deps"])
            lines.append("    ],")
        lines.extend([")", ""])
    lines.extend([
        "# The include directories and the link flags of the two Zephyr link",
        "# stages, propagating to the application. The preliminary stage",
        "# (zephyr_pre0) is what the ISR table is generated from; the final",
        "# stage links the ISR table in. The libraries are the same set in the",
        "# same order, in the order of the CMake link.",
        "filegroup(",
        '    name = "headers",',
        "    srcs = glob([",
    ])
    lines.extend("        {},".format(_str(g))
                 for g in sorted({"*"} | {d + "/**" for d in sorted(set(top_includes) | all_srcdirs)}))
    lines.extend([
        "    ]),",
        ")",
        "",
    ])
    for name, linkopts, extra_deps in (
        ("zephyr_pre0", pre0_linkopts, []),
        ("zephyr", top_linkopts, []),
    ):
        isr_tables_emitted = False
        lines.extend([
            "cc_library(",
            "    name = {},".format(_str(name)),
            '    hdrs = [":headers"],',
            "    includes = [",
        ])
        lines.extend("        {},".format(_str(i)) for i in top_includes)
        lines.append("    ],")
        if linkopts:
            lines.append("    linkopts = [")
            lines.extend("        {},".format(_str(c)) for c in linkopts)
            lines.append("    ],")
        lines.append("    deps = [")
        for lib in libs:
            # The generated ISR table replaces the placeholder tables that
            # arch/common/isr_tables.c ships in the same linkonce sections:
            # the linker keeps the first section it sees, so the real table
            # must come before the archive that carries the placeholders (in
            # the CMake link it is linked directly, right after the offsets
            # object and before every archive).
            if name == "zephyr" and not lib["name"].startswith("lib_direct") \
                and not isr_tables_emitted:
                lines.append('        ":isr_tables",')
                isr_tables_emitted = True
            lines.append("        {},".format(_str(":" + lib["name"])))
        if name == "zephyr" and not isr_tables_emitted:
            lines.append('        ":isr_tables",')
        lines.extend("        {},".format(_str(d)) for d in extra_deps)
        lines.extend(["    ]", ")", ""])
    return "\n".join(lines) + "\n"


def write_app_flags(out_generated, app_copts, isr_copts, isr_gen_args):
    """Writes generated/app_flags.bzl: the flags of the steps the example's
    BUILD drives around the export — the app's compile (APP_COPTS), the ISR
    table's compile (ISR_COPTS) and the gen_isr_tables invocation
    (ISR_GEN_ARGS). The two links' flags live on the generated BUILD's
    zephyr/zephyr_pre0 targets."""
    def var(name, values):
        lines = ["{} = [".format(name)]
        lines.extend("    {},".format(_str(c)) for c in values)
        lines.append("]")
        return lines

    body = [
        '"""The build flags of the Zephyr export; generated by zephyr_export."""',
        "",
        "# The app compiles with the flags its compile command had in the",
        "# configuring build; the preliminary link (app_pre0, which the ISR",
        "# table is generated from) and the ISR table's compilation repeat",
        "# their configuring-build flags too.",
    ]
    body.extend(var("APP_COPTS", app_copts))
    body.append("")
    body.extend(var("ISR_COPTS", isr_copts))
    body.append("")
    body.extend(var("ISR_GEN_ARGS", isr_gen_args))
    path = os.path.join(out_generated, "app_flags.bzl")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write("\n".join(body) + "\n")


def _copy_normalized(src, dst, mapper):
    with open(src, "rb") as f:
        data = f.read()
    text = mapper.placeholder(data.decode("utf-8", errors="surrogateescape"))
    os.makedirs(os.path.dirname(dst) or ".", exist_ok=True)
    with open(dst, "wb") as f:
        f.write(text.encode("utf-8", errors="surrogateescape"))


def _copy_generated_tree(src, dst, mapper):
    for root, dirs, files in os.walk(src):
        dirs.sort()
        rel = os.path.relpath(root, src)
        target = os.path.join(dst, rel) if rel != "." else dst
        os.makedirs(target, exist_ok=True)
        for name in sorted(files):
            _copy_normalized(os.path.join(root, name), os.path.join(target, name), mapper)


def _link_flags_of(link):
    """The link's own flags, minus what Bazel owns: the -T script (the
    example's BUILD points -T at the exported script itself), the map file
    and its -L, and the whole-archive bookkeeping (the libraries'
    alwayslink carries it)."""
    linkopts = []
    skip_next = False
    for a in link["LINK_LIBRARIES"] + link["LINK_FLAGS"]:
        if skip_next:
            skip_next = False
            continue
        if a in ("-T", "-Wl,-Map", "-L", "--whole-archive", "-Wl,--whole-archive",
                 "--no-whole-archive", "-Wl,--no-whole-archive",
                 "-Wl,--print-memory-usage"):
            skip_next = a in ("-T", "-Wl,-Map", "-L")
            continue
        if a.startswith(("-Wl,-Map,", "-L", "-T")):
            continue
        if a.endswith(".obj") or (a.endswith(".a") and not a.startswith("-")):
            continue
        linkopts.append(a)
    return linkopts


def _isr_gen_args(gen):
    """The gen_isr_tables.py arguments the example's build repeats, minus the
    ones the genrule supplies itself (--kernel, the output paths)."""
    keep = []
    skip = 0
    for a in gen:
        if skip:
            skip -= 1
            continue
        if a in ("--output-source", "--linker-output-files", "--kernel", "-k"):
            skip = 2 if a == "--linker-output-files" else 1
            continue
        keep.append(a)
    return keep


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--build-dir", required=True)
    ap.add_argument("--zephyr-dir", required=True)
    ap.add_argument("--module", action="append", default=[],
                    help="module name=root dir; repeatable")
    ap.add_argument("--gcc-dir", required=True)
    ap.add_argument("--app-dir", required=True, help="the app's directory")
    ap.add_argument("--repo-marker", action="append", default=[],
                    help="kind=marker: a repository's canonical name as a "
                         "path component (repeatable)")
    ap.add_argument("--app-source", required=True, help="the app's main.c")
    ap.add_argument("--out-build", required=True)
    ap.add_argument("--out-generated", required=True)
    args = ap.parse_args()

    modules = {}
    for m in args.module:
        name, _, root = m.partition("=")
        modules[name] = root

    # A previous export's files are removed first: a configuration that stops
    # generating one of them must not leave it checked in.
    if os.path.isdir(args.out_generated):
        shutil.rmtree(args.out_generated)

    build_dir = os.path.abspath(args.build_dir)
    repo_markers = {}
    for spec in args.repo_marker:
        kind_part, _, marker = spec.partition("=")
        if kind_part.startswith("module:"):
            repo_markers[marker] = ("module", kind_part[len("module:"):])
        else:
            repo_markers[marker] = (kind_part, None)
    mapper = Mapper(build_dir, args.zephyr_dir, modules, args.gcc_dir,
                    args.app_dir, repo_markers)

    cc_path = os.path.join(build_dir, "compile_commands.json")
    if not os.path.isfile(cc_path):
        fail("no compile_commands.json in the build tree; configure with "
             "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON")
    objects = parse_compile_commands(cc_path, mapper, args.app_source)

    def real_of(p):
        return os.path.realpath(p if os.path.isabs(p) else os.path.join(build_dir, p))

    archives_raw, links, isr_gen = parse_build_ninja(
        os.path.join(build_dir, "build.ninja"))
    archives = {real_of(k): v for k, v in archives_raw.items()}
    final = links.get("zephyr.elf") or next(
        (l for n, l in links.items() if n.endswith("zephyr.elf")), None)
    pre0 = links.get("zephyr_pre0.elf") or next(
        (l for n, l in links.items() if "pre0" in n), None)
    if final is None:
        fail("no final zephyr.elf link rule in build.ninja")

    # The objects the links consume directly (not through an archive): the
    # offsets object (its absolute symbols the link flags force into the
    # image) and the generated isr_tables.c — which this export does NOT
    # ship: its baked ISR addresses are meaningless outside the configuring
    # build, so the example's build regenerates the table from its own
    # preliminary link (the ISR_COPTS/ISR_GEN_ARGS of app_flags.bzl and the
    # generated BUILD's isr_tables target). CMake's empty_file.c exists only
    # to give a link stage an object and contributes nothing.
    direct = []
    direct_seen = set()
    isr_entry = None
    for lk in ([pre0, final] if pre0 else [final]):
        for obj in lk["direct"]:
            entry = objects.pop(real_of(obj), None)
            if entry is None:
                # Already consumed by the other link stage's list.
                continue
            rel = entry["source"][1]
            if rel.endswith("empty_file.c"):
                continue
            if rel.endswith("isr_tables.c"):
                isr_entry = entry
                continue
            key = (tuple(entry["copts"]), rel)
            if key in direct_seen:
                continue
            direct_seen.add(key)
            direct.append((obj, entry))

    # The libraries: one cc_library per (archive, flag vector) of the final
    # link, in link order.
    libs = []
    all_includes = set()
    all_srcdirs = set()
    for lib_rel, whole in final["archives"]:
        if lib_rel.startswith("app/"):
            # The application's own archive: the example's cc_binary compiles
            # and links the app itself.
            continue
        real = real_of(lib_rel)
        objs = archives.get(real)
        if objs is None:
            fail("linked archive without a ninja rule: " + lib_rel)
        members = []
        for obj_rel in objs:
            entry = objects.pop(real_of(obj_rel), None)
            if entry is None:
                fail("archive member without compile command: " + obj_rel)
            members.append(entry)
        if not members:
            continue
        groups = {}
        order = []
        for entry in members:
            key = tuple(entry["copts"])
            if key not in groups:
                groups[key] = []
                order.append(key)
            groups[key].append(entry)
        base = _slug(os.path.basename(lib_rel)[:-2])
        multi = len(order) > 1
        for gi, key in enumerate(order):
            libs.append(_emit_group(
                "lib_{}_{}".format(base, gi) if multi else "lib_" + base,
                groups[key], whole, all_includes, all_srcdirs))

    # The directly linked objects come before the archives.
    if direct:
        groups = {}
        order = []
        for _, entry in direct:
            key = tuple(entry["copts"])
            if key not in groups:
                groups[key] = []
                order.append(key)
            groups[key].append(entry)
        multi = len(order) > 1
        for gi, key in enumerate(order):
            libs.insert(gi, _emit_group(
                "lib_direct_{}".format(gi) if multi else "lib_direct",
                groups[key], True, all_includes, all_srcdirs))

    # The ISR table's compile command: the example's build re-runs
    # gen_isr_tables over its own preliminary link and compiles the result
    # with these flags (app_flags.bzl's ISR_COPTS; the generated BUILD's
    # isr_tables target carries the include directories).
    if isr_entry is None:
        fail("no compile command for the generated isr_tables.c; the "
             "configuration does not generate ISR tables?")
    if isr_gen is None:
        fail("no gen_isr_tables command in build.ninja")

    # The app's own compile flags, from its compile command: the app's object
    # is the example's cc_binary, never a Zephyr archive member.
    app_want = "app"
    app_entry = None
    for obj_real in sorted(objects):
        entry = objects[obj_real]
        if entry["source"][0] == app_want:
            app_entry = entry
            del objects[obj_real]
            break
    if app_entry is None:
        fail("no compile command for the app source " + args.app_source)

    # Zephyr compiles a few sources only to run a generator over the object
    # (offsets.h, heap_constants.h) or to keep an otherwise empty archive
    # non-empty (empty_file.c); their objects are never linked and their
    # outputs are checked in under generated/. Anything else unconsumed is an
    # export bug and fails here.
    compile_only = ("empty_file.c", "offsets.c", "heap_constants.c")
    for obj_real in [o for o in objects
                     if any(objects[o]["source"][1].endswith(n)
                            for n in compile_only)]:
        del objects[obj_real]
    leftover = sorted(objects)
    if leftover:
        fail("compiled objects that the link never consumed: "
             + ", ".join(leftover[:5]))

    linkopts = _link_flags_of(final)
    if "-lgcc" not in linkopts:
        linkopts.append("-lgcc")
    pre0_linkopts = _link_flags_of(pre0) if pre0 else []
    if pre0_linkopts and "-lgcc" not in pre0_linkopts:
        pre0_linkopts.append("-lgcc")

    write_app_flags(args.out_generated, app_entry["copts"], isr_entry["copts"],
                    _isr_gen_args(isr_gen))
    out_build = render(libs, isr_entry, sorted(all_includes), linkopts, pre0_linkopts, all_srcdirs)
    with open(args.out_build, "w") as f:
        f.write(out_build)

    # The generated files: the build tree's generated headers, every
    # build-tree source the export references, and both links' scripts —
    # with the producing machine's absolute paths rewritten to stable
    # placeholders.
    gen_src = os.path.join(build_dir, "zephyr", "include", "generated")
    if not os.path.isdir(gen_src):
        fail("no include/generated in the build tree")
    _copy_generated_tree(gen_src, args.out_generated, mapper)
    for lib in libs:
        for src in lib["srcs"]:
            prefix = "@example_nrf52_zephyr//:generated/"
            if not src.startswith(prefix):
                continue
            rel = src[len(prefix):]
            _copy_normalized(os.path.join(build_dir, rel),
                             os.path.join(args.out_generated, rel), mapper)
    for link, name in ((final, "linker.cmd"), (pre0, "linker_pre0.cmd")):
        if link is None or not link.get("script"):
            continue
        src = real_of(link["script"])
        if not os.path.isfile(src):
            fail("the link's linker script is missing: " + link["script"])
        _copy_normalized(src, os.path.join(args.out_generated, "zephyr", name), mapper)

    print("zephyr_export: wrote {} ({} libraries) and {}/".format(
        args.out_build, len(libs), args.out_generated))


if __name__ == "__main__":
    main()
