"""`zig_launcher`: a native launcher for one tool role of the zig family.

The generated `sh` launchers of `archive_repo.bzl` cannot run on Windows. This rule compiles
`launcher/launcher.zig` with the archive's own zig instead, in an action that uses no shell.
"""

load("//cc/private:families.bzl", "FAMILIES")

# Loaded by the generated hub repository.
visibility("public")

def _zig_launcher_impl(ctx):
    compiler = ctx.executable.compiler
    tool = ctx.file.tool.path

    # Windows starts only `.exe` files. A tool in the execution root itself needs a directory: a bare
    # name would be looked up in PATH.
    launcher = ctx.actions.declare_file(ctx.label.name + (".exe" if compiler.extension == "exe" else ""))
    config = ctx.actions.declare_file(ctx.label.name + ".config.zig")
    ctx.actions.write(config, "".join([
        "pub const {} = {};\n".format(name, json.encode(value))
        for name, value in [
            ("role", ctx.attr.role),
            ("subcommand", FAMILIES["zig"].subcommands[ctx.attr.role]),
            ("tool", tool if "/" in tool else "./" + tool),
        ]
    ]))

    # A cache of its own: concurrent zig processes can deadlock on a shared one.
    cache = launcher.path + ".cache"
    args = ctx.actions.args()
    args.add("build-exe")
    args.add_all(["-O", "ReleaseSmall", "-fstrip", "-fsingle-threaded", "-mcpu=baseline"])
    args.add_all(["--cache-dir", cache, "--global-cache-dir", cache])
    args.add(launcher, format = "-femit-bin=%s")
    args.add_all(["--dep", "config"])
    args.add(ctx.file._src, format = "-Mroot=%s")
    args.add(config, format = "-Mconfig=%s")
    ctx.actions.run(
        executable = compiler,
        arguments = [args],
        inputs = depset([config, ctx.file._src], transitive = [target.files for target in ctx.attr.compiler_files]),
        outputs = [launcher],
        mnemonic = "ZigLauncher",
        progress_message = "Building the zig launcher %{label}",
    )
    return [DefaultInfo(
        executable = launcher,
        files = depset([launcher]),
        runfiles = ctx.runfiles([ctx.file.tool]),
    )]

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
