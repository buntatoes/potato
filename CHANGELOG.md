# Changelog

All notable changes to Potato will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added
- From-scratch Zig native Linux OpenXR 1.1 loader (`libopenxr_loader.so`) with `active_runtime.json` discovery, `xrNegotiateLoaderRuntimeInterface` negotiation, and C-ABI call dispatch.
- Windows-to-Linux XR bridge (`vodkaopenxr`) supporting `XR_KHR_D3D11_enable`, `XR_KHR_D3D12_enable`, `XR_KHR_vulkan_enable*`, and Win32 QPC time conversion for host XR and Bitters Vulkan swapchain interop.
- Thin C ABI compatibility headers under `include/openxr/`.

### Changed
- Changed source license from Apache-2.0 to Blue Oak Model License 1.0.0 (`BlueOak-1.0.0`, [LICENSE](LICENSE)).
- Defaulted `x86_64` release builds to the portable `x86_64_v2` baseline (`glibc 2.31`).
- Standardized repository layout, Linux `x86_64` platform documentation, licensing, trademark notices, and static `README.md`.
