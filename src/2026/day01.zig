const std = @import("std");
const expectEqual = std.testing.expectEqual;

const Solutions = struct { part1: usize, part2: usize };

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

    const solutions = try y26d01(allocator, @embedFile("input/day01.txt"));
    try expectEqual(39288496, solutions.part1);
    try expectEqual(102181716, solutions.part2);
}
