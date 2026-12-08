const std = @import("std");
const assert = std.debug.assert;

// Extend the string with N letters starting from N (indexed from 1) in reverse
// order.
fn step(letters: *std.ArrayList(u8), n: usize) void {
    assert(n < letters.items.len);
    assert(n > 0);
    const i = n - 1; // N is indexed from 1
    const extend_with = letters.items[i .. i + n];
    var it = std.mem.reverseIterator(extend_with);
    while (it.next()) |letter| letters.appendAssumeCapacity(letter);
}

test step {
    var buffer: [128]u8 = undefined;
    var letters: std.ArrayList(u8) = .initBuffer(&buffer);
    letters.appendSliceAssumeCapacity("abcde");

    const expected: []const []const u8 = &.{
        "abcdea",
        "abcdeacb",
        "abcdeacbedc",
        "abcdeacbedccaed",
        "abcdeacbedccaedebcae",
        "abcdeacbedccaedebcaecdebca",
        "abcdeacbedccaedebcaecdebcaaccdebc",
        "abcdeacbedccaedebcaecdebcaaccdebcdeaccdeb",
        "abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccde",
        "abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccdeacbedeaccd",
        "abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccdeacbedeaccdceacbed" ++
            "eacc",
    };
    for (expected, 1..) |e, n| {
        step(&letters, n);
        try std.testing.expectEqualStrings(e, letters.items);
    }
}

const Config = struct {
    seed: []const u8,
    password_head: usize,
    password_size: usize,

    fn parse(input: []const u8) Config {
        const seed = blk: {
            const newline_index = std.mem.findScalar(u8, input, '\n').?;
            break :blk input["Seed: ".len..newline_index];
        };

        const password_start = blk: {
            const prefix = "Password start: ";
            const prefix_index = std.mem.find(u8, input, prefix).?;
            const newline_index =
                std.mem.findScalarPos(u8, input, prefix_index, '\n').?;
            const password_start =
                input[prefix_index + prefix.len .. newline_index];
            break :blk std.fmt.parseInt(usize, password_start, 10) catch
                unreachable;
        };

        const password_size = blk: {
            const prefix = "Password length: ";
            const prefix_index = std.mem.find(u8, input, prefix).?;
            const newline_index =
                std.mem.findScalarPos(u8, input, prefix_index, '\n').?;
            const password_size =
                input[prefix_index + prefix.len .. newline_index];
            break :blk std.fmt.parseInt(usize, password_size, 10) catch
                unreachable;
        };

        return .{
            .seed = seed,
            .password_head = password_start - 1, // indexed from 1
            .password_size = password_size,
        };
    }
};

test Config {
    const config: Config = .parse(example);
    try std.testing.expectEqualStrings("abcde", config.seed);
    // Config says 60, but the start is indexed from 1.
    try std.testing.expectEqual(59, config.password_head);
    try std.testing.expectEqual(8, config.password_size);
}

fn part1(input: []const u8, letters: *std.ArrayList(u8)) []const u8 {
    const config: Config = .parse(input);

    letters.appendSliceAssumeCapacity(config.seed);
    // Step until the letters are long enough to contain the password.
    const size_min = config.password_head + 1 + config.password_size;
    var n: usize = 1;
    while (letters.items.len < size_min) : (n += 1) step(letters, n);

    const end_index = config.password_head + config.password_size;
    return letters.items[config.password_head..end_index];
}

const example =
    \\Seed: abcde
    \\Password start: 60
    \\Password length: 8
    \\
;

test part1 {
    var buffer: [2048]u8 = undefined;
    var letters: std.ArrayList(u8) = .initBuffer(&buffer);

    try std.testing.expectEqualStrings("dceacbed", part1(example, &letters));

    const input = @embedFile("input/day08.txt");
    letters.clearRetainingCapacity();
    try std.testing.expectEqualStrings(
        "gngnvpfmrjnvgjpf",
        part1(input, &letters),
    );
}
