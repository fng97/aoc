const std = @import("std");
const ziglint = @import("ziglint");

pub fn build(b: *std.Build) void {
    const test_step = b.step("test", "Run tests");
    b.default_step = test_step;

    const ziglint_dep = b.dependency("ziglint", .{ .optimize = .ReleaseFast });

    test_step.dependOn(ziglint.addLint(b, ziglint_dep, b.pathList(&.{
        "src",
        "build.zig",
    })));

    for (1..12 + 1) |day| { // 12 days instead of 25 since 2025
        if (day == 6) continue; // unfinished
        if (day == 7) continue; // unfinished
        if (day == 9) continue; // unfinished
        if (day == 10) continue; // unfinished
        if (day == 11) continue; // unfinished
        if (day == 12) continue; // unfinished
        const tests = b.addTest(.{
            .name = b.fmt("2026_{d}", .{day}),
            .root_module = b.createModule(.{
                .root_source_file = b.path(
                    b.fmt("src/2026/day{d:0>2}.zig", .{day}),
                ),
                .target = b.resolveTargetQuery(.{}), // native
                .optimize = .debug,
            }),
        });
        test_step.dependOn(&b.addRunArtifact(tests).step);
    }
}
