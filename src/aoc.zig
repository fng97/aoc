const std = @import("std");
const assert = std.debug.assert;

test {
    std.testing.refAllDecls(@This());
}

fn y26d02(_: std.mem.Allocator) !void {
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
    for (@embedFile("y26d02.txt")) |c| {
        const waypoint_next: Waypoint = switch (c) {
            'r' => .red,
            'o' => .orange,
            'y' => .yellow,
            'g' => .green,
            'b' => .blue,
            'v' => .violet,
            ' ', '\n' => continue,
            else => std.debug.panic("invalid waypoint colour: {c}", .{c}),
        };
        distance += waypoint.distance(waypoint_next);
        waypoint = waypoint_next;
    }

    std.debug.print("y26d02: part1={d} part2={d}\n", .{ distance, 0 });
}

// Initial counts are O(n). Finding min/max 3 is O(N * 2 (3 log 3)). I think min-max heap would
// be slightly slower because (in this case) log2(2000) < 2 * 3 * log2(3).
fn y26d01(arena: std.mem.Allocator) !void {
    var map: std.AutoHashMap(u16, u16) = .init(arena);

    var lines = std.mem.splitScalar(u8, @embedFile("y26d01.txt"), '\n');
    while (lines.next()) |line| {
        if (line.len == 0) continue;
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
        } else if (count < min3[2].count) {
            min3[2] = .{ .id = id, .count = count };
            std.mem.sort(Count, &min3, {}, Count.lessThan);
        }
    }

    var max3_product: u32 = 1;
    var min3_product: u32 = 1;
    for (max3) |max| max3_product *= max.id;
    for (min3) |min| min3_product *= min.id;
    std.debug.print("y26d01: part1={d} part2={d}\n", .{ max3_product, min3_product });
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    try y26d01(arena);
    try y26d02(arena);
}
