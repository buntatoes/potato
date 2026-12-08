// SPDX-License-Identifier: BlueOak-1.0.0
// Copyright (c) 2026 buntatoes
//
// Potato: Independent XR 1.1 runtime manifest discovery, negotiation, and C-ABI dispatch loader.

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

pub const ManifestSearchEnv = struct {
    xr_runtime_json: ?[]const u8 = null,
    xdg_config_home: ?[]const u8 = null,
    home: ?[]const u8 = null,
};

pub const SYSTEM_MANIFEST_FALLBACK: []const u8 = "/etc/xdg/openxr/1/active_runtime.json";
const ACTIVE_RUNTIME_REL_SUFFIX: []const u8 = "openxr/1/active_runtime.json";

/// Parses an XR `active_runtime.json` manifest to extract `runtime.library_path`.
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
        .string => |s| if (s.len > 0) s else return error.MissingLibraryPath,
        else => return error.InvalidManifest,
    };

    return .{
        .file_format_version = try allocator.dupe(u8, ffv),
        .library_path = try allocator.dupe(u8, lib_path),
    };
}

/// Resolves a manifest's `library_path` relative to the directory containing `manifest_path`.
/// Absolute paths are returned normalized/duplicated as-is.
pub fn resolveManifestLibraryPath(
    allocator: std.mem.Allocator,
    manifest_path: []const u8,
    raw_library_path: []const u8,
) ![]u8 {
    if (std.fs.path.isAbsolute(raw_library_path)) {
        return allocator.dupe(u8, raw_library_path);
    }
    const manifest_dir = std.fs.path.dirname(manifest_path) orelse ".";
    return std.fs.path.resolve(allocator, &.{ manifest_dir, raw_library_path });
}

/// Builds the ordered list of Linux XR runtime manifest candidate paths:
/// 1. `XR_RUNTIME_JSON`
/// 2. `$XDG_CONFIG_HOME/openxr/1/active_runtime.json`
/// 3. `$HOME/.config/openxr/1/active_runtime.json`
/// 4. `/etc/xdg/openxr/1/active_runtime.json`
pub fn buildManifestSearchPaths(
    allocator: std.mem.Allocator,
    env: ManifestSearchEnv,
) ![][]u8 {
    var paths: std.ArrayList([]u8) = .empty;
    errdefer {
        for (paths.items) |p| allocator.free(p);
        paths.deinit(allocator);
    }

    if (env.xr_runtime_json) |explicit| {
        if (explicit.len > 0) {
            try paths.append(allocator, try allocator.dupe(u8, explicit));
        }
    }

    if (env.xdg_config_home) |xdg_home| {
        if (xdg_home.len > 0) {
            const p = try std.fs.path.join(allocator, &.{ xdg_home, ACTIVE_RUNTIME_REL_SUFFIX });
            try paths.append(allocator, p);
        }
    }

    if (env.home) |home_dir| {
        if (home_dir.len > 0) {
            const p = try std.fs.path.join(allocator, &.{ home_dir, ".config", ACTIVE_RUNTIME_REL_SUFFIX });
            try paths.append(allocator, p);
        }
    }

    try paths.append(allocator, try allocator.dupe(u8, SYSTEM_MANIFEST_FALLBACK));
    return paths.toOwnedSlice(allocator);
}

pub fn freeManifestSearchPaths(allocator: std.mem.Allocator, paths: [][]u8) void {
    for (paths) |p| allocator.free(p);
    allocator.free(paths);
}

fn readEnvSlice(name: [*:0]const u8) ?[]const u8 {
    const ptr = std.c.getenv(name) orelse return null;
    const s = std.mem.span(ptr);
    return if (s.len > 0) s else null;
}

pub fn readSystemManifestEnv() ManifestSearchEnv {
    return .{
        .xr_runtime_json = readEnvSlice("XR_RUNTIME_JSON"),
        .xdg_config_home = readEnvSlice("XDG_CONFIG_HOME"),
        .home = readEnvSlice("HOME"),
    };
}

