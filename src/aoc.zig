const std = @import("std");
const assert = std.debug.assert;
const expectEqual = std.testing.expectEqual;
const expect = std.testing.expect;

const print_solutions = @import("options").print_solutions;

const Solutions = struct { part1: usize, part2: usize };

fn print(comptime src: std.builtin.SourceLocation, solutions: Solutions) void {
    if (print_solutions) {
        comptime assert(std.mem.startsWith(u8, src.fn_name, "decltest."));
        std.debug.print(
            "{s}: part1={d: <8} part2={d}\n",
            .{ src.fn_name["decltest.".len..], solutions.part1, solutions.part2 },
        );
    }
}

test {
    std.testing.refAllDecls(@This());
}

// Initial counts are O(n). Finding min/max 3 is O(N * 2 (3 log 3)). I think min-max heap would
// be slightly slower because (in this case) log2(2000) < 2 * 3 * log2(3).
fn y26d01(allocator: std.mem.Allocator, input: []const u8) !Solutions {
    var map: std.AutoHashMap(u16, u16) = .init(allocator);
    defer map.deinit();

    var lines = std.mem.tokenizeScalar(u8, input, '\n');
    while (lines.next()) |line| {
        const id = try std.fmt.parseInt(u16, line, 10);
        const entry = try map.getOrPut(id);
        entry.value_ptr.* = if (entry.found_existing) entry.value_ptr.* + 1 else 0;
    }

    const Count = struct {
        const Count = @This();

        id: u16,
        count: u16,

        fn lessThan(_: void, lhs: Count, rhs: Count) bool {
            return lhs.count < rhs.count;
        }
    };

    var max3: [3]Count =
        @splat(.{ .id = undefined, .count = 0 });
    var min3: [3]Count =
        @splat(.{ .id = undefined, .count = std.math.maxInt(u16) });

    var counts = map.iterator();
    while (counts.next()) |entry| {
        const id = entry.key_ptr.*;
        const count = entry.value_ptr.*;
        if (count > max3[0].count) {
            max3[0] = .{ .id = id, .count = count };
            std.mem.sort(Count, &max3, {}, Count.lessThan);
        }
        if (count < min3[2].count) {
            min3[2] = .{ .id = id, .count = count };
            std.mem.sort(Count, &min3, {}, Count.lessThan);
        }
    }

    var max3_product: u32 = 1;
    var min3_product: u32 = 1;
    for (max3) |max| max3_product *= max.id;
    for (min3) |min| min3_product *= min.id;
    return .{ .part1 = max3_product, .part2 = min3_product };
}

test y26d01 {
    const allocator = std.testing.allocator;

    const example_solutions = try y26d01(allocator,
        \\57
        \\57
        \\55
        \\57
        \\76
        \\78
        \\57
        \\45
        \\43
        \\78
        \\43
        \\76
        \\43
        \\78
        \\57
        \\45
        \\57
        \\76
        \\43
        \\43
        \\76
    );
    try expectEqual(186276, example_solutions.part1);
    try expectEqual(193050, example_solutions.part2);

    const solutions = try y26d01(allocator, @embedFile("input/y26d01.txt"));
    try expectEqual(39288496, solutions.part1);
    try expectEqual(102181716, solutions.part2);
    print(@src(), solutions);
}

