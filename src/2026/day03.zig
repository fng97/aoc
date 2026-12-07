const std = @import("std");
const assert = std.debug.assert;
const expectEqual = std.testing.expectEqual;
const expect = std.testing.expect;

const Solutions = struct { part1: usize, part2: usize };

fn y26d03(input: []const u8) Solutions {
    const Vertex = struct {
        const Vertex = @This();

        x: i16,
        y: i16,

        const Iterator = struct {
            x: i16,
            y: i16,
            dx: i16,
            dy: i16,
            index: usize,

            fn next(it: *Iterator) ?Vertex {
                assert(it.index != 0); // zeroth vertex passed in init
                if (it.index > 3) return null; // four vertices in a square
                const x = it.x;
                const y = it.y;
                it.* = it.rotate();
                return .{ .x = x, .y = y };
            }

            fn rotate(it: Iterator) Iterator {
                return .{
                    .x = it.x + it.dx,
                    .y = it.y + it.dy,
                    .dx = -it.dy,
                    .dy = it.dx,
                    .index = it.index + 1,
                };
            }
        };

        // Given the top left vertex and the vector (dx, dy) from it to the top right vertex,
        // iterate over the remaining vertices in the square.
        fn iterator(tl_x: usize, tl_y: usize, dx_start: usize, dy_start: usize) Iterator {
            const x: i16 = @intCast(tl_x);
            const y: i16 = @intCast(tl_y);
            const dx: i16 = @intCast(dx_start);
            const dy: i16 = @intCast(dy_start);
            const it: Iterator = .{ .x = x, .y = y, .dx = dx, .dy = dy, .index = 0 };
            return it.rotate();
        }

        test Iterator {
            {
                var it = Vertex.iterator(0, 0, 1, 0);
                try expectEqual(Vertex{ .x = 1, .y = 0 }, it.next());
                try expectEqual(Vertex{ .x = 1, .y = 1 }, it.next());
                try expectEqual(Vertex{ .x = 0, .y = 1 }, it.next());
                try expectEqual(null, it.next());
            }
            {
                var it = Vertex.iterator(0, 0, 2, 0);
                try expectEqual(Vertex{ .x = 2, .y = 0 }, it.next());
                try expectEqual(Vertex{ .x = 2, .y = 2 }, it.next());
                try expectEqual(Vertex{ .x = 0, .y = 2 }, it.next());
                try expectEqual(null, it.next());
            }
            {
                var it = Vertex.iterator(0, 0, 1, 1);
                try expectEqual(Vertex{ .x = 1, .y = 1 }, it.next());
                try expectEqual(Vertex{ .x = 0, .y = 2 }, it.next());
                try expectEqual(Vertex{ .x = -1, .y = 1 }, it.next());
                try expectEqual(null, it.next());
            }
            {
                var it = Vertex.iterator(5, 7, 2, 1);
                try expectEqual(Vertex{ .x = 7, .y = 8 }, it.next());
                try expectEqual(Vertex{ .x = 6, .y = 10 }, it.next());
                try expectEqual(Vertex{ .x = 4, .y = 9 }, it.next());
                try expectEqual(null, it.next());
            }
            {
                var it = Vertex.iterator(0, 0, 1, 2);
                try expectEqual(Vertex{ .x = 1, .y = 2 }, it.next());
                try expectEqual(Vertex{ .x = -1, .y = 3 }, it.next());
                try expectEqual(Vertex{ .x = -2, .y = 1 }, it.next());
                try expectEqual(null, it.next());
            }
        }
    };

    const Grid = struct {
        const Grid = @This();

        text: []const u8,
        width: u16,

        fn init(text: []const u8) Grid {
            return .{
                .text = text,
                .width = @intCast(std.mem.findScalar(u8, text, '\n').?),
            };
        }

        fn treeAt(grid: *const Grid, x: usize, y: usize) bool {
            assert(x < grid.width);
            assert(y < grid.width);
            const line_size = grid.width + 1; // +1 for newline
            const offset = line_size * y + x;
            return grid.text[offset] == '#';
        }

        fn squareAt(grid: *const Grid, x: usize, y: usize, dx: usize, dy: usize) bool {
            assert(x < grid.width);
            assert(y < grid.width);
            if (!grid.treeAt(x, y)) return false;
            var it = Vertex.iterator(x, y, dx, dy);
            while (it.next()) |v| {
                if (v.x < 0 or v.x >= grid.width) return false;
                if (v.y < 0 or v.y >= grid.width) return false;
                if (!grid.treeAt(@intCast(v.x), @intCast(v.y))) return false;
            }
            return true;
        }

        test Grid {
            {
                const grid: Grid = .init(
                    \\#.
                    \\.#
                );
                for (0..2) |y| for (0..2) |x| try expect(!grid.squareAt(x, y, 1, 0));
                try expect(grid.treeAt(0, 0));
                try expect(grid.treeAt(1, 1));
                try expect(!grid.treeAt(0, 1));
                try expect(!grid.treeAt(1, 0));
            }
            {
                const grid: Grid = .init(
                    \\###
                    \\###
                    \\###
                );
                for (0..3) |y| for (0..3) |x| try expect(grid.treeAt(x, y));
                // There are four little squares, e.g. (0, 0), (0, 1), (1, 0), (1, 1).
                for (0..2) |y| for (0..2) |x| try expect(grid.squareAt(x, y, 1, 0));
                // There's one big square.
                try expect(grid.squareAt(0, 0, 2, 0));
                // There's one diamond.
                try expect(grid.squareAt(1, 0, 1, 1));
            }
        }
    };

    const grid: Grid = .init(input);

    var square_count: u16 = 0;
    var square_count2: u16 = 0; // includes rotated squares
    // (x, y) is always the top left corner, even rotated. Check for rotations 0 <= degrees < 90.
    // In other words, dx > 0 and dy >= 0. There is never a top left vertex on the final column or
    // bottom row, so we can skip grid.width - 1 in the x and y loops.
    for (0..grid.width - 1) |y| for (0..grid.width - 1) |x| {
        if (!grid.treeAt(x, y)) continue;
        // Try all possible widths and rotations.
        for (1..grid.width) |dx_max| for (1..dx_max + 1) |dx| {
            const dy = dx_max - dx;
            if (!grid.squareAt(x, y, dx, dy)) continue;
            square_count += if (dy == 0) 1 else 0;
            square_count2 += 1;
        };
    };

    return .{ .part1 = square_count, .part2 = square_count2 };
}

