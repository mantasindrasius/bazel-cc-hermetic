"""Which C++ toolchain a platform resolves (issue #34).

`cc_toolchain_probe(platform = …)` builds in that platform's configuration and writes the resolved
C++ toolchain's compiler executable path to `<name>.txt`. A test then greps the path: two targets
with the same cpu/os (esp32 and esp8266) must each resolve their own toolchain.
"""

load("@rules_cc//cc:find_cc_toolchain.bzl", "CC_TOOLCHAIN_TYPE", "find_cc_toolchain")

def _platform_transition_impl(_settings, attr):
    return {"//command_line_option:platforms": [str(attr.platform)]}

_platform_transition = transition(
    implementation = _platform_transition_impl,
    inputs = [],
    outputs = ["//command_line_option:platforms"],
)

def _cc_toolchain_probe_impl(ctx):
    cc_toolchain = find_cc_toolchain(ctx)
    out = ctx.actions.declare_file(ctx.label.name + ".txt")
    ctx.actions.write(out, cc_toolchain.compiler_executable + "\n")
    return [DefaultInfo(files = depset([out]))]

cc_toolchain_probe = rule(
    implementation = _cc_toolchain_probe_impl,
    cfg = _platform_transition,
    attrs = {
        "platform": attr.label(mandatory = True, doc = "The platform whose C++ toolchain to resolve."),
    },
    toolchains = [CC_TOOLCHAIN_TYPE],
    fragments = ["cpp"],
)
