<p align="center">
  <img src="assets/potato-logo.png" alt="Potato Logo" width="140" />
</p>

<h1 align="center">Potato</h1>

<p align="center">
  <strong>From-scratch Apache-2.0 OpenXR 1.1 loader (<code>libopenxr_loader.so</code>) and Windows-to-Linux OpenXR bridge (<code>vodkaopenxr</code>) written in Zig for <a href="https://github.com/buntatoes/pisco">Pisco</a>, <a href="https://github.com/buntatoes/vodka">Vodka</a>, and <a href="https://github.com/buntatoes/bitters">Bitters</a>.</strong>
</p>

---

> [!NOTE]
> **Developer's Note:** I started this project simply because I enjoy building things—it was never intended for, nor expected to see, widespread adoption. I built it as a gamer as personal insurance in case Valve ever steps away from Proton or Linux gaming. Because Proton's GPL and licensing constraints are difficult to work around, this stack is meant to serve as a cleaner, faster alternative.

## Overview

**Potato** unifies and replaces both `OpenXR-SDK` and `wineopenxr` from scratch in **Zig** and inline assembly:
1. **Native Linux OpenXR 1.1 Loader (`libopenxr_loader.so`):** Parses `active_runtime.json`, loads the active Linux OpenXR runtime (Monado, WiVRn, SteamVR), negotiates `xrNegotiateLoaderRuntimeInterface`, and chains API layers without CMake or C++.
2. **Windows-to-Linux OpenXR Bridge (`vodkaopenxr`):** Translates Win64/Win32 OpenXR calls (`XR_KHR_D3D11_enable`, `XR_KHR_D3D12_enable`, `XR_KHR_vulkan_enable*`, Win32 QPC time conversion) directly into host OpenXR + Bitters Vulkan swapchain interop.

## Trademark Notice
Compatible with the Khronos OpenXR 1.1 specification. OpenXR and the OpenXR logo are trademarks owned by The Khronos Group Inc. Potato is an independent from-scratch implementation and is not officially certified or endorsed by The Khronos Group.

## Building & Testing

Requires **Zig 0.17+**:

```bash
zig build test --summary all
zig build -Doptimize=ReleaseSafe -Dglibc-compat=true
```

## License

Licensed under the **Apache License 2.0** (`Apache-2.0`). See [LICENSE](LICENSE).
