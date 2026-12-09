const std = @import("std");

const Location = struct {
    x: usize,
    y: usize,
};

const Delta = struct {
    dx: isize,
    dy: isize,
    source: []const u8,
};

const Between = struct {
    a: []const u8,
    b: []const u8,
};

const Entry = union(enum) {
    location: Location,
    delta: Delta,
    between: Between,
};

const Graph = struct {
    items: std.StringHashMap(Entry),

    fn init(allocator: std.mem.Allocator, input: []const u8) Graph {
        var graph: Graph = .{ .items = .init(allocator) };

        var lines = std.mem.tokenizeScalar(u8, input, '\n');
        while (lines.next()) |line| {
            const parsed = parseOne(line);
            graph.items.put(parsed.name, parsed.entry) catch unreachable;
        }

        return graph;
    }

    fn deinit(graph: *Graph) void {
        graph.items.deinit();
        graph.* = undefined;
    }

    fn search(graph: *const Graph, name: []const u8) Location {
        switch (graph.items.get(name).?) {
            .location => |location| return location,
            .delta => |delta| {
                const source = graph.search(delta.source);
                const x: isize = @intCast(source.x);
                const y: isize = @intCast(source.y);
                return .{
                    .x = @intCast(x + delta.dx),
                    .y = @intCast(y + delta.dy),
                };
            },
            .between => |between| {
                const a = graph.search(between.a);
                const b = graph.search(between.b);
                return .{ .x = (a.x + b.x) / 2, .y = (a.y + b.y) / 2 };
            },
        }
    }
};

const example =
    \\A is at 10606,13707
    \\B is +17,-161 from A
    \\C is -91,+60 from D
    \\E is at 10379,13888
    \\G is +0,-0 from H
    \\SHOVEL is between F and C
    \\F is at 9960,13817
    \\D is between E and B
;

test Graph {
    var graph: Graph = .init(std.testing.allocator, example);
    defer graph.deinit();

    try std.testing.expectEqual(10606, graph.search("A").x);
    try std.testing.expectEqual(13707, graph.search("A").y);

    try std.testing.expectEqual(10623, graph.search("B").x);
    try std.testing.expectEqual(13546, graph.search("B").y);

    try std.testing.expectEqual(10501, graph.search("D").x);
    try std.testing.expectEqual(13717, graph.search("D").y);

    try std.testing.expectEqual(10410, graph.search("C").x);
    try std.testing.expectEqual(13777, graph.search("C").y);

    try std.testing.expectEqual(10185, graph.search("SHOVEL").x);
    try std.testing.expectEqual(13797, graph.search("SHOVEL").y);
}

const Parsed = struct { name: []const u8, entry: Entry };

fn parseOne(line: []const u8) Parsed {
    var it = std.mem.tokenizeScalar(u8, line, ' ');
    const name = it.next().?;
    _ = it.next(); // is

    const entry: Entry = if (std.mem.find(u8, line, "from") != null) blk: {
        const delta = it.next().?; // e.g. +17,-161
        const comma_index = std.mem.findScalar(u8, delta, ',').?;
        const dx_str = delta[0..comma_index];
        const dy_str = delta[comma_index + 1 ..];
        const dx = std.fmt.parseInt(isize, dx_str, 10) catch unreachable;
        const dy = std.fmt.parseInt(isize, dy_str, 10) catch unreachable;
        _ = it.next(); // from
        const source = it.next().?;
        break :blk .{ .delta = .{ .dx = dx, .dy = dy, .source = source } };
    } else if (std.mem.find(u8, line, "between") != null) blk: {
        _ = it.next(); // between
        const a = it.next().?;
        _ = it.next(); // and
        const b = it.next().?;
        break :blk .{ .between = .{ .a = a, .b = b } };
    } else blk: {
        _ = it.next(); // at
        const coordinates = it.next().?; // e.g. 10606,13707
        const comma_index = std.mem.findScalar(u8, coordinates, ',').?;
        const x_str = coordinates[0..comma_index];
        const y_str = coordinates[comma_index + 1 ..];
        const x = std.fmt.parseInt(usize, x_str, 10) catch unreachable;
        const y = std.fmt.parseInt(usize, y_str, 10) catch unreachable;
        break :blk .{ .location = .{ .x = x, .y = y } };
    };

    return .{ .name = name, .entry = entry };
}

test parseOne {
    const expectEqualStrings = std.testing.expectEqualStrings;
    const expectEqual = std.testing.expectEqual;

    try expectEqualStrings("A", parseOne("A is at 10606,13707").name);
    try expectEqual(10606, parseOne("A is at 10606,13707").entry.location.x);
    try expectEqual(13707, parseOne("A is at 10606,13707").entry.location.y);

    try expectEqualStrings("B", parseOne("B is +17,-161 from A").name);
    try expectEqual(17, parseOne("B is +17,-161 from A").entry.delta.dx);
    try expectEqual(-161, parseOne("B is +17,-161 from A").entry.delta.dy);
    try expectEqualStrings(
        "A",
        parseOne("B is +17,-161 from A").entry.delta.source,
    );

    try expectEqualStrings("C", parseOne("C is -91,+60 from D").name);
    try expectEqual(-91, parseOne("C is -91,+60 from D").entry.delta.dx);
    try expectEqual(60, parseOne("C is -91,+60 from D").entry.delta.dy);
    try expectEqualStrings(
        "D",
        parseOne("C is -91,+60 from D").entry.delta.source,
    );

    try expectEqualStrings("G", parseOne("G is +0,-0 from H").name);
    try expectEqual(0, parseOne("G is +0,-0 from H").entry.delta.dx);
    try expectEqual(0, parseOne("G is +0,-0 from H").entry.delta.dy);
    try expectEqualStrings(
        "H",
        parseOne("G is +0,-0 from H").entry.delta.source,
    );

    try expectEqualStrings(
        "SHOVEL",
        parseOne("SHOVEL is between F and C").name,
    );
    try expectEqualStrings(
        "F",
        parseOne("SHOVEL is between F and C").entry.between.a,
    );
    try expectEqualStrings(
        "C",
        parseOne("SHOVEL is between F and C").entry.between.b,
    );
}

test "part1" {
    const input = @embedFile("input/day07.txt");
    var graph: Graph = .init(std.testing.allocator, input);
    defer graph.deinit();

    try std.testing.expectEqual(14381, graph.search("SHOVEL").x);
    try std.testing.expectEqual(17240, graph.search("SHOVEL").y);
}

test "part2" {
    const input = @embedFile("input/day07.txt");
    var graph: Graph = .init(std.testing.allocator, input);
    defer graph.deinit();

    try std.testing.expectEqual(14381, graph.search("X").x);
    try std.testing.expectEqual(17240, graph.search("X").y);
}
