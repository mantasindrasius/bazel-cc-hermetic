"""Builds a target's files for another platform, for targets that are not executables."""

def _platform_transition_impl(_settings, attr):
    return {"//command_line_option:platforms": [attr.platform]}

_platform_transition = transition(
    implementation = _platform_transition_impl,
    inputs = [],
    outputs = ["//command_line_option:platforms"],
)

def _platform_files_impl(ctx):
    return [DefaultInfo(files = ctx.attr.src[0][DefaultInfo].files)]

platform_files = rule(
    implementation = _platform_files_impl,
    attrs = {
        "platform": attr.label(mandatory = True),
        "src": attr.label(cfg = _platform_transition, mandatory = True),
    },
)
