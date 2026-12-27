"""The CL-dialect half of the hub: the arguments of toolchains that target the MSVC ABI.

`clang-cl` and `lld-link` take `/O2`, `/Fo` and `/OUT:` where every other family takes `-O2` and `-o`,
so these toolchains share no flag with the GNU-style arguments of `hub_repo.bzl`.
"""

visibility(["//cc:__subpackages__"])

def msvc_toolchain_lines(name, static_crt):
    """Renders the BUILD targets that hold an MSVC toolchain's arguments.

    Args:
        name: the prefix of the rendered targets' names.
        static_crt: True links the C runtime into the program (`/MT`), False uses its DLLs (`/MD`).

    Returns:
        A list of BUILD file lines.
    """

    # TODO(pr-4): implement
    return []
