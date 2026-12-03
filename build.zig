const std = @import("std");

pub fn build(b: *std.Build) void {
    const test_step = b.step("test", "Run tests");

    const options = b.addOptions();
    const print_solutions = b.option(bool, "solutions", "Print solutions") orelse false;
    options.addOption(bool, "print_solutions", print_solutions);

    const tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/aoc.zig"),
            .target = b.resolveTargetQuery(.{}), // native
            .optimize = .debug,
        }),
    });
    tests.root_module.addOptions("options", options);
    const tests_run = b.addRunArtifact(tests);
    if (print_solutions) tests_run.stdio = .inherit; // prevents caching, allows and shows stdout
    test_step.dependOn(&tests_run.step);
}
