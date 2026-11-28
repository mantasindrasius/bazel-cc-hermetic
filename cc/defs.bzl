"""Public rules of bazel_cc_hermetic."""

def _platform_binary_impl(ctx):
    fail("not implemented")  # TODO(pr-2): implement

platform_binary = rule(
    implementation = _platform_binary_impl,
    doc = "Builds `binary` for `platform` (a transition on --platforms) and returns its file; executable when the input is.",
    attrs = {
        "binary": attr.label(mandatory = True),
        "platform": attr.label(mandatory = True),
    },
)
