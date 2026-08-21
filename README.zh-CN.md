# Screen Recording Lite

> 面向 macOS 的深色液态玻璃录屏与剪辑工具。

<p align="center"><a href="README.md">项目主页</a> · <a href="README.en.md">English</a></p>

Screen Recording Lite 是一个轻量、原生、离线优先的 macOS 录屏工具。它把高质量录制、可理解的区域框选、时间线剪辑、倍速和本地 H.264 MP4 导出放在一条短路径里。

## 核心体验

- 两次点击完成区域框选：先点左上角，再点右下角；区域外使用灰色蒙版，实时显示尺寸和确认状态。
- 录制前明确选择分辨率、帧率和码率，避免 Retina 屏幕录出来极其低清。
- 时间线以播放头为中心，支持切分、停用片段、拖动切点和 0.25x–32x 调速。
- `S`、`⌘B` 或 `Return` 在播放头位置切分，`Space` 播放/暂停，`Delete` 停用片段。
- 深色液态玻璃界面，使用近黑色表面、半透明材质、细边框和克制的蓝紫色焦点色。
- 本地处理，无登录、无上传、无水印、无订阅导出门槛。

## 界面结构图

结构图使用 Archify 生成，可在浏览器中切换明暗主题并导出：

1. [从录制到导出](docs/diagrams/01-product-flow.html)
2. [录制浮层与区域选取](docs/diagrams/02-recorder-hud.html)
3. [编辑工作台](docs/diagrams/03-editor-workbench.html)
4. [切分、调速与导出](docs/diagrams/04-editing-export.html)

## 界面截图

下面是实际界面状态截图，包含录制工具栏、区域录制工具栏，以及保留灰色蒙版、虚线边框和确认按钮的选区状态。

<p align="center">
  <img src="docs/screenshots/02-recorder-toolbar.jpg" width="31%" alt="录制工具栏" />
  <img src="docs/screenshots/03-recorder-region-toolbar.jpg" width="31%" alt="区域录制工具栏" />
  <img src="docs/screenshots/04-region-selection.jpg" width="31%" alt="带蒙版和虚线边框的区域选区" />
</p>

## 安装与构建

当前本地构建产物位于 `output/Screen Recording Lite.dmg`。也可以从 [GitHub Releases](https://github.com/summerchaserwwz/screen-recording-lite/releases) 获取公开构建。

环境要求：

- macOS 26.2+
- Xcode 26.2+
- Apple Silicon 或 Intel Mac

```bash
git clone https://github.com/summerchaserwwz/screen-recording-lite.git
cd screen-recording-lite
open ScreenRecordingLite.xcodeproj
```

命令行构建 DMG：

```bash
./scripts/package_dmg.sh
```

本地 DMG 使用 ad-hoc 签名；正式分发仍需要 Apple Developer 证书与公证。

## 技术范围

- SwiftUI：应用壳、录制浮层、编辑器和液态玻璃界面
- ScreenCaptureKit：屏幕、窗口与区域录制
- AVFoundation：MP4 录制、合成、变速与导出
- Core Image：背景、边框、圆角、阴影与鼠标效果
- 本地 JSON：项目状态与源文件书签

当前刻意不包含多视频合并、云端项目、自动 Zoom、字幕、标注、音频混音和摄像头叠加。

## 设计说明

视觉系统见 [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md)。产品名称、界面和实现均为独立项目，功能方向借鉴了 Screen Studio 等录屏产品的使用经验，但不使用其品牌或代码。

## 许可证

MIT，详见 [LICENSE](LICENSE)。
