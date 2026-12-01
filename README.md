<div align="center">

<a href="https://deankwankkk.github.io/fake-bits/">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/readme_hero_dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="assets/brand/readme_hero_light.svg" />
    <img alt="Fake Bits — Zero-dependency Flutter UI, Motion, Animated Icons, AI, Canvas, Workflows & GLSL Shaders" src="assets/brand/readme_hero_dark.svg" width="100%" />
  </picture>
</a>

<br /><br />

<p>
  <a href="https://deankwankkk.github.io/fake-bits/">
    <img src="https://img.shields.io/badge/LIVE_INTERACTIVE_SITE-deankwankkk.github.io%2Ffake--bits-10B981?style=for-the-badge&logo=flutter&logoColor=white" alt="Live Interactive Site" />
  </a>
  <a href="https://github.com/deankwankkk/fake-bits/actions/workflows/ci.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/deankwankkk/fake-bits/ci.yml?branch=master&style=for-the-badge&label=CI&color=06B6D4" alt="CI Status" />
  </a>
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/LICENSE-MIT-6366F1?style=for-the-badge" alt="MIT License" />
  </a>
</p>

<p>
  <img src="https://img.shields.io/badge/Components-153%2B-0F172A?style=flat-square&logo=dart&logoColor=2DD4BF" alt="153+ Components" />
  <img src="https://img.shields.io/badge/Animated_Icons-60_Dual--Tone-0F172A?style=flat-square" alt="60 Animated Icons" />
  <img src="https://img.shields.io/badge/GLSL_Shaders-9_Native_GPU-0F172A?style=flat-square" alt="9 GLSL Shaders" />
  <img src="https://img.shields.io/badge/Dependencies-0_External-0F172A?style=flat-square" alt="Zero Dependencies" />
  <img src="https://img.shields.io/badge/Platforms-iOS_%7C_Android_%7C_Web%2FWASM_%7C_Desktop-0F172A?style=flat-square" alt="All Platforms" />
  <img src="https://img.shields.io/badge/Bilingual-EN_%2F_%E4%B8%AD%E6%96%87-0F172A?style=flat-square" alt="Bilingual EN/ZH" />
</p>

<p>
  <strong>
    <a href="https://deankwankkk.github.io/fake-bits/">Explore Live Gallery ↗</a>
    &nbsp;&nbsp;·&nbsp;&nbsp;
    <a href="#-quick-start">Quick Start</a>
    &nbsp;&nbsp;·&nbsp;&nbsp;
    <a href="#-component-architecture">153+ Components</a>
    &nbsp;&nbsp;·&nbsp;&nbsp;
    <a href="#-60-animated-dual-tone-icons">60 Animated Icons</a>
    &nbsp;&nbsp;·&nbsp;&nbsp;
    <a href="#-theme-presets">5 Theme Presets</a>
    &nbsp;&nbsp;·&nbsp;&nbsp;
    <a href="#-简体中文简介">简体中文</a>
  </strong>
</p>

</div>

---

## ✨ Why Fake Bits?

Most Flutter UI packages either wrap stock Material widgets with minor styling tweaks or pull in heavy third-party dependency trees. **Fake Bits** is engineered from the ground up with **zero external dependencies** and **zero `dart:io`** — delivering studio-grade motion physics, native GPU `FragmentProgram` shaders, Lordicon-inspired animated vector icons, AI workspace primitives, an infinite spatial canvas, and an interactive DAG workflow editor in one cohesive Flutter library.

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>⚡ 1:1 Motion Physics &amp; 3D Optics</h3>
      Faithful pure-Flutter implementations inspired by <strong>React Bits</strong> &amp; <strong>Aceternity UI</strong> — 3D Z-elevation cards, GLSL holographic foil, Linear specular glare, physics lanyards, liquid slosh gauges, mechanical split-flaps, and 12 tactile micro-controls.
    </td>
    <td width="50%" valign="top">
      <h3>🎨 60 Lordicon-Style Animated Icons</h3>
      Hand-crafted on a crisp 24×24 vector grid with <strong>6 rendering styles</strong> (Wired Outline / Lineal / Flat / Gradient, System Outline / Solid), <strong>3 stroke weights</strong>, <strong>7 runtime triggers</strong>, and frame-level timeline scrubbing via <code>BitsIconController</code>.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>🧠 AI, Infinite Canvas &amp; DAG Workflows</h3>
      Production-ready <code>AiPromptComposer</code>, collapsible <code>AiThinkingBlock</code>, tool-call cards, <code>BitsInfiniteCanvas</code> with minimap &amp; sticky notes, and <code>BitsWorkflowEditor</code> with multi-side ports and animated comet-dash Bézier edges.
    </td>
    <td width="50%" valign="top">
      <h3>🌌 9 Real-Time GLSL GPU Shaders</h3>
      Compiled <code>FragmentProgram</code> shaders (<code>Aurora</code>, <code>Silk</code>, <code>Holo Foil</code>, <code>Iridescence</code>, <code>Liquid Chrome</code>, <code>Plasma</code>, <code>Balatro</code>, <code>Orb</code>, <code>Dark Veil</code>) running smoothly on Metal, Vulkan, Skia, Impeller, and Flutter Web / WASM.
    </td>
  </tr>
