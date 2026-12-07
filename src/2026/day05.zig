const std = @import("std");
const expectEqual = std.testing.expectEqual;

const Solutions = struct { part1: usize, part2: usize };

const Button = union(enum) {
    append: u8,
    multiply: u8,
    divide: u8,
    replace: struct { prev: u8, with: u8 },
    to_octal,
    backspace,

    fn apply(button: Button, prev: usize, digit_limit: union(enum) {
        unlimited,
        limit: u8,

        fn limited(limit: u8) @This() {
            return .{ .limit = limit };
        }
    }) !usize {
        var buffer: [8]u8 = undefined;
        var writer: std.Io.Writer = .fixed(&buffer);

        switch (button) {
            .append => |c| {
                try writer.print("{d}", .{prev});
                try writer.writeByte(c);
            },
            .multiply => |c| try writer.print("{d}", .{prev * try std.fmt.charToDigit(c, 10)}),
            .divide => |c| try writer.print("{d}", .{prev / try std.fmt.charToDigit(c, 10)}),
            .replace => |replace| {
                try writer.print("{d}", .{prev});
                for (writer.buffered()) |*c| c.* =
                    if (c.* == replace.prev) replace.with else c.*;
            },
            .to_octal => try writer.print("{o}", .{prev}),
            .backspace => try writer.print("{d}", .{if (prev == 0) 0 else prev / 10}),
        }

        if (digit_limit == .limit and writer.buffered().len > digit_limit.limit) return prev;

        return try std.fmt.parseInt(usize, writer.buffered(), 10);
    }

    test apply {
        try expectEqual(9, apply(Button{ .append = '9' }, 0, .unlimited));
        try expectEqual(99, apply(Button{ .append = '9' }, 9, .unlimited));
        try expectEqual(0, apply(Button{ .multiply = '9' }, 0, .unlimited));
        try expectEqual(81, apply(Button{ .multiply = '9' }, 9, .unlimited));
        try expectEqual(9, apply(Button{ .divide = '9' }, 81, .unlimited));
        try expectEqual(909, apply(Button{ .replace = .{ .prev = '1', .with = '9' } }, 101, .unlimited));
        try expectEqual(9, apply(Button{ .replace = .{ .prev = '0', .with = '9' } }, 0, .unlimited));
        try expectEqual(173, apply(Button.to_octal, 123, .unlimited));
        try expectEqual(255, apply(Button.to_octal, 173, .unlimited));
        try expectEqual(2, apply(Button.backspace, 26, .unlimited));
        try expectEqual(0, apply(Button.backspace, 2, .unlimited));

        try expectEqual(12, apply(Button{ .append = '3' }, 12, .limited(2)));
        try expectEqual(50, apply(Button{ .multiply = '2' }, 50, .limited(2)));
    }
};

// Record screen for every possible permutation of up to 3 button presses.
fn screensThreeButtonPresses(
    buttons: []const Button,
    seen: anytype,
    pressed: usize,
    screen: usize,
) !void {
    const pressed_max = 3;
    if (pressed > pressed_max - 1) return;
    for (buttons) |button| {
        const screen_after = try button.apply(screen, .unlimited);
        seen.set(screen_after);
        try screensThreeButtonPresses(buttons, seen, pressed + 1, screen_after);
    }
}

fn screens(buttons: []const Button, seen: anytype, screen: usize) !void {
    if (seen.isSet(screen)) return;
    seen.set(screen);
    for (buttons) |button| try screens(buttons, seen, try button.apply(screen, .limited(4)));
}

fn y26d05(input: []const u8) !Solutions {
    var buttons_buffer: [16]Button = undefined;
    var buttons: std.ArrayList(Button) = .initBuffer(&buttons_buffer);

    var button_codes = std.mem.tokenizeAny(u8, input, "] [\n");
    while (button_codes.next()) |button| buttons.appendAssumeCapacity(
        if (std.mem.eql(u8, button, "oct"))
            .to_octal
        else if (std.mem.eql(u8, button, "bksp"))
            .backspace
        else if (std.mem.find(u8, button, "->") != null)
            .{ .replace = .{ .prev = button[0], .with = button[3] } }
        else if (std.mem.findScalar(u8, button, '/') != null)
            .{ .divide = button[1] }
        else if (std.mem.findScalar(u8, button, '*') != null)
            .{ .multiply = button[1] }
        else
            .{ .append = button[0] },
    );

    var seen: std.bit_set.Static(16 * 1024) = .empty;
    return .{
        .part1 = blk: {
            try screensThreeButtonPresses(buttons.items, &seen, 0, 0);
            var it = seen.iterator(.{});
            var sum: usize = 0;
            while (it.next()) |screen| sum += screen;
            break :blk sum;
        },
        .part2 = blk: {
            seen.unsetAll();
            try screens(buttons.items, &seen, 0);
            var it = seen.iterator(.{});
            var sum: usize = 0;
            while (it.next()) |screen| sum += screen;
            break :blk sum;
        },
    };
}

test y26d05 {
    const example_solutions = try y26d05("[9] [*9] [/2] [1->9] [oct] [bksp]");
    try expectEqual(4268, example_solutions.part1);
    try expectEqual(35332647, example_solutions.part2);

    const solutions = try y26d05(@embedFile("input/day05.txt"));
    try expectEqual(23815, solutions.part1);
    try expectEqual(38437889, solutions.part2);
}
