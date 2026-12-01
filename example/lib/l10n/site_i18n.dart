import 'package:flutter/widgets.dart';
import 'package:fake_bits/fake_bits.dart';

import '../demos/demo_entry.dart';

/// Full bilingual (English / 简体中文) copy system for the Flutter Bits
/// documentation website, driven directly by `BitsTheme.of(context).locale`.
class SiteI18n {
  const SiteI18n(this.locale);

  final BitsLocale locale;

  bool get isZh => locale == BitsLocale.zh;

  static SiteI18n of(BuildContext context) =>
      SiteI18n(BitsTheme.of(context).locale);

  String pick(String en, String zh) => isZh ? zh : en;

  // ── Navigation & Shell ────────────────────────────────────────────────────
  String get navHome => pick('Home', '首页');
  String get navComponents => pick('Components', '组件库');
  String get navIcons => pick('Icons', '图标库');
  String get navDocs => pick('Docs', '文档');
  String get navAiCanvas => pick('AI & Canvas', 'AI 与画布');
  String get navWidgets => pick('Widgets', '微组件');

  // ── Icons Library Page ────────────────────────────────────────────────────
  String get iconsPageTitle =>
      pick('Fake Bits Animated Icons', 'Fake Bits 动效图标库');
  String iconsPageSubtitle(int count) => pick(
        '$count pure-Flutter dual-tone animated vector icons inspired by Lordicon — 6 styles, Light/Regular/Bold strokes, 7 triggers & live timeline scrubber.',
        '参考 Lordicon 设计的 $count 个纯 Flutter 双色动效矢量图标 — 6 种渲染风格、3 档描边、7 种触发方式与帧级时间轴检查器。',
      );
  String iconsSearchHint(int count) => pick(
        'Search $count icons (bell, rocket, ai...)',
        '搜索 $count 个图标（如 铃铛、火箭、AI...）',
      );
  String get ctaIcons => pick('Animated Icons', '动效图标库');
  String get searchDocs => pick('Search docs...', '搜索文档...');
  String get searchTooltip => pick('Search components (⌘K)', '搜索组件 (⌘K)');
  String searchPaletteHint(int count) => pick(
        'Search $count components, AI tools, shaders...',
        '搜索 $count 个组件、AI 工具、着色器...',
      );
  String get switchToLight => pick('Switch to light mode', '切换浅色模式');
  String get switchToDark => pick('Switch to dark mode', '切换深色模式');
  String get switchLanguageTooltip =>
      pick('切换到简体中文', 'Switch to English');

  // ── Home Landing ──────────────────────────────────────────────────────────
  String releaseBadge(int count) => pick(
        'v0.4 · $count Components · 9 GLSL Shaders · Bilingual',
        'v0.4 · $count 个组件 · 9 个 GLSL 着色器 · 中英双语',
      );
  String get heroTitle => pick(
        'Craft fluid interfaces\nwith quiet precision.',
        '以克制与精度，\n构筑灵动交互界面。',
      );
  String get heroSubtitle => pick(
        'Fake Bits is a zero-dependency Flutter component library uniting Foundation UI, React Bits & Aceternity motion, AI primitives, Infinite Canvas, Workflows, and real-time GLSL shaders.',
        'Fake Bits 是一套零第三方依赖的 Flutter 动效与界面组件库，融合基础设计系统、React Bits 与 Aceternity 1:1 动效、AI 组件、无限画布、工作流编排与实时 GPU 着色器。',
      );
  String get ctaBrowse => pick('Explore Components', '浏览全部组件');
  String get ctaIndex => pick('Component Index', '组件总览目录');

  String get statComponents => pick('Components', '交互组件');
  String get statPlaygrounds => pick('Live Playgrounds', '实时调参页');
  String get statShaders => pick('GLSL Shaders', 'GPU 着色器');
  String get statDeps => pick('Dependencies', '第三方依赖');

  String get stageTabAi => pick('AI Workspace', 'AI 工作台');
  String get stageTabCanvas => pick('Infinite Canvas', '无限画布');
  String get stageTabWorkflow => pick('Workflow', '节点工作流');
  String get stageTabMotion => pick('Motion & 3D', '动效与 3D');
  String get stageOpenDocs => pick('Open Docs', '查看文档');

  String get pillarsHeading => pick('Designed for calm clarity.', '为清晰、克制与高质感而生。');
  String get pillarsSubheading => pick(
        'Every primitive strips away default Material noise in favor of hairline structure, 120Hz physics, and live customizable parameters.',
        '移除全部默认杂影与廉价交互，只保留极细发丝结构、120Hz 物理动效与全链路实时可调参数。',
      );

  String get pillar1Title => pick('1:1 Motion & Micro Physics', '1:1 动效与物理微交互');
  String get pillar1Desc => pick(
        'Faithful Flutter ports of React Bits & Aceternity UI — spring cards, 3D pins, lanyards, liquid gauges, and tactile controls.',
        '深度对标 React Bits 与 Aceternity UI，涵盖弹簧扇形卡、3D 悬浮图钉、物理吊牌、液态仪表与 12 套微交互控件。',
      );

