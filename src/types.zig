// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 buntatoes
//
// Potato: From-scratch OpenXR 1.1 ABI types and result codes.

const std = @import("std");

pub const XrVersion = u64;
pub const XrBool32 = u32;
pub const XrFlags64 = u64;
pub const XrInstance = u64;
pub const XrSession = u64;
pub const XrSystemId = u64;
pub const XrTime = i64;
pub const XrDuration = i64;

pub const XR_NULL_HANDLE: u64 = 0;

pub fn makeVersion(major: u16, minor: u16, patch: u32) XrVersion {
    return (@as(u64, major) << 48) | (@as(u64, minor) << 32) | @as(u64, patch);
}

pub const XR_API_VERSION_1_0: XrVersion = makeVersion(1, 0, 0);
pub const XR_API_VERSION_1_1: XrVersion = makeVersion(1, 1, 0);

pub const XrResult = enum(i32) {
    success = 0,
    timeout_expired = 1,
    session_loss_pending = 3,
    event_unavailable = 4,
    space_bounds_unavailable = 7,
    session_not_focused = 8,
    frame_discarded = 9,
    error_validation_failure = -1,
    error_runtime_failure = -2,
    error_out_of_memory = -3,
    error_api_version_unsupported = -4,
    error_initialization_failed = -6,
    error_function_unsupported = -7,
    error_feature_unsupported = -8,
    error_extension_not_present = -9,
    error_limit_reached = -10,
    error_size_insufficient = -11,
    error_handle_invalid = -12,
    error_instance_lost = -13,
    error_runtime_unavailable = -51,
    _,
};

pub const XrStructureType = enum(i32) {
    unknown = 0,
    api_layer_properties = 1,
    extension_properties = 2,
    instance_create_info = 3,
    instance_properties = 32,
    loader_init_info_android = 1000089000,
    _,
};

pub const XrNegotiateLoaderInfo = extern struct {
    struct_type: u32 = 1, // XR_LOADER_INTERFACE_STRUCT_LOADER_INFO
    struct_version: u32 = 1,
    struct_size: usize = @sizeOf(XrNegotiateLoaderInfo),
    min_interface_version: u32 = 1,
    max_interface_version: u32 = 1,
    min_api_version: XrVersion = XR_API_VERSION_1_0,
    max_api_version: XrVersion = XR_API_VERSION_1_1,
};

pub const PfnXrGetInstanceProcAddr = *const fn (XrInstance, [*:0]const u8, *?*const anyopaque) callconv(.c) XrResult;

pub const XrNegotiateRuntimeRequest = extern struct {
    struct_type: u32 = 3, // XR_LOADER_INTERFACE_STRUCT_RUNTIME_REQUEST
    struct_version: u32 = 1,
    struct_size: usize = @sizeOf(XrNegotiateRuntimeRequest),
    runtime_interface_version: u32 = 0,
    runtime_api_version: XrVersion = 0,
    get_instance_proc_addr: ?PfnXrGetInstanceProcAddr = null,
};

pub const XrExtensionProperties = extern struct {
    ty: XrStructureType = .extension_properties,
    next: ?*anyopaque = null,
    extension_name: [128]u8 = @splat(0),
    extension_version: u32 = 0,
};
