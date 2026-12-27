"""Microsoft's own compiler (`cl.exe`, `link.exe`, `lib.exe`), downloaded in pinned packages.

Visual Studio's installer puts a compiler together from packages: one for each pair of the CPU it runs on
and the CPU it builds for, and one with its messages for each language. They come from the package list
that the `windows_support` module pins for the C++ runtime, so the compiler and the runtime have the same
version. An installed Visual Studio is never used.

The repository has the layout of a compiler archive's, with the compiler for each target CPU in `bin/<cpu>/`.
"""

load("//cc/private:archive_repo.bzl", "archive_build_file")
load("//cc/private:msvc.bzl", "VISUAL_STUDIO_LICENSE", "require_licenses")

visibility(["//cc:__subpackages__"])

# The archive name of the compiler's repositories. `__` keeps it apart from the names users declare.
MSVC_COMPILER_ARCHIVE = "microsoft__compiler"

# Update all of these together, with windows_support's `msvc_version`.
_VERSION = "14.50.35717"
_URL = "https://download.visualstudio.microsoft.com/download/pr/1ba1a05a-b180-4eff-ab21-8828f249aba7/{sha256}/{name}"

# (CPU the compiler runs on, CPU it builds for) -> package file name -> sha256.
_PACKAGES = {
    ("arm64", "arm64"): {
        "Microsoft.VC.14.50.18.0.Tools.HostARM64.TargetARM64.base.vsix": "3e2e3525c6d02c05f55266bbcc24a0866a282a88eb05d9c3bee93f5c215b2890",
        "Microsoft.VC.14.50.18.0.Tools.HostARM64.TargetARM64.Res.base.enu.vsix": "e4073050944e91e93198772cd982d25d549ddb39f9871e2996d294ea1477b802",
    },
    ("arm64", "x64"): {
        "Microsoft.VC.14.50.18.0.Tools.HostARM64.TargetX64.base.vsix": "c4c749f119040da1d27a32e19aead97f53c0ceaf48ee8e086be11c5126bf64f7",
        "Microsoft.VC.14.50.18.0.Tools.HostARM64.Targetx64.Res.base.enu.vsix": "6a6de8090754b70451716c1ddf0568c7391e16d9bf6b4121b60ba919a843d056",
    },
    ("x64", "arm64"): {
        "Microsoft.VC.14.50.18.0.Tools.HostX64.TargetARM64.base.vsix": "5429f355167b4053020590185d96c4f1c8fd85ed7469df63a4d5e5d53894c942",
        "Microsoft.VC.14.50.18.0.Tools.HostX64.TargetARM64.Res.base.enu.vsix": "6e75682f06ae38b2cbc179914c7147d1587adb164eaa07d78a225e0a3c73bfaf",
    },
    ("x64", "x64"): {
        "Microsoft.VC.14.50.18.0.Tools.HostX64.TargetX64.base.vsix": "03f56d24dd23314467144060c8ee70ca0fdd79a901b60e7d2f92f9cbe8d042cf",
        "Microsoft.VC.14.50.18.0.Tools.HostX64.TargetX64.Res.base.enu.vsix": "40bc5dd011e16ee46698a8e36e71f4c85ee34dbe938368b295ed27690c569860",
    },
}

# Host key -> Microsoft's name for its CPU.
MSVC_COMPILER_HOSTS = {
    "windows-aarch64": "arm64",
    "windows-x86_64": "x64",
}

def msvc_compiler_packages(host, arch):
    """Returns the packages of one compiler.

    Args:
        host: the host key of the machine it runs on, a key of `MSVC_COMPILER_HOSTS`.
        arch: Microsoft's name of the CPU it builds for, `x64` or `arm64`.

    Returns:
        A list of structs with the `url` and `sha256` of each package.
    """
    return [
        struct(sha256 = sha256, url = _URL.format(name = name, sha256 = sha256))
        for name, sha256 in _PACKAGES[(MSVC_COMPILER_HOSTS[host], arch)].items()
    ]

def _cc_msvc_compiler_impl(rctx):
    require_licenses(rctx, [VISUAL_STUDIO_LICENSE])
    for arch in rctx.attr.archs:
        for package in msvc_compiler_packages(rctx.attr.host, arch):
            rctx.download_and_extract(
                url = package.url,
                output = "bin/" + arch,
                sha256 = package.sha256,
                stripPrefix = "Contents/VC/Tools/MSVC/{}/bin/Host{}/{}".format(_VERSION, MSVC_COMPILER_HOSTS[rctx.attr.host], arch),
                type = "zip",
            )

        # cl.exe starts this program in the background to send usage data to Microsoft, and compiles without it.
        rctx.delete("bin/{}/vctip.exe".format(arch))
    rctx.file("BUILD.bazel", archive_build_file(rctx.attr.tools))

cc_msvc_compiler = repository_rule(
    implementation = _cc_msvc_compiler_impl,
    attrs = {
        "archs": attr.string_list(
            mandatory = True,
            doc = "The CPUs to build for, by Microsoft's names (`x64`, `arm64`).",
        ),
        "host": attr.string(
            mandatory = True,
            values = MSVC_COMPILER_HOSTS.keys(),
            doc = "The host key of the machine the compiler runs on.",
        ),
        "tools": attr.string_list(
            mandatory = True,
            doc = "The paths of the tools to export.",
        ),
    },
    doc = "Downloads Microsoft's compiler, once the Visual Studio license is accepted.",
)
