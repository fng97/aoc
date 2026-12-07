const std = @import("std");

pub fn build(b: *std.Build) void {
    const test_step = b.step("test", "Run tests");
    b.default_step = test_step;

    for (1..12 + 1) |day| { // 12 days instead of 25 since 2025
        if (day > 5) continue; // unfinished
        const tests = b.addTest(.{
            .name = b.fmt("2026_{d}", .{day}),
            .root_module = b.createModule(.{
                .root_source_file = b.path(b.fmt("src/2026/day{d:0>2}.zig", .{day})),
                .target = b.resolveTargetQuery(.{}), // native
                .optimize = .debug,
            }),
        });
        test_step.dependOn(&b.addRunArtifact(tests).step);
    }
}
