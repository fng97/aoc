const std = @import("std");
const assert = std.debug.assert;
const expectEqual = std.testing.expectEqual;

const Solutions = struct { part1: usize, part2: usize };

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

    const solutions = try y26d04(allocator, @embedFile("input/day04.txt"));
    try expectEqual(8139, solutions.part1);
    try expectEqual(1687, solutions.part2);
}