fn readFileC(allocator: std.mem.Allocator, path: []const u8, max_bytes: usize) ![]u8 {
    const path_z = try allocator.dupeSentinel(u8, path, 0);
    defer allocator.free(path_z);

    const fp = std.c.fopen(path_z.ptr, "rb") orelse return error.FileNotFound;
    defer _ = std.c.fclose(fp);

    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);

    var chunk: [4096]u8 = undefined;
    while (true) {
        const n = std.c.fread(&chunk, 1, chunk.len, fp);
        if (n == 0) break;
        if (out.items.len + n > max_bytes) return error.FileTooBig;
        try out.appendSlice(allocator, chunk[0..n]);
        if (n < chunk.len) break;
    }
    return out.toOwnedSlice(allocator);
}

pub const NegotiatedRuntime = struct {
    dl_handle: *anyopaque,
    runtime_interface_version: u32,
    runtime_api_version: types.XrVersion,
    get_instance_proc_addr: types.PfnXrGetInstanceProcAddr,
};

/// Loads a runtime shared object via `dlopen` and executes `xrNegotiateLoaderRuntimeInterface`.
pub fn negotiateRuntimeLibrary(library_path_z: [*:0]const u8) !NegotiatedRuntime {
    const dl_handle = std.c.dlopen(library_path_z, .{ .LAZY = true }) orelse return error.DlOpenFailed;
    errdefer _ = std.c.dlclose(dl_handle);

    const raw_sym = std.c.dlsym(dl_handle, "xrNegotiateLoaderRuntimeInterface") orelse return error.MissingNegotiateSymbol;
    const negotiate_fn: types.PfnXrNegotiateLoaderRuntimeInterface = @ptrCast(@alignCast(raw_sym));

    var loader_info: types.XrNegotiateLoaderInfo = .{};
    var runtime_request: types.XrNegotiateRuntimeRequest = .{};

    const res = negotiate_fn(&loader_info, &runtime_request);
    if (res != .success) return error.NegotiationFailed;
    if (runtime_request.runtime_interface_version < types.XR_CURRENT_LOADER_RUNTIME_VERSION) {
        return error.IncompatibleInterfaceVersion;
    }
    const gipa = runtime_request.get_instance_proc_addr orelse return error.MissingGetInstanceProcAddr;

    return .{
        .dl_handle = dl_handle,
        .runtime_interface_version = runtime_request.runtime_interface_version,
        .runtime_api_version = runtime_request.runtime_api_version,
        .get_instance_proc_addr = gipa,
    };
}

// Per-instance runtime dispatch table and handle tracking

const MAX_INSTANCES: usize = 8;
const MAX_CHILD_HANDLES: usize = 256;

const InstanceDispatch = struct {
    in_use: bool = false,
    instance: types.XrInstance = types.XR_NULL_HANDLE,
    destroy_instance: ?types.PfnXrDestroyInstance = null,
    get_instance_properties: ?types.PfnXrGetInstanceProperties = null,
    get_system: ?types.PfnXrGetSystem = null,
    get_system_properties: ?types.PfnXrGetSystemProperties = null,
    create_session: ?types.PfnXrCreateSession = null,
    destroy_session: ?types.PfnXrDestroySession = null,
    begin_session: ?types.PfnXrBeginSession = null,
    end_session: ?types.PfnXrEndSession = null,
    wait_frame: ?types.PfnXrWaitFrame = null,
    begin_frame: ?types.PfnXrBeginFrame = null,
    end_frame: ?types.PfnXrEndFrame = null,
    poll_event: ?types.PfnXrPollEvent = null,
    create_swapchain: ?types.PfnXrCreateSwapchain = null,
    destroy_swapchain: ?types.PfnXrDestroySwapchain = null,
    enumerate_swapchain_images: ?types.PfnXrEnumerateSwapchainImages = null,
    acquire_swapchain_image: ?types.PfnXrAcquireSwapchainImage = null,
    wait_swapchain_image: ?types.PfnXrWaitSwapchainImage = null,
    release_swapchain_image: ?types.PfnXrReleaseSwapchainImage = null,
    create_reference_space: ?types.PfnXrCreateReferenceSpace = null,
    destroy_space: ?types.PfnXrDestroySpace = null,
    locate_space: ?types.PfnXrLocateSpace = null,
    locate_views: ?types.PfnXrLocateViews = null,
};

