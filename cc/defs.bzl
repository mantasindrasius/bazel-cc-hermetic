"""Public rules of bazel_cc_hermetic."""

load("@cc_toolchains//:targets.bzl", "TARGETS", "TARGET_FAMILIES")
load("@rules_cc//cc:find_cc_toolchain.bzl", "find_cc_toolchain", "use_cc_toolchain")
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")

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

def _emscripten_module_impl(ctx):
    _check_target(ctx.attr.target, "emscripten_module")
    if TARGET_FAMILIES[ctx.attr.target] != "emscripten":
        fail("emscripten_module: cc.target '{}' is of the '{}' family, not 'emscripten'".format(
            ctx.attr.target,
            TARGET_FAMILIES[ctx.attr.target],
        ))
    cc_toolchain = find_cc_toolchain(ctx)
    wasm = ctx.actions.declare_file(ctx.label.name + ".wasm")
    linked = cc_common.link(
        # emcc names the module after the `.js` file. Bazel accepts no such extension from a toolchain.
        name = ctx.label.name + ".js",
        actions = ctx.actions,
        additional_inputs = ctx.files.additional_linker_inputs,
        additional_outputs = [wasm],
        cc_toolchain = cc_toolchain,
        feature_configuration = cc_common.configure_features(
            ctx = ctx,
            cc_toolchain = cc_toolchain,
            requested_features = ctx.features,
            unsupported_features = ctx.disabled_features,
        ),
        linking_contexts = [dep[CcInfo].linking_context for dep in ctx.attr.deps],
        # Last, so that it wins over the family's default.
        user_link_flags = [
            ctx.expand_location(opt, ctx.attr.additional_linker_inputs)
            for opt in ctx.attr.linkopts
        ] + ["-sSINGLE_FILE=0"],
    )
    files = depset([linked.executable, wasm])
    return [DefaultInfo(files = files, runfiles = ctx.runfiles(transitive_files = files))]

emscripten_module = rule(
    implementation = _emscripten_module_impl,
    doc = "Links `deps` with the emscripten cc.target named `target` into `<name>.js` and `<name>.wasm`.",
    attrs = {
        "additional_linker_inputs": attr.label_list(
            allow_files = True,
            doc = "Files `linkopts` names with `$(location ...)`, such as a `--js-library`.",
        ),
        "deps": attr.label_list(providers = [CcInfo]),
        "linkopts": attr.string_list(doc = "Flags of the link, such as `-sMODULARIZE=1`."),
        "target": attr.string(mandatory = True, doc = "A cc.target name; `<module>__<target>` for a non-root module's target."),
    },
    cfg = _target_transition,
    fragments = ["cpp"],
    toolchains = use_cc_toolchain(),
)
