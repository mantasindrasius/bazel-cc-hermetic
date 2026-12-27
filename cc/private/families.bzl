"""The compiler families the `cc` extension knows.

A family is a small table that says how the tools of a compiler archive are
run:

- `tools`: the default path of each tool role (`cc`, `cxx`, `ar`) inside the
  archive; the `tools` attribute of `cc.compiler` overrides entries. A path
  may carry a `{prefix}` placeholder (the gcc family): it is formatted with
  the target's `tool_prefix`, so such a family resolves its tools per target
  (`family_needs_prefix`).
- `subcommands`: the subcommand the tool is launched with; `""` means the
  binary itself is the tool and no launcher is written (the clang and gcc
  families call their binaries directly).
- `launcher_env`: the `export` lines every launcher of the family sets, written
  literally into the generated POSIX `sh` launcher.
- `args`: default arguments of every compile, assemble and link action
  (`getattr`-optional: a family without the field has none).
- `link_args`: default arguments of the link actions only.
- `static_cxx_flags`: the link flags a target with `static_cxx_runtime = True`
  gets (`getattr`-optional; empty means the family links the C++ runtime
  statically by itself and needs no flags).
- `aliases`: names a tool may be missing under in an archive -> the program
  in the archive that is the same tool; the archive repository links the
  missing name to it (`getattr`-optional).
- `msvc`: whether the family targets the MSVC ABI and takes `cl.exe`-style
  flags; its arguments come from `msvc.bzl`, not from this table
  (`getattr`-optional).
- `microsoft_compiler`: whether the compiler is Microsoft's own, which
  `msvc_compiler.bzl` downloads, so a `cc.compiler` names no archive
  (`getattr`-optional).
- `script_roles`: the tool roles whose tool is a Python script; each gets a
  launcher that runs it with the `python` archive of its `cc.compiler`. A
  family with the field needs the `python` and `node` archives
  (`getattr`-optional; only the emscripten family sets it).
- `files`: files the archive repository writes next to the extracted ones,
  path -> content (`getattr`-optional).
- `archive_sysroot`: the directory of the compiler's own archive passed as
  `--sysroot` (`getattr`-optional).
- `mode_link_args`: compilation mode (`opt`, `dbg`) -> arguments of its link
  actions, for a driver that optimizes at link time (`getattr`-optional).
- `gcc_install_dir`: whether the family's driver knows clang's
  `--gcc-install-dir` flag, which a target can point at the gcc install
  inside its sysroot archive (`getattr`-optional; only the clang family
  sets it).

The clang and gcc families call their binaries directly: `subcommands`,
`launcher_env` and `launcher_preambles` are empty for them, and every tool
path is the binary itself inside the archive.
"""

visibility(["//cc:__subpackages__"])

