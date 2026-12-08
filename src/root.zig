// SPDX-License-Identifier: BlueOak-1.0.0
// Copyright (c) 2026 buntatoes
//
// Potato: Independent from-scratch XR 1.1 loader (`libopenxr_loader.so`) and
// Windows-to-Linux XR bridge (`vodkaopenxr`) written in Zig.
// Not affiliated with or endorsed by The Khronos Group Inc.

const std = @import("std");
const builtin = @import("builtin");

pub const types = @import("types.zig");
pub const loader = @import("loader.zig");
pub const bridge = @import("bridge.zig");

comptime {
    _ = loader;
}

test "XR version packing and unpacking" {
    try std.testing.expectEqual(@as(u64, (1 << 48) | (0 << 32)), types.XR_API_VERSION_1_0);
    try std.testing.expectEqual(@as(u64, (1 << 48) | (1 << 32)), types.XR_API_VERSION_1_1);

    const v = types.makeVersion(1, 2, 345);
    try std.testing.expectEqual(@as(u16, 1), types.versionMajor(v));
    try std.testing.expectEqual(@as(u16, 2), types.versionMinor(v));
    try std.testing.expectEqual(@as(u32, 345), types.versionPatch(v));

    try std.testing.expect(types.XrResult.success.isSuccess());
    try std.testing.expect(types.XrResult.frame_discarded.isSuccess());
    try std.testing.expect(types.XrResult.error_runtime_unavailable.isFailed());
}

test "Runtime manifest parsing and relative library_path resolution" {
    const allocator = std.testing.allocator;

    const abs_sample =
        \\{
        \\  "file_format_version": "1.0.0",
        \\  "runtime": {
        \\    "library_path": "/usr/lib/libxr_runtime.so"
        \\  }
        \\}
    ;
    var mf_abs = try loader.parseRuntimeManifest(allocator, abs_sample);
    defer mf_abs.deinit(allocator);
    try std.testing.expectEqualStrings("1.0.0", mf_abs.file_format_version);
    try std.testing.expectEqualStrings("/usr/lib/libxr_runtime.so", mf_abs.library_path);

    const resolved_abs = try loader.resolveManifestLibraryPath(
        allocator,
        "/etc/xdg/openxr/1/active_runtime.json",
        mf_abs.library_path,
    );
    defer allocator.free(resolved_abs);
    try std.testing.expectEqualStrings("/usr/lib/libxr_runtime.so", resolved_abs);

    const rel_sample =
        \\{
        \\  "runtime": {
        \\    "library_path": "./lib/libxr_custom.so"
        \\  }
        \\}
    ;
    var mf_rel = try loader.parseRuntimeManifest(allocator, rel_sample);
    defer mf_rel.deinit(allocator);
    try std.testing.expectEqualStrings("1.0.0", mf_rel.file_format_version);

    const resolved_rel = try loader.resolveManifestLibraryPath(
        allocator,
        "/opt/xr/runtime/active_runtime.json",
        mf_rel.library_path,
    );
    defer allocator.free(resolved_rel);
    try std.testing.expectEqualStrings("/opt/xr/runtime/lib/libxr_custom.so", resolved_rel);

    const resolved_parent = try loader.resolveManifestLibraryPath(
        allocator,
        "/opt/xr/share/active_runtime.json",
        "../lib64/libxr_runtime.so",
    );
    defer allocator.free(resolved_parent);
    try std.testing.expectEqualStrings("/opt/xr/lib64/libxr_runtime.so", resolved_parent);

    try std.testing.expectError(error.MissingRuntime, loader.parseRuntimeManifest(allocator, "{}"));
    try std.testing.expectError(error.MissingLibraryPath, loader.parseRuntimeManifest(allocator, "{\"runtime\": {}}"));
    try std.testing.expectError(error.MissingLibraryPath, loader.parseRuntimeManifest(allocator, "{\"runtime\": {\"library_path\": \"\"}}"));
}

test "Runtime manifest search path order" {
    const allocator = std.testing.allocator;
    const paths = try loader.buildManifestSearchPaths(allocator, .{
        .xr_runtime_json = "/opt/override/runtime.json",
        .xdg_config_home = "/var/xdg_cfg",
        .home = "/var/profile",
    });
    defer loader.freeManifestSearchPaths(allocator, paths);

    try std.testing.expectEqual(@as(usize, 4), paths.len);
    try std.testing.expectEqualStrings("/opt/override/runtime.json", paths[0]);
    try std.testing.expectEqualStrings("/var/xdg_cfg/openxr/1/active_runtime.json", paths[1]);
    try std.testing.expectEqualStrings("/var/profile/.config/openxr/1/active_runtime.json", paths[2]);
    try std.testing.expectEqualStrings("/etc/xdg/openxr/1/active_runtime.json", paths[3]);

    const fallback_only = try loader.buildManifestSearchPaths(allocator, .{});
    defer loader.freeManifestSearchPaths(allocator, fallback_only);
    try std.testing.expectEqual(@as(usize, 1), fallback_only.len);
    try std.testing.expectEqualStrings("/etc/xdg/openxr/1/active_runtime.json", fallback_only[0]);
}

