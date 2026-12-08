// SPDX-License-Identifier: BlueOak-1.0.0
// Copyright (c) 2026 buntatoes
//
// Potato: Independent from-scratch XR 1.1 ABI types, constants, structures, and function pointers.

const std = @import("std");

pub const XrVersion = u64;
pub const XrBool32 = u32;
pub const XrFlags64 = u64;
pub const XrTime = i64;
pub const XrDuration = i64;
pub const XrSystemId = u64;
pub const XrPath = u64;

pub const XrInstance = u64;
pub const XrSession = u64;
pub const XrSpace = u64;
pub const XrAction = u64;
pub const XrSwapchain = u64;
pub const XrActionSet = u64;

pub const XR_TRUE: XrBool32 = 1;
pub const XR_FALSE: XrBool32 = 0;

pub const XR_NULL_HANDLE: u64 = 0;
pub const XR_NULL_SYSTEM_ID: XrSystemId = 0;
pub const XR_NULL_PATH: XrPath = 0;

pub const XR_NO_DURATION: XrDuration = 0;
pub const XR_INFINITE_DURATION: XrDuration = 0x7fffffffffffffff;

pub const XR_MAX_APPLICATION_NAME_SIZE: usize = 128;
pub const XR_MAX_ENGINE_NAME_SIZE: usize = 128;
pub const XR_MAX_API_LAYER_NAME_SIZE: usize = 256;
pub const XR_MAX_API_LAYER_DESCRIPTION_SIZE: usize = 256;
pub const XR_MAX_SYSTEM_NAME_SIZE: usize = 256;
pub const XR_MAX_EXTENSION_NAME_SIZE: usize = 128;
pub const XR_MAX_RUNTIME_NAME_SIZE: usize = 128;
pub const XR_MAX_RESULT_STRING_SIZE: usize = 64;
pub const XR_MAX_STRUCTURE_NAME_SIZE: usize = 64;
pub const XR_MIN_COMPOSITION_LAYERS_SUPPORTED: usize = 16;

pub fn makeVersion(major: u16, minor: u16, patch: u32) XrVersion {
    return (@as(u64, major) << 48) | (@as(u64, minor) << 32) | @as(u64, patch);
}

pub fn versionMajor(version: XrVersion) u16 {
    return @truncate((version >> 48) & 0xffff);
}

pub fn versionMinor(version: XrVersion) u16 {
    return @truncate((version >> 32) & 0xffff);
}

pub fn versionPatch(version: XrVersion) u32 {
    return @truncate(version & 0xffffffff);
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
    error_session_running = -14,
    error_session_not_running = -16,
    error_session_lost = -17,
    error_system_invalid = -18,
    error_path_invalid = -19,
    error_path_count_exceeded = -20,
    error_path_format_invalid = -21,
    error_path_unsupported = -22,
    error_layer_invalid = -23,
    error_layer_limit_exceeded = -24,
    error_swapchain_rect_invalid = -25,
    error_swapchain_format_unsupported = -26,
    error_action_type_mismatch = -27,
    error_session_not_ready = -28,
    error_session_not_stopping = -29,
    error_time_invalid = -30,
    error_reference_space_unsupported = -31,
    error_file_access_error = -32,
    error_file_contents_invalid = -33,
    error_form_factor_unsupported = -34,
    error_form_factor_unavailable = -35,
    error_api_layer_not_present = -36,
    error_call_order_invalid = -37,
    error_graphics_device_invalid = -38,
    error_pose_invalid = -39,
    error_index_out_of_range = -40,
    error_view_configuration_type_unsupported = -41,
    error_environment_blend_mode_unsupported = -42,
    error_name_duplicated = -44,
    error_name_invalid = -45,
    error_actionset_not_attached = -46,
    error_actionsets_already_attached = -47,
    error_localized_name_duplicated = -48,
    error_localized_name_invalid = -49,
    error_graphics_requirements_call_missing = -50,
    error_runtime_unavailable = -51,
    error_permission_insufficient = -1000710000,
    error_extension_dependency_not_enabled = -1000710001,
    _,

    pub fn isSuccess(self: XrResult) bool {
        return @intFromEnum(self) >= 0;
    }

    pub fn isFailed(self: XrResult) bool {
        return @intFromEnum(self) < 0;
    }
};

