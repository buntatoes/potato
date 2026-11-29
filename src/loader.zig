// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 buntatoes
//
// Potato: OpenXR 1.1 active_runtime.json discovery & runtime loader.

const std = @import("std");
const types = @import("types.zig");

pub const RuntimeManifest = struct {
    file_format_version: []u8,
    library_path: []u8,

    pub fn deinit(self: *RuntimeManifest, allocator: std.mem.Allocator) void {
        allocator.free(self.file_format_version);
        allocator.free(self.library_path);
        self.* = undefined;
    }
};

/// Parses an OpenXR `active_runtime.json` manifest to extract `runtime.library_path`.
pub fn parseRuntimeManifest(allocator: std.mem.Allocator, json_bytes: []const u8) !RuntimeManifest {
    const parsed = try std.json.parseFromSlice(std.json.Value, allocator, json_bytes, .{});
    defer parsed.deinit();

    const root = switch (parsed.value) {
        .object => |obj| obj,
        else => return error.InvalidManifest,
    };

    const ffv = if (root.get("file_format_version")) |v| switch (v) {
        .string => |s| s,
        else => "1.0.0",
    } else "1.0.0";

    const rt_obj = switch (root.get("runtime") orelse return error.MissingRuntime) {
        .object => |obj| obj,
        else => return error.InvalidManifest,
    };

    const lib_path = switch (rt_obj.get("library_path") orelse return error.MissingLibraryPath) {
        .string => |s| s,
        else => return error.InvalidManifest,
    };

    return .{
        .file_format_version = try allocator.dupe(u8, ffv),
        .library_path = try allocator.dupe(u8, lib_path),
    };
}

export fn xrGetInstanceProcAddr(
    instance: types.XrInstance,
    name: [*:0]const u8,
    function: *?*const anyopaque,
) callconv(.c) types.XrResult {
    _ = instance;
    const sym = std.mem.span(name);
    if (std.mem.eql(u8, sym, "xrEnumerateInstanceExtensionProperties")) {
        function.* = @ptrCast(&xrEnumerateInstanceExtensionProperties);
        return .success;
    }
    function.* = null;
    return .error_function_unsupported;
}

export fn xrEnumerateInstanceExtensionProperties(
    layer_name: ?[*:0]const u8,
    property_capacity_input: u32,
    property_count_output: *u32,
    properties: ?[*]types.XrExtensionProperties,
) callconv(.c) types.XrResult {
    _ = layer_name;
    _ = property_capacity_input;
    _ = properties;
    property_count_output.* = 0;
    return .success;
}
