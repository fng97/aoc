const std = @import("std");
const expectEqual = std.testing.expectEqual;

const Count = struct {
    id: u16,
    count: u16,

    fn lessThan(_: void, lhs: Count, rhs: Count) bool {
        return lhs.count < rhs.count;
    }
};

fn counts(
    allocator: std.mem.Allocator,
    input: []const u8,
) !std.AutoHashMap(u16, u16) {
    var map: std.AutoHashMap(u16, u16) = .init(allocator);
    errdefer map.deinit();

    var lines = std.mem.tokenizeScalar(u8, input, '\n');
    while (lines.next()) |line| {
        const id = try std.fmt.parseInt(u16, line, 10);
        const entry = try map.getOrPut(id);
        entry.value_ptr.* =
            if (entry.found_existing) entry.value_ptr.* + 1 else 0;
    }
    return map;
}

// Initial counts are O(n). Finding min/max 3 is O(N * 2 (3 log 3)). I think
// min-max heap would be slightly slower because (in this case)
// log2(2000) < 2 * 3 * log2(3).
fn part1(allocator: std.mem.Allocator, input: []const u8) !u32 {
    var map = try counts(allocator, input);
    defer map.deinit();

    var max3: [3]Count = @splat(.{ .id = undefined, .count = 0 });
    var it = map.iterator();
    while (it.next()) |entry| {
        if (entry.value_ptr.* > max3[0].count) {
            max3[0] = .{ .id = entry.key_ptr.*, .count = entry.value_ptr.* };
            std.mem.sort(Count, &max3, {}, Count.lessThan);
        }
    }

    var product: u32 = 1;
    for (max3) |max| product *= max.id;
    return product;
}

fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    var map = try counts(allocator, input);
    defer map.deinit();

    var min3: [3]Count =
        @splat(.{ .id = undefined, .count = std.math.maxInt(u16) });
    var it = map.iterator();
    while (it.next()) |entry| {
        if (entry.value_ptr.* < min3[2].count) {
            min3[2] = .{ .id = entry.key_ptr.*, .count = entry.value_ptr.* };
            std.mem.sort(Count, &min3, {}, Count.lessThan);
        }
    }

    var product: u32 = 1;
    for (min3) |min| product *= min.id;
    return product;
}

const example =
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
;

test part1 {
    const allocator = std.testing.allocator;
    const input = @embedFile("input/day01.txt");
    try expectEqual(186276, try part1(allocator, example));
    try expectEqual(39288496, try part1(allocator, input));
}

test part2 {
    const allocator = std.testing.allocator;
    const input = @embedFile("input/day01.txt");
    try expectEqual(193050, try part2(allocator, example));
    try expectEqual(102181716, try part2(allocator, input));
}