pub const XrStructureType = enum(i32) {
    unknown = 0,
    api_layer_properties = 1,
    extension_properties = 2,
    instance_create_info = 3,
    system_get_info = 4,
    system_properties = 5,
    view_locate_info = 6,
    view = 7,
    session_create_info = 8,
    swapchain_create_info = 9,
    session_begin_info = 10,
    view_state = 11,
    frame_end_info = 12,
    haptic_vibration = 13,
    event_data_buffer = 16,
    event_data_instance_loss_pending = 17,
    event_data_session_state_changed = 18,
    action_state_boolean = 23,
    action_state_float = 24,
    action_state_vector2f = 25,
    action_state_pose = 27,
    action_set_create_info = 28,
    action_create_info = 29,
    instance_properties = 32,
    frame_wait_info = 33,
    composition_layer_projection = 35,
    composition_layer_quad = 36,
    reference_space_create_info = 37,
    action_space_create_info = 38,
    event_data_reference_space_change_pending = 40,
    view_configuration_view = 41,
    space_location = 42,
    space_velocity = 43,
    frame_state = 44,
    view_configuration_properties = 45,
    frame_begin_info = 46,
    composition_layer_projection_view = 48,
    event_data_events_lost = 49,
    interaction_profile_suggested_binding = 51,
    event_data_interaction_profile_changed = 52,
    interaction_profile_state = 53,
    swapchain_image_acquire_info = 55,
    swapchain_image_wait_info = 56,
    swapchain_image_release_info = 57,
    loader_init_info_android = 1000089000,
    _,
};

pub const XrFormFactor = enum(i32) {
    head_mounted_display = 1,
    handheld_display = 2,
    _,
};

pub const XrViewConfigurationType = enum(i32) {
    primary_mono = 1,
    primary_stereo = 2,
    _,
};

pub const XrEnvironmentBlendMode = enum(i32) {
    @"opaque" = 1,
    additive = 2,
    alpha_blend = 3,
    _,
};

pub const XrReferenceSpaceType = enum(i32) {
    view = 1,
    local = 2,
    stage = 3,
    local_floor = 1000426000,
    _,
};

pub const XrSessionState = enum(i32) {
    unknown = 0,
    idle = 1,
    ready = 2,
    synchronized = 3,
    visible = 4,
    focused = 5,
    stopping = 6,
    loss_pending = 7,
    exiting = 8,
    _,
};

pub const XrInstanceCreateFlags = XrFlags64;
pub const XrSessionCreateFlags = XrFlags64;
pub const XrSwapchainCreateFlags = XrFlags64;
pub const XrSwapchainUsageFlags = XrFlags64;
pub const XrCompositionLayerFlags = XrFlags64;
pub const XrSpaceLocationFlags = XrFlags64;
pub const XrViewStateFlags = XrFlags64;

pub const XR_SWAPCHAIN_CREATE_PROTECTED_CONTENT_BIT: XrSwapchainCreateFlags = 0x00000001;
pub const XR_SWAPCHAIN_CREATE_STATIC_IMAGE_BIT: XrSwapchainCreateFlags = 0x00000002;

pub const XR_SWAPCHAIN_USAGE_COLOR_ATTACHMENT_BIT: XrSwapchainUsageFlags = 0x00000001;
pub const XR_SWAPCHAIN_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT: XrSwapchainUsageFlags = 0x00000002;
pub const XR_SWAPCHAIN_USAGE_UNORDERED_ACCESS_BIT: XrSwapchainUsageFlags = 0x00000004;
pub const XR_SWAPCHAIN_USAGE_TRANSFER_SRC_BIT: XrSwapchainUsageFlags = 0x00000008;
pub const XR_SWAPCHAIN_USAGE_TRANSFER_DST_BIT: XrSwapchainUsageFlags = 0x00000010;
pub const XR_SWAPCHAIN_USAGE_SAMPLED_BIT: XrSwapchainUsageFlags = 0x00000020;
pub const XR_SWAPCHAIN_USAGE_MUTABLE_FORMAT_BIT: XrSwapchainUsageFlags = 0x00000040;
pub const XR_SWAPCHAIN_USAGE_INPUT_ATTACHMENT_BIT: XrSwapchainUsageFlags = 0x00000080;

