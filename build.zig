const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const mod = b.addModule("wintun", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });
    mod.addLibraryPath(b.path("dlls"));
    mod.linkSystemLibrary("wintun", .{});

    // Static library for linking
    const lib = b.addLibrary(.{
        .name = "zig-wintun",
        .root_module = mod,
    });
    b.installArtifact(lib);

    // Example executable
    const exe = b.addExecutable(.{
        .name = "wintun-example",
        .root_module = b.addModule("basic-example", .{
            .root_source_file = b.path("examples/basic.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    exe.root_module.addImport("wintun", mod);
    exe.addWin32ResourceFile(.{ .file = b.path("resources.rc") });
    b.installArtifact(exe);

    // Run example
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    const run_step = b.step("run", "Run example");
    run_step.dependOn(&run_cmd.step);

    // Tests
    const lib_tests = b.addTest(.{
        .root_module = mod,
    });
    const run_lib_tests = b.addRunArtifact(lib_tests);
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_lib_tests.step);
}
