<p align="center">
  <img src="assets/potato-logo.png" alt="Potato Logo" width="140" />
</p>

<h1 align="center">Potato</h1>

<p align="center">
  <strong>From-scratch Blue Oak Model License 1.0.0 (<code>BlueOak-1.0.0</code>) XR runtime loader (implementing the Khronos OpenXR 1.1 specification) and Windows-to-Linux XR bridge (<code>vodkaopenxr</code>) written in Zig for <a href="https://github.com/buntatoes/pisco">Pisco</a>, <a href="https://github.com/buntatoes/vodka">Vodka</a>, and <a href="https://github.com/buntatoes/bitters">Bitters</a>.</strong>
</p>

---

> [!NOTE]
> **Developer's Note:** I am currently in college for Computer Science and learning programming, with an understanding of the core concepts behind low-level languages and other programming languages. I personally designed this project and bounced ideas off of AI (Google Gemini / Antigravity), which assisted in its development.

## Overview

**Potato** is an independent, from-scratch **Zig** and inline-assembly replacement for `OpenXR-SDK` and `wineopenxr` in the **[Pisco](https://github.com/buntatoes/pisco)** compatibility stack (zero C implementation code; exports thin C ABI compatibility headers in `include/openxr/` for drop-in ecosystem linking):

1. **Native Linux XR 1.1 Loader (`libopenxr_loader.so`):** Discovers `active_runtime.json`, loads the active Linux XR runtime, negotiates `xrNegotiateLoaderRuntimeInterface`, and dispatches core XR 1.1 C-ABI calls without CMake or C++.
2. **Windows-to-Linux XR Bridge (`vodkaopenxr`):** Translates Win64/Win32 XR calls (`XR_KHR_D3D11_enable`, `XR_KHR_D3D12_enable`, `XR_KHR_vulkan_enable*`, Win32 QPC time conversion) directly into host XR + Bitters Vulkan swapchain interop.

## Building & Testing

Requires **Zig 0.17+**:

```bash
zig build test --summary all
zig build -Doptimize=ReleaseSafe -Dglibc-compat=true
```

## Releases & Changelog

See [CHANGELOG.md](CHANGELOG.md) and [GitHub Releases](https://github.com/buntatoes/potato/releases) for version history and release notes.

## Licensing & Attribution

- **Source Code (BlueOak-1.0.0):** All source code in this repository is `Copyright (c) 2026 buntatoes` and licensed under the **Blue Oak Model License 1.0.0** — see [LICENSE](LICENSE).
- **Name & Logo (All Rights Reserved):** The **Potato** name, wordmark, and logo (`assets/potato-logo.png`) are `Copyright (c) 2026 buntatoes. All rights reserved.` The Blue Oak Model License 1.0.0 does not grant trademark rights to use the Potato name or logo except as required for reasonable and customary attribution.

## Trademarks & Non-Affiliation

Potato is an independent from-scratch implementation by `buntatoes` compatible with the Khronos OpenXR 1.1 specification and is not officially certified, affiliated with, endorsed by, or sponsored by The Khronos Group Inc., Microsoft Corporation, or Valve Corporation. OpenXR and Vulkan are registered trademarks of The Khronos Group Inc. Direct3D and Windows are trademarks of Microsoft Corporation. Steam, SteamVR, and Proton are trademarks or registered trademarks of Valve Corporation. C-ABI compatibility headers and `xr*` symbols are provided strictly for interoperability.