pub const XR_COMPOSITION_LAYER_CORRECT_CHROMATIC_ABERRATION_BIT: XrCompositionLayerFlags = 0x00000001;
pub const XR_COMPOSITION_LAYER_BLEND_TEXTURE_SOURCE_ALPHA_BIT: XrCompositionLayerFlags = 0x00000002;
pub const XR_COMPOSITION_LAYER_UNPREMULTIPLIED_ALPHA_BIT: XrCompositionLayerFlags = 0x00000004;

pub const XR_SPACE_LOCATION_ORIENTATION_VALID_BIT: XrSpaceLocationFlags = 0x00000001;
pub const XR_SPACE_LOCATION_POSITION_VALID_BIT: XrSpaceLocationFlags = 0x00000002;
pub const XR_SPACE_LOCATION_ORIENTATION_TRACKED_BIT: XrSpaceLocationFlags = 0x00000004;
pub const XR_SPACE_LOCATION_POSITION_TRACKED_BIT: XrSpaceLocationFlags = 0x00000008;

pub const XR_VIEW_STATE_ORIENTATION_VALID_BIT: XrViewStateFlags = 0x00000001;
pub const XR_VIEW_STATE_POSITION_VALID_BIT: XrViewStateFlags = 0x00000002;
pub const XR_VIEW_STATE_ORIENTATION_TRACKED_BIT: XrViewStateFlags = 0x00000004;
pub const XR_VIEW_STATE_POSITION_TRACKED_BIT: XrViewStateFlags = 0x00000008;

// Geometry & math primitives

pub const XrVector2f = extern struct {
    x: f32 = 0.0,
    y: f32 = 0.0,
};

pub const XrVector3f = extern struct {
    x: f32 = 0.0,
    y: f32 = 0.0,
    z: f32 = 0.0,
};

pub const XrVector4f = extern struct {
    x: f32 = 0.0,
    y: f32 = 0.0,
    z: f32 = 0.0,
    w: f32 = 0.0,
};

pub const XrColor4f = extern struct {
    r: f32 = 0.0,
    g: f32 = 0.0,
    b: f32 = 0.0,
    a: f32 = 0.0,
};

pub const XrQuaternionf = extern struct {
    x: f32 = 0.0,
    y: f32 = 0.0,
    z: f32 = 0.0,
    w: f32 = 1.0,
};

pub const XrPosef = extern struct {
    orientation: XrQuaternionf = .{},
    position: XrVector3f = .{},
};

pub const XrOffset2Di = extern struct {
    x: i32 = 0,
    y: i32 = 0,
};

pub const XrExtent2Di = extern struct {
    width: i32 = 0,
    height: i32 = 0,
};

pub const XrRect2Di = extern struct {
    offset: XrOffset2Di = .{},
    extent: XrExtent2Di = .{},
};

pub const XrExtent2Df = extern struct {
    width: f32 = 0.0,
    height: f32 = 0.0,
};

pub const XrFovf = extern struct {
    angle_left: f32 = 0.0,
    angle_right: f32 = 0.0,
    angle_up: f32 = 0.0,
    angle_down: f32 = 0.0,
};

// Base structure headers

pub const XrBaseInStructure = extern struct {
    ty: XrStructureType = .unknown,
    next: ?*const XrBaseInStructure = null,
};

pub const XrBaseOutStructure = extern struct {
    ty: XrStructureType = .unknown,
    next: ?*XrBaseOutStructure = null,
};