const ChildHandleEntry = struct {
    in_use: bool = false,
    handle: u64 = types.XR_NULL_HANDLE,
    instance_slot: usize = 0,
};

const LoaderGlobalState = struct {
    lock: std.atomic.Mutex = .unlocked,
    runtime: ?NegotiatedRuntime = null,
    instances: [MAX_INSTANCES]InstanceDispatch = @splat(.{}),
    child_handles: [MAX_CHILD_HANDLES]ChildHandleEntry = @splat(.{}),

    fn acquire(self: *LoaderGlobalState) void {
        while (!self.lock.tryLock()) {
            std.atomic.spinLoopHint();
        }
    }

    fn release(self: *LoaderGlobalState) void {
        self.lock.unlock();
    }
};

var g_state: LoaderGlobalState = .{};

fn fetchProc(
    comptime FnType: type,
    gipa: types.PfnXrGetInstanceProcAddr,
    instance: types.XrInstance,
    name: [*:0]const u8,
) ?FnType {
    var fn_ptr: ?*const anyopaque = null;
    const res = gipa(instance, name, &fn_ptr);
    if (res != .success) return null;
    const ptr = fn_ptr orelse return null;
    return @ptrCast(@alignCast(ptr));
}

fn populateDispatch(gipa: types.PfnXrGetInstanceProcAddr, instance: types.XrInstance) InstanceDispatch {
    return .{
        .in_use = true,
        .instance = instance,
        .destroy_instance = fetchProc(types.PfnXrDestroyInstance, gipa, instance, "xrDestroyInstance"),
        .get_instance_properties = fetchProc(types.PfnXrGetInstanceProperties, gipa, instance, "xrGetInstanceProperties"),
        .get_system = fetchProc(types.PfnXrGetSystem, gipa, instance, "xrGetSystem"),
        .get_system_properties = fetchProc(types.PfnXrGetSystemProperties, gipa, instance, "xrGetSystemProperties"),
        .create_session = fetchProc(types.PfnXrCreateSession, gipa, instance, "xrCreateSession"),
        .destroy_session = fetchProc(types.PfnXrDestroySession, gipa, instance, "xrDestroySession"),
        .begin_session = fetchProc(types.PfnXrBeginSession, gipa, instance, "xrBeginSession"),
        .end_session = fetchProc(types.PfnXrEndSession, gipa, instance, "xrEndSession"),
        .wait_frame = fetchProc(types.PfnXrWaitFrame, gipa, instance, "xrWaitFrame"),
        .begin_frame = fetchProc(types.PfnXrBeginFrame, gipa, instance, "xrBeginFrame"),
        .end_frame = fetchProc(types.PfnXrEndFrame, gipa, instance, "xrEndFrame"),
        .poll_event = fetchProc(types.PfnXrPollEvent, gipa, instance, "xrPollEvent"),
        .create_swapchain = fetchProc(types.PfnXrCreateSwapchain, gipa, instance, "xrCreateSwapchain"),
        .destroy_swapchain = fetchProc(types.PfnXrDestroySwapchain, gipa, instance, "xrDestroySwapchain"),
        .enumerate_swapchain_images = fetchProc(types.PfnXrEnumerateSwapchainImages, gipa, instance, "xrEnumerateSwapchainImages"),
        .acquire_swapchain_image = fetchProc(types.PfnXrAcquireSwapchainImage, gipa, instance, "xrAcquireSwapchainImage"),
        .wait_swapchain_image = fetchProc(types.PfnXrWaitSwapchainImage, gipa, instance, "xrWaitSwapchainImage"),
        .release_swapchain_image = fetchProc(types.PfnXrReleaseSwapchainImage, gipa, instance, "xrReleaseSwapchainImage"),
        .create_reference_space = fetchProc(types.PfnXrCreateReferenceSpace, gipa, instance, "xrCreateReferenceSpace"),
        .destroy_space = fetchProc(types.PfnXrDestroySpace, gipa, instance, "xrDestroySpace"),
        .locate_space = fetchProc(types.PfnXrLocateSpace, gipa, instance, "xrLocateSpace"),
        .locate_views = fetchProc(types.PfnXrLocateViews, gipa, instance, "xrLocateViews"),
    };
}

