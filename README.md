<p align="center">
  <img src="assets/potato-logo.png" alt="Potato Logo" width="140" />
</p>

<h1 align="center">Potato</h1>

<p align="center">
  <strong>From-scratch Apache-2.0 XR runtime loader (implementing the Khronos OpenXR 1.1 specification) and Windows-to-Linux XR bridge (<code>vodkaopenxr</code>) written in Zig for <a href="https://github.com/buntatoes/pisco">Pisco</a>, <a href="https://github.com/buntatoes/vodka">Vodka</a>, and <a href="https://github.com/buntatoes/bitters">Bitters</a>.</strong>
</p>

---

> [!NOTE]
> **Developer's Note:** I started this project simply because I enjoy building things—it was never intended for, nor expected to see, widespread adoption. I built it as a gamer as personal insurance in case Valve ever steps away from Proton or Linux gaming. Because Proton's GPL and licensing constraints are difficult to work around, this stack is meant to serve as a cleaner, faster alternative.

## Overview

**Potato** is an independent, from-scratch **Zig** and inline-assembly replacement for `OpenXR-SDK` and `wineopenxr`:
1. **Native Linux XR 1.1 Loader (`libopenxr_loader.so`):** Discovers `active_runtime.json`, loads the active Linux XR runtime, negotiates `xrNegotiateLoaderRuntimeInterface`, and dispatches core XR 1.1 C-ABI calls without CMake or C++.
2. **Windows-to-Linux XR Bridge (`vodkaopenxr`):** Translates Win64/Win32 XR calls (`XR_KHR_D3D11_enable`, `XR_KHR_D3D12_enable`, `XR_KHR_vulkan_enable*`, Win32 QPC time conversion) directly into host XR + Bitters Vulkan swapchain interop.

## Trademark & Non-Affiliation Notice
Potato is an independent from-scratch implementation compatible with the Khronos OpenXR 1.1 specification and is not officially certified, affiliated with, or endorsed by The Khronos Group Inc. OpenXR and Vulkan are registered trademarks of The Khronos Group Inc. Direct3D and Windows are trademarks of Microsoft Corporation. Steam, SteamVR, and Proton are trademarks or registered trademarks of Valve Corporation. C-ABI compatibility headers and `xr*` symbols are provided strictly for interoperability.

## Building & Testing

Requires **Zig 0.17+**:

```bash
zig build test --summary all
zig build -Doptimize=ReleaseSafe -Dglibc-compat=true
```

## License

Licensed under the **Apache License 2.0** (`Apache-2.0`). See [LICENSE](LICENSE).
