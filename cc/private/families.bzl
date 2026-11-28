"""The compiler families the `cc` extension knows.

A family is a small table that says how the tools of a compiler archive are
run:

- `tools`: the default path of each tool role (`cc`, `cxx`, `ar`) inside the
  archive; the `tools` attribute of `cc.compiler` overrides entries.
- `subcommands`: the subcommand the tool is launched with; `""` means the
  binary itself is the tool and no launcher is written (the clang and gcc
  families call their binaries directly).
- `launcher_env`: the `export` lines every launcher of the family sets, written
  literally into the generated POSIX `sh` launcher.

Only the `zig` family is defined so far; the clang and gcc families arrive
with their own nodes of the stack.
"""

visibility(["//cc:__subpackages__"])

FAMILIES = {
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
        # the folder itself.
        launcher_env = [
            "ZIG_LOCAL_CACHE_DIR=${TMPDIR:-/tmp}/zig-cache",
            "ZIG_GLOBAL_CACHE_DIR=${TMPDIR:-/tmp}/zig-cache",
        ],
    ),
}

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