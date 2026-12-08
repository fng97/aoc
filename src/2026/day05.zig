const std = @import("std");
const expectEqual = std.testing.expectEqual;

const Button = union(enum) {
    append: u8,
    multiply: u8,
    divide: u8,
    replace: struct { prev: u8, with: u8 },
    to_octal,
    backspace,

    fn init(code: []const u8) Button {
        return if (std.mem.eql(u8, code, "oct"))
            .to_octal
        else if (std.mem.eql(u8, code, "bksp"))
            .backspace
        else if (std.mem.find(u8, code, "->") != null)
            .{ .replace = .{ .prev = code[0], .with = code[3] } }
        else if (std.mem.findScalar(u8, code, '/') != null)
            .{ .divide = code[1] }
        else if (std.mem.findScalar(u8, code, '*') != null)
            .{ .multiply = code[1] }
        else
            .{ .append = code[0] };
    }

    const DigitLimit = union(enum) {
        unlimited,
        limit: u8,

        fn limited(limit: u8) DigitLimit {
            return .{ .limit = limit };
        }
    };

    fn apply(button: Button, prev: usize, digit_limit: DigitLimit) !usize {
        var buffer: [8]u8 = undefined;
        var writer: std.Io.Writer = .fixed(&buffer);

        switch (button) {
            .append => |c| {
                try writer.print("{d}", .{prev});
                try writer.writeByte(c);
            },
            .multiply => |c| {
                const digit = try std.fmt.charToDigit(c, 10);
                try writer.print("{d}", .{prev * digit});
            },
            .divide => |c| {
                const digit = try std.fmt.charToDigit(c, 10);
                try writer.print("{d}", .{prev / digit});
            },
            .replace => |replace| {
                try writer.print("{d}", .{prev});
                for (writer.buffered()) |*c| c.* =
                    if (c.* == replace.prev) replace.with else c.*;
            },
            .to_octal => try writer.print("{o}", .{prev}),
            .backspace => try writer.print("{d}", .{prev / 10}),
        }

        if (digit_limit == .limit and writer.buffered().len > digit_limit.limit)
            return prev;

        return try std.fmt.parseInt(usize, writer.buffered(), 10);
    }

    test apply {
        try expectEqual(9, apply(Button{ .append = '9' }, 0, .unlimited));
        try expectEqual(99, apply(Button{ .append = '9' }, 9, .unlimited));
        try expectEqual(0, apply(Button{ .multiply = '9' }, 0, .unlimited));
        try expectEqual(81, apply(Button{ .multiply = '9' }, 9, .unlimited));
        try expectEqual(9, apply(Button{ .divide = '9' }, 81, .unlimited));
        try expectEqual(909, apply(Button{
            .replace = .{ .prev = '1', .with = '9' },
        }, 101, .unlimited));
        try expectEqual(9, apply(Button{
            .replace = .{ .prev = '0', .with = '9' },
        }, 0, .unlimited));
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
    for (buttons) |button| {
        try screens(buttons, seen, try button.apply(screen, .limited(4)));
    }
}

fn part1(input: []const u8) !usize {
    var buttons_buffer: [16]Button = undefined;
    var buttons: std.ArrayList(Button) = .initBuffer(&buttons_buffer);
    var codes = std.mem.tokenizeAny(u8, input, "] [\n");
    while (codes.next()) |code| buttons.appendAssumeCapacity(.init(code));

    var seen: std.bit_set.Static(16 * 1024) = .empty;
    try screensThreeButtonPresses(buttons.items, &seen, 0, 0);
    var it = seen.iterator(.{});
    var sum: usize = 0;
    while (it.next()) |screen| sum += screen;
    return sum;
}

test part1 {
    try expectEqual(4268, try part1("[9] [*9] [/2] [1->9] [oct] [bksp]"));
    try expectEqual(23815, try part1(@embedFile("input/day05.txt")));
}

fn part2(input: []const u8) !usize {
    var buttons_buffer: [16]Button = undefined;
    var buttons: std.ArrayList(Button) = .initBuffer(&buttons_buffer);
    var codes = std.mem.tokenizeAny(u8, input, "] [\n");
    while (codes.next()) |code| buttons.appendAssumeCapacity(.init(code));

    var seen: std.bit_set.Static(16 * 1024) = .empty;
    try screens(buttons.items, &seen, 0);
    var it = seen.iterator(.{});
    var sum: usize = 0;
    while (it.next()) |screen| sum += screen;
    return sum;
}

test part2 {
    try expectEqual(35332647, try part2("[9] [*9] [/2] [1->9] [oct] [bksp]"));
    try expectEqual(38437889, try part2(@embedFile("input/day05.txt")));
}
