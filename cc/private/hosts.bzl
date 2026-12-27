"""The host keys accepted by `cc.archive(host = ...)` and their exec constraints."""

visibility(["//cc:__subpackages__"])

HOSTS = ["linux-x86_64", "linux-aarch64", "macos-x86_64", "macos-aarch64"]

# The exec constraints of the toolchains generated for an archive variant:
# a toolchain from the `linux-x86_64` variant only runs on a linux x86_64
# machine. The empty host key means "any host": no exec constraints at all.
HOST_EXEC_COMPATIBLE_WITH = {
    "linux-x86_64": [
        "@platforms//os:linux",
        "@platforms//cpu:x86_64",
    ],
    "linux-aarch64": [
        "@platforms//os:linux",
        "@platforms//cpu:aarch64",
    ],
    "macos-x86_64": [
        "@platforms//os:macos",
        "@platforms//cpu:x86_64",
    ],
    "macos-aarch64": [
        "@platforms//os:macos",
        "@platforms//cpu:aarch64",
    ],
}

def host_repo_suffix(host):
    """Returns the repo-name suffix for an archive variant: `_linux_x86_64`, or `_any`."""
    if not host:
        return "_any"
    return "_" + host.replace("-", "_")

def host_label(host):
    """Returns a readable host name for error messages: `any host` when empty."""
    return host or "any host"

def host_executable(path, host):
    """Returns the path of a tool inside the archive variant of `host`.

    Args:
        path: the archive-relative tool path of the family table or of `cc.compiler(tools = ...)`.
        host: the archive variant's host key; empty for any host.

    Returns:
        The path of the executable file, with `.exe` in a Windows archive.
    """

    # TODO(pr-2): implement
    return path