test "XR 1.1 struct ABI sizes and alignments" {
    // Geometry & math primitives (architecture-independent sizes)
    try std.testing.expectEqual(@as(usize, 8), @sizeOf(types.XrVector2f));
    try std.testing.expectEqual(@as(usize, 12), @sizeOf(types.XrVector3f));
    try std.testing.expectEqual(@as(usize, 16), @sizeOf(types.XrVector4f));
    try std.testing.expectEqual(@as(usize, 16), @sizeOf(types.XrQuaternionf));
    try std.testing.expectEqual(@as(usize, 28), @sizeOf(types.XrPosef));
    try std.testing.expectEqual(@as(usize, 16), @sizeOf(types.XrFovf));
    try std.testing.expectEqual(@as(usize, 16), @sizeOf(types.XrRect2Di));
    try std.testing.expectEqual(@as(usize, 4), @alignOf(types.XrPosef));

    // 64-bit C ABI layout verification
    if (@sizeOf(usize) == 8) {
        try std.testing.expectEqual(@as(usize, 40), @sizeOf(types.XrNegotiateLoaderInfo));
        try std.testing.expectEqual(@as(usize, 8), @alignOf(types.XrNegotiateLoaderInfo));
        try std.testing.expectEqual(@as(usize, 40), @sizeOf(types.XrNegotiateRuntimeRequest));
        try std.testing.expectEqual(@as(usize, 8), @alignOf(types.XrNegotiateRuntimeRequest));

        try std.testing.expectEqual(@as(usize, 152), @sizeOf(types.XrExtensionProperties));
        try std.testing.expectEqual(@as(usize, 544), @sizeOf(types.XrApiLayerProperties));
        try std.testing.expectEqual(@as(usize, 272), @sizeOf(types.XrApplicationInfo));
        try std.testing.expectEqual(@as(usize, 328), @sizeOf(types.XrInstanceCreateInfo));
        try std.testing.expectEqual(@as(usize, 152), @sizeOf(types.XrInstanceProperties));
        try std.testing.expectEqual(@as(usize, 24), @sizeOf(types.XrSystemGetInfo));
        try std.testing.expectEqual(@as(usize, 304), @sizeOf(types.XrSystemProperties));
        try std.testing.expectEqual(@as(usize, 32), @sizeOf(types.XrSessionCreateInfo));
        try std.testing.expectEqual(@as(usize, 24), @sizeOf(types.XrSessionBeginInfo));
        try std.testing.expectEqual(@as(usize, 16), @sizeOf(types.XrFrameWaitInfo));
        try std.testing.expectEqual(@as(usize, 40), @sizeOf(types.XrFrameState));
        try std.testing.expectEqual(@as(usize, 16), @sizeOf(types.XrFrameBeginInfo));
        try std.testing.expectEqual(@as(usize, 40), @sizeOf(types.XrFrameEndInfo));
        try std.testing.expectEqual(@as(usize, 64), @sizeOf(types.XrSwapchainCreateInfo));
        try std.testing.expectEqual(@as(usize, 16), @sizeOf(types.XrSwapchainImageAcquireInfo));
        try std.testing.expectEqual(@as(usize, 24), @sizeOf(types.XrSwapchainImageWaitInfo));
        try std.testing.expectEqual(@as(usize, 16), @sizeOf(types.XrSwapchainImageReleaseInfo));
        try std.testing.expectEqual(@as(usize, 4016), @sizeOf(types.XrEventDataBuffer));
        try std.testing.expectEqual(@as(usize, 48), @sizeOf(types.XrReferenceSpaceCreateInfo));
        try std.testing.expectEqual(@as(usize, 56), @sizeOf(types.XrSpaceLocation));
        try std.testing.expectEqual(@as(usize, 40), @sizeOf(types.XrViewLocateInfo));
        try std.testing.expectEqual(@as(usize, 24), @sizeOf(types.XrViewState));
        try std.testing.expectEqual(@as(usize, 64), @sizeOf(types.XrView));
    }

    // Default struct_size fields match @sizeOf
    const li: types.XrNegotiateLoaderInfo = .{};
    const rr: types.XrNegotiateRuntimeRequest = .{};
    try std.testing.expectEqual(@sizeOf(types.XrNegotiateLoaderInfo), li.struct_size);
    try std.testing.expectEqual(@sizeOf(types.XrNegotiateRuntimeRequest), rr.struct_size);
}

