
def _virtual_machine_repository_impl(rctx):
  rctx.file("BUILD", """package(default_visibility = ["//visibility:public"])

load("@rules_python//python:defs.bzl", "py_binary")

py_binary(
  name = "{name}",
)
""")

_virtual_machine_repository = repository_rule(
  implementation = _virtual_machine_repository_impl,
  attrs = {
    "ram_mb": attr.int(mandatory = True),
    "architecture": attr.string(mandatory = True),
    "drives": attr.string_list(),
  },
)

def virtual_machine(
  name,
  ram_mb,
  architecture,
  drives = [],
):
  _virtual_machine_repository(
    name = name,
    ram_mb = ram_mb,
    architecture = architecture,
    drives = drives,
  )
