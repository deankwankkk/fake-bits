<p align="center">
  <img src="assets/brand/fake_bits_wordmark.svg" alt="Fake Bits" height="68" />
</p>

<p align="center">
  <strong>Zero-dependency Flutter UI, Motion Physics, Animated Icons, AI, Infinite Canvas, Workflows & Real-Time GLSL Shaders.</strong><br/>
  零第三方依赖的 Flutter 高质感组件库：150+ 交互组件 · 60 个双色动效矢量图标 · 9 个实时 GPU 着色器 · 中英双语支持。
</p>

---

## Highlights / 核心特性

- **0 External Dependencies & Pure Flutter** — No `dart:io`, compiles cleanly across **iOS, Android, Web (CanvasKit & WASM), macOS, Windows, and Linux**.
- **60 Lordicon-Style Animated Dual-Tone Icons (`BitsIcon`)** — 6 visual styles (`wiredOutline`, `wiredLineal`, `wiredFlat`, `wiredGradient`, `systemOutline`, `systemSolid`), 3 stroke weights (`light`, `regular`, `bold`), 7 interactive triggers (`hover`, `click`, `loop`, `loopOnHover`, `boomerang`, `inReveal`, `manual`), and frame-level timeline scrubbing via `BitsIconController`.
- **150+ Interactive Components** — Foundation UI, Overlays & Data, React Bits & Aceternity UI 1:1 motion primitives, AI Workspace components, Infinite Canvas with minimap, Interactive DAG Workflow Editor, and Desktop Micro-Widgets.
- **9 Compiled GLSL Shaders** — Aurora, Silk, Holo Foil, Iridescence, Liquid Chrome, Plasma, Balatro, Orb, and Dark Veil running via `FragmentProgram`.
- **5 Curated Theme Presets & Bilingual (`EN` / `中文`)** — `Vercel`, `Apple Glass`, `Linear`, `Swiss Paper`, and `Industrial`, in both Light & Dark modes.

---

## Installation / 安装引用

### Option 1: From `pub.dev` (Recommended once published)

```bash
flutter pub add fake_bits
```

Or in `pubspec.yaml`:

```yaml
dependencies:
  fake_bits: ^0.1.0
```

### Option 2: Direct Git Repository Dependency (Works immediately via GitHub / GitLab)

```yaml
dependencies:
  fake_bits:
    git:
      url: https://github.com/deankwankkk/fake-bits.git
      ref: master # or a release tag like v0.1.0
```

### Option 3: Local Path Dependency (Monorepo / Local Development)

```yaml
dependencies:
  fake_bits:
    path: ../fake_bits
```

---

## Quick Start / 快速上手

```dart
import 'package:fake_bits/fake_bits.dart';
import 'package:flutter/material.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = BitsThemeData.fromPreset(
      BitsColorPreset.vercel,
      brightness: Brightness.light,
      locale: BitsLocale.zh, // or BitsLocale.en
    );

    return BitsTheme(
      data: theme,
      child: MaterialApp(
        theme: theme.toMaterialTheme(),
        home: Scaffold(
          body: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FakeBitsLogo(size: 32),
                const SizedBox(width: 16),
                BitsIcon(
                  BitsIcons.bell,
                  size: 36,
                  style: BitsIconStyle.wiredOutline,
                  trigger: BitsIconTrigger.hover,
                ),
                const SizedBox(width: 16),
                BitsButton(
                  label: 'Launch',
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

---

## Running the Interactive Gallery / 运行文档预览站

```bash
cd example
flutter pub get
flutter run -d chrome   # or -d macos
```

Build production Web bundle (for Cloudflare Pages / Vercel / GitHub Pages):

```bash
cd example
flutter build web --release
# Output directory: example/build/web
```

---

## Publishing Checklist / 发版指南

1. Push updates to `master` on [github.com/deankwankkk/fake-bits](https://github.com/deankwankkk/fake-bits) (`.github/workflows/ci.yml` runs `flutter analyze` & `flutter test`; `.github/workflows/deploy-web.yml` builds & publishes the live gallery to GitHub Pages).
2. Publish to `pub.dev`:
   ```bash
   flutter pub publish --dry-run
   flutter pub publish
   ```

## License

MIT — see [LICENSE](LICENSE).
