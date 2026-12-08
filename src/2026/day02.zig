const std = @import("std");
const assert = std.debug.assert;
const expectEqual = std.testing.expectEqual;

const Waypoint = enum(u8) {
    const count: u8 = std.enums.values(Waypoint).len;

    red = 0,
    orange = 1,
    yellow = 2,
    green = 3,
    blue = 4,
    violet = 5,

    fn init(c: u8) Waypoint {
        return switch (c) {
            'r' => .red,
            'o' => .orange,
            'y' => .yellow,
            'g' => .green,
            'b' => .blue,
            'v' => .violet,
            else => std.debug.panic("invalid waypoint colour: {c}", .{c}),
        };
    }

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

// O(n)
fn part1(input: []const u8) u16 {
    var distance: u16 = 0;
    var waypoint: Waypoint = .red;
    for (input) |c| {
        if (c == '\n') continue;
        const waypoint_next: Waypoint = .init(c);
        distance += waypoint.distance(waypoint_next);
        waypoint = waypoint_next;
    }
    return distance;
}

test part1 {
    try expectEqual(11, part1("roygbv"));
    try expectEqual(30, part1("vbgyor"));
    try expectEqual(35, part1("vvvvvv"));
    try expectEqual(3544, part1(@embedFile("input/day02.txt")));
}

// O(w), where w is the number of waypoints.
fn part2(input: []const u8) u16 {
    var counts: std.enums.EnumArray(Waypoint, u16) = .initFill(0);
    for (input) |c| {
        if (c == '\n') continue;
        counts.getPtr(.init(c)).* += 1;
    }

    // The furthest away is the same waypoint (full loop). The next furthest is
    // the waypoint before. Do as many full loops as possible, then move to the
    // next furthest waypoint. Start at red, so traveled zero distance to red,
    // then as many full loops of red as we have available. When we get back to
    // red, we're done.
    const loop = Waypoint.red.distance(.red);
    var distance: u16 = counts.get(.red) * loop;
    var curr: Waypoint = .red;
    var next = curr.prev();
    while (next != .red) : (next = next.prev()) {
        const count = counts.get(next);
        if (count == 0) continue; // we don't stop at this waypoint
        distance += curr.distance(next); // add distance to get to waypoint
        distance += (count - 1) * loop; // do the remaining full loops we can do
        curr = next;
    }
    return distance;
}

test part2 {
    try expectEqual(32, part2("rybryb"));
    try expectEqual(33, part2("vrvbvg"));
    try expectEqual(55, part2("groovyyoyo"));
    try expectEqual(103, part2("roygbvroygbvroygbv"));
}
