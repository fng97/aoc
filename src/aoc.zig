const std = @import("std");
const print_solutions = @import("options").print_solutions;
const assert = std.debug.assert;
const expectEqual = std.testing.expectEqual;

test {
    std.testing.refAllDecls(@This());
}

// Initial counts are O(n). Finding min/max 3 is O(N * 2 (3 log 3)). I think min-max heap would
// be slightly slower because (in this case) log2(2000) < 2 * 3 * log2(3).
fn y26d01(allocator: std.mem.Allocator, input: []const u8) !struct { part1: u32, part2: u32 } {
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

    const solutions = try y26d01(allocator, @embedFile("y26d01.txt"));
    try expectEqual(39288496, solutions.part1);
    try expectEqual(102181716, solutions.part2);

    if (print_solutions) std.debug.print(
        "y26d01: part1={d} part2={d}\n",
        .{ solutions.part1, solutions.part2 },
    );
}

// Part 1 is O(n). Part 2 is O(w), where w is the number of waypoints.
fn y26d02(input: []const u8) struct { part1: u16, part2: u16 } {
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

    const solutions = y26d02(@embedFile("y26d02.txt"));
    try expectEqual(3544, solutions.part1);

    if (print_solutions) std.debug.print(
        "y26d02: part1={d} part2={d}\n",
        .{ solutions.part1, solutions.part2 },
    );
}

fn y26d03(input: []const u8) struct { part1: u16, part2: u16 } {
    const Grid = struct {
        const Grid = @This();

        text: []const u8,
        width: u16,

        fn init(text: []const u8) Grid {
            return .{
                .text = text,
                .width = @intCast(std.mem.indexOfScalar(u8, text, '\n').?),
            };
        }

        fn treeAt(grid: *const Grid, x: usize, y: usize) bool {
            const line_size = grid.width + 1; // +1 for newline
            const offset = line_size * y + x;
            return grid.text[offset] == '#';
        }
    };

    const grid: Grid = .init(input);

    var square_count: u16 = 0;
    for (0..grid.width - 1) |y| {
        for (0..grid.width - 1) |x| {
            if (!grid.treeAt(x, y)) continue;

            const square_width_max = @min(
                grid.width - y, // rows left
                grid.width - x, // cols left
            );

            for (1..square_width_max) |vd| { // vertex delta
                if (!grid.treeAt(x + vd, y)) continue;
                if (!grid.treeAt(x, y + vd)) continue;
                if (!grid.treeAt(x + vd, y + vd)) continue;
                square_count += 1;
            }
        }
    }

    return .{ .part1 = square_count, .part2 = undefined };
}

test y26d03 {
    for (@as([]const []const u8, &.{
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
        ,
        \\.#..#
        \\.....
        \\.....
        \\.#..#
        \\.....
        ,
        \\.....
        \\.....
        \\.##..
        \\.##..
        \\.....
        ,
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    })) |input| try expectEqual(1, y26d03(input).part1);

    for (@as([]const []const u8, &.{
        \\#..#
        \\.##.
        \\.##.
        \\#..#
        ,
        \\#...#
        \\.....
        \\..#.#
        \\.....
        \\#.#.#
        ,
        \\#...#..
        \\.......
        \\..#...#
        \\.......
        \\#...#..
        \\.......
        \\..#...#
        ,
        \\.##..
        \\.##.#
        \\.....
        \\#.##.
        \\..##.
    })) |input| try expectEqual(2, y26d03(input).part1);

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

    const solutions = y26d03(@embedFile("y26d03.txt"));
    try expectEqual(298, solutions.part1);

    if (print_solutions) std.debug.print(
        "y26d02: part1={d} part2={d}\n",
        .{ solutions.part1, solutions.part2 },
    );
}
