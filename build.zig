// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 buntatoes

const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const glibc_compat = b.option(bool, "glibc-compat", "Target glibc 2.31 for broad Linux compatibility") orelse false;

    const eff_target = if (glibc_compat and target.result.os.tag == .linux)
        b.resolveTargetQuery(.{
            .cpu_arch = target.result.cpu.arch,
            .os_tag = .linux,
            .abi = .gnu,
            .glibc_version = .{ .major = 2, .minor = 31, .patch = 0 },
        })
    else
        target;

    const potato_mod = b.createModule(.{
        .root_source_file = b.path("src/root.zig"),
        .target = eff_target,
        .optimize = optimize,
        .link_libc = true,
        .strip = (optimize != .debug),
    });

    // Drop-in native Linux XR 1.1 loader compatibility shared library (`libopenxr_loader.so`).
    const loader_so = b.addLibrary(.{
        .name = "openxr_loader",
        .root_module = potato_mod,
        .linkage = .dynamic,
        .version = .{ .major = 1, .minor = 1, .patch = 0 },
    });
    b.installArtifact(loader_so);

    // Static library for direct Zig embedding (e.g., Vodka / Pisco XR bridge).
    const potato_static = b.addLibrary(.{
        .name = "potato",
        .root_module = potato_mod,
        .linkage = .static,
    });
    b.installArtifact(potato_static);

    // Install C-ABI compatibility header and relocatable pkg-config metadata.
    b.installFile("include/openxr/openxr.h", "include/openxr/openxr.h");
    b.installFile("pkgconfig/openxr.pc", "lib/pkgconfig/openxr.pc");

    const test_step = b.step("test", "Run Potato XR 1.1 loader and bridge unit tests");
    const unit_tests = b.addTest(.{ .root_module = potato_mod });
    test_step.dependOn(&b.addRunArtifact(unit_tests).step);
}
