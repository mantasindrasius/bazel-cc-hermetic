"""The names a target system gives to linked files (`.exe`, `.dll`)."""

visibility(["//cc:__subpackages__"])

def artifact_name_patterns(target_compatible_with):
    """Returns the artifact name patterns of a target's toolchains.

    Args:
        target_compatible_with: the constraint labels of the `cc.target`, as strings.

    Returns:
        A list of structs with `name`, `category` (a label of `@rules_cc//cc/toolchains/artifacts`),
        `prefix` and `extension`; empty for a target that uses Bazel's default names.
    """

    # TODO(pr-1): implement
    return []