// Loader-runtime negotiation ABI

pub const XrLoaderInterfaceStructs = enum(u32) {
    uninitialized = 0,
    loader_info = 1,
    api_layer_request = 2,
    runtime_request = 3,
    api_layer_create_info = 4,
    api_layer_next_info = 5,
    _,
};

pub const XR_CURRENT_LOADER_RUNTIME_VERSION: u32 = 1;
pub const XR_LOADER_INFO_STRUCT_VERSION: u32 = 1;
pub const XR_RUNTIME_INFO_STRUCT_VERSION: u32 = 1;

pub const XrNegotiateLoaderInfo = extern struct {
    struct_type: u32 = @intFromEnum(XrLoaderInterfaceStructs.loader_info),
    struct_version: u32 = XR_LOADER_INFO_STRUCT_VERSION,
    struct_size: usize = @sizeOf(XrNegotiateLoaderInfo),
    min_interface_version: u32 = XR_CURRENT_LOADER_RUNTIME_VERSION,
    max_interface_version: u32 = XR_CURRENT_LOADER_RUNTIME_VERSION,
    min_api_version: XrVersion = XR_API_VERSION_1_0,
    max_api_version: XrVersion = XR_API_VERSION_1_1,
};

pub const XrNegotiateRuntimeRequest = extern struct {
    struct_type: u32 = @intFromEnum(XrLoaderInterfaceStructs.runtime_request),
    struct_version: u32 = XR_RUNTIME_INFO_STRUCT_VERSION,
    struct_size: usize = @sizeOf(XrNegotiateRuntimeRequest),
    runtime_interface_version: u32 = 0,
    runtime_api_version: XrVersion = 0,
    get_instance_proc_addr: ?PfnXrGetInstanceProcAddr = null,
};

// Instance, layer, extension, and system structs

pub const XrApiLayerProperties = extern struct {
    ty: XrStructureType = .api_layer_properties,
    next: ?*anyopaque = null,
    layer_name: [XR_MAX_API_LAYER_NAME_SIZE]u8 = @splat(0),
    spec_version: XrVersion = 0,
    layer_version: u32 = 0,
    description: [XR_MAX_API_LAYER_DESCRIPTION_SIZE]u8 = @splat(0),
};

pub const XrExtensionProperties = extern struct {
    ty: XrStructureType = .extension_properties,
    next: ?*anyopaque = null,
    extension_name: [XR_MAX_EXTENSION_NAME_SIZE]u8 = @splat(0),
    extension_version: u32 = 0,
};

pub const XrApplicationInfo = extern struct {
    application_name: [XR_MAX_APPLICATION_NAME_SIZE]u8 = @splat(0),
    application_version: u32 = 0,
    engine_name: [XR_MAX_ENGINE_NAME_SIZE]u8 = @splat(0),
    engine_version: u32 = 0,
    api_version: XrVersion = XR_API_VERSION_1_0,
};

pub const XrInstanceCreateInfo = extern struct {
    ty: XrStructureType = .instance_create_info,
    next: ?*const anyopaque = null,
    create_flags: XrInstanceCreateFlags = 0,
    application_info: XrApplicationInfo = .{},
    enabled_api_layer_count: u32 = 0,
    enabled_api_layer_names: ?[*]const [*:0]const u8 = null,
    enabled_extension_count: u32 = 0,
    enabled_extension_names: ?[*]const [*:0]const u8 = null,
};

pub const XrInstanceProperties = extern struct {
    ty: XrStructureType = .instance_properties,
    next: ?*anyopaque = null,
    runtime_version: XrVersion = 0,
    runtime_name: [XR_MAX_RUNTIME_NAME_SIZE]u8 = @splat(0),
};

pub const XrSystemGetInfo = extern struct {
    ty: XrStructureType = .system_get_info,
    next: ?*const anyopaque = null,
    form_factor: XrFormFactor = .head_mounted_display,
};

