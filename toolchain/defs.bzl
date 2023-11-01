
def _cli_tool_repo_impl(rctx):
  wrapper_sh = rctx.attr.target_name + ".sh"

  rctx.template(
    wrapper_sh,
    Label("//toolchain/templates:cli_tool.tpl.sh"),
    executable = True,
    substitutions = {
      "{tool_path}": _quote(str(rctx.path(Label(rctx.attr.target_tool)))),
    },
  )

  rctx.template(
    "BUILD",
    Label("//toolchain/templates:BUILD.cli_tool.bazel"),
    executable = False,
    substitutions = {
      "{name}": _quote(rctx.attr.target_name),
      "{src}": _quote(wrapper_sh),
      "{data}": ", ".join(_quote_list(rctx.attr.deps + [rctx.attr.target_tool])),
    },
  )

_cli_tool_repo = repository_rule(
  implementation = _cli_tool_repo_impl,
  attrs = {
    "target_tool": attr.string(mandatory=True),
    "target_name": attr.string(mandatory=False),
    "deps": attr.string_list(default = [])
  }
)

def cli_tool(name, target_tool, target_name = None, deps = []):
  _cli_tool_repo(
    name = name,
    target_tool = target_tool,
    target_name = target_name or name,
    deps = deps,
  )

def _quote_list(list):
  quoted = []

  for item in list:
    quoted.append(_quote(item))

  return quoted

def _quote(s):
  return "'" + s.replace("'", "'\\''") + "'"