test "Win32 QPC <-> XrTime and timespec conversion" {
    // 10 MHz QPC: 1 tick = 100 ns
    try std.testing.expectEqual(@as(types.XrTime, 0), try bridge.qpcToXrTime(0));
    try std.testing.expectEqual(@as(types.XrTime, 100), try bridge.qpcToXrTime(1));
    try std.testing.expectEqual(@as(types.XrTime, 1_000_000_000), try bridge.qpcToXrTime(10_000_000));
    try std.testing.expectEqual(@as(types.XrTime, -500), try bridge.qpcToXrTime(-5));

    // Round-trip for large uptime values (e.g., 10 days in ticks)
    const ten_days_ticks: i64 = 10 * 86_400 * bridge.WIN32_QPC_FREQUENCY;
    const ns = try bridge.qpcToXrTime(ten_days_ticks);
    try std.testing.expectEqual(ten_days_ticks, bridge.xrTimeToQpc(ns));

    // Custom frequency conversion (e.g., 24 MHz clock)
    try std.testing.expectEqual(@as(types.XrTime, 1_000_000_000), try bridge.qpcToXrTimeWithFreq(24_000_000, 24_000_000));
    try std.testing.expectEqual(@as(i64, 24_000_000), try bridge.xrTimeToQpcWithFreq(1_000_000_000, 24_000_000));
    try std.testing.expectError(error.InvalidFrequency, bridge.qpcToXrTimeWithFreq(100, 0));
    try std.testing.expectError(error.InvalidFrequency, bridge.xrTimeToQpcWithFreq(100, -1));

    // QPC <-> timespec conversion
    const ts = bridge.qpcToTimespec(12_345_678);
    try std.testing.expectEqual(@as(i64, 1), ts.tv_sec);
    try std.testing.expectEqual(@as(i64, 234_567_800), ts.tv_nsec);
    try std.testing.expectEqual(@as(i64, 12_345_678), try bridge.timespecToQpc(ts));
}

test "Windows XR extension translation, deduplication, and host filtering" {
    const allocator = std.testing.allocator;

    try std.testing.expectEqualStrings("XR_KHR_vulkan_enable2", bridge.mapWindowsExtensionToHost("XR_KHR_D3D11_enable").?);
    try std.testing.expectEqualStrings("XR_KHR_vulkan_enable2", bridge.mapWindowsExtensionToHost("XR_KHR_D3D12_enable").?);
    try std.testing.expectEqualStrings("XR_KHR_vulkan_enable", bridge.mapWindowsExtensionToHost("XR_KHR_vulkan_enable").?);
    try std.testing.expectEqualStrings("XR_KHR_vulkan_enable2", bridge.mapWindowsExtensionToHost("XR_KHR_vulkan_enable2").?);
    try std.testing.expectEqualStrings("XR_KHR_convert_timespec_time", bridge.mapWindowsExtensionToHost("XR_KHR_win32_convert_performance_counter_time").?);
    try std.testing.expect(bridge.mapWindowsExtensionToHost("XR_MSFT_holographic_window_attachment") == null);
    try std.testing.expectEqualStrings("XR_EXT_hand_tracking", bridge.mapWindowsExtensionToHost("XR_EXT_hand_tracking").?);

    // Deduplication when both D3D11 and D3D12 map to XR_KHR_vulkan_enable2
    const translated = try bridge.translateWindowsRequestedExtensions(allocator, &.{
        "XR_KHR_D3D11_enable",
        "XR_KHR_D3D12_enable",
        "XR_KHR_win32_convert_performance_counter_time",
        "XR_MSFT_holographic_window_attachment",
        "XR_EXT_hand_tracking",
    });
    defer allocator.free(translated);

    try std.testing.expectEqual(@as(usize, 3), translated.len);
    try std.testing.expectEqualStrings("XR_KHR_vulkan_enable2", translated[0]);
    try std.testing.expectEqualStrings("XR_KHR_convert_timespec_time", translated[1]);
    try std.testing.expectEqualStrings("XR_EXT_hand_tracking", translated[2]);

    // Filtering Linux host extensions for Windows apps
    const win_visible = try bridge.filterHostExtensionsForWindows(allocator, &.{
        "XR_KHR_vulkan_enable",
        "XR_KHR_vulkan_enable2",
        "XR_KHR_convert_timespec_time",
        "XR_MNDX_egl_enable",
        "XR_EXT_hand_tracking",
    });
    defer allocator.free(win_visible);

    try std.testing.expectEqual(@as(usize, 6), win_visible.len);
    try std.testing.expectEqualStrings("XR_KHR_vulkan_enable", win_visible[0]);
    try std.testing.expectEqualStrings("XR_KHR_vulkan_enable2", win_visible[1]);
    try std.testing.expectEqualStrings("XR_EXT_hand_tracking", win_visible[2]);
    try std.testing.expectEqualStrings("XR_KHR_D3D11_enable", win_visible[3]);
    try std.testing.expectEqualStrings("XR_KHR_D3D12_enable", win_visible[4]);
    try std.testing.expectEqualStrings("XR_KHR_win32_convert_performance_counter_time", win_visible[5]);

    // Calling convention check for current target arch
    switch (builtin.cpu.arch) {
        .x86_64 => try std.testing.expectEqual(std.builtin.CallingConvention{ .x86_64_win = .{} }, bridge.win_cc),
        .x86 => try std.testing.expectEqual(std.builtin.CallingConvention{ .x86_stdcall = .{} }, bridge.win_cc),
        .aarch64 => try std.testing.expectEqual(std.builtin.CallingConvention{ .aarch64_aapcs_win = .{} }, bridge.win_cc),
        else => try std.testing.expectEqual(std.builtin.CallingConvention.c, bridge.win_cc),
    }
}

