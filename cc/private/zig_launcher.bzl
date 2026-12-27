"""`zig_launcher`: a native launcher for one tool role of the zig family.

The generated `sh` launchers of `archive_repo.bzl` cannot run on Windows. This rule compiles
`launcher/launcher.zig` with the archive's own zig instead, in an action that uses no shell.
"""

# Loaded by the generated hub repository.
visibility("public")

def _zig_launcher_impl(_ctx):
    # TODO(pr-3): implement
    fail("not implemented")

zig_launcher = rule(
    implementation = _zig_launcher_impl,
    doc = "Builds an executable that runs `tool` with the role's subcommand, environment and flag rewrites.",
    attrs = {
        "compiler": attr.label(
            mandatory = True,
            allow_single_file = True,
            cfg = "exec",
            executable = True,
            doc = "The zig binary that compiles the launcher.",
        ),
        "compiler_files": attr.label_list(
            allow_files = True,
            cfg = "exec",
            doc = "The files the compiling zig reads: its lib directory.",
        ),
        "role": attr.string(
            mandatory = True,
            values = ["ar", "cc", "cxx"],
            doc = "The tool role; selects the subcommand and the flag rewrites of the family table.",
        ),
        "tool": attr.label(
            mandatory = True,
            allow_single_file = True,
            doc = "The binary the launcher runs: the archive's zig.",
        ),
        "_src": attr.label(
            allow_single_file = True,
            default = "//cc/private/launcher:launcher.zig",
        ),
    },
    executable = True,
)
