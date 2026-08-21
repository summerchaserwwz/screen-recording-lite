# Screen Recording Lite

> A dark liquid-glass screen recorder and editor for macOS.

<p align="center"><a href="README.md">Project home</a> · <a href="README.zh-CN.md">中文</a></p>

Screen Recording Lite is a lightweight, native, local-first macOS app for high-quality capture, clear region selection, timeline editing, speed changes, and local H.264 MP4 export.

## Core experience

- Select a region in two clicks: click the top-left corner, then the bottom-right; the outside area is dimmed and the live size/confirmation state stays visible.
- Choose resolution, frame rate, and bitrate before recording so Retina capture does not silently become low quality.
- Edit around the playhead with split, disable, draggable split markers, and 0.25x–32x speed control.
- `S`, `⌘B`, or `Return` splits at the playhead; `Space` plays/pauses; `Delete` disables the selected segment.
- A dark liquid-glass interface with near-black surfaces, translucent materials, hairline borders, and a restrained lavender-blue focus color.
- Local by default: no account, upload, watermark, or subscription export gate.

## Interface maps

The Archify diagrams are self-contained, support light/dark mode, and can be exported:

1. [Product flow](docs/diagrams/01-product-flow.html)
2. [Recorder HUD and region selection](docs/diagrams/02-recorder-hud.html)
3. [Editor workbench](docs/diagrams/03-editor-workbench.html)
4. [Editing, speed, and export](docs/diagrams/04-editing-export.html)

## UI screenshots

These are clean captures of the real UI states, including the floating recorder toolbar, the region recorder toolbar, and the region-selection state with its mask, dashed border, and confirmation action.

<p align="center">
  <img src="docs/screenshots/02-recorder-toolbar.jpg" width="31%" alt="Recorder toolbar" />
  <img src="docs/screenshots/03-recorder-region-toolbar.jpg" width="31%" alt="Region recorder toolbar" />
  <img src="docs/screenshots/04-region-selection.jpg" width="31%" alt="Region selection with mask and dashed border" />
</p>

## Install and build

The current local artifact is `output/Screen Recording Lite.dmg`. Public builds will be attached to [GitHub Releases](https://github.com/summerchaserwwz/screen-recording-lite/releases).

Requirements:

- macOS 26.2+
- Xcode 26.2+
- Apple Silicon or Intel Mac

```bash
git clone https://github.com/summerchaserwwz/screen-recording-lite.git
cd screen-recording-lite
open ScreenRecordingLite.xcodeproj
```

Package a DMG from the command line:

```bash
./scripts/package_dmg.sh
```

The local DMG uses ad-hoc signing. Public distribution still requires an Apple Developer certificate and notarization.

## Technical scope

- SwiftUI for the app shell, recorder HUD, editor, and glass surfaces
- ScreenCaptureKit for display, window, and region capture
- AVFoundation for MP4 recording, composition, speed remapping, and export
- Core Image for backgrounds, frames, corners, shadows, and cursor effects
- Local JSON for project state and source bookmarks

Deliberately out of scope: multi-video merge timelines, cloud projects, automatic Zoom, captions, annotations, audio mixing, and webcam overlays.

## Design note

See [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) for the visual system. The product name, interface, and implementation are an independent project; the interaction direction is informed by screen-recording products such as Screen Studio without using its brand or code.

## License

MIT. See [LICENSE](LICENSE).