// Part 1 is O(n). Part 2 is O(w), where w is the number of waypoints.
fn y26d02(input: []const u8) Solutions {
    const Waypoint = enum(u8) {
        const Waypoint = @This();
        const count: u8 = std.enums.values(Waypoint).len;

        red = 0,
        orange = 1,
        yellow = 2,
        green = 3,
        blue = 4,
        violet = 5,

        fn distance(origin: Waypoint, target: Waypoint) u8 {
            const o = @backingInt(origin);
            const t = @backingInt(target);
            const d: u8 = (t + count - o - 1) % count + 1;
            assert(d > 0);
            assert(d <= 6);
            return d;
        }

        test distance {
            for (std.enums.values(Waypoint)) |w| try expectEqual(6, distance(w, w));
            try expectEqual(1, distance(.red, .orange));
            try expectEqual(3, distance(.orange, .blue));
            try expectEqual(5, distance(.green, .yellow));
        }

        fn prev(origin: Waypoint) Waypoint {
            return @fromBackingInt((@backingInt(origin) + count - 1) % count);
        }

        test prev {
            try expectEqual(.violet, prev(.red));
            try expectEqual(.red, prev(.orange));
            try expectEqual(.blue, prev(.violet));
        }
    };

    // Keep track of how many of each waypoint there are (used for part 2).
    var counts: std.enums.EnumArray(Waypoint, u16) = .initFill(0);

    var distance: u16 = 0;
    var waypoint: Waypoint = .red;
    for (input) |c| {
        const waypoint_next: Waypoint = switch (c) {
            'r' => .red,
            'o' => .orange,
            'y' => .yellow,
            'g' => .green,
            'b' => .blue,
            'v' => .violet,
            '\n' => continue,
            else => std.debug.panic("invalid waypoint colour: {c}", .{c}),
        };
        counts.getPtr(waypoint_next).* += 1;
        distance += waypoint.distance(waypoint_next);
        waypoint = waypoint_next;
    }

    // The furthest away is the same waypoint (full loop). The next furthest is the waypoint before.
    // Do as many full loops as possible, then move to the next furthest waypoint. Start at red, so
    // traveled zero distance to red, then as many full loops of red as we have available. When we
    // get back to red, we're done.
    const loop = Waypoint.red.distance(.red);
    var distance2: u16 = counts.getPtrConst(.red).* * loop;
    var curr: Waypoint = .red;
    var next = curr.prev();
    while (next != .red) : (next = next.prev()) {
        const count = counts.getPtrConst(next).*;
        if (count == 0) continue; // we don't stop at this waypoint
        distance2 += curr.distance(next); // add distance to get to waypoint
        distance2 += (count - 1) * loop; // do the remaining full loops we can do
        curr = next;
    }

    return .{ .part1 = distance, .part2 = distance2 };
}

test y26d02 {
    try expectEqual(11, y26d02("roygbv").part1);
    try expectEqual(30, y26d02("vbgyor").part1);
    try expectEqual(35, y26d02("vvvvvv").part1);

    try expectEqual(32, y26d02("rybryb").part2);
    try expectEqual(33, y26d02("vrvbvg").part2);
    try expectEqual(55, y26d02("groovyyoyo").part2);
    try expectEqual(103, y26d02("roygbvroygbvroygbv").part2);

    const solutions = y26d02(@embedFile("input/y26d02.txt"));
    try expectEqual(3544, solutions.part1);
    print(@src(), solutions);
}