fn ensureRuntimeLoaded() ?types.PfnXrGetInstanceProcAddr {
    g_state.acquire();
    defer g_state.release();

    if (g_state.runtime) |rt| return rt.get_instance_proc_addr;

    const allocator = std.heap.c_allocator;
    const candidates = buildManifestSearchPaths(allocator, readSystemManifestEnv()) catch return null;
    defer freeManifestSearchPaths(allocator, candidates);

    for (candidates) |manifest_path| {
        const json_bytes = readFileC(allocator, manifest_path, 256 * 1024) catch continue;
        defer allocator.free(json_bytes);

        var mf = parseRuntimeManifest(allocator, json_bytes) catch continue;
        defer mf.deinit(allocator);

        const resolved_lib = resolveManifestLibraryPath(allocator, manifest_path, mf.library_path) catch continue;
        defer allocator.free(resolved_lib);

        const resolved_lib_z = allocator.dupeSentinel(u8, resolved_lib, 0) catch continue;
        defer allocator.free(resolved_lib_z);

        const rt = negotiateRuntimeLibrary(resolved_lib_z.ptr) catch continue;
        g_state.runtime = rt;
        return rt.get_instance_proc_addr;
    }

    return null;
}

fn registerInstance(gipa: types.PfnXrGetInstanceProcAddr, instance: types.XrInstance) bool {
    const dispatch = populateDispatch(gipa, instance);
    g_state.acquire();
    defer g_state.release();

    for (&g_state.instances) |*slot| {
        if (!slot.in_use) {
            slot.* = dispatch;
            return true;
        }
    }
    return false;
}

fn unregisterInstance(instance: types.XrInstance) void {
    g_state.acquire();
    defer g_state.release();

    for (&g_state.instances, 0..) |*slot, idx| {
        if (slot.in_use and slot.instance == instance) {
            slot.* = .{};
            for (&g_state.child_handles) |*ch| {
                if (ch.in_use and ch.instance_slot == idx) {
                    ch.* = .{};
                }
            }
            return;
        }
    }
}

fn findInstanceSlotLocked(instance: types.XrInstance) ?usize {
    for (g_state.instances, 0..) |slot, idx| {
        if (slot.in_use and slot.instance == instance) return idx;
    }
    return null;
}

fn registerChildHandleForInstance(instance: types.XrInstance, handle: u64) void {
    if (handle == types.XR_NULL_HANDLE) return;
    g_state.acquire();
    defer g_state.release();

    const slot_idx = findInstanceSlotLocked(instance) orelse return;
    for (&g_state.child_handles) |*ch| {
        if (!ch.in_use) {
            ch.* = .{ .in_use = true, .handle = handle, .instance_slot = slot_idx };
            return;
        }
    }
}

fn registerChildHandleFromParent(parent_handle: u64, child_handle: u64) void {
    if (child_handle == types.XR_NULL_HANDLE) return;
    g_state.acquire();
    defer g_state.release();

    var slot_idx: ?usize = null;
    for (g_state.child_handles) |ch| {
        if (ch.in_use and ch.handle == parent_handle) {
            slot_idx = ch.instance_slot;
            break;
        }
    }
    if (slot_idx == null) {
        for (g_state.instances, 0..) |slot, idx| {
            if (slot.in_use) {
                slot_idx = idx;
                break;
            }
        }
    }
    const resolved_slot = slot_idx orelse return;
    for (&g_state.child_handles) |*ch| {
        if (!ch.in_use) {
            ch.* = .{ .in_use = true, .handle = child_handle, .instance_slot = resolved_slot };
            return;
        }
    }
}

fn unregisterChildHandle(handle: u64) void {
    g_state.acquire();
    defer g_state.release();

    for (&g_state.child_handles) |*ch| {
        if (ch.in_use and ch.handle == handle) {
            ch.* = .{};
            return;
        }
    }
}

const DispatchLookup = union(enum) {
    found: InstanceDispatch,
    runtime_unavailable,
    handle_invalid,
};

fn getDispatchForInstance(instance: types.XrInstance) DispatchLookup {
    if (instance == types.XR_NULL_HANDLE) return .handle_invalid;
    g_state.acquire();
    defer g_state.release();

    if (g_state.runtime == null) return .runtime_unavailable;
    for (g_state.instances) |slot| {
        if (slot.in_use and slot.instance == instance) return .{ .found = slot };
    }
    return .handle_invalid;
}

fn getDispatchForChildHandle(handle: u64) DispatchLookup {
    if (handle == types.XR_NULL_HANDLE) return .handle_invalid;
    g_state.acquire();
    defer g_state.release();

    if (g_state.runtime == null) return .runtime_unavailable;
    for (g_state.child_handles) |ch| {
        if (ch.in_use and ch.handle == handle) {
            const slot = g_state.instances[ch.instance_slot];
            if (slot.in_use) return .{ .found = slot };
        }
    }
    // Fallback to the first active instance if the child handle came from an extension call.
    for (g_state.instances) |slot| {
        if (slot.in_use) return .{ .found = slot };
    }
    return .handle_invalid;
}

const TrampolineEntry = struct {
    name: []const u8,
    pre_instance: bool,
    ptr: *const anyopaque,
};

const CORE_TRAMPOLINES = [_]TrampolineEntry{
    .{ .name = "xrGetInstanceProcAddr", .pre_instance = true, .ptr = @ptrCast(&xrGetInstanceProcAddr) },
    .{ .name = "xrEnumerateInstanceExtensionProperties", .pre_instance = true, .ptr = @ptrCast(&xrEnumerateInstanceExtensionProperties) },
    .{ .name = "xrEnumerateApiLayerProperties", .pre_instance = true, .ptr = @ptrCast(&xrEnumerateApiLayerProperties) },
    .{ .name = "xrCreateInstance", .pre_instance = true, .ptr = @ptrCast(&xrCreateInstance) },
    .{ .name = "xrDestroyInstance", .pre_instance = false, .ptr = @ptrCast(&xrDestroyInstance) },
    .{ .name = "xrGetInstanceProperties", .pre_instance = false, .ptr = @ptrCast(&xrGetInstanceProperties) },
    .{ .name = "xrGetSystem", .pre_instance = false, .ptr = @ptrCast(&xrGetSystem) },
    .{ .name = "xrGetSystemProperties", .pre_instance = false, .ptr = @ptrCast(&xrGetSystemProperties) },
    .{ .name = "xrCreateSession", .pre_instance = false, .ptr = @ptrCast(&xrCreateSession) },
    .{ .name = "xrDestroySession", .pre_instance = false, .ptr = @ptrCast(&xrDestroySession) },
    .{ .name = "xrBeginSession", .pre_instance = false, .ptr = @ptrCast(&xrBeginSession) },
    .{ .name = "xrEndSession", .pre_instance = false, .ptr = @ptrCast(&xrEndSession) },
    .{ .name = "xrWaitFrame", .pre_instance = false, .ptr = @ptrCast(&xrWaitFrame) },
    .{ .name = "xrBeginFrame", .pre_instance = false, .ptr = @ptrCast(&xrBeginFrame) },
    .{ .name = "xrEndFrame", .pre_instance = false, .ptr = @ptrCast(&xrEndFrame) },
    .{ .name = "xrPollEvent", .pre_instance = false, .ptr = @ptrCast(&xrPollEvent) },
    .{ .name = "xrCreateSwapchain", .pre_instance = false, .ptr = @ptrCast(&xrCreateSwapchain) },
    .{ .name = "xrDestroySwapchain", .pre_instance = false, .ptr = @ptrCast(&xrDestroySwapchain) },
    .{ .name = "xrEnumerateSwapchainImages", .pre_instance = false, .ptr = @ptrCast(&xrEnumerateSwapchainImages) },
    .{ .name = "xrAcquireSwapchainImage", .pre_instance = false, .ptr = @ptrCast(&xrAcquireSwapchainImage) },
    .{ .name = "xrWaitSwapchainImage", .pre_instance = false, .ptr = @ptrCast(&xrWaitSwapchainImage) },
    .{ .name = "xrReleaseSwapchainImage", .pre_instance = false, .ptr = @ptrCast(&xrReleaseSwapchainImage) },
    .{ .name = "xrCreateReferenceSpace", .pre_instance = false, .ptr = @ptrCast(&xrCreateReferenceSpace) },
    .{ .name = "xrDestroySpace", .pre_instance = false, .ptr = @ptrCast(&xrDestroySpace) },
    .{ .name = "xrLocateSpace", .pre_instance = false, .ptr = @ptrCast(&xrLocateSpace) },
    .{ .name = "xrLocateViews", .pre_instance = false, .ptr = @ptrCast(&xrLocateViews) },
};

