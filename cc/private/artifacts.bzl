"""The names a target system gives to linked files (`.exe`, `.dll`)."""

visibility(["//cc:__subpackages__"])

_CATEGORIES = "@rules_cc//cc/toolchains/artifacts:"

# Windows only starts a file named `.exe`, and its loader looks for `.dll` files.
_WINDOWS_PATTERNS = [
    struct(
        name = "windows_executable_name",
        category = _CATEGORIES + "executable",
        prefix = "",
        extension = ".exe",
    ),
    struct(
        name = "windows_dynamic_library_name",
        category = _CATEGORIES + "dynamic_library",
        prefix = "",
        extension = ".dll",
    ),
]

def _is_windows(constraint):
    # The extension passes a tag's labels as canonical strings (`@@platforms//os:windows`).
    return constraint.endswith("platforms//os:windows")

def artifact_name_patterns(target_compatible_with):
    """Returns the artifact name patterns of a target's toolchains.

    Args:
        target_compatible_with: the constraint labels of the `cc.target`, as strings.

    Returns:
        A list of structs with `name`, `category` (a label of `@rules_cc//cc/toolchains/artifacts`),
        `prefix` and `extension`; empty for a target that uses Bazel's default names.
    """
    for constraint in target_compatible_with:
        if _is_windows(constraint):
            return _WINDOWS_PATTERNS
    return []