  String get pillar2Title => pick('Real-Time GPU Shaders', '原生实时 GPU 着色器');
  String get pillar2Desc => pick(
        '9 compiled FragmentProgram GLSL shaders running natively across Apple Metal, Vulkan, and Flutter Web / WASM.',
        '内置 9 个编译级 FragmentProgram 着色器，在 Apple Metal、Vulkan 与 Flutter Web / WASM 上流畅运行。',
      );

  String get pillar3Title => pick('AI, Canvas & Workflows', 'AI、无限画布与工作流');
  String get pillar3Desc => pick(
        'Production-ready prompt composers, reasoning blocks, minimap infinite canvas, and interactive DAG workflow editors.',
        '开箱即用的提示词输入框、思考链路、带小地图的无限画布，以及支持贝塞尔连线与实时运行的节点工作流。',
      );

  String get directoryEyebrow => pick('COMPONENT INDEX', '全量组件索引');
  String get directoryTitle => pick('Browse by category', '按功能类型探索');
  String get directoryViewAll => pick('View all in grid', '进入卡片总览墙');
  String get footerTagline => pick(
        'Fake Bits · Zero-dependency Flutter UI, Motion & Shader System.',
        'Fake Bits · 零第三方依赖的 Flutter 界面、动效与着色器组件库。',
      );

  // ── Catalog Grid ──────────────────────────────────────────────────────────
  String get allComponentsTitle => pick('All Components', '全部组件');
  String allComponentsSubtitle(int total, int live) => pick(
        '$total interactive components across 11 categories · $live with live Customize playgrounds.',
        '横跨 11 大功能分类，共 $total 个交互组件 · 其中 $live 个支持实时 Customize 调参。',
      );
  String filterComponentsHint(int count) =>
      pick('Filter $count components...', '筛选 $count 个组件...');
  String filterAll(int count) => pick('All ($count)', '全部 ($count)');
  String filterLive(int count) =>
      pick('Live Customize ($count)', '实时调参 ($count)');
  String liveBadge(int count) => pick('$count LIVE', '$count 实时可调');

  // ── Docs Explorer & Customize Panel ───────────────────────────────────────
  String get previewTab => pick('Preview', '预览');
  String get codeTab => pick('Code', '代码');
  String get replayBtn => pick('Replay', '重播');
  String get switchDesktopPreview =>
      pick('Switch to desktop preview', '切换桌面端宽视口');
  String get switchCompactPreview =>
      pick('Switch to compact (420px) preview', '切换紧凑 (420px) 视口');
  String get customizeTitle => pick('Customize', '实时调参');
  String liveParamsBadge(int count) =>
      pick('$count live params', '$count 项实时参数');
  String get resetBtn => pick('Reset', '重置');
  String get installationHeading => pick('Installation', '安装');
  String get usageHeading => pick('Usage', '用法');
  String get propsHeading => pick('Props', '参数说明');
  String get colProp => pick('Prop', '参数名');
  String get colType => pick('Type', '类型');
  String get colDefault => pick('Default', '默认值');
  String get colDesc => pick('Description', '说明');
  String get previousLabel => pick('Previous', '上一篇');
  String get nextLabel => pick('Next', '下一篇');
  String get onThisPage => pick('ON THIS PAGE', '本页目录');
  String get designSystem => pick('DESIGN SYSTEM', '设计语言');

  // ── Category Labels ───────────────────────────────────────────────────────
  String categoryLabel(DemoCategory c) => switch (c) {
        DemoCategory.text => pick('TEXT ANIMATIONS', '文字动效'),
        DemoCategory.cards => pick('CARDS & 3D', '卡片与 3D'),
        DemoCategory.micro => pick('MICRO INTERACTIONS', '物理微交互'),
        DemoCategory.cursors => pick('ANIMATIONS & CURSORS', '动效与光标'),
        DemoCategory.backgrounds => pick('BACKGROUNDS & SHADERS', '背景与着色器'),
        DemoCategory.ai => pick('AI COMPONENTS', 'AI 组件'),
        DemoCategory.canvas => pick('INFINITE CANVAS', '无限画布'),
        DemoCategory.workflow => pick('WORKFLOWS', '工作流'),
        DemoCategory.widgets => pick('MICRO WIDGETS', '桌面微组件'),
        DemoCategory.foundation => pick('FOUNDATION CORE', '基础组件'),
        DemoCategory.overlays => pick('OVERLAYS & DATA', '浮层与数据'),
      };

  String quickFilterLabel(DemoCategory? c) => switch (c) {
        null => pick('All', '全部'),
        DemoCategory.text => pick('Text', '文字'),
        DemoCategory.cards => pick('Cards', '卡片'),
        DemoCategory.micro => pick('Micro', '微交互'),
        DemoCategory.cursors => pick('Cursors', '光标'),
        DemoCategory.backgrounds => pick('Shaders', '着色器'),
        DemoCategory.ai => pick('AI', 'AI'),
        DemoCategory.canvas => pick('Canvas', '画布'),
        DemoCategory.workflow => pick('Flow', '工作流'),
        DemoCategory.widgets => pick('Widgets', '微组件'),
        DemoCategory.foundation => pick('Core', '基础'),
        DemoCategory.overlays => pick('Data', '数据'),
      };

  // ── Demo Subtitle & Control Localization ──────────────────────────────────
  String demoSubtitle(DemoSpec demo) {
    if (isZh) return demo.subtitle;
    return _enSubtitles[demo.id] ?? demo.subtitle;
  }

