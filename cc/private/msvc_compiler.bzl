"""Microsoft's own compiler (`cl.exe`), downloaded in pinned packages."""

visibility(["//cc:__subpackages__"])

MSVC_COMPILER_HOSTS = []  # TODO(pr-5): implement

def msvc_compiler_packages(host, arch):
    """Returns the packages of the compiler that runs on `host` and builds for `arch`."""
    fail("not implemented: %s %s" % (host, arch))  # TODO(pr-5): implement