test y26d03 {
    try expectEqual(1, y26d03(
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    ).part1);

    try expectEqual(1, y26d03(
        \\.#..#
        \\.....
        \\.....
        \\.#..#
        \\.....
    ).part1);

    try expectEqual(1, y26d03(
        \\.....
        \\.....
        \\.##..
        \\.##..
        \\.....
    ).part1);

    try expectEqual(1, y26d03(
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ).part1);

    try expectEqual(2, y26d03(
        \\#..#
        \\.##.
        \\.##.
        \\#..#
    ).part1);

    try expectEqual(2, y26d03(
        \\#...#
        \\.....
        \\..#.#
        \\.....
        \\#.#.#
    ).part1);

    try expectEqual(2, y26d03(
        \\#...#..
        \\.......
        \\..#...#
        \\.......
        \\#...#..
        \\.......
        \\..#...#
    ).part1);

    try expectEqual(2, y26d03(
        \\.##..
        \\.##.#
        \\.....
        \\#.##.
        \\..##.
    ).part1);

    try expectEqual(5, y26d03(
        \\#.#.#
        \\.....
        \\#.#.#
        \\.....
        \\#.#.#
    ).part1);

    try expectEqual(30, y26d03(
        \\#####
        \\#####
        \\#####
        \\#####
        \\#####
    ).part1);

    try expectEqual(1, y26d03(
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    ).part2);

    try expectEqual(1, y26d03(
        \\.#...
        \\....#
        \\.....
        \\#....
        \\...#.
    ).part2);

    try expectEqual(1, y26d03(
        \\..#..
        \\.....
        \\#...#
        \\.....
        \\..#..
    ).part2);

    try expectEqual(1, y26d03(
        \\....#..
        \\.......
        \\#......
        \\.......
        \\......#
        \\.......
        \\..#....
    ).part2);

    try expectEqual(6, y26d03(
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
    ).part2);

    try expectEqual(6, y26d03(
        \\..#....
        \\....#..
        \\.#....#
        \\...#...
        \\#....#.
        \\..#....
        \\....#..
    ).part2);

    try expectEqual(5, y26d03(
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ).part2);

    try expectEqual(196, y26d03(
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
    ).part2);

    const solutions = y26d03(@embedFile("input/day03.txt"));
    try expectEqual(298, solutions.part1);
    try expectEqual(1119, solutions.part2);
}