  String controlLabel(String englishLabel) {
    if (!isZh) return englishLabel;
    return _zhControlLabels[englishLabel] ?? englishLabel;
  }

  // ── Complete English Subtitles for all Demos ──────────────────────────────
  static const Map<String, String> _enSubtitles = {
    'bits_icon':
        '60 Lordicon-inspired dual-tone animated vector icons with 6 Wired/System styles, 3 stroke weights, and 7 interactive triggers.',
    'aceternity_card_3d':
        '1:1 Aceternity 3D perspective card where inner titles, media, and CTAs float independently along the Z-axis on hover.',
    'aceternity_evervault_card':
        '1:1 Aceternity Evervault card with corner crosshairs, feathered center halo, and cursor-masked regenerating cipher gradient.',
    'aceternity_pin_3d':
        '1:1 Aceternity 3D pin that tilts backward on hover while lifting a glowing cyan stem, pill badge, and sonar ripple rings.',
    'aceternity_wobble_card':
        '1:1 Aceternity elastic wobble card with pointer-tracking outer translation, inner counter-parallax, and subtle grain noise.',
    'aceternity_focus_cards':
        '1:1 Aceternity focus gallery that sharpens the hovered card while smoothly blurring and scaling down sibling cards.',
    'aceternity_infinite_moving_cards':
        '1:1 Aceternity seamless infinite card marquee with edge-fade masks, speed/direction tuning, and hover pause.',
    'aceternity_text_generate':
        '1:1 Aceternity word-by-word staggered text reveal transitioning smoothly from Gaussian blur to crisp ink.',
    'aceternity_flip_words':
        '1:1 Aceternity kinetic headline cycler launching old words upward with blur while bouncing new letters into place.',
    'aceternity_text_hover':
        '1:1 Aceternity x.ai-inspired oversized outline typography illuminated by a pointer-following radial gradient spotlight.',
    'aceternity_moving_border':
        '1:1 Aceternity pill button with a luminous radial orb orbiting tightly inside the rounded-rectangle border track.',
    'aceternity_compare':
        '1:1 Aceternity dual-view comparison slider supporting hover, drag, and autoplay modes with diffuse mist and sparkles.',
    'aceternity_lens_zoom':
        '1:1 Aceternity optical magnifying lens tracking the cursor over any card or graphic with tunable zoom and diameter.',
    'aceternity_tracing_beam':
        '1:1 Aceternity glowing vertical gradient rail tracking scroll progress or manual playground scrubbing.',
    'aceternity_lamp':
        '1:1 Aceternity Linear-style hero lamp casting a soft dual-lobe light cone over rising display typography.',
    'aceternity_beams_collision':
        '1:1 Aceternity falling luminous beams that burst into radiating spark clusters upon hitting the bottom edge.',
    'aceternity_meteors':
        '1:1 Aceternity diagonal shooting meteors with luminous heads and tapering tails over dark cards.',
    'aceternity_ripple_grid':
        '1:1 Aceternity interactive cell matrix radiating multi-ring Euclidean shockwaves whenever any cell is clicked.',
    'aceternity_background_beams':
        '1:1 Aceternity curved multi-Bezier vector beam web with animated multi-stop gradient pulses behind a waitlist hero.',
    'aceternity_sparkles':
        '1:1 Aceternity drifting starfield with soft sinusoidal twinkling, specular cross glints, and hover repulsion.',
    'aceternity_vortex':
        '1:1 Aceternity 3D gradient-noise flow-field vortex driving luminous swirling filament trails.',
    'aceternity_spotlight':
        '1:1 Aceternity volumetric diagonal hero spotlight supporting both Classic single-beam and Spotlight New dual-beam modes.',
    'aceternity_macbook_scroll':
        '1:1 Fey.com MacBook scroll reveal unfolding a precision aluminum lid and lifting the screen artwork forward.',
    'aceternity_container_scroll':
        '1:1 Aceternity 3D tablet container rotating smoothly from a 20° perspective tilt down to flat on scroll.',
    'aceternity_apple_carousel':
        '1:1 Apple.com editorial cards carousel with horizontal navigation buttons and blurred-backdrop detail modal.',
    'aceternity_glare_card':
        '1:1 Linear-inspired iridescent foil glare card with micro-mesh texture and angle-shifting metallic reflection.',
    'aceternity_comet_card':
        '1:1 Perplexity Comet 3D perspective card with deep tilt, lateral parallax shift, and glossy diagonal glass sweep.',
    'aceternity_card_hover_effect':
        '1:1 Aceternity card grid where a single spring-animated highlight pill glides smoothly behind the hovered card.',
    'aceternity_expandable_card':
        '1:1 Aceternity interactive list expanding any clicked item into a rich detail overlay with backdrop dismissal.',
    'aceternity_hero_highlight':
        '1:1 Aceternity dot-grid pointer spotlight paired with a left-to-right animated gradient text highlighter.',
    'aceternity_text_reveal_card':
        '1:1 Aceternity dark wipe-reveal card uncovering glowing hidden text and twinkling stars as you sweep horizontally.',
    'aceternity_vanish_input':
        '1:1 Aceternity rotating placeholder input that disintegrates submitted text into drifting pixel particles.',
    'aceternity_stateful_button':
        '1:1 Aceternity pill CTA morphing smoothly across idle, spinning loader, and animated checkmark success states.',
    'aceternity_timeline':
        '1:1 Aceternity milestone timeline with bold version headers and a glowing scroll-coupled vertical gradient beam.',
    'aceternity_world_map':
        '1:1 Aceternity programmatic dotted world continent map with animated curved Bezier arcs and pulsing city beacons.',
    'ai_live_orb_hud':
        'Spatial multimodal AI presence console with a 5-state morphing plasma-glass orb, live caption ribbon, and tactile quick-action dock.',
    'ai_agent_orchestrator':
        'Multi-agent swarm mission control radiating animated cubic Bezier energy beams from a coordinator orb to interactive specialist nodes.',
    'ai_artifact_canvas':
        'Claude Artifacts & v0-inspired live workbench with Preview/Code/Split draggable panes, version switcher pills, and viewport framing.',
    'ai_diff_reviewer':
        'Cursor-style inline AI code diff reviewer featuring Unified/Split modes, per-hunk Accept/Reject controls, and batch decision dock.',
    'ai_approval_gate':
        'Human-in-the-loop agent safety gate with risk radar severity badges, command inspection well, blast-radius checklist, and audit banner.',
    'ai_research_citation_panel':
        'Perplexity-style deep research source matrix pairing an animated scan funnel with bidirectional claim-to-source grounding highlights.',
    'ai_memory_vault':
        'Long-term AI memory capsule vault with Global/Workspace/Session scope filters, confidence bars, pinning, and quick live injection.',
    'ai_prompt_template_lab':
        'Interactive prose prompt builder rendering clickable inline {{variable}} capsules, preset switchers, completeness ring, and token compiler.',
    'ai_micro_kit':
        'Four composable AI micro-HUD widgets: floating quick-rewrite toolbar, token speed/TTFT meter, groundedness confidence pill, and / command palette.',
    'ai_prompt_composer':
        'Spatial dual-deck prompt cockpit featuring a top telemetry ribbon, built-in / slash-command HUD tray, conic energy border, and capability dock.',
    'ai_chat_bubble':
        'Spatial neural thread card with a left gradient telemetry spine, latency/token HUD, and clickable inline citation preview drawers.',
    'ai_streaming_text':
        'Token-by-token streaming text with glowing plasma gradient cursor, trailing token materialization, and live telemetry progress strip.',
    'ai_thinking_block':
        'Dual-view deep reasoning HUD featuring live phase progress pips (Analyzing/Synthesizing/Verifying) and Timeline vs Neural Map graph toggle.',
    'ai_tool_call_card':
        'MCP & function-calling card with dual-arc neural spinner, top scan beam, server telemetry chips, and pure-Dart JSON syntax highlighting.',
    'ai_code_block':
        'Neural prism AI code block with top gradient hairline, glowing language badge, line count pill, syntax highlighting, and instant copy feedback.',
    'ai_model_selector':
        'Frosted-glass AI model selector with live neural orb trigger, semantic capability chips, and logarithmic context-window capacity bar.',
    'ai_voice_waveform':
        'Symmetric spatial acoustic studio centered on an interactive holographic orb with mirrored spectrum wings, aurora ribbon, and live transcript.',
    'ai_suggestion_chips':
        'Pointer-tracking radial-glow prompt starter cards and follow-up suggestion chips with staggered entrance and animated arrows.',
    'ai_context_pill_bar':
        'Semantic color-coded @context attachment chips paired with a luminous gradient token-budget progress bar.',
    'aurora':
        '1:1 React Bits 2D Simplex Noise GPU aurora curtain with 3 independent color stops, height, blend, and mouse drift.',
    'silk':
        '1:1 React Bits liquid satin fabric GLSL shader with customizable base color, sheen highlight, film grain, and ripples.',
    'iridescence':
        'Pointer-reactive pearlescent oil-slick interference GLSL shader with live tint, amplitude, and speed controls.',
    'liquid_chrome':
        'Domain-warped molten mercury GLSL shader with hover distortion and click-triggered ripples.',
    'plasma':
        'Volumetric raymarched gyroid energy plasma cloud GLSL shader with live color, scale, and opacity controls.',
    'balatro':
        'Hypnotic domain-folded swirling paint vortex GLSL shader with dual paint colors, spin speed, and contrast.',
    'orb':
        '3D Simplex noise luminous energy orb GLSL shader that intensifies and ripples on pointer hover.',
    'dark_veil':
        'Atmospheric dark neural-wave ribbons GLSL shader with tunable hue shift, film grain, and CRT scanlines.',
    'particles':
        'Interactive starfield particle canvas with pointer repulsion and dynamic proximity connection lines.',
    'beams':
        'Volumetric rotating light shafts and ambient ribbon canvas backdrop.',
    'dot_grid':
        'Interactive dot matrix that expands on hover and radiates radial shockwaves on click.',
    'squares':
        'Animated scrolling geometric grid with hover-illuminated cells.',
    'waves':
        'Multi-layered procedural sine wave grid reacting smoothly to pointer motion.',
    'hyperspeed':
        'High-velocity neon warp-tunnel highway streaks accelerating on press.',
    'letter_glitch':
        'Matrix-inspired continuously mutating monospace character rain backdrop.',
    'infinite_canvas':
        'Full infinite canvas with pan, cursor-centered wheel zoom, grid snapping, marquee multi-select, sticky notes, and live minimap.',
    'canvas_sticky_note':
        'Editable canvas sticky notes in 5 muted editorial tones paired with named artboard frames.',
    'workflow_editor':
        'Interactive DAG workflow editor with draggable nodes, cubic Bezier port wiring, auto-layout, and live animated execution.',
    'workflow_timeline':
        'Vertical pipeline execution trace with step status rail, duration bars, and expandable monospace logs.',
    'holo_card':
        '3D perspective holographic trading card with real-time GLSL diffraction foil and dynamic specular lighting.',
    'spotlight_card':
        'Pointer-tracking radial spotlight illuminating both the card surface and its 1px hairline border.',
    'electric_border':
        'Dual-mode animated container border supporting procedural electric arcs and orbiting comet beams.',
    'star_border':
        'Capsule button container framed by dual opposing orbiting starlight trails.',
    'tilted_card':
        '1:1 React Bits 3D tilted card with axis lock, glare, shadow, parallax floating layers, click-to-flip back face, and breathing mode.',
    'pixel_card':
        'Interactive card whose micro-pixel matrix ripples outward from the center on hover.',
    'bounce_cards':
        '1:1 React Bits spring-fanned overlapping card deck that straightens the hovered card and pushes neighbors aside.',
    'card_swap':
        'Auto-cycling 3D depth card stack supporting instant click-to-advance.',
    'card_stack':
        'Draggable spring card deck with realistic tilt and swipe-to-back cycling.',
    'circular_gallery':
        'Curved 3D carousel wheel supporting smooth drag and wheel scrolling.',
    'magic_bento':
        'Interactive bento dashboard grid with synchronized spotlight borders and micro-tilt.',
    'chroma_grid':
        'Monochrome-to-vivid chromatic spotlight grid revealing color beneath the pointer.',
    'gooey_nav':
        'Organic liquid-morphing navigation pill bar with trailing particle sparks.',
    'flowing_menu':
        'Full-width editorial menu rows that unveil flowing marquee bands on hover.',
    'animated_list':
        'Keyboard-navigable list with smooth staggered item entrances and active highlight.',
    'folder_widget':
        'Interactive macOS-inspired folder that fans open layered paper sheets on click.',
    'glass_surface':
        'Frosted translucent glass container with crisp specular rim highlights.',
    'rolling_counter':
        'Odometer-style rolling numeric digit counter with smooth vertical wheel transitions.',
    'magnet':
        'Magnetic wrapper that gently pulls interactive targets toward the nearby cursor.',
    'interactive_dock':
        'macOS-style magnification dock with spring scaling and floating tooltips.',
    'click_spark':
        'Wrapper that emits crisp radial spark bursts wherever the user clicks.',
    'splash_cursor':
        '1:1 React Bits swirling fluid ink canvas with tunable plume size, vorticity swirl, persistence, rainbow, and click splash.',
    'blob_cursor':
        'Spring-chained organic luminous blob trail tracking pointer velocity.',
    'pixel_trail':
        'Retro grid canvas illuminating vibrant fading pixel tiles along the cursor path.',
    'target_cursor':
        'Rotating sci-fi corner reticle that locks and contracts on click.',
    'crosshair_cursor':
        'Full-bleed precision crosshair guidelines with live XY coordinate readouts.',
    'ribbon_cursor':
        'Multi-strand elastic gradient ribbons trailing smoothly behind the pointer.',
    'magnet_lines':
        'Field of precision line segments rotating continuously to point at the cursor.',
    'meta_balls':
        'Organic merging gooey metaball cluster reacting smoothly to pointer gravity.',
    'glare_hover':
        'Diagonal specular light glint sweeping smoothly across any wrapped card on hover.',
    'noise_overlay':
        'Subtle procedural monochrome film grain texture overlay.',
    'bits_button':
        'Zero-shadow design-system buttons across primary, secondary, outline, ghost, destructive, and icon variants.',
    'bits_input':
        'Single-line inputs, multiline text areas, and numeric steppers with diffused focus rings and clear/obscure actions.',
    'bits_selection':
        'Tactile checkboxes, toggle switches, and radio groups with zero default Material splash artifacts.',
    'bits_slider':
        'Precision single slider, dual-thumb range slider, and physics-stretched elastic slider.',
    'bits_select':
        'Clearable single select and tag-based multi-select dropdowns with keyboard support.',
    'bits_badge_avatar':
        'Status badges, semantic tags, circular avatars, and overlapping avatar stacks.',
    'bits_card_alert':
        'Hairline surface cards, semantic alerts, and clean horizontal/vertical dividers.',
    'bits_progress_skeleton':
        'Linear & circular progress indicators paired with smooth shimmer skeleton loaders.',
    'micro_hold_button':
        '1:1 React Bits Micro press-and-hold confirm button with fill sweep, early-release retract, and spring completion.',
    'micro_squish_switch':
        '1:1 React Bits Micro elastic jelly toggle with horizontal squash-and-stretch overshoot.',
    'micro_spring_check':
        '1:1 React Bits Micro spring checkbox with bounce pop, ring pulse, and PathMetric stroke checkmark.',
    'micro_slide_commit':
        '1:1 React Bits Micro slide-to-confirm track with shimmering cue, spring snap-back, and reset.',
    'micro_rubber_segment':
        '1:1 React Bits Micro segmented control whose elastic thumb stretches and overshoots between options.',
    'micro_tear_ticket':
        '1:1 React Bits Micro perforated ticket whose stub bends and tears cleanly along the dashed seam.',
    'micro_scrub_field':
        '1:1 React Bits Micro Figma-style horizontal numeric scrub pill with fill bar and double-click reset.',
    'micro_comet_dial':
        '1:1 React Bits Micro 270° machined rotary knob with lit ticks and glowing comet arc trail.',
    'micro_code_slots':
        '1:1 React Bits Micro OTP verification slots with spring-pop digits, pulsing caret, and paste support.',
    'micro_pulse_heart':
        '1:1 React Bits Micro favorite heart button with jelly pop, shockwave ring, 8 spark bursts, and rolling counter.',
    'micro_peek_rating':
        '1:1 React Bits Micro 5-star rating bar with wave-peeking star tilt and floating sentiment label.',
    'micro_flip_card':
        '1:1 React Bits Micro 3D perspective flip card with backface culling and mid-flip specular sheen.',
    'bits_tabs':
        'Keyboard-accessible animated tabs with closable items paired with smooth collapsible accordions.',
    'bits_overlays':
        'Modal dialogs, slide-over sheets, and stackable toast notifications.',
    'bits_popover_menu':
        'Anchored popovers, clean tooltips, and keyboard-friendly dropdown menus.',
    'bits_command_palette':
        'Raycast-inspired ⌘K fuzzy command search palette with grouped keyboard navigation.',
    'bits_stepper':
        'Multi-step progress workflow indicator supporting interactive step jumping.',
    'bits_data_table':
        'Searchable, selectable, auto-paginated data table paired with breadcrumbs and quick-jumper pagination.',
    'bits_calendar':
        'Full calendar & date picker with day, 12-month, and 12-year decade views, range preview, Clear, and Today.',
    'lanyard_card':
        '1:1 React Bits spring-pendulum hanging 3D ID badge with drag/throw physics, metallic hardware, and click-to-flip.',
    'slosh_gauge':
        '1:1 React Bits Micro liquid glass tank gauge with viscosity wave physics, meniscus shine, and vertical drag scrubbing.',
    'split_flap_text':
        '1:1 Vestaboard mechanical split-flap display with 3D perspective top/bottom hinges and dynamic fold shadows.',
    'split_text':
        '1:1 React Bits split-text entrance with 6 effects, char/word/line modes, 4 stagger origins, hover lift, mask, and loop.',
    'blur_text':
        'Staggered entrance transitioning smoothly from Gaussian blur into sharp focus.',
    'shiny_text':
        'Continuous metallic specular glint sweeping seamlessly across display typography.',
    'decrypted_text':
        'Hover-triggered cipher scramble that progressively decodes into readable text.',
    'circular_text':
        'Continuously rotating circular badge typography with hover speed-up or pause.',
    'true_focus':
        'Highlights one crisp word with a tracking corner reticle while blurring surrounding words.',
    'gradient_text':
        'Animated multi-stop iridescent gradient text with synchronized gradient border.',
    'count_up':
        'Smooth eased metric counter with prefix, suffix, and thousands separators.',
    'rotating_text':
        'Staggered vertical spring-tumbling phrase pill for dynamic headlines.',
    'glitch_text':
        'Cyberpunk RGB chromatic split and random horizontal slice glitch typography.',
    'fuzzy_text':
        '1:1 React Bits CRT scanline jitter text with horizontal/vertical/dual fuzz, RGB color split, glitch bursts, and FPS control.',
    'scramble_text':
        'Dynamic pointer-field cipher scrambling characters within a configurable radius.',
    'text_type':
        'Multi-phrase looping typewriter animation with blinking cursor.',
    'curved_loop':
        'Continuous marquee text flowing seamlessly along an arched Bezier curve.',
    'falling_text':
        'Interactive gravity-physics words that tumble, bounce, and collide on trigger.',
    'text_pressure':
        'Variable-weight typography flexing dynamically with cursor proximity.',
    'variable_proximity':
        'Smooth distance-based font weight and scale interpolation reacting to the pointer.',
    'shuffle_text':
        'Kinetic character-slot shuffle reveal animation.',
    'widgets_dashboard':
        'Curated desktop & studio micro-widget bento showcase combining live telemetry, clock, weather, and focus tools.',
    'clock_widget':
        'Swiss/Braun-inspired live analog + digital studio clock with smooth sweep second hand and timezone metadata.',
    'weather_widget':
        'Compact weather telemetry card with live condition art, temperature, and hourly outlook.',
    'sparkline_card':
        'KPI trend card with interactive pointer scrubbing tooltip and smooth Bezier sparkline reveal.',
    'heatmap_widget':
        'GitHub-style contribution activity heatmap with interactive cell tooltips.',
    'media_player_widget':
        'Compact studio audio player with play/pause, scrub bar, and animated equalizer bars.',
    'pomodoro_widget':
        'Interactive focus & break Pomodoro timer with circular progress ring and session presets.',
    'system_monitor_widget':
        'Live CPU, memory, and network telemetry bars with crisp monospace readouts.',
    'checklist_widget':
        'Interactive task checklist with animated completion progress bar and quick add.',
    'shortcut_status':
        'Tactile mechanical keycap shortcut hints paired with live breathing service status indicators.',
  };

