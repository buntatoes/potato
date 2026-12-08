// SPDX-License-Identifier: BlueOak-1.0.0
// Copyright (c) 2026 buntatoes
//
// Potato: Windows PE (`vodkaopenxr`) <-> Linux XR runtime ABI bridge utilities.

const std = @import("std");
const builtin = @import("builtin");
const types = @import("types.zig");

/// Multi-arch Windows ABI calling convention for Win64/Win32/ARM64 PE thunks.
pub const win_cc: std.builtin.CallingConvention = switch (builtin.cpu.arch) {
    .x86_64 => .{ .x86_64_win = .{} },
    .x86 => .{ .x86_stdcall = .{} },
    .aarch64 => .{ .aarch64_aapcs_win = .{} },
    else => .c,
};

pub const SupportedGraphicsBridge = enum {
    vulkan,
    vulkan2,
    d3d11_via_bitters,
    d3d12_via_bitters,
};

pub const ExtensionTranslationKind = enum {
    passthrough,
    translated,
    unsupported,
};

pub const ExtensionTranslationEntry = struct {
    win_name: []const u8,
    host_name: ?[]const u8,
    kind: ExtensionTranslationKind,
    graphics_bridge: ?SupportedGraphicsBridge = null,
};

/// Canonical Windows -> Linux host XR extension translation table.
pub const EXTENSION_TRANSLATION_TABLE = [_]ExtensionTranslationEntry{
    .{
        .win_name = "XR_KHR_D3D11_enable",
        .host_name = "XR_KHR_vulkan_enable2",
        .kind = .translated,
        .graphics_bridge = .d3d11_via_bitters,
    },
    .{
        .win_name = "XR_KHR_D3D12_enable",
        .host_name = "XR_KHR_vulkan_enable2",
        .kind = .translated,
        .graphics_bridge = .d3d12_via_bitters,
    },
    .{
        .win_name = "XR_KHR_vulkan_enable",
        .host_name = "XR_KHR_vulkan_enable",
        .kind = .passthrough,
        .graphics_bridge = .vulkan,
    },
    .{
        .win_name = "XR_KHR_vulkan_enable2",
        .host_name = "XR_KHR_vulkan_enable2",
        .kind = .passthrough,
        .graphics_bridge = .vulkan2,
    },
    .{
        .win_name = "XR_KHR_win32_convert_performance_counter_time",
        .host_name = "XR_KHR_convert_timespec_time",
        .kind = .translated,
        .graphics_bridge = null,
    },
    .{
        .win_name = "XR_MSFT_holographic_window_attachment",
        .host_name = null,
        .kind = .unsupported,
        .graphics_bridge = null,
    },
};

/// Host-only Linux/Android extensions that should not be advertised directly to Windows apps.
const HOST_ONLY_EXTENSIONS = [_][]const u8{
    "XR_KHR_convert_timespec_time",
    "XR_KHR_opengl_es_enable",
    "XR_KHR_loader_init_android",
    "XR_KHR_android_thread_settings",
    "XR_KHR_android_surface_swapchain",
    "XR_KHR_android_create_instance",
    "XR_MNDX_egl_enable",
};

pub fn lookupWindowsExtension(win_ext_name: []const u8) ?ExtensionTranslationEntry {
    for (EXTENSION_TRANSLATION_TABLE) |entry| {
        if (std.mem.eql(u8, entry.win_name, win_ext_name)) return entry;
    }
    return null;
}

/// Maps a Windows XR extension name to its corresponding Linux host extension name.
/// Returns `null` if the extension is explicitly unsupported on Linux.
/// Unknown/platform-neutral extensions pass through unchanged.
pub fn mapWindowsExtensionToHost(win_ext_name: []const u8) ?[]const u8 {
    if (lookupWindowsExtension(win_ext_name)) |entry| {
        return entry.host_name;
    }
    return win_ext_name;
}

pub fn isHostOnlyExtension(host_ext_name: []const u8) bool {
    for (HOST_ONLY_EXTENSIONS) |ext| {
        if (std.mem.eql(u8, ext, host_ext_name)) return true;
    }
    return false;
}

fn containsSlice(list: []const []const u8, needle: []const u8) bool {
    for (list) |item| {
        if (std.mem.eql(u8, item, needle)) return true;
    }
    return false;
}

/// Translates a list of Windows-requested extension names into a deduplicated list of host
/// extension names ready for `xrCreateInstance`.
pub fn translateWindowsRequestedExtensions(
    allocator: std.mem.Allocator,
    win_extensions: []const []const u8,
) ![][]const u8 {
    var out: std.ArrayList([]const u8) = .empty;
    errdefer out.deinit(allocator);

    for (win_extensions) |win_ext| {
        const host_ext = mapWindowsExtensionToHost(win_ext) orelse continue;
        if (!containsSlice(out.items, host_ext)) {
            try out.append(allocator, host_ext);
        }
    }
    return out.toOwnedSlice(allocator);
}