FAMILIES = {
    "clang": struct(
        doc = "clang / clang++ / llvm-ar from an LLVM archive; lld is the linker, chosen with -fuse-ld=lld",
        tools = {
            "ar": "bin/llvm-ar",
            "cc": "bin/clang",
            "cxx": "bin/clang++",
            "objcopy": "bin/llvm-objcopy",
            "strip": "bin/llvm-strip",
        },
        # The clang family calls its binaries directly: no launchers, no
        # subcommands. The linker needs no entry in `tools`: clang's driver
        # resolves lld itself (-fuse-ld=lld below); it finds `ld.lld` next to
        # the compiler binary (and `wasm-ld` for wasm targets, which is the
        # driver's name for the same linker on a wasm triple), so the archive's
        # bin/ directory travels with the tools' data.
        subcommands = {},
        launcher_env = [],
        launcher_preambles = {},
        # -no-canonical-prefixes keeps the recorded paths relative to the
        # archive instead of resolving them through the host filesystem;
        # -Wno-builtin-macro-redefined lets the date redaction below override
        # the built-ins; the date macros are redacted so builds are
        # reproducible across days.
        args = [
            "-no-canonical-prefixes",
            "-Wno-builtin-macro-redefined",
            "-D__DATE__=\"redacted\"",
            "-D__TIME__=\"redacted\"",
            "-D__TIMESTAMP__=\"redacted\"",
        ],
        # The family's linker is lld: clang's driver picks the flavour that
        # matches the target (ld.lld on ELF, wasm-ld on wasm) from its own
        # bin/ directory.
        link_args = ["-fuse-ld=lld"],
        # clang links the C++ runtime dynamically by default; a target that
        # asks for the static runtime gets libstdc++ statically (libc++ comes
        # from the archive or the sysroot, never the host).
        static_cxx_flags = ["-static-libstdc++"],
        # clang's driver knows `--gcc-install-dir`: a target that names the
        # gcc install inside its sysroot archive makes the driver resolve the
        # gcc install's own surface — crt objects, libgcc, the libstdc++
        # headers it derives from the install — from the archive instead of a
        # host gcc installation.
        gcc_install_dir = True,
    ),
    "clang-cl": struct(
        doc = "clang as a cl.exe replacement, lld-link and llvm-lib from an LLVM archive, for the MSVC ABI",
        # `bin/clang` with --driver-mode=cl (msvc.bzl): not every archive ships
        # a `clang-cl`. The linker is called directly, as a tool of its own.
        tools = {
            "ar": "bin/llvm-lib",
            "cc": "bin/clang",
            "cxx": "bin/clang",
            "link": "bin/lld-link",
            "strip": "bin/llvm-strip",
        },
        subcommands = {},
        launcher_env = [],
        launcher_preambles = {},
        args = [],
        # The same program: lld takes link.exe's flags when it is called by
        # that name. llvm-mingw's Windows archives ship it as `ld.lld` only.
        # (`-flavor link` is no substitute: lld does not look for it in the
        # file that holds a long command line.)
        aliases = {"bin/lld-link": "bin/ld.lld"},
        msvc = True,
    ),
    "msvc": struct(
        doc = "Microsoft's own cl.exe, link.exe and lib.exe, for the MSVC ABI; runs on Windows only",
        # A compiler for each target CPU: `{prefix}` is Microsoft's name of
        # the CPU (`x64`, `arm64`).
        tools = {
            "ar": "bin/{prefix}/lib",
            "cc": "bin/{prefix}/cl",
            "cxx": "bin/{prefix}/cl",
            "link": "bin/{prefix}/link",
            # Bazel wants a strip tool for every cc_binary, and Microsoft has
            # none: its debug information is in .pdb files. Building
            # `<name>.stripped` fails.
            "strip": "bin/{prefix}/link",
        },
        subcommands = {},
        launcher_env = [],
        launcher_preambles = {},
        args = [],
        msvc = True,
        microsoft_compiler = True,
    ),
    "emscripten": struct(
        doc = "emcc / em++ from an Emscripten release: wasm32 with the JavaScript that runs it",
        tools = {
            "ar": "bin/llvm-ar",
            "cc": "emscripten/emcc.py",
            "cxx": "emscripten/em++.py",
            "objcopy": "bin/llvm-objcopy",
            "strip": "bin/llvm-strip",
        },
        subcommands = {},
        script_roles = ["cc", "cxx"],
        # EM_CONFIG is relative to the action's working directory, and the
        # config below derives clang's path from it: emcc's own default is the
        # absolute path of the archive, which would reach the depfiles. emcc
        # starts the other tools from other directories too.
        launcher_env = ["EM_CONFIG=\"$(dirname \"$0\")/emscripten/.emscripten\""],
        launcher_preambles = {},
        # FROZEN_CACHE: the release ships its system libraries prebuilt. A link
        # that needs another variant fails instead of building into the archive.
        files = {
            "emscripten/.emscripten": """# Generated by bazel_cc_hermetic's cc extension; do not edit.
import os
_root = os.path.dirname(os.path.dirname(__file__))
LLVM_ROOT = os.path.join(_root, 'bin')
BINARYEN_ROOT = os.path.abspath(_root)
NODE_JS = os.path.abspath(os.environ['CC_NODE'])
FROZEN_CACHE = True
""",
        },
        archive_sysroot = "emscripten/cache/sysroot",
        args = [
            "-no-canonical-prefixes",
            "-Wno-builtin-macro-redefined",
            "-D__DATE__=\"redacted\"",
            "-D__TIME__=\"redacted\"",
            "-D__TIMESTAMP__=\"redacted\"",
        ],
        # Bazel knows one output of a cc_binary, and drops the `.wasm` file emcc
        # writes next to it: the module goes into the JavaScript.
        # `emscripten_module` declares both files and switches this off.
        link_args = ["-sSINGLE_FILE=1"],
        # emcc runs wasm-opt and minifies the JavaScript at link time only.
        mode_link_args = {
            "dbg": ["-g"],
            "opt": ["-O2"],
        },
    ),
    "gcc": struct(
        doc = "prefixed gcc / g++ / ar from a gcc toolchain archive (crosstool-NG, bootlin, an ESP32 gcc, ...); the g++ driver links",
        # Every tool of a gcc toolchain is named after its target triplet:
        # `x86_64-linux-gcc`, `xtensa-esp32-elf-gcc`, ... The `{prefix}`
        # placeholder is formatted with the target's `tool_prefix` (which
        # defaults to the target's triple), so the family resolves its tools
        # per target.
        tools = {
            "ar": "bin/{prefix}ar",
            "cc": "bin/{prefix}gcc",
            "cxx": "bin/{prefix}g++",
            "objcopy": "bin/{prefix}objcopy",
            "strip": "bin/{prefix}strip",
        },
        # The gcc family calls its binaries directly: no launchers, no
        # subcommands. The linker needs no entry in `tools`: the `cxx` role
        # serves the link actions, and g++ is the linker driver.
        subcommands = {},
        launcher_env = [],
        launcher_preambles = {},
        # -no-canonical-prefixes and -fno-canonical-system-headers keep the
        # recorded paths relative to the archive instead of resolving them
        # through the host filesystem; the date macros are redacted so builds
        # are reproducible across days.
        args = [
            "-no-canonical-prefixes",
            "-fno-canonical-system-headers",
            "-D__DATE__=\"redacted\"",
            "-D__TIME__=\"redacted\"",
            "-D__TIMESTAMP__=\"redacted\"",
        ],
        # gcc links the C++ runtime dynamically by default; a target that
        # asks for the static runtime gets libstdc++ and libgcc statically.
        static_cxx_flags = ["-static-libstdc++", "-static-libgcc"],
    ),
    "zig": struct(
        doc = "zig cc / zig c++ / zig ar, through a POSIX sh launcher per tool",
        tools = {
            "ar": "zig",
            "cc": "zig",
            "cxx": "zig",
        },
        subcommands = {
            "ar": "ar",
            "cc": "cc",
            "cxx": "c++",
        },
        # zig needs a writable cache; it lives under TMPDIR, outside the
        # sandbox, the same choice hermetic_cc_toolchain makes. zig creates
        # the folder itself. Each copy of zig on disk has its own cache, named
        # after the inode of the binary: concurrent processes of different
        # copies deadlock on the file locks of a shared one. The inode is the
        # same through a sandbox's symlinks, where the path is not, and keeps
        # machine-specific paths out of the launcher. ZIG_LIB_DIR pins the
        # archive's own lib folder: relative to the launcher, so the include
        # paths zig emits stay exec-root-relative and Bazel can match them
        # against the archive's allowlisted directories.
        launcher_env = [
            "ZIG_LOCAL_CACHE_DIR=\"${TMPDIR:-/tmp}/zig-cache/$(ls -Lid \"$(dirname \"$0\")/@@BINARY@@\" | sed 's/^ *//; s/ .*//')\"",
            "ZIG_GLOBAL_CACHE_DIR=\"$ZIG_LOCAL_CACHE_DIR\"",
            "ZIG_LIB_DIR=\"$(dirname \"$0\")/lib\"",
        ],
        # The date macros are redacted so builds are reproducible across
        # days — the same flags the clang and gcc families carry (zig's
        # clang frontend accepts them, and its driver promotes -Wdate-time
        # to an error when optimizing without the redaction).
        args = [
            "-Wno-builtin-macro-redefined",
            "-D__DATE__=\"redacted\"",
            "-D__TIME__=\"redacted\"",
            "-D__TIMESTAMP__=\"redacted\"",
        ],
        # Incompatibilities between zig's driver and Bazel's link flags,
        # normalized per tool role:
        # - zig's ar only understands llvm-ar style flags (`rcsD <archive>
        #   <objects>`), while Bazel passes llvm-libtool-darwin style flags
        #   (`-D -no_warning_for_no_symbols -static -o <archive>`) for apple
        #   targets;
        # - Bazel's force-PIC feature passes `-pie` / `-Wl,-pie` at link,
        #   which zig's driver rejects;
        # - Bazel's default `--strip=sometimes` passes `-Wl,-S` (strip debug
        #   information only) in fastbuild, but zig's driver maps every
        #   strip-flavored linker flag — `-Wl,-S` and `-Wl,--strip-debug`
        #   alike — to lld's `-s` (strip all), which removes the symbol
        #   table with the debug sections. zig offers no strip-debug-only
        #   path (`zig objcopy --strip-debug` is unimplemented for ELF), so
        #   the launcher drops the flag instead: the binary keeps its symbol
        #   table and, at the cost of some size, its debug sections.
        launcher_preambles = {
            "ar": """# zig ar only understands llvm-ar style flags; normalize the
# llvm-libtool-darwin style flags Bazel passes for apple targets
# (-D -no_warning_for_no_symbols -static -o <archive>) to `rcsD <archive>`.
case ${1:-} in
  -*)
    marker=__zig_ar_end_$$
    set -- "$@" "$marker"
    out=
    prev=
    while [ $# -gt 0 ]; do
      if [ "$1" = "$marker" ]; then
        shift
        break
      fi
      if [ "$prev" = "-o" ]; then
        out=$1
      else
        case $1 in
          -D|-no_warning_for_no_symbols|-static|-o) ;;
          *) set -- "$@" "$1" ;;
        esac
      fi
      prev=$1
      shift
    done
    set -- rcsD ${out:+"$out"} "$@"
    ;;
esac
""",
            "cxx": """# Drop Bazel's force-PIC `-pie` / `-Wl,-pie` link flags, which zig's
# driver rejects as unsupported linker args, and Bazel's strip-debug flag
# (`-Wl,-S` in fastbuild under the default --strip=sometimes, and the
# equivalent `-Wl,--strip-debug`): zig's driver turns either into lld's
# strip-all `-s`, which would remove the symbol table along with the debug
# sections, and zig has no strip-debug-only path.
marker=__zig_cxx_end_$$
set -- "$@" "$marker"
while [ $# -gt 0 ]; do
  if [ "$1" = "$marker" ]; then
    shift
    break
  fi
  case $1 in
    -pie|-Wl,-pie|-Wl,-S|-Wl,--strip-debug) ;;
    *) set -- "$@" "$1" ;;
  esac
  shift
done
""",
        },
    ),
}

def family_needs_prefix(fam):
    """True when the family's tool paths carry a `{prefix}` placeholder.

    Such a family (the gcc one) names its tools after the target: the
    `{prefix}` placeholder is formatted with the target's `tool_prefix`, so
    its tools resolve per target. The other families resolve their tool
    paths once per compiler.
    """
    for path in fam.tools.values():
        if "{prefix}" in path:
            return True
    return False

def family(family_name, compiler_name):
    """Returns the family table for `family_name`, failing with a clear message."""
    fam = FAMILIES.get(family_name)
    if fam == None:
        fail("cc: compiler '{}' has unknown family '{}'; known families: {}".format(
            compiler_name,
            family_name,
            ", ".join(sorted(FAMILIES.keys())),
        ))
    return fam