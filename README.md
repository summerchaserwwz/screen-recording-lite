# Screen Recording Lite

> **A dark liquid-glass screen recorder and editor for macOS.**
> 录制、剪辑、调速、导出，一条流畅路径完成高质量产品演示。

Screen Recording Lite is a lightweight native macOS app for people who want the polish of a professional screen recorder without a subscription, watermark, cloud round-trip, or a heavy editor.

Screen Recording Lite 是一个原生 macOS 录屏剪辑工具，专注于产品演示、技术教程和快速复盘。界面采用深色液态玻璃风格，编辑器以时间线为中心，录制完成后可以直接切分、调速并导出 H.264 MP4。

<p align="center">
  <a href="README.zh-CN.md">中文</a>
  &nbsp;·&nbsp;
  <a href="README.en.md">English</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS_26.2%2B-0f1011?style=flat-square&logo=apple&logoColor=f7f8f8" alt="macOS 26.2+" />
  <img src="https://img.shields.io/badge/swift- SwiftUI-5e6ad2?style=flat-square&logo=swift&logoColor=ffffff" alt="SwiftUI" />
  <img src="https://img.shields.io/badge/export-H.264_MP4-141516?style=flat-square&logo=video&logoColor=f7f8f8" alt="H.264 MP4" />
  <img src="https://img.shields.io/badge/license-MIT-141516?style=flat-square&logo=opensourceinitiative&logoColor=f7f8f8" alt="MIT License" />
</p>

## The product in one sentence

**Choose a screen region in two clicks, record at the quality you want, then turn the recording into a clean product video with a few precise timeline actions.**

**两次点击框选区域，选择分辨率和帧率，录完直接进时间线，用几个明确动作完成一条干净的产品视频。**

## Why it feels different

- **Dark liquid glass** — near-black canvas, layered translucent panels, hairline borders, and restrained lavender-blue focus states.
- **Capture-first UX** — display, window, and region recording are one step away; the region overlay remains readable even when it covers the screen.
- **Pixel-aware quality** — Retina screen points are converted to capture pixels; resolution, frame rate, and bitrate are explicit instead of hidden.
- **Timeline-native editing** — the playhead is the source of truth. Cut, select, disable, speed up, slow down, and export without leaving the workbench.
- **Keyboard-first flow** — `S`, `⌘B`, or `Return` cuts at the playhead; `Space` plays or pauses; `Delete` disables the selected segment.
- **Local by default** — no account, no upload, no watermark, no subscription gate.

## Core capabilities

| Area | 中文 | English |
|---|---|---|
| Capture | 屏幕、窗口、区域录制 | Display, window, and region capture |
| Region UX | 点击左上角 → 实时预览 → 点击右下角 | Click top-left → live preview → click bottom-right |
| Quality | 原始分辨率、720p、1080p、1440p、4K；30/60fps | Native, 720p, 1080p, 1440p, 4K; 30/60fps |
| Editing | 切分、删除/停用片段、拖动切点 | Split, disable clips, drag split markers |
| Speed | 0.25x–32x，平滑速度过渡 | 0.25x–32x with smooth speed ramps |
| Visuals | 深色背景、圆角、边框、阴影、鼠标效果 | Backgrounds, rounded corners, frames, shadows, cursor effects |
| Export | 本地 H.264 MP4，无水印 | Local H.264 MP4 export, no watermark |

## Interface maps

These diagrams are self-contained Archify documents with dark/light toggles and export controls. They describe the product structure without relying on screenshots of a particular machine.

这些图是可交互的 Archify 单文件文档，支持深浅主题和导出，分别说明录制、选区、编辑器和导出结构。

1. [Product Flow — 从录制到导出](docs/diagrams/01-product-flow.html)
2. [Recorder HUD — 选区与录制质量浮层](docs/diagrams/02-recorder-hud.html)
3. [Editor Workbench — 预览、时间线与检查器](docs/diagrams/03-editor-workbench.html)
4. [Editing → Export — 切分调速到 MP4](docs/diagrams/04-editing-export.html)

## UI screenshots · 界面截图

The screenshots below are clean captures of the real UI states, including the floating recorder toolbar and the confirmed region-selection state.

下面是实际界面状态截图，包含录制工具栏、区域录制工具栏，以及保留蒙版和边框的选区确认状态。

<p align="center">
  <img src="docs/screenshots/02-recorder-toolbar.jpg" width="31%" alt="Recorder toolbar" />
  <img src="docs/screenshots/03-recorder-region-toolbar.jpg" width="31%" alt="Region recorder toolbar" />
  <img src="docs/screenshots/04-region-selection.jpg" width="31%" alt="Region selection with mask and dashed border" />
</p>

```mermaid
flowchart LR
    A[打开 Screen Recording Lite] --> B[选择屏幕 / 窗口 / 区域]
    B --> C[选择分辨率与帧率]
    C --> D[点击左上角]
    D --> E[移动鼠标实时预览]
    E --> F[点击右下角确认]
    F --> G[录制]
    G --> H[预览与时间线]
    H --> I{切分 / 调速 / 停用片段}
    I --> J[导出 H.264 MP4]
```

## Editing shortcuts

| Shortcut | Action |
|---|---|
| `S` | Split at the playhead / 在播放头切分 |
| `⌘B` | Split at the playhead / 在播放头切分 |
| `Return` | Split at the playhead / 在播放头切分 |
| `Space` | Play or pause / 播放或暂停 |
| `Delete` | Disable selected clip / 停用当前片段 |
| `⌘Z` / `⌘⇧Z` | Undo / redo / 撤销与重做 |

## Install

Public builds will be attached to the [GitHub Releases](https://github.com/summerchaserwwz/screen-recording-lite/releases) page.

For a local build, run `./scripts/package_dmg.sh`; the generated artifact is `output/Screen Recording Lite.dmg`.

The current artifact uses ad-hoc signing for local testing. A public distribution build still needs an Apple Developer certificate and notarization.

当前 DMG 使用 ad-hoc 签名，适合本机测试；正式公开分发还需要 Apple Developer 证书和公证。

## Build from source

### Requirements

- macOS 26.2+
- Xcode 26.2+
- Apple Silicon or Intel Mac

### Xcode

```bash
git clone https://github.com/summerchaserwwz/screen-recording-lite.git
cd screen-recording-lite
open ScreenRecordingLite.xcodeproj
```

### Command line

```bash
xcodebuild \
  -project ScreenRecordingLite.xcodeproj \
  -scheme ScreenRecordingLite \
  -configuration Debug \
  build
```

### Package a DMG

```bash
./scripts/package_dmg.sh
```

The script uses a standard Release build when full Xcode is available. With Command Line Tools only, it falls back to a Swift-based native app build so the local DMG workflow remains reproducible.

## Architecture

Screen Recording Lite is built with Apple frameworks only:

- **SwiftUI** — app shell, recorder HUD, editor controls, liquid-glass surfaces
- **ScreenCaptureKit** — display, window, and region capture
- **AVFoundation** — MP4 recording, composition, speed remapping, export
- **CoreImage** — per-frame background, frame, corner, shadow, and cursor rendering
- **JSON persistence** — project state and source bookmarks stored locally

The app is intentionally a single native binary. There is no Electron runtime and no bundled browser engine.

## Scope

### In scope

- One recording per project
- Timeline editing and speed changes
- Liquid-glass dark UI
- Local H.264 MP4 export
- Cursor and click effects

### Deliberately out of scope

- Multi-video merge timelines
- Cloud projects or online rendering
- Subscription or login flows
- Auto Zoom / Zoom Regions
- Audio mixing, captions, annotations, and webcam overlays

## Design system

The visual system is documented in [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md). The current direction adapts the near-black surface ladder and precise spacing of Linear-like product UI with the command-oriented density of Raycast-like tools, while keeping Screen Recording Lite's own identity.

## License

MIT. See [LICENSE](LICENSE).