</table>

---

## 🚀 Quick Start

### 1. Add `fake_bits` to `pubspec.yaml`

**Direct from GitHub (works immediately):**

```yaml
dependencies:
  fake_bits:
    git:
      url: https://github.com/deankwankkk/fake-bits.git
      ref: master # or pin a release tag like v0.1.0
```

> **Tree-Shaking Friendly**: Unused Dart widgets and unreferenced `BitsIcons.*` painters are automatically stripped in Flutter release builds (`AOT` / `dart2js` / `dart2wasm`).

### 2. Wrap Your App with `BitsTheme` & Compose

```dart
import 'package:fake_bits/fake_bits.dart';
import 'package:flutter/material.dart';

void main() => runApp(const DemoApp());

class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = BitsThemeData.fromPreset(
      BitsColorPreset.vercel, // vercel · appleGlass · linear · swissPaper · industrial
      brightness: Brightness.dark,
      locale: BitsLocale.en,  // BitsLocale.en or BitsLocale.zh
    );

    return BitsTheme(
      data: theme,
      child: MaterialApp(
        theme: theme.toMaterialTheme(),
        home: Scaffold(
          body: Stack(
            children: [
              const Positioned.fill(child: AuroraBackground()),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const FakeBitsWordmark(logoSize: 34, fontSize: 22),
                    const SizedBox(height: 24),
                    BitsIcon(
                      BitsIcons.rocket,
                      size: 48,
                      style: BitsIconStyle.wiredGradient,
                      trigger: BitsIconTrigger.hover,
                    ),
                    const SizedBox(height: 24),
                    MovingBorderButton(
                      label: 'Launch Experience',
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

---

## 🧩 Component Architecture

**153+ interactive demos** across **11 functional categories**, including **59 live `Customize` playgrounds** in the [online gallery](https://deankwankkk.github.io/fake-bits/):

| Category | Count | Signature Widgets |
| :--- | :---: | :--- |
| **Text Animations** | 21 | `SplitText`, `BlurText`, `ShinyText`, `GradientText`, `FlipWords`, `TextGenerateEffect`, `SplitFlapText`, `DecryptedText`, `GlitchText`, `FuzzyText`, `TrueFocus`, `CountUp` |
| **Cards & 3D Optics** | 27 | `HoloCard`, `GlareCard`, `Card3DContainer`, `EvervaultCard`, `Pin3D`, `LanyardCard`, `SpotlightCard`, `ElectricBorder`, `TiltedCard`, `BounceCards`, `ExpandableCards`, `AppleCardsCarousel`, `MacbookScroll` |
| **Micro Physics** | 12 | `SquishSwitch`, `SpringCheck`, `PulseHeart`, `PeekRating`, `CometDial`, `HoldButton`, `SlideCommit`, `RubberSegment`, `ScrubField`, `CodeSlots`, `TearTicket`, `FlipCard` |
| **Animated Icons** | 60 | `BitsIcon`, `BitsIcons.*`, `BitsIconController` — 6 styles × 3 strokes × 7 triggers across 7 semantic icon packs |
| **Backgrounds & Shaders** | 20 | `AuroraBackground`, `SilkBackground`, `OrbBackground`, `LiquidChromeBackground`, `PlasmaBackground`, `BalatroBackground`, `IridescenceBackground`, `DarkVeilBackground`, `AceternityBackgroundBeams`, `SparklesCore`, `VortexBackground`, `AceternitySpotlight`, `WorldMap` |
| **AI Components** | 10 | `AiPromptComposer`, `AiThinkingBlock`, `AiChatBubble`, `AiCodeBlock`, `AiToolCallCard`, `AiModelSelector`, `AiContextPillBar`, `AiVoiceWaveform`, `AiSuggestionChips` |
| **Infinite Canvas** | 3 | `BitsInfiniteCanvas` (pan/zoom + minimap + toolbar), `CanvasFrame`, `CanvasStickyNote` |
| **Workflows** | 2 | `BitsWorkflowEditor` (multi-side ports, comet-dash Bézier edges, runnable DAG), `BitsWorkflowTimeline` |
| **Desktop Micro-Widgets** | 10 | `BitsClockWidget`, `BitsWeatherWidget`, `BitsSparklineCard`, `BitsSystemMonitorWidget`, `BitsStatusPulse`, `BitsHeatmapWidget`, `BitsPomodoroWidget`, `BitsMediaPlayerWidget`, `BitsChecklistWidget` |
| **Foundation Core** | 21 | `BitsButton`, `BitsInput`, `BitsSelect`, `BitsMultiSelect`, `BitsNumberInput`, `BitsSlider`, `BitsRangeSlider`, `BitsCheckbox`, `BitsRadio`, `BitsSwitch`, `BitsBadge`, `BitsAvatar`, `BitsCard`, `BitsProgress` |
| **Overlays & Data** | 15 | `BitsDataTable`, `BitsCalendar` (bilingual EN/ZH), `BitsCommandPalette`, `BitsDialog`, `BitsSheet`, `BitsDropdown`, `BitsPopover`, `BitsTabs`, `BitsAccordion`, `BitsStepper`, `BitsPagination`, `BitsToast`, `BitsBreadcrumb` |

---

## 🎯 60 Animated Dual-Tone Icons

Modeled after **Lordicon's** expressive dual-tone system — built in 100% pure Flutter `CustomPainter` + `PathMetric`:

| Style (`BitsIconStyle`) | Visual Character | Dual-Tone | Stroke Presets |
| :--- | :--- | :---: | :---: |
| `wiredOutline` | Crisp dark outline + vibrant secondary accent strokes | ✅ | `light` · `regular` · `bold` |
| `wiredLineal` | Structural strokes paired with soft tinted interior fills | ✅ | `light` · `regular` · `bold` |
| `wiredFlat` | Layered flat color blocks with zero outer stroke | ✅ | — |
| `wiredGradient` | Smooth multi-stop gradient strokes | ✅ | `light` · `regular` · `bold` |
| `systemOutline` | Minimal monochrome outline for toolbars & navs | — | `light` · `regular` · `bold` |
| `systemSolid` | Filled silhouette with negative-space cutouts | — | `light` · `regular` · `bold` |

```dart
final controller = BitsIconController();

