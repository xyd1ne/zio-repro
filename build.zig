const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const zio_dep = b.dependency("zio", .{ .target = target, .optimize = optimize });
    const zio = zio_dep.module("zio");

    inline for (.{
        .{ .name = "repro-zio-debug-io", .root = "src/main_zio_debug_io.zig" },
        .{ .name = "repro-default-debug-io", .root = "src/main_default_debug_io.zig" },
    }) |variant| {
        const exe = b.addExecutable(.{
            .name = variant.name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(variant.root),
                .target = target,
                .optimize = optimize,
            }),
        });
        exe.root_module.addImport("zio", zio);
        b.installArtifact(exe);
    }
}
