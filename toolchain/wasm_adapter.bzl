def _wasm_impl(settings, attr):
    return {
        "//command_line_option:platforms": ["//:wasm64"],
    }

wasm_transition = transition(
    implementation = _wasm_impl,
    inputs = [],
    outputs = [
        "//command_line_option:platforms",
    ],
)

def _wasm_adapter_impl(ctx):
    print("wasm_adapter_impl", ctx.file.dep)
    # ctx.outputs.wasm = ctx.file.dep

    return DefaultInfo(
        files = depset([ctx.file.dep]),
    )

wasm_adapter = rule(
    implementation = _wasm_adapter_impl,
    attrs = {
        "dep": attr.label(allow_single_file = True, cfg = wasm_transition),
        # "wasm": attr.output(),
        "_whitelist_function_transition": attr.label(default = "@bazel_tools//tools/whitelists/function_transition_whitelist"),
    },
)