fn y26d03(input: []const u8) Solutions {
    const Vertex = struct {
        const Vertex = @This();

        x: i16,
        y: i16,

        const Iterator = struct {
            x: i16,
            y: i16,
            dx: i16,
            dy: i16,
            index: usize,

            fn next(it: *Iterator) ?Vertex {
                assert(it.index != 0); // zeroth vertex passed in init
                if (it.index > 3) return null; // four vertices in a square
                const x = it.x;
                const y = it.y;
                it.* = it.rotate();
                return .{ .x = x, .y = y };
            }

            fn rotate(it: Iterator) Iterator {
                return .{
                    .x = it.x + it.dx,
                    .y = it.y + it.dy,
                    .dx = -it.dy,
                    .dy = it.dx,
                    .index = it.index + 1,
                };
            }
        };

        // Given the top left vertex and the vector (dx, dy) from it to the top right vertex,
        // iterate over the remaining vertices in the square.
        fn iterator(tl_x: usize, tl_y: usize, dx_start: usize, dy_start: usize) Iterator {
            const x: i16 = @intCast(tl_x);
            const y: i16 = @intCast(tl_y);
            const dx: i16 = @intCast(dx_start);
            const dy: i16 = @intCast(dy_start);
            const it: Iterator = .{ .x = x, .y = y, .dx = dx, .dy = dy, .index = 0 };
            return it.rotate();
        }

        test Iterator {
            {
                var it = Vertex.iterator(0, 0, 1, 0);
                try expectEqual(Vertex{ .x = 1, .y = 0 }, it.next());
                try expectEqual(Vertex{ .x = 1, .y = 1 }, it.next());
                try expectEqual(Vertex{ .x = 0, .y = 1 }, it.next());
                try expectEqual(null, it.next());
            }
            {
                var it = Vertex.iterator(0, 0, 2, 0);
                try expectEqual(Vertex{ .x = 2, .y = 0 }, it.next());
                try expectEqual(Vertex{ .x = 2, .y = 2 }, it.next());
                try expectEqual(Vertex{ .x = 0, .y = 2 }, it.next());
                try expectEqual(null, it.next());
            }
            {
                var it = Vertex.iterator(0, 0, 1, 1);
                try expectEqual(Vertex{ .x = 1, .y = 1 }, it.next());
                try expectEqual(Vertex{ .x = 0, .y = 2 }, it.next());
                try expectEqual(Vertex{ .x = -1, .y = 1 }, it.next());
                try expectEqual(null, it.next());
            }
            {
                var it = Vertex.iterator(5, 7, 2, 1);
                try expectEqual(Vertex{ .x = 7, .y = 8 }, it.next());
                try expectEqual(Vertex{ .x = 6, .y = 10 }, it.next());
                try expectEqual(Vertex{ .x = 4, .y = 9 }, it.next());
                try expectEqual(null, it.next());
            }
            {
                var it = Vertex.iterator(0, 0, 1, 2);
                try expectEqual(Vertex{ .x = 1, .y = 2 }, it.next());
                try expectEqual(Vertex{ .x = -1, .y = 3 }, it.next());
                try expectEqual(Vertex{ .x = -2, .y = 1 }, it.next());
                try expectEqual(null, it.next());
            }
        }
    };

    const Grid = struct {
        const Grid = @This();

        text: []const u8,
        width: u16,

        fn init(text: []const u8) Grid {
            return .{
                .text = text,
                .width = @intCast(std.mem.findScalar(u8, text, '\n').?),
            };
        }

        fn treeAt(grid: *const Grid, x: usize, y: usize) bool {
            assert(x < grid.width);
            assert(y < grid.width);
            const line_size = grid.width + 1; // +1 for newline
            const offset = line_size * y + x;
            return grid.text[offset] == '#';
        }

        fn squareAt(grid: *const Grid, x: usize, y: usize, dx: usize, dy: usize) bool {
            assert(x < grid.width);
            assert(y < grid.width);
            if (!grid.treeAt(x, y)) return false;
            var it = Vertex.iterator(x, y, dx, dy);
            while (it.next()) |v| {
                if (v.x < 0 or v.x >= grid.width) return false;
                if (v.y < 0 or v.y >= grid.width) return false;
                if (!grid.treeAt(@intCast(v.x), @intCast(v.y))) return false;
            }
            return true;
        }

        test Grid {
            {
                const grid: Grid = .init(
                    \\#.
                    \\.#
                );
                for (0..2) |y| for (0..2) |x| try expect(!grid.squareAt(x, y, 1, 0));
                try expect(grid.treeAt(0, 0));
                try expect(grid.treeAt(1, 1));
                try expect(!grid.treeAt(0, 1));
                try expect(!grid.treeAt(1, 0));
            }
            {
                const grid: Grid = .init(
                    \\###
                    \\###
                    \\###
                );
                for (0..3) |y| for (0..3) |x| try expect(grid.treeAt(x, y));
                // There are four little squares, e.g. (0, 0), (0, 1), (1, 0), (1, 1).
                for (0..2) |y| for (0..2) |x| try expect(grid.squareAt(x, y, 1, 0));
                // There's one big square.
                try expect(grid.squareAt(0, 0, 2, 0));
                // There's one diamond.
                try expect(grid.squareAt(1, 0, 1, 1));
            }
        }
    };

    const grid: Grid = .init(input);

    var square_count: u16 = 0;
    var square_count2: u16 = 0; // includes rotated squares
    // (x, y) is always the top left corner, even rotated. Check for rotations 0 <= degrees < 90.
    // In other words, dx > 0 and dy >= 0. There is never a top left vertex on the final column or
    // bottom row, so we can skip grid.width - 1 in the x and y loops.
    for (0..grid.width - 1) |y| for (0..grid.width - 1) |x| {
        if (!grid.treeAt(x, y)) continue;
        // Try all possible widths and rotations.
        for (1..grid.width) |dx_max| for (1..dx_max + 1) |dx| {
            const dy = dx_max - dx;
            if (!grid.squareAt(x, y, dx, dy)) continue;
            square_count += if (dy == 0) 1 else 0;
            square_count2 += 1;
        };
    };

    return .{ .part1 = square_count, .part2 = square_count2 };
}