/// Filters host runtime extensions for presentation to a Windows PE application:
/// - Strips Linux/Android-only extensions (e.g. `XR_KHR_convert_timespec_time`, `XR_MNDX_egl_enable`).
/// - Synthesizes `XR_KHR_D3D11_enable` and `XR_KHR_D3D12_enable` when host exposes `XR_KHR_vulkan_enable2`.
/// - Synthesizes `XR_KHR_win32_convert_performance_counter_time` when host exposes `XR_KHR_convert_timespec_time`.
pub fn filterHostExtensionsForWindows(
    allocator: std.mem.Allocator,
    host_extensions: []const []const u8,
) ![][]const u8 {
    var out: std.ArrayList([]const u8) = .empty;
    errdefer out.deinit(allocator);

    var has_vulkan2 = false;
    var has_timespec = false;

    for (host_extensions) |ext| {
        if (std.mem.eql(u8, ext, "XR_KHR_vulkan_enable2")) has_vulkan2 = true;
        if (std.mem.eql(u8, ext, "XR_KHR_convert_timespec_time")) has_timespec = true;
        if (isHostOnlyExtension(ext)) continue;
        if (!containsSlice(out.items, ext)) {
            try out.append(allocator, ext);
        }
    }

    if (has_vulkan2) {
        if (!containsSlice(out.items, "XR_KHR_D3D11_enable")) {
            try out.append(allocator, "XR_KHR_D3D11_enable");
        }
        if (!containsSlice(out.items, "XR_KHR_D3D12_enable")) {
            try out.append(allocator, "XR_KHR_D3D12_enable");
        }
    }

    if (has_timespec) {
        if (!containsSlice(out.items, "XR_KHR_win32_convert_performance_counter_time")) {
            try out.append(allocator, "XR_KHR_win32_convert_performance_counter_time");
        }
    }

    return out.toOwnedSlice(allocator);
}

// Win32 QueryPerformanceCounter (LARGE_INTEGER @ 10MHz) <-> XrTime (nanoseconds)

pub const WIN32_QPC_FREQUENCY: i64 = 10_000_000;
pub const NS_PER_SECOND: i64 = 1_000_000_000;
pub const NS_PER_QPC_TICK: i64 = NS_PER_SECOND / WIN32_QPC_FREQUENCY; // 100 ns

pub const Timespec = extern struct {
    tv_sec: i64 = 0,
    tv_nsec: i64 = 0,
};

/// Converts a Win32 QPC tick count (`LARGE_INTEGER`, 10 MHz) to `XrTime` (nanoseconds).
pub fn qpcToXrTime(qpc_ticks: i64) !types.XrTime {
    return qpcToXrTimeWithFreq(qpc_ticks, WIN32_QPC_FREQUENCY);
}

/// Converts an `XrTime` (nanoseconds) to a Win32 QPC tick count (`LARGE_INTEGER`, 10 MHz).
pub fn xrTimeToQpc(xr_time: types.XrTime) i64 {
    return @divTrunc(xr_time, NS_PER_QPC_TICK);
}

/// Converts a QPC tick count at an arbitrary frequency (Hz) to `XrTime` (nanoseconds) using
/// 128-bit intermediate arithmetic to avoid intermediate overflow.
pub fn qpcToXrTimeWithFreq(qpc_ticks: i64, frequency_hz: i64) !types.XrTime {
    if (frequency_hz <= 0) return error.InvalidFrequency;
    const scaled: i128 = @divTrunc(@as(i128, qpc_ticks) * @as(i128, NS_PER_SECOND), @as(i128, frequency_hz));
    if (scaled < std.math.minInt(types.XrTime) or scaled > std.math.maxInt(types.XrTime)) {
        return error.Overflow;
    }
    return @intCast(scaled);
}

/// Converts an `XrTime` (nanoseconds) to a QPC tick count at an arbitrary frequency (Hz) using
/// 128-bit intermediate arithmetic.
pub fn xrTimeToQpcWithFreq(xr_time: types.XrTime, frequency_hz: i64) !i64 {
    if (frequency_hz <= 0) return error.InvalidFrequency;
    const scaled: i128 = @divTrunc(@as(i128, xr_time) * @as(i128, frequency_hz), @as(i128, NS_PER_SECOND));
    if (scaled < std.math.minInt(i64) or scaled > std.math.maxInt(i64)) {
        return error.Overflow;
    }
    return @intCast(scaled);
}

/// Converts a Win32 10 MHz QPC tick count to a POSIX `timespec`.
pub fn qpcToTimespec(qpc_ticks: i64) Timespec {
    const sec = @divFloor(qpc_ticks, WIN32_QPC_FREQUENCY);
    const rem_ticks = @mod(qpc_ticks, WIN32_QPC_FREQUENCY);
    return .{
        .tv_sec = sec,
        .tv_nsec = rem_ticks * NS_PER_QPC_TICK,
    };
}

/// Converts a POSIX `timespec` to a Win32 10 MHz QPC tick count.
pub fn timespecToQpc(ts: Timespec) !i64 {
    const total: i128 = (@as(i128, ts.tv_sec) * @as(i128, WIN32_QPC_FREQUENCY)) +
        @divTrunc(@as(i128, ts.tv_nsec), @as(i128, NS_PER_QPC_TICK));
    if (total < std.math.minInt(i64) or total > std.math.maxInt(i64)) {
        return error.Overflow;
    }
    return @intCast(total);
}
