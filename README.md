<div align="center">

# Magisk Florida Server

</div>

## Overview

Magisk Florida Server is a Magisk module that runs [Florida](https://github.com/Prslc/Florida) — a modified version of [Frida](https://github.com/frida/frida) designed to be more undetectable — on rooted Android devices. The server does **not** start on boot; you control it with Magisk's action button, and the module description shows its real state.

## Supported Architectures

- **arm64**
- **arm**
- **x86**
- **x64**

## Getting Started

1. **Download the latest release** from the [Releases](https://github.com/Prslc/Magisk-Florida-Server/releases) page — pick the ZIP matching your device's architecture.
2. **Install via Magisk** (KernelSU / APatch may also work).
3. **Start manually** — open the Magisk Manager module list and tap **Action** to start the server. The same button stops it again.

## Features

- **No auto-start** — the server only runs after you start it, and a reboot leaves it stopped.
- **One-tap toggle** — start or stop the server anytime from the Magisk Manager module list.
- **Accurate status** — the module description is derived from the live process and listening socket, and is refreshed on boot and on every toggle.
- **Architecture auto-detection** — the installer picks the correct binary for your device's CPU automatically.
- **Configurable listen port** — change the bind address and port via `module.prop`.

## Notes

- The server binds to **`0.0.0.0:27042`** by default. It is strongly recommended to change `port` in `module.prop` to a non-standard value — the default Frida port is well-known and commonly scanned by anti-tampering solutions.
- Use at your own risk — exposing a remote debugging interface on a device can be a security concern. Consider binding to `127.0.0.1` if local-only access is sufficient.

## Credit

- **[Magisk](https://github.com/topjohnwu/Magisk)** — The universal systemless interface that makes this module possible.
- **[Frida](https://github.com/frida/frida)** — The gold standard for dynamic instrumentation on mobile.
- **[Florida](https://github.com/Prslc/Florida)** — A more undetectable Frida-server fork that powers this module.
- **[MagiskHluda](https://github.com/Exo1i/MagiskHluda)** — Reference implementation for the Florida-on-boot Magisk module pattern.