test y26d03 {
    try expectEqual(1, y26d03(
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    ).part1);

    try expectEqual(1, y26d03(
        \\.#..#
        \\.....
        \\.....
        \\.#..#
        \\.....
    ).part1);

    try expectEqual(1, y26d03(
        \\.....
        \\.....
        \\.##..
        \\.##..
        \\.....
    ).part1);

    try expectEqual(1, y26d03(
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ).part1);

    try expectEqual(2, y26d03(
        \\#..#
        \\.##.
        \\.##.
        \\#..#
    ).part1);

    try expectEqual(2, y26d03(
        \\#...#
        \\.....
        \\..#.#
        \\.....
        \\#.#.#
    ).part1);

    try expectEqual(2, y26d03(
        \\#...#..
        \\.......
        \\..#...#
        \\.......
        \\#...#..
        \\.......
        \\..#...#
    ).part1);

    try expectEqual(2, y26d03(
        \\.##..
        \\.##.#
        \\.....
        \\#.##.
        \\..##.
    ).part1);

    try expectEqual(5, y26d03(
        \\#.#.#
        \\.....
        \\#.#.#
        \\.....
        \\#.#.#
    ).part1);

    try expectEqual(30, y26d03(
        \\#####
        \\#####
        \\#####
        \\#####
        \\#####
    ).part1);

    try expectEqual(1, y26d03(
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    ).part2);

    try expectEqual(1, y26d03(
        \\.#...
        \\....#
        \\.....
        \\#....
        \\...#.
    ).part2);

    try expectEqual(1, y26d03(
        \\..#..
        \\.....
        \\#...#
        \\.....
        \\..#..
    ).part2);

    try expectEqual(1, y26d03(
        \\....#..
        \\.......
        \\#......
        \\.......
        \\......#
        \\.......
        \\..#....
    ).part2);

    try expectEqual(6, y26d03(
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
    ).part2);

    try expectEqual(6, y26d03(
        \\..#....
        \\....#..
        \\.#....#
        \\...#...
        \\#....#.
        \\..#....
        \\....#..
    ).part2);

    try expectEqual(5, y26d03(
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ).part2);

    try expectEqual(196, y26d03(
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
    ).part2);

    const solutions = y26d03(@embedFile("input/y26d03.txt"));
    try expectEqual(298, solutions.part1);
    try expectEqual(1119, solutions.part2);
    print(@src(), solutions);
}

// I think this is O(n^3)!! I'm sure there's a better way, but I'm not sure what it is right now.
fn instructionCountMin(barcode: []const u8) usize {
    assert(barcode.len > 0);
    outer: for (1..barcode.len) |count| {
        for (0..count) |start_index| {
            var track: ?u8 = null;
            var i: usize = start_index;
            while (i < barcode.len) : (i += count) {
                const found = barcode[i];
                if (found == '?') continue;
                if (track == null) track = found;
                if (found != track) continue :outer;
            }
        } else return count;
    } else return barcode.len;
}

test instructionCountMin {
    try expectEqual(3, instructionCountMin("rgbrgbrgbr"));
    try expectEqual(2, instructionCountMin("?rv"));
    try expectEqual(5, instructionCountMin("o??v???y"));
    try expectEqual(4, instructionCountMin("??bg?v??"));
    try expectEqual(1, instructionCountMin("??b?????"));
    try expectEqual(1, instructionCountMin("???"));
    try expectEqual(16, instructionCountMin(
        "rro???g?g?????r???????g???yy?v?o???vb?g???y??v?or????r?o????????r??v?r",
    ));
}

fn y26d04(allocator: std.mem.Allocator, input: []const u8) !Solutions {
    var giant_barcode: std.ArrayList(u8) = .empty;
    defer giant_barcode.deinit(allocator);
    var count: usize = 0;
    var it = std.mem.tokenizeScalar(u8, input, '\n');
    while (it.next()) |line| {
        count += instructionCountMin(line);
        try giant_barcode.appendSlice(allocator, line);
    }
    return .{ .part1 = count, .part2 = instructionCountMin(giant_barcode.items) };
}

test y26d04 {
    const allocator = std.testing.allocator;

    try expectEqual(16, (try y26d04(allocator,
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    )).part1);
    try expectEqual(16, (try y26d04(allocator,
        \\rro??
        \\?g
        \\?g???
        \\??r?????
        \\??g?
        \\??
        \\yy?v?o
        \\???v
        \\b?g??
        \\?y??v?or
        \\????r?o
        \\??
        \\?????
        \\?r??v?r
    )).part2);

    const solutions = try y26d04(allocator, @embedFile("input/y26d04.txt"));
    try expectEqual(8139, solutions.part1);
    try expectEqual(1687, solutions.part2);
    print(@src(), solutions);
}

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

    const solutions = try y26d05(@embedFile("input/y26d05.txt"));
    try expectEqual(23815, solutions.part1);
    try expectEqual(38437889, solutions.part2);
    print(@src(), solutions);
}
