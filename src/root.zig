// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 buntatoes
//
// Potato: From-scratch OpenXR 1.1 loader (`libopenxr_loader.so`) and
// Windows-to-Linux OpenXR bridge (`vodkaopenxr`) written in Zig.

const std = @import("std");

pub const types = @import("types.zig");
pub const loader = @import("loader.zig");
pub const bridge = @import("bridge.zig");

comptime {
    _ = loader;
}

test "OpenXR version packing and active_runtime.json manifest parsing" {
    try std.testing.expectEqual(@as(u64, (1 << 48) | (1 << 32)), types.XR_API_VERSION_1_1);

    const sample =
        \\{
        \\  "file_format_version": "1.0.0",
        \\  "runtime": {
        \\    "library_path": "/usr/lib/libopenxr_monado.so"
        \\  }
        \\}
    ;
    var mf = try loader.parseRuntimeManifest(std.testing.allocator, sample);
    defer mf.deinit(std.testing.allocator);
    try std.testing.expectEqualStrings("1.0.0", mf.file_format_version);
    try std.testing.expectEqualStrings("/usr/lib/libopenxr_monado.so", mf.library_path);
}

test "Windows D3D11/D3D12 OpenXR extension mapping to host Vulkan" {
    try std.testing.expectEqualStrings("XR_KHR_vulkan_enable2", bridge.mapWindowsExtensionToHost("XR_KHR_D3D11_enable").?);
    try std.testing.expectEqualStrings("XR_KHR_convert_timespec_time", bridge.mapWindowsExtensionToHost("XR_KHR_win32_convert_performance_counter_time").?);
}
