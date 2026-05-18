const std = @import("std");
const Io = std.Io;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const alloc = init.gpa;

    var args = init.minimal.args.iterate();
    _ = args.next();

    var source: []u8 = undefined;

    if (args.next()) |file_path| {
        source = try std.Io.Dir.cwd().readFileAlloc(
            io,
            file_path,
            alloc,
            .unlimited,
        );
    } else {
        std.debug.print("Missing length file!!!\n", .{});
        std.process.exit(1);
    }

    var stack: std.ArrayList(u8) = .empty;
    defer stack.deinit(alloc);

    var lines = std.mem.tokenizeAny(u8, source, "\n");
    var lines_list: std.ArrayList([]const u8) = .empty;
    defer lines_list.deinit(alloc);

    while (lines.next()) |line| try lines_list.append(alloc, line);

    var pointer: usize = 0;

    const stdin = std.Io.File.stdin();
    var buffer: [1]u8 = undefined;
    var reader = stdin.reader(io, &buffer);

    while (pointer < lines_list.items.len) {
        switch (lines_list.items[pointer].len) {
            9 => {
                // inp
                const byte = try reader.interface.takeByte();
                try stack.append(alloc, byte);
            },
            10 => {
                // add
                const a = stack.pop().?;
                const b = stack.pop().?;

                try stack.append(alloc, a + b);
            },
            11 => {
                // sub
                const a = stack.pop().?;
                const b = stack.pop().?;

                try stack.append(alloc, b - a);
            },
            12 => {
                // dup
                const a = stack.pop().?;

                try stack.append(alloc, a);
                try stack.append(alloc, a);
            },
            13 => {
                // cond
                const a = stack.pop().?;

                if (a == 0) {
                    pointer += 1;
                    const next = lines_list.items[pointer].len;
                    if (next == 14 or next == 25) pointer += 1;
                }
            },
            14 => {
                // gotou
                const next = lines_list.items[pointer + 1].len;
                pointer = @as(usize, next - 2);
            },
            15 => {
                // outn
                const a = stack.pop().?;
                std.debug.print("{}", .{a});
            },
            16 => {
                // outa
                const a = stack.pop().?;
                std.debug.print("{c}", .{a});
            },
            17 => {
                // rol
                const a = stack.pop().?;
                try stack.insert(alloc, 0, a);
            },
            18 => {
                // swap
                const a = stack.pop().?;
                const b = stack.pop().?;

                try stack.append(alloc, a);
                try stack.append(alloc, b);
            },
            20 => {
                // mul
                const a = stack.pop().?;
                const b = stack.pop().?;

                try stack.append(alloc, a * b);
            },
            21 => {
                // div
                const a = stack.pop().?;
                const b = stack.pop().?;

                try stack.append(alloc, b / a);
            },
            23 => {
                // pop
                _ = stack.pop();
            },
            24 => {
                // gotos
                const goto = stack.pop().?;
                pointer = @as(usize, goto - 2);
            },
            25 => {
                // push
                const line = lines_list.items[pointer + 1].len;
                pointer += 1;

                try stack.append(alloc, @truncate(line));
            },
            27 => {
                // ror
                const a = stack.orderedRemove(0);
                try stack.append(alloc, a);
            },
            else => {},
        }

        pointer += 1;
    }

    defer alloc.free(source);
}
