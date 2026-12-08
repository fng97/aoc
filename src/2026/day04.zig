const std = @import("std");
const assert = std.debug.assert;
const expectEqual = std.testing.expectEqual;

// I think this is O(n^3)!! I'm sure there's a better way, but I'm not sure
// what it is right now.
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
        "rro???g?g?????r???????g???yy?v?o???" ++
            "vb?g???y??v?or????r?o????????r??v?r",
    ));
}

fn part1(input: []const u8) usize {
    var count: usize = 0;
    var it = std.mem.tokenizeScalar(u8, input, '\n');
    while (it.next()) |line| count += instructionCountMin(line);
    return count;
}

test part1 {
    try expectEqual(16, part1(
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    ));
    try expectEqual(8139, part1(@embedFile("input/day04.txt")));
}

fn part2(allocator: std.mem.Allocator, input: []const u8) !usize {
    var giant_barcode: std.ArrayList(u8) = .empty;
    defer giant_barcode.deinit(allocator);
    var it = std.mem.tokenizeScalar(u8, input, '\n');
    while (it.next()) |line| try giant_barcode.appendSlice(allocator, line);
    return instructionCountMin(giant_barcode.items);
}

test part2 {
    const allocator = std.testing.allocator;
    try expectEqual(16, try part2(allocator,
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
    ));
    try expectEqual(1687, try part2(allocator, @embedFile("input/day04.txt")));
}
