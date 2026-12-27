//! Runs one tool of a zig archive (`zig cc`, `zig c++`, `zig ar`) for Bazel, on hosts without a POSIX
//! shell. Built by the `zig_launcher` rule with the archive's own zig. It does what the `sh` launchers
//! of the family table in `families.bzl` do; that table explains each rewrite.

const builtin = @import("builtin");
const std = @import("std");

/// Written by the `zig_launcher` rule: `role`, `subcommand` and `tool`, the execroot-relative zig.
const config = @import("config");

const Args = std.ArrayList([]const u8);

pub fn main(init: std.process.Init) !u8 {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);

    var argv: Args = .empty;
    try argv.appendSlice(arena, &.{ config.tool, config.subcommand });
    const role = comptime std.meta.stringToEnum(enum { ar, cc, cxx }, config.role).?;
    switch (role) {
        .ar => try appendArchiverArgs(arena, &argv, args[1..]),
        .cc => for (args[1..]) |arg| try argv.append(arena, arg),
        .cxx => for (args[1..]) |arg| if (!isRejectedLinkFlag(arg)) try argv.append(arena, arg),
    }

    // Concurrent zig processes of different copies of zig deadlock on one cache, so each copy has its own.
    const env = init.environ_map;
    const temporary = env.get(if (builtin.os.tag == .windows) "TEMP" else "TMPDIR") orelse
        if (builtin.os.tag == .windows) return error.TempIsNotSet else "/tmp";
    const tool = try std.Io.Dir.cwd().statFile(init.io, config.tool, .{});
    const cache = try std.fmt.allocPrint(arena, "{s}/zig-cache/{d}", .{ temporary, tool.inode });
    try env.put("ZIG_LOCAL_CACHE_DIR", cache);
    try env.put("ZIG_GLOBAL_CACHE_DIR", cache);

    // Relative, so the include paths zig reports are relative to the execution root.
    try env.put("ZIG_LIB_DIR", comptime std.fs.path.dirname(config.tool).? ++ "/lib");

    var child = try std.process.spawn(init.io, .{ .argv = argv.items, .environ_map = env });
    return switch (try child.wait(init.io)) {
        .exited => |code| code,
        else => 1,
    };
}

fn isRejectedLinkFlag(arg: []const u8) bool {
    for ([_][]const u8{ "-pie", "-Wl,-pie", "-Wl,-S", "-Wl,--strip-debug" }) |flag| {
        if (std.mem.eql(u8, arg, flag)) return true;
    }
    return false;
}

/// Turns llvm-libtool-darwin style arguments (`-D -static -o <archive> <objects>`) into `rcsD <archive>
/// <objects>`; llvm-ar style ones, which do not start with a dash, pass unchanged.
fn appendArchiverArgs(arena: std.mem.Allocator, argv: *Args, args: []const [:0]const u8) !void {
    if (args.len == 0 or !std.mem.startsWith(u8, args[0], "-")) {
        for (args) |arg| try argv.append(arena, arg);
        return;
    }
    var members: Args = .empty;
    var archive: ?[]const u8 = null;
    var i: usize = 0;
    while (i < args.len) : (i += 1) {
        const arg = args[i];
        if (std.mem.eql(u8, arg, "-o")) {
            i += 1;
            if (i < args.len) archive = args[i];
        } else if (!std.mem.eql(u8, arg, "-D") and !std.mem.eql(u8, arg, "-static") and
            !std.mem.eql(u8, arg, "-no_warning_for_no_symbols"))
        {
            try members.append(arena, arg);
        }
    }
    try argv.append(arena, "rcsD");
    if (archive) |path| try argv.append(arena, path);
    try argv.appendSlice(arena, members.items);
}
