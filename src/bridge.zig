// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 buntatoes
//
// Potato: Windows PE (`vodkaopenxr.dll`) <-> Linux OpenXR runtime ABI bridge.
// Replaces legacy `wineopenxr` with pure Zig + inline assembly calling-convention thunks.

const std = @import("std");
const types = @import("types.zig");

/// Translates Windows OpenXR Vulkan graphics binding extensions to native Linux Vulkan interop.
pub const SupportedGraphicsBridge = enum {
    vulkan,
    vulkan2,
    d3d11_via_bitters,
    d3d12_via_bitters,
};

pub fn mapWindowsExtensionToHost(win_ext_name: []const u8) ?[]const u8 {
    if (std.mem.eql(u8, win_ext_name, "XR_KHR_D3D11_enable")) return "XR_KHR_vulkan_enable2";
    if (std.mem.eql(u8, win_ext_name, "XR_KHR_D3D12_enable")) return "XR_KHR_vulkan_enable2";
    if (std.mem.eql(u8, win_ext_name, "XR_KHR_win32_convert_performance_counter_time")) return "XR_KHR_convert_timespec_time";
    return win_ext_name;
}