test "Exported xrGetInstanceProcAddr lookup and core trampoline dispatch" {
    var fn_ptr: ?*const anyopaque = null;

    // Pre-instance functions succeed with XR_NULL_HANDLE
    const pre_instance_names = [_][*:0]const u8{
        "xrGetInstanceProcAddr",
        "xrEnumerateInstanceExtensionProperties",
        "xrEnumerateApiLayerProperties",
        "xrCreateInstance",
    };
    for (pre_instance_names) |sym| {
        fn_ptr = null;
        const res = loader.xrGetInstanceProcAddr(types.XR_NULL_HANDLE, sym, &fn_ptr);
        try std.testing.expectEqual(types.XrResult.success, res);
        try std.testing.expect(fn_ptr != null);
    }

    // Instance-level functions reject XR_NULL_HANDLE with error_handle_invalid
    fn_ptr = null;
    try std.testing.expectEqual(
        types.XrResult.error_handle_invalid,
        loader.xrGetInstanceProcAddr(types.XR_NULL_HANDLE, "xrWaitFrame", &fn_ptr),
    );
    try std.testing.expect(fn_ptr == null);

    // Unknown symbol returns error_function_unsupported
    fn_ptr = null;
    try std.testing.expectEqual(
        types.XrResult.error_function_unsupported,
        loader.xrGetInstanceProcAddr(types.XR_NULL_HANDLE, "xrNonExistentFunction", &fn_ptr),
    );
    try std.testing.expect(fn_ptr == null);

    // All 26 exported C-ABI trampolines are registered in the loader table
    const all_trampolines = [_][]const u8{
        "xrGetInstanceProcAddr",
        "xrEnumerateInstanceExtensionProperties",
        "xrEnumerateApiLayerProperties",
        "xrCreateInstance",
        "xrDestroyInstance",
        "xrGetInstanceProperties",
        "xrGetSystem",
        "xrGetSystemProperties",
        "xrCreateSession",
        "xrDestroySession",
        "xrBeginSession",
        "xrEndSession",
        "xrWaitFrame",
        "xrBeginFrame",
        "xrEndFrame",
        "xrPollEvent",
        "xrCreateSwapchain",
        "xrDestroySwapchain",
        "xrEnumerateSwapchainImages",
        "xrAcquireSwapchainImage",
        "xrWaitSwapchainImage",
        "xrReleaseSwapchainImage",
        "xrCreateReferenceSpace",
        "xrDestroySpace",
        "xrLocateSpace",
        "xrLocateViews",
    };
    for (all_trampolines) |name| {
        try std.testing.expect(loader.lookupLoaderTrampoline(name) != null);
    }

    // API layer enumeration returns 0 cleanly
    var layer_count: u32 = 99;
    try std.testing.expectEqual(
        types.XrResult.success,
        loader.xrEnumerateApiLayerProperties(0, &layer_count, null),
    );
    try std.testing.expectEqual(@as(u32, 0), layer_count);

    // Validation failure for bad structure type on xrCreateInstance
    var bad_ci: types.XrInstanceCreateInfo = .{ .ty = .unknown };
    var inst: types.XrInstance = types.XR_NULL_HANDLE;
    try std.testing.expectEqual(
        types.XrResult.error_validation_failure,
        loader.xrCreateInstance(&bad_ci, &inst),
    );

    // Null handles return error_handle_invalid on instance/child trampolines
    try std.testing.expectEqual(types.XrResult.error_handle_invalid, loader.xrDestroyInstance(types.XR_NULL_HANDLE));
    try std.testing.expectEqual(types.XrResult.error_handle_invalid, loader.xrDestroySession(types.XR_NULL_HANDLE));
    try std.testing.expectEqual(types.XrResult.error_handle_invalid, loader.xrDestroySwapchain(types.XR_NULL_HANDLE));
    try std.testing.expectEqual(types.XrResult.error_handle_invalid, loader.xrDestroySpace(types.XR_NULL_HANDLE));
}