pub fn lookupLoaderTrampoline(name: []const u8) ?*const anyopaque {
    for (CORE_TRAMPOLINES) |entry| {
        if (std.mem.eql(u8, entry.name, name)) return entry.ptr;
    }
    return null;
}

// Exported C-ABI trampoline functions

pub export fn xrGetInstanceProcAddr(
    instance: types.XrInstance,
    name: [*:0]const u8,
    function: *?*const anyopaque,
) callconv(.c) types.XrResult {
    function.* = null;
    const sym = std.mem.span(name);
    if (sym.len == 0) return .error_function_unsupported;

    if (instance == types.XR_NULL_HANDLE) {
        for (CORE_TRAMPOLINES) |entry| {
            if (std.mem.eql(u8, entry.name, sym)) {
                if (entry.pre_instance) {
                    function.* = entry.ptr;
                    return .success;
                }
                return .error_handle_invalid;
            }
        }
        return .error_function_unsupported;
    }

    const gipa = ensureRuntimeLoaded() orelse return .error_runtime_unavailable;

    var runtime_fn: ?*const anyopaque = null;
    const res = gipa(instance, name, &runtime_fn);
    if (res != .success) return res;

    if (lookupLoaderTrampoline(sym)) |trampoline| {
        function.* = trampoline;
        return .success;
    }

    function.* = runtime_fn;
    return if (runtime_fn != null) .success else .error_function_unsupported;
}

pub export fn xrEnumerateApiLayerProperties(
    property_capacity_input: u32,
    property_count_output: *u32,
    properties: ?[*]types.XrApiLayerProperties,
) callconv(.c) types.XrResult {
    if (property_capacity_input > 0 and properties == null) return .error_validation_failure;
    property_count_output.* = 0;
    return .success;
}

pub export fn xrEnumerateInstanceExtensionProperties(
    layer_name: ?[*:0]const u8,
    property_capacity_input: u32,
    property_count_output: *u32,
    properties: ?[*]types.XrExtensionProperties,
) callconv(.c) types.XrResult {
    if (property_capacity_input > 0 and properties == null) return .error_validation_failure;
    if (layer_name) |ln| {
        if (std.mem.span(ln).len > 0) return .error_api_layer_not_present;
    }

    const gipa = ensureRuntimeLoaded() orelse {
        property_count_output.* = 0;
        return .error_runtime_unavailable;
    };

    const rt_fn = fetchProc(
        types.PfnXrEnumerateInstanceExtensionProperties,
        gipa,
        types.XR_NULL_HANDLE,
        "xrEnumerateInstanceExtensionProperties",
    ) orelse return .error_function_unsupported;

    return rt_fn(layer_name, property_capacity_input, property_count_output, properties);
}