pub const XrSystemGraphicsProperties = extern struct {
    max_swapchain_image_height: u32 = 0,
    max_swapchain_image_width: u32 = 0,
    max_layer_count: u32 = 0,
};

pub const XrSystemTrackingProperties = extern struct {
    orientation_tracking: XrBool32 = XR_FALSE,
    position_tracking: XrBool32 = XR_FALSE,
};

pub const XrSystemProperties = extern struct {
    ty: XrStructureType = .system_properties,
    next: ?*anyopaque = null,
    system_id: XrSystemId = XR_NULL_SYSTEM_ID,
    vendor_id: u32 = 0,
    system_name: [XR_MAX_SYSTEM_NAME_SIZE]u8 = @splat(0),
    graphics_properties: XrSystemGraphicsProperties = .{},
    tracking_properties: XrSystemTrackingProperties = .{},
};

// Session, frame loop, and composition layer structs

pub const XrSessionCreateInfo = extern struct {
    ty: XrStructureType = .session_create_info,
    next: ?*const anyopaque = null,
    create_flags: XrSessionCreateFlags = 0,
    system_id: XrSystemId = XR_NULL_SYSTEM_ID,
};

pub const XrSessionBeginInfo = extern struct {
    ty: XrStructureType = .session_begin_info,
    next: ?*const anyopaque = null,
    primary_view_configuration_type: XrViewConfigurationType = .primary_stereo,
};

pub const XrFrameWaitInfo = extern struct {
    ty: XrStructureType = .frame_wait_info,
    next: ?*const anyopaque = null,
};

pub const XrFrameState = extern struct {
    ty: XrStructureType = .frame_state,
    next: ?*anyopaque = null,
    predicted_display_time: XrTime = 0,
    predicted_display_period: XrDuration = 0,
    should_render: XrBool32 = XR_FALSE,
};

pub const XrFrameBeginInfo = extern struct {
    ty: XrStructureType = .frame_begin_info,
    next: ?*const anyopaque = null,
};

pub const XrCompositionLayerBaseHeader = extern struct {
    ty: XrStructureType = .unknown,
    next: ?*const anyopaque = null,
    layer_flags: XrCompositionLayerFlags = 0,
    space: XrSpace = XR_NULL_HANDLE,
};

pub const XrFrameEndInfo = extern struct {
    ty: XrStructureType = .frame_end_info,
    next: ?*const anyopaque = null,
    display_time: XrTime = 0,
    environment_blend_mode: XrEnvironmentBlendMode = .@"opaque",
    layer_count: u32 = 0,
    layers: ?[*]const *const XrCompositionLayerBaseHeader = null,
};

pub const XrSwapchainSubImage = extern struct {
    swapchain: XrSwapchain = XR_NULL_HANDLE,
    image_rect: XrRect2Di = .{},
    image_array_index: u32 = 0,
};

pub const XrCompositionLayerProjectionView = extern struct {
    ty: XrStructureType = .composition_layer_projection_view,
    next: ?*const anyopaque = null,
    pose: XrPosef = .{},
    fov: XrFovf = .{},
    sub_image: XrSwapchainSubImage = .{},
};

pub const XrCompositionLayerProjection = extern struct {
    ty: XrStructureType = .composition_layer_projection,
    next: ?*const anyopaque = null,
    layer_flags: XrCompositionLayerFlags = 0,
    space: XrSpace = XR_NULL_HANDLE,
    view_count: u32 = 0,
    views: ?[*]const XrCompositionLayerProjectionView = null,
};

// Swapchain structs

pub const XrSwapchainCreateInfo = extern struct {
    ty: XrStructureType = .swapchain_create_info,
    next: ?*const anyopaque = null,
    create_flags: XrSwapchainCreateFlags = 0,
    usage_flags: XrSwapchainUsageFlags = 0,
    format: i64 = 0,
    sample_count: u32 = 1,
    width: u32 = 0,
    height: u32 = 0,
    face_count: u32 = 1,
    array_size: u32 = 1,
    mip_count: u32 = 1,
};

