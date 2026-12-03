const std = @import("std");
const print_solutions = @import("options").print_solutions;
const assert = std.debug.assert;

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
    try std.testing.expectEqual(186276, example_solutions.part1);
    try std.testing.expectEqual(193050, example_solutions.part2);

    const solutions = try y26d01(allocator, @embedFile("y26d01.txt"));
    try std.testing.expectEqual(39288496, solutions.part1);
    try std.testing.expectEqual(102181716, solutions.part2);

    if (print_solutions) std.debug.print(
        "y26d01: part1={d} part2={d}\n",
        .{ solutions.part1, solutions.part2 },
    );
}

// Part 1 is O(n).
fn y26d02(input: []const u8) struct { part1: u16, part2: u16 } {
    const Waypoint = enum(u8) {
        const Waypoint = @This();

        red = 0,
        orange = 1,
        yellow = 2,
        green = 3,
        blue = 4,
        violet = 5,

        fn distance(origin: Waypoint, target: Waypoint) u8 {
            const o = @backingInt(origin);
            const t = @backingInt(target);
            const waypoint_count: u8 = @intCast(std.enums.values(Waypoint).len);
            const d: u8 = (t + waypoint_count - o - 1) % waypoint_count + 1;
            assert(d > 0);
            assert(d <= 6);
            return d;
        }

        test distance {
            for (std.enums.values(Waypoint)) |w| try std.testing.expectEqual(6, distance(w, w));
            try std.testing.expectEqual(1, distance(.red, .orange));
            try std.testing.expectEqual(3, distance(.orange, .blue));
            try std.testing.expectEqual(5, distance(.green, .yellow));
        }
    };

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
        distance += waypoint.distance(waypoint_next);
        waypoint = waypoint_next;
    }

    return .{ .part1 = distance, .part2 = undefined };
}

test y26d02 {
    try std.testing.expectEqual(11, y26d02("roygbv").part1);
    try std.testing.expectEqual(30, y26d02("vbgyor").part1);
    try std.testing.expectEqual(35, y26d02("vvvvvv").part1);

    const solutions = y26d02(@embedFile("y26d02.txt"));
    try std.testing.expectEqual(3544, solutions.part1);

    if (print_solutions) std.debug.print(
        "y26d02: part1={d} part2={d}\n",
        .{ solutions.part1, 0 },
    );
}