pub export fn xrCreateInstance(
    create_info: *const types.XrInstanceCreateInfo,
    instance: *types.XrInstance,
) callconv(.c) types.XrResult {
    instance.* = types.XR_NULL_HANDLE;
    if (create_info.ty != .instance_create_info) return .error_validation_failure;

    const gipa = ensureRuntimeLoaded() orelse return .error_runtime_unavailable;
    const rt_fn = fetchProc(
        types.PfnXrCreateInstance,
        gipa,
        types.XR_NULL_HANDLE,
        "xrCreateInstance",
    ) orelse return .error_function_unsupported;

    var created: types.XrInstance = types.XR_NULL_HANDLE;
    const res = rt_fn(create_info, &created);
    if (res != .success) return res;

    if (!registerInstance(gipa, created)) {
        if (fetchProc(types.PfnXrDestroyInstance, gipa, created, "xrDestroyInstance")) |destroy_fn| {
            _ = destroy_fn(created);
        }
        return .error_limit_reached;
    }

    instance.* = created;
    return .success;
}

pub export fn xrDestroyInstance(instance: types.XrInstance) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForInstance(instance)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.destroy_instance orelse return .error_function_unsupported;
    const res = rt_fn(instance);
    if (res == .success) unregisterInstance(instance);
    return res;
}

pub export fn xrGetInstanceProperties(
    instance: types.XrInstance,
    instance_properties: *types.XrInstanceProperties,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForInstance(instance)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.get_instance_properties orelse return .error_function_unsupported;
    return rt_fn(instance, instance_properties);
}

pub export fn xrGetSystem(
    instance: types.XrInstance,
    get_info: *const types.XrSystemGetInfo,
    system_id: *types.XrSystemId,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForInstance(instance)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.get_system orelse return .error_function_unsupported;
    return rt_fn(instance, get_info, system_id);
}

pub export fn xrGetSystemProperties(
    instance: types.XrInstance,
    system_id: types.XrSystemId,
    properties: *types.XrSystemProperties,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForInstance(instance)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.get_system_properties orelse return .error_function_unsupported;
    return rt_fn(instance, system_id, properties);
}

pub export fn xrCreateSession(
    instance: types.XrInstance,
    create_info: *const types.XrSessionCreateInfo,
    session: *types.XrSession,
) callconv(.c) types.XrResult {
    session.* = types.XR_NULL_HANDLE;
    const dispatch = switch (getDispatchForInstance(instance)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.create_session orelse return .error_function_unsupported;
    const res = rt_fn(instance, create_info, session);
    if (res == .success) registerChildHandleForInstance(instance, session.*);
    return res;
}

pub export fn xrDestroySession(session: types.XrSession) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(session)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.destroy_session orelse return .error_function_unsupported;
    const res = rt_fn(session);
    if (res == .success) unregisterChildHandle(session);
    return res;
}

pub export fn xrBeginSession(
    session: types.XrSession,
    begin_info: *const types.XrSessionBeginInfo,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(session)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.begin_session orelse return .error_function_unsupported;
    return rt_fn(session, begin_info);
}

pub export fn xrEndSession(session: types.XrSession) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(session)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.end_session orelse return .error_function_unsupported;
    return rt_fn(session);
}

pub export fn xrWaitFrame(
    session: types.XrSession,
    frame_wait_info: ?*const types.XrFrameWaitInfo,
    frame_state: *types.XrFrameState,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(session)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.wait_frame orelse return .error_function_unsupported;
    return rt_fn(session, frame_wait_info, frame_state);
}

pub export fn xrBeginFrame(
    session: types.XrSession,
    frame_begin_info: ?*const types.XrFrameBeginInfo,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(session)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.begin_frame orelse return .error_function_unsupported;
    return rt_fn(session, frame_begin_info);
}

pub export fn xrEndFrame(
    session: types.XrSession,
    frame_end_info: *const types.XrFrameEndInfo,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(session)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.end_frame orelse return .error_function_unsupported;
    return rt_fn(session, frame_end_info);
}