pub const XrSwapchainImageBaseHeader = extern struct {
    ty: XrStructureType = .unknown,
    next: ?*anyopaque = null,
};

pub const XrSwapchainImageAcquireInfo = extern struct {
    ty: XrStructureType = .swapchain_image_acquire_info,
    next: ?*const anyopaque = null,
};

pub const XrSwapchainImageWaitInfo = extern struct {
    ty: XrStructureType = .swapchain_image_wait_info,
    next: ?*const anyopaque = null,
    timeout: XrDuration = XR_INFINITE_DURATION,
};

pub const XrSwapchainImageReleaseInfo = extern struct {
    ty: XrStructureType = .swapchain_image_release_info,
    next: ?*const anyopaque = null,
};

// Event structs

pub const XrEventDataBaseHeader = extern struct {
    ty: XrStructureType = .unknown,
    next: ?*const anyopaque = null,
};

pub const XrEventDataBuffer = extern struct {
    ty: XrStructureType = .event_data_buffer,
    next: ?*const anyopaque = null,
    varying: [4000]u8 = @splat(0),
};

pub const XrEventDataInstanceLossPending = extern struct {
    ty: XrStructureType = .event_data_instance_loss_pending,
    next: ?*const anyopaque = null,
    loss_time: XrTime = 0,
};

pub const XrEventDataSessionStateChanged = extern struct {
    ty: XrStructureType = .event_data_session_state_changed,
    next: ?*const anyopaque = null,
    session: XrSession = XR_NULL_HANDLE,
    state: XrSessionState = .unknown,
    time: XrTime = 0,
};

// Space and view structs

pub const XrReferenceSpaceCreateInfo = extern struct {
    ty: XrStructureType = .reference_space_create_info,
    next: ?*const anyopaque = null,
    reference_space_type: XrReferenceSpaceType = .local,
    pose_in_reference_space: XrPosef = .{},
};

pub const XrSpaceLocation = extern struct {
    ty: XrStructureType = .space_location,
    next: ?*anyopaque = null,
    location_flags: XrSpaceLocationFlags = 0,
    pose: XrPosef = .{},
};

pub const XrViewLocateInfo = extern struct {
    ty: XrStructureType = .view_locate_info,
    next: ?*const anyopaque = null,
    view_configuration_type: XrViewConfigurationType = .primary_stereo,
    display_time: XrTime = 0,
    space: XrSpace = XR_NULL_HANDLE,
};

pub const XrViewState = extern struct {
    ty: XrStructureType = .view_state,
    next: ?*anyopaque = null,
    view_state_flags: XrViewStateFlags = 0,
};

pub const XrView = extern struct {
    ty: XrStructureType = .view,
    next: ?*anyopaque = null,
    pose: XrPosef = .{},
    fov: XrFovf = .{},
};

// Function pointer typedefs

pub const PfnXrVoidFunction = *const fn () callconv(.c) void;

pub const PfnXrNegotiateLoaderRuntimeInterface = *const fn (
    loader_info: *const XrNegotiateLoaderInfo,
    runtime_request: *XrNegotiateRuntimeRequest,
) callconv(.c) XrResult;

pub const PfnXrGetInstanceProcAddr = *const fn (
    instance: XrInstance,
    name: [*:0]const u8,
    function: *?*const anyopaque,
) callconv(.c) XrResult;

pub const PfnXrEnumerateInstanceExtensionProperties = *const fn (
    layer_name: ?[*:0]const u8,
    property_capacity_input: u32,
    property_count_output: *u32,
    properties: ?[*]XrExtensionProperties,
) callconv(.c) XrResult;

pub const PfnXrEnumerateApiLayerProperties = *const fn (
    property_capacity_input: u32,
    property_count_output: *u32,
    properties: ?[*]XrApiLayerProperties,
) callconv(.c) XrResult;

pub const PfnXrCreateInstance = *const fn (
    create_info: *const XrInstanceCreateInfo,
    instance: *XrInstance,
) callconv(.c) XrResult;

