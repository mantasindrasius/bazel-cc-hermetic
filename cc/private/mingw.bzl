"""The per-target directories of a MinGW-w64 toolchain archive.

Such an archive keeps the headers and runtimes of each Windows architecture in a directory named after
the MinGW triple (`x86_64-w64-mingw32/`), beside its own `lib/` and `include/`.
"""

visibility(["//cc:__subpackages__"])

# The architectures an archive may hold a directory for.
MINGW_ARCHS = [
    "aarch64",
    "armv7",
    "i686",
    "x86_64",
]

def mingw_directory(arch):
    """Returns the archive directory that holds the headers and runtimes of `arch`."""
    return arch + "-w64-mingw32"

def mingw_files_target(arch):
    """Returns the name of the archive repository's filegroup of those files."""
    return "mingw_files_" + arch

def mingw_arch(triple):
    """Returns the MinGW-w64 architecture of a target triple.

    Args:
        triple: the `triple` of a `cc.target`, `<arch>-w64-windows-gnu` or `<arch>-w64-mingw32`.

    Returns:
        One of `MINGW_ARCHS`, or None when the triple names another system.
    """
    arch, _, system = triple.partition("-")
    if system in ["w64-mingw32", "w64-windows-gnu"] and arch in MINGW_ARCHS:
        return arch
    return None