  // ── Complete Chinese Labels for All Customize Controls ────────────────────
  static const Map<String, String> _zhControlLabels = {
    'Accent Color': '强调色',
    'Active Track Color': '激活轨道色',
    'Ambient Breeze': '环境微风',
    'Ambient Floating': '柔和漂浮',
    'Ambient Gradient': '环境渐变',
    'Amplitude': '振幅强度',
    'Arc Color': '航线颜色',
    'Arc Speed': '航线速度',
    'Arch Offset': '弧形偏移',
    'Arrow Style': '箭头样式',
    'Auto Ambient Ripples': '自动环境波纹',
    'Auto Loop': '自动循环',
    'Auto Sweep Demo': '自动扫光演示',
    'Autoplay Sweep': '自动往返扫描',
    'Band Height': '流场带宽',
    'Band Length': '挂绳长度',
    'Base Hue': '基础色相',
    'Base Intensity': '静止抖动强度',
    'Beam & Ripple Color': '光束与波纹色',
    'Beam Angle': '光束角度',
    'Beam Color': '光束颜色',
    'Beam Count': '光束数量',
    'Beam Intensity': '光束亮度',
    'Beam Progress': '光束进度',
    'Beam Spread': '光锥宽度',
    'Beam Thickness': '光束粗细',
    'Blend Softness': '融合柔和度',
    'Blur Sigma': '模糊半径',
    'Board Message': '翻牌文案',
    'Border Radius': '圆角半径',
    'Border Width': '边框宽度',
    'Bounciness': '弹性系数',
    'Button Color': '按钮颜色',
    'CRT Scanlines': 'CRT 扫描线',
    'Cell Size': '网格单元尺寸',
    'Check Color': '勾选颜色',
    'Chrome Base': '水银底色',
    'City Labels': '显示城市名',
    'City Pulse Rings': '城市脉冲环',
    'Click Shockwave': '点击冲击波',
    'Click Splash Burst': '点击飞溅爆发',
    'Color 1': '主色 1',
    'Color 2': '主色 2',
    'Color 3': '主色 3',
    'Comet Color': '慧尾光色',
    'Contrast': '对比度',
    'Corner Crosshairs (+)': '四角十字标线 (+)',
    'Corner Radius': '圆角大小',
    'Cursor Tooltip': '跟随光标提示',
    'Curved Paths': '曲线数量',
    'Cycle Interval': '切换间隔',
    'Damping': '阻尼系数',
    'Destructive Tone': '危险操作色调',
    'Dial Ticks': '刻度数量',
    'Direction': '抖动方向',
    'Divider Sparkles': '分割线微粒',
    'Dot Spotlight Radius': '点阵光斑半径',
    'Drag Sensitivity': '拖拽灵敏度',
    'Drag to Scrub': '支持拖拽调值',
    'Drift Speed': '漂浮速度',
    'Drive by Scroll': '跟随滚动驱动',
    'Drop Shadow': '立体投影',
    'Dual Beam (Spotlight New)': '双光束 (Spotlight New)',
    'Duration': '动画时长',
    'Edge Fade': '边缘渐隐宽度',
    'Edge Motion': '连线动效',
    'Effect': '入场动效',
    'Elasticity': '挂绳弹性',
    'Enable Blur Filter': '启用高斯模糊',
    'Enable Hover': '启用悬停交互',
    'Enable Lens': '启用放大镜',
    'FPS': '帧率 (FPS)',
    'Fabric Color': '丝绸底色',
    'Fall Speed': '坠落速度',
    'Fan Rotation': '扇形倾角',
    'Field Scale': '场域缩放',
    'Fill Value': '液位百分比',
    'Film Grain': '胶片颗粒',
    'Film Grain Noise': '胶片噪点质感',
    'Flap Speed': '翻页速度',
    'Flip Axis': '翻转轴向',
    'Flip Duration': '翻转时长',
    'Flip on Click': '点击 3D 翻面',
    'Flip on Hover': '悬停 3D 翻面',
    'Flow Speed': '流动速度',
    'Foil Glare': '箔面反光强度',
    'Font Size': '字号大小',
    'Force Energized': '强制高亮激态',
    'Fuzz Range': '偏移幅度',
    'Glare Opacity': '镜面反光强度',
    'Glass Glare': '玻璃扫光强度',
    'Glitch Bursts': '定时故障脉冲',
    'Glow Color': '流光颜色',
    'Glow Intensity': '光晕强度',
    'Glyph Color': '字符颜色',
    'Gradient Palette': '渐变色盘',
    'Gravity': '重力系数',
    'Heart Color': '爱心颜色',
    'Height Coverage': '垂直覆盖高度',
    'Hold Duration': '长按时长',
    'Hover & Click Ripple': '悬停与点击涟漪',
    'Hover Intensity': '悬停抖动强度',
    'Hover Lift': '悬停单字上浮',
    'Hover Repulse': '悬停粒子排斥',
    'Hover Scale': '悬停缩放',
    'Hue Shift': '色相偏移',
    'Impact Sparks': '底部撞击火花',
    'Initial Tilt': '初始仰角',
    'Inner Wobble': '内层弹性视差',
    'Interaction Mode': '交互模式',
    'Lamp Color': '顶灯光色',
    'Layer Z Elevation': 'Z 轴浮起深度',
    'Lens Diameter': '镜面直径',
    'Liquid Color': '液体颜色',
    'Manual Beam Progress': '手动光束进度',
    'Metal Hardware': '金属扣件材质',
    'Meteor Color': '流星颜色',
    'Meteor Count': '流星数量',
    'Mouse & Click Ripple': '光标倾斜与点击涟漪',
    'Mouse Drift': '光标微漂移',
    'Mouse React': '跟随鼠标交互',
    'Obscure Digits': '隐藏掩码显示',
    'Opacity': '不透明度',
    'Orbit Duration': '环绕周期',
    'Origin Edge': '起始边缘',
    'Outer Translate': '外框跟随位移',
    'Overflow Mask': '溢出裁剪遮罩',
    'Parallax Depth': '视差悬浮深度',
    'Particle Count': '粒子数量',
    'Particle Density': '粒子密度',
    'Pause on Hover': '悬停暂停',
    'Perspective': '3D 透视景深',
    'Plasma Color': '等离子色调',
    'Plume Size': '流体笔刷尺寸',
    'Primary Light': '主光束颜色',
    'Primary Paint': '主颜料色',
    'Pulse Speed': '脉冲流速',
    'Push Distance': '推开相邻距离',
    'RGB Color Split': 'RGB 色散分离',
    'Rainbow Cycle': '彩虹色循环',
    'Reverse Direction': '反向滚动',
    'Reverse Tilt': '反向倾斜',
    'Ripple Color': '波纹颜色',
    'Ripple Speed': '波纹扩散速度',
    'Rotate Depth': '倾斜角度深度',
    'Rotation': '旋转角度',
    'Rotation Speed': '旋转速度',
    'Rubber Elasticity': '橡胶弹性',
    'Scale': '缩放比例',
    'Scale Ticks': '液位刻度数',
    'Scale on Hover': '悬停放大倍率',
    'Scroll Progress': '滚动展开进度',
    'Scroll Speed': '滚动速度',
    'Secondary Paint': '辅颜料色',
    'Shadow Intensity': '投影强度',
    'Sheen Glow': '缎面光泽度',
    'Sheen Highlight': '高光色',
    'Show Handlebar': '显示拖拽把手',
    'Show Numeric Readout': '显示百分比读数',
    'Sparkle Color': '星尘颜色',
    'Specular Glare': '镜面高光反射',
    'Speed': '动画速率',
    'Spin Speed': '自旋速度',
    'Splash Wave': '波浪飞溅强度',
    'Split Type': '拆分粒度',
    'Spotlight Radius': '聚光半径',
    'Spread': '卡片间距',
    'Spring Bounciness': '弹簧弹跳度',
    'Squish Elasticity': '果冻挤压强度',
    'Stagger Delay': '交错延迟',
    'Stagger From': '交错起点',
    'Star Color': '星标颜色',
    'Star Density': '星尘数量',
    'Strap Color': '挂绳颜色',
    'Stroke Width': '描边线宽',
    'Surface Tilt': '液面晃动倾角',
    'Sweep Duration': '涂抹动画时长',
    'Swirl Vorticity': '流体涡旋度',
    'Tail Length': '尾迹长度',
    'Ticket Accent': '票据强调色',
    'Tilt Angle': '倾斜角度',
    'Tilt Axis': '倾斜轴向',
    'Tilt Sensitivity': '倾斜灵敏度',
    'Tint Color': '偏色滤镜',
    'Track Hairline': '静态轨道线透明度',
    'Trail Persistence': '拖尾持久度',
    'Translate Shift': '位移视差幅度',
    'Twinkling Stars': '星尘闪烁',
    'Unfocused Blur': '失焦模糊度',
    'Unfocused Opacity': '失焦透明度',
    'Unfocused Scale': '失焦缩放比',
    'Unfold Progress': '屏幕展开进度',
    'Viscosity': '液体粘滞度',
    'Warp Amplitude': '扭曲振幅',
    'Icon Size': '图标尺寸',
    'Secondary Accent': '双色高亮辅色',
    'Stroke Weight': '描边粗细',
    'Style': '渲染风格',
    'Trigger': '触发方式',
    'Streaming Mode': '流式生成模式',
    'Active Thinking': '深度推理思考态',
    'Reasoning View': '推理视图模式',
    'Voice State': '语音状态',
    'Presence State': '核心球存在状态',
    'Orb Size': '全息光球尺寸',
    'Workbench Mode': '工作台分屏模式',
    'Diff View': '代码差异视图',
    'Risk Level': '操作风险等级',
    'Confidence Score': '事实置信度评分',
    'Live Telemetry': '实时遥测脉冲',
    'Execution Status': '工具执行状态',
    'Token Interval': 'Token 吐字间隔',
    'Plasma Cursor': '等离子脉冲光标',
    'Layout Mode': '展示布局',
    'Word Accent': '翻转词强调色',
    'Word Duration': '单词浮现时长',
    'Zoom Factor': '放大倍率',
  };
}