BitsIcon(
  BitsIcons.bell,
  size: 40,
  style: BitsIconStyle.wiredOutline,
  stroke: BitsIconStroke.regular,
  trigger: BitsIconTrigger.hover, // hover · click · loop · loopOnHover · boomerang · inReveal · manual
  secondaryColor: const Color(0xFF08A88A),
  controller: controller,
);
```

---

## 🌗 Theme Presets

Switch seamlessly between **5 curated design languages × Light & Dark modes** (`10` complete themes) and **Bilingual (`EN` / `中文`)** built-in strings:

| Preset | Aesthetic | Accent Signature |
| :--- | :--- | :--- |
| `BitsColorPreset.vercel` | Crisp monochrome ink & ivory, surgical hairlines | Emerald `#10B981` × Cyan `#06B6D4` |
| `BitsColorPreset.appleGlass` | Soft liquid glass translucency & airy radii | Sky `#38BDF8` × Iris `#818CF8` |
| `BitsColorPreset.linear` | Deep carbon obsidian & studio sheen | Indigo `#6366F1` × Violet `#A855F7` |
| `BitsColorPreset.swissPaper` | Archival warm paper & quiet editorial ink | Amber `#F59E0B` × Coral `#FB7185` |
| `BitsColorPreset.industrial` | Braun / Teenage Engineering matte precision | Signal Orange `#FF4D00` |

---

## 🏷️ Brand Identity

<details>
<summary><strong>Preview Official Fake Bits Brand Sheet &amp; Logo Assets</strong></summary>
<br />
<p align="center">
  <img src="assets/brand/fake_bits_brand_sheet.png" alt="Fake Bits Brand Identity Sheet" width="100%" />
</p>
<p align="center">
  Reusable widgets: <code>FakeBitsLogo</code> &amp; <code>FakeBitsWordmark</code> · Vector assets in <code>assets/brand/</code>.
</p>
</details>

---

## 🛠️ Run the Interactive Gallery Locally

```bash
git clone https://github.com/deankwankkk/fake-bits.git
cd fake-bits/example
flutter pub get
flutter run -d chrome   # or -d macos
```

Build production Web bundle (`example/build/web`):

```bash
cd example
flutter build web --release
```

---

## 🇨🇳 简体中文简介

**Fake Bits** 是一套**零第三方依赖、纯 Flutter 原生实现**的高质感动效与界面组件库，支持 iOS、Android、Web（CanvasKit / WASM）、macOS、Windows 与 Linux 全平台，内置原生中英双语切换与 5 套设计预设（深/浅双色）。

- **在线可视化官网**：[https://deankwankkk.github.io/fake-bits/](https://deankwankkk.github.io/fake-bits/)（含 153+ 可视化预览卡片、59 个实时 `Customize` 调参页与 60 个动效图标检查器）
- **核心套件**：Foundation 基础与浮层组件 · React Bits & Aceternity UI 1:1 动效与 3D 卡片 · 60 个对标 Lordicon 的双色动效图标 · AI 工作台 · 带小地图无限画布 · 节点工作流编辑器 · 10 套桌面微组件 · 9 个实时 GLSL GPU 着色器
- **一行 Git 依赖即刻引入**：在 `pubspec.yaml` 中添加 `fake_bits` 的 Git 仓库地址即可直接使用，Release 编译自动 Tree-Shaking 按需裁剪。

---

<div align="center">
  <sub>Released under the <a href="LICENSE">MIT License</a> · Crafted with precision for the Flutter community.</sub>
</div>
