const std = @import("std");
const assert = std.debug.assert;
const expectEqual = std.testing.expectEqual;

const Solutions = struct { part1: usize, part2: usize };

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

    const solutions = y26d02(@embedFile("input/day02.txt"));
    try expectEqual(3544, solutions.part1);
}
