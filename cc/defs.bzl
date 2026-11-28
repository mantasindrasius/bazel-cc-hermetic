"""Public rules of bazel_cc_hermetic."""

visibility("public")

def _platform_transition_impl(settings, attr):
    # All other settings are kept; only the platforms change.
    return {"//command_line_option:platforms": [attr.platform]}

_platform_transition = transition(
    implementation = _platform_transition_impl,
    inputs = [],
    outputs = ["//command_line_option:platforms"],
)

def _platform_binary_impl(ctx):
    # An attribute with a transition holds a list of the transitioned targets.
    dep = ctx.attr.binary[0]
    info = dep[DefaultInfo]
    binary = info.files_to_run.executable
    if binary == None:
        fail("platform_binary: the binary %s is not an executable target" % dep.label)

    # Bazel requires an executable rule to create its own executable: a
    # symlink to the transitioned binary, which `bazel run` can execute and
    # the byte-level checks read through.
    out = ctx.actions.declare_file(ctx.label.name)
    ctx.actions.symlink(output = out, target_file = binary)

    return [
        DefaultInfo(
            files = info.files,
            executable = out,
            runfiles = info.default_runfiles.merge(ctx.runfiles(files = [out])),
        ),
    ]

platform_binary = rule(
    implementation = _platform_binary_impl,
    doc = "Builds `binary` for `platform` (a transition on --platforms) and returns its file; executable when the input is.",
    attrs = {
        "binary": attr.label(
            mandatory = True,
            cfg = _platform_transition,
        ),
        "platform": attr.label(
            mandatory = True,
            doc = "A `platform()` target the binary is built for.",
        ),
    },
    executable = True,
)

def _cc_target_binary_impl(ctx):
    fail("not implemented")  # TODO(pr-1): implement

cc_target_binary = rule(
    implementation = _cc_target_binary_impl,
    doc = "Builds `binary` with the toolchain of the cc.target named `target` (its platform and the //cc:toolchain flag) and returns it.",
    attrs = {
        "binary": attr.label(mandatory = True),
        "target": attr.string(mandatory = True, doc = "The name of a cc.target in the root module."),
    },
    executable = True,
)

def _cc_target_test_impl(ctx):
    fail("not implemented")  # TODO(pr-1): implement

cc_target_test = rule(
    implementation = _cc_target_test_impl,
    doc = "Runs `test` built with the toolchain of the cc.target named `target`.",
    attrs = {
        "target": attr.string(mandatory = True, doc = "The name of a cc.target in the root module."),
        "test": attr.label(mandatory = True),
    },
    test = True,
)
