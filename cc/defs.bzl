"""Public rules of bazel_cc_hermetic."""

load("@cc_toolchains//:targets.bzl", "TARGETS")

visibility("public")

# The string flag that names the cc.target whose toolchains should serve a
# configuration. The hub's generated `toolchain()`s carry `target_settings`
# that match when it is empty (every toolchain, the default) or equal to the
# toolchain's target name.
_TOOLCHAIN_FLAG = "@bazel_cc_hermetic//cc:toolchain"

_TARGET_TRANSITION_OUTPUTS = [
    "//command_line_option:platforms",
    _TOOLCHAIN_FLAG,
]

def _target_transition_impl(settings, attr):
    # An unknown `target` keeps the incoming configuration: the rule's
    # implementation reports it. A transition that failed would abort the
    # analysis of every target that depends on the wrapper, and no
    # analysis test could assert on the message.
    if attr.target not in TARGETS:
        return {}
    return {
        "//command_line_option:platforms": ["@cc_toolchains//:" + attr.target],
        _TOOLCHAIN_FLAG: attr.target,
    }

_target_transition = transition(
    implementation = _target_transition_impl,
    inputs = [],
    outputs = _TARGET_TRANSITION_OUTPUTS,
)

def _check_target(target, kind):
    """Fails with the declared cc.target names when `target` is unknown."""
    if target not in TARGETS:
        fail(
            "{}: unknown cc.target '{}'; the workspace declares: {}".format(
                kind,
                target,
                ", ".join(TARGETS) or "none",
            ),
        )

def _platform_transition_impl(settings, attr):
    # All other settings are kept; only the platforms change.
    return {"//command_line_option:platforms": [attr.platform]}

_platform_transition = transition(
    implementation = _platform_transition_impl,
    inputs = [],
    outputs = ["//command_line_option:platforms"],
)

def _symlinked_executable(ctx, dep, kind):
    """Returns the providers that make `dep`'s executable this rule's own.

    Bazel requires an executable rule to create its own executable: a
    symlink to the transitioned binary (or test runner), which `bazel run`
    (or `bazel test`) can execute and the byte-level checks read through.
    """
    info = dep[DefaultInfo]
    binary = info.files_to_run.executable
    if binary == None:
        fail("%s: %s is not an executable target" % (kind, dep.label))

    # Windows only starts a file named `.exe`, so the symlink keeps the extension.
    name = ctx.label.name
    if binary.extension == "exe" and not name.endswith(".exe"):
        name += ".exe"
    out = ctx.actions.declare_file(name)
    ctx.actions.symlink(output = out, target_file = binary)

    return [
        DefaultInfo(
            files = info.files,
            executable = out,
            runfiles = info.default_runfiles.merge(ctx.runfiles(files = [out])),
        ),
    ]

def _platform_binary_impl(ctx):
    # An attribute with a transition holds a list of the transitioned targets.
    return _symlinked_executable(ctx, ctx.attr.binary[0], "platform_binary")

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
    _check_target(ctx.attr.target, "cc_target_binary")

    # An attribute with a transition holds a list of the transitioned targets.
    return _symlinked_executable(ctx, ctx.attr.binary[0], "cc_target_binary")

cc_target_binary = rule(
    implementation = _cc_target_binary_impl,
    doc = "Builds `binary` with the toolchain of the cc.target named `target` (its platform and the //cc:toolchain flag) and returns it.",
    attrs = {
        "binary": attr.label(
            mandatory = True,
            cfg = _target_transition,
        ),
        "target": attr.string(mandatory = True, doc = "A cc.target name; `<module>__<target>` for a non-root module's target."),
    },
    executable = True,
)

def _cc_target_test_impl(ctx):
    _check_target(ctx.attr.target, "cc_target_test")

    # An attribute with a transition holds a list of the transitioned targets.
    return _symlinked_executable(ctx, ctx.attr.test[0], "cc_target_test")

cc_target_test = rule(
    implementation = _cc_target_test_impl,
    doc = "Runs `test` built with the toolchain of the cc.target named `target`.",
    attrs = {
        "target": attr.string(mandatory = True, doc = "A cc.target name; `<module>__<target>` for a non-root module's target."),
        "test": attr.label(
            mandatory = True,
            cfg = _target_transition,
        ),
    },
    test = True,
)