pub const PfnXrDestroyInstance = *const fn (
    instance: XrInstance,
) callconv(.c) XrResult;

pub const PfnXrGetInstanceProperties = *const fn (
    instance: XrInstance,
    instance_properties: *XrInstanceProperties,
) callconv(.c) XrResult;

pub const PfnXrGetSystem = *const fn (
    instance: XrInstance,
    get_info: *const XrSystemGetInfo,
    system_id: *XrSystemId,
) callconv(.c) XrResult;

pub const PfnXrGetSystemProperties = *const fn (
    instance: XrInstance,
    system_id: XrSystemId,
    properties: *XrSystemProperties,
) callconv(.c) XrResult;

pub const PfnXrCreateSession = *const fn (
    instance: XrInstance,
    create_info: *const XrSessionCreateInfo,
    session: *XrSession,
) callconv(.c) XrResult;

pub const PfnXrDestroySession = *const fn (
    session: XrSession,
) callconv(.c) XrResult;

pub const PfnXrBeginSession = *const fn (
    session: XrSession,
    begin_info: *const XrSessionBeginInfo,
) callconv(.c) XrResult;

pub const PfnXrEndSession = *const fn (
    session: XrSession,
) callconv(.c) XrResult;

pub const PfnXrWaitFrame = *const fn (
    session: XrSession,
    frame_wait_info: ?*const XrFrameWaitInfo,
    frame_state: *XrFrameState,
) callconv(.c) XrResult;

pub const PfnXrBeginFrame = *const fn (
    session: XrSession,
    frame_begin_info: ?*const XrFrameBeginInfo,
) callconv(.c) XrResult;

pub const PfnXrEndFrame = *const fn (
    session: XrSession,
    frame_end_info: *const XrFrameEndInfo,
) callconv(.c) XrResult;

pub const PfnXrPollEvent = *const fn (
    instance: XrInstance,
    event_data: *XrEventDataBuffer,
) callconv(.c) XrResult;

pub const PfnXrCreateSwapchain = *const fn (
    session: XrSession,
    create_info: *const XrSwapchainCreateInfo,
    swapchain: *XrSwapchain,
) callconv(.c) XrResult;

pub const PfnXrDestroySwapchain = *const fn (
    swapchain: XrSwapchain,
) callconv(.c) XrResult;

pub const PfnXrEnumerateSwapchainImages = *const fn (
    swapchain: XrSwapchain,
    image_capacity_input: u32,
    image_count_output: *u32,
    images: ?[*]XrSwapchainImageBaseHeader,
) callconv(.c) XrResult;

pub const PfnXrAcquireSwapchainImage = *const fn (
    swapchain: XrSwapchain,
    acquire_info: ?*const XrSwapchainImageAcquireInfo,
    index: *u32,
) callconv(.c) XrResult;

pub const PfnXrWaitSwapchainImage = *const fn (
    swapchain: XrSwapchain,
    wait_info: *const XrSwapchainImageWaitInfo,
) callconv(.c) XrResult;

pub const PfnXrReleaseSwapchainImage = *const fn (
    swapchain: XrSwapchain,
    release_info: ?*const XrSwapchainImageReleaseInfo,
) callconv(.c) XrResult;

pub const PfnXrCreateReferenceSpace = *const fn (
    session: XrSession,
    create_info: *const XrReferenceSpaceCreateInfo,
    space: *XrSpace,
) callconv(.c) XrResult;

pub const PfnXrDestroySpace = *const fn (
    space: XrSpace,
) callconv(.c) XrResult;

pub const PfnXrLocateSpace = *const fn (
    space: XrSpace,
    base_space: XrSpace,
    time: XrTime,
    location: *XrSpaceLocation,
) callconv(.c) XrResult;

pub const PfnXrLocateViews = *const fn (
    session: XrSession,
    view_locate_info: *const XrViewLocateInfo,
    view_state: *XrViewState,
    view_capacity_input: u32,
    view_count_output: *u32,
    views: ?[*]XrView,
) callconv(.c) XrResult;