pub export fn xrPollEvent(
    instance: types.XrInstance,
    event_data: *types.XrEventDataBuffer,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForInstance(instance)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.poll_event orelse return .error_function_unsupported;
    return rt_fn(instance, event_data);
}

pub export fn xrCreateSwapchain(
    session: types.XrSession,
    create_info: *const types.XrSwapchainCreateInfo,
    swapchain: *types.XrSwapchain,
) callconv(.c) types.XrResult {
    swapchain.* = types.XR_NULL_HANDLE;
    const dispatch = switch (getDispatchForChildHandle(session)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.create_swapchain orelse return .error_function_unsupported;
    const res = rt_fn(session, create_info, swapchain);
    if (res == .success) registerChildHandleFromParent(session, swapchain.*);
    return res;
}

pub export fn xrDestroySwapchain(swapchain: types.XrSwapchain) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(swapchain)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.destroy_swapchain orelse return .error_function_unsupported;
    const res = rt_fn(swapchain);
    if (res == .success) unregisterChildHandle(swapchain);
    return res;
}

pub export fn xrEnumerateSwapchainImages(
    swapchain: types.XrSwapchain,
    image_capacity_input: u32,
    image_count_output: *u32,
    images: ?[*]types.XrSwapchainImageBaseHeader,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(swapchain)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.enumerate_swapchain_images orelse return .error_function_unsupported;
    return rt_fn(swapchain, image_capacity_input, image_count_output, images);
}

pub export fn xrAcquireSwapchainImage(
    swapchain: types.XrSwapchain,
    acquire_info: ?*const types.XrSwapchainImageAcquireInfo,
    index: *u32,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(swapchain)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.acquire_swapchain_image orelse return .error_function_unsupported;
    return rt_fn(swapchain, acquire_info, index);
}

pub export fn xrWaitSwapchainImage(
    swapchain: types.XrSwapchain,
    wait_info: *const types.XrSwapchainImageWaitInfo,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(swapchain)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.wait_swapchain_image orelse return .error_function_unsupported;
    return rt_fn(swapchain, wait_info);
}

pub export fn xrReleaseSwapchainImage(
    swapchain: types.XrSwapchain,
    release_info: ?*const types.XrSwapchainImageReleaseInfo,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(swapchain)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.release_swapchain_image orelse return .error_function_unsupported;
    return rt_fn(swapchain, release_info);
}

pub export fn xrCreateReferenceSpace(
    session: types.XrSession,
    create_info: *const types.XrReferenceSpaceCreateInfo,
    space: *types.XrSpace,
) callconv(.c) types.XrResult {
    space.* = types.XR_NULL_HANDLE;
    const dispatch = switch (getDispatchForChildHandle(session)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.create_reference_space orelse return .error_function_unsupported;
    const res = rt_fn(session, create_info, space);
    if (res == .success) registerChildHandleFromParent(session, space.*);
    return res;
}

pub export fn xrDestroySpace(space: types.XrSpace) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(space)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.destroy_space orelse return .error_function_unsupported;
    const res = rt_fn(space);
    if (res == .success) unregisterChildHandle(space);
    return res;
}

pub export fn xrLocateSpace(
    space: types.XrSpace,
    base_space: types.XrSpace,
    time: types.XrTime,
    location: *types.XrSpaceLocation,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(space)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.locate_space orelse return .error_function_unsupported;
    return rt_fn(space, base_space, time, location);
}

pub export fn xrLocateViews(
    session: types.XrSession,
    view_locate_info: *const types.XrViewLocateInfo,
    view_state: *types.XrViewState,
    view_capacity_input: u32,
    view_count_output: *u32,
    views: ?[*]types.XrView,
) callconv(.c) types.XrResult {
    const dispatch = switch (getDispatchForChildHandle(session)) {
        .found => |d| d,
        .runtime_unavailable => return .error_runtime_unavailable,
        .handle_invalid => return .error_handle_invalid,
    };
    const rt_fn = dispatch.locate_views orelse return .error_function_unsupported;
    return rt_fn(session, view_locate_info, view_state, view_capacity_input, view_count_output, views);
}
