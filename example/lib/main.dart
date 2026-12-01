import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demos/aceternity_demos.dart';
import 'demos/aceternity_p1_demos.dart';
import 'demos/ai_demos.dart';
import 'demos/background_demos.dart';
import 'demos/canvas_workflow_demos.dart';
import 'demos/cards_demos.dart';
import 'demos/cursor_demos.dart';
import 'demos/demo_entry.dart';
import 'demos/foundation_demos.dart';
import 'demos/icons_demos.dart';
import 'demos/micro_demos.dart';
import 'demos/overlay_demos.dart';
import 'demos/react_bits_flagships_demos.dart';
import 'demos/text_demos.dart';
import 'demos/widgets_demos.dart';
import 'l10n/site_i18n.dart';
import 'theme/site_palette.dart';
import 'widgets/catalog_grid.dart';
import 'widgets/customize_panel.dart';
import 'widgets/home_landing.dart';
import 'widgets/icons_browser.dart';
import 'widgets/scroll_perf_scope.dart';

void main() {
  runApp(const FlutterBitsGalleryApp());
}

class FlutterBitsGalleryApp extends StatefulWidget {
  const FlutterBitsGalleryApp({super.key});

  @override
  State<FlutterBitsGalleryApp> createState() => _FlutterBitsGalleryAppState();
}

class _FlutterBitsGalleryAppState extends State<FlutterBitsGalleryApp> {
  BitsColorPreset _preset = BitsColorPreset.vercel;
  bool _dark = true;
  BitsLocale _locale = BitsLocale.zh;

  void _selectPreset(BitsColorPreset next) {
    setState(() {
      _preset = next;
      if (next == BitsColorPreset.linear) {
        _dark = true;
      }
    });
  }

  void _toggleLocale() {
    setState(() {
      _locale = _locale == BitsLocale.zh ? BitsLocale.en : BitsLocale.zh;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bitsTheme = BitsThemeData.fromPreset(
      _preset,
      brightness: _dark ? Brightness.dark : Brightness.light,
      locale: _locale,
    );
    return BitsTheme(
      data: bitsTheme,
      child: MaterialApp(
        title: 'Fake Bits — Animated Primitives, AI, Canvas & Shaders',
        debugShowCheckedModeBanner: false,
        theme: bitsTheme.toMaterialTheme(),
        home: SiteShell(
          isDark: _dark,
          preset: _preset,
          locale: _locale,
          onToggleTheme: () => setState(() => _dark = !_dark),
          onToggleLocale: _toggleLocale,
          onSelectPreset: _selectPreset,
        ),
      ),
    );
  }
}

enum _SiteRoute { home, catalog, icons, docs }

/// Top-level documentation sections mapped 1:1 with the top navigation bar.
enum _DocsSection {
  core(
    categories: [
      DemoCategory.text,
      DemoCategory.cards,
      DemoCategory.micro,
      DemoCategory.cursors,
      DemoCategory.backgrounds,
      DemoCategory.foundation,
      DemoCategory.overlays,
    ],
    defaultDemoId: 'split_text',
  ),
  aiCanvas(
    categories: [
      DemoCategory.ai,
      DemoCategory.canvas,
      DemoCategory.workflow,
    ],
    defaultDemoId: 'ai_prompt_composer',
  ),
  widgets(
    categories: [DemoCategory.widgets],
    defaultDemoId: 'widgets_dashboard',
  );

  const _DocsSection({
    required this.categories,
    required this.defaultDemoId,
  });

  final List<DemoCategory> categories;
  final String defaultDemoId;

  static _DocsSection forCategory(DemoCategory category) {
    for (final s in values) {
      if (s.categories.contains(category)) return s;
    }
    return _DocsSection.core;
  }
}

class SiteShell extends StatefulWidget {
  const SiteShell({
    super.key,
    required this.isDark,
    required this.preset,
    required this.locale,
    required this.onToggleTheme,
    required this.onToggleLocale,
    required this.onSelectPreset,
  });

  final bool isDark;
  final BitsColorPreset preset;
  final BitsLocale locale;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLocale;
  final ValueChanged<BitsColorPreset> onSelectPreset;

  @override
  State<SiteShell> createState() => _SiteShellState();
}

class _SiteShellState extends State<SiteShell> {
  late final List<DemoSpec> _allDemos = [
    ...buildReactBitsFlagshipDemos(),
    ...buildAceternityDemos(),
    ...buildAceternityExpansionDemos(),
    ...buildMicroDemos(),
    ...buildTextDemos(),
    ...buildCardsDemos(),
    ...buildCursorDemos(),
    ...buildBackgroundDemos(),
    ...buildAiDemos(),
    ...buildCanvasAndWorkflowDemos(),
    ...buildWidgetsDemos(),
    ...buildIconsDemos(),
    ...buildFoundationDemos(),
    ...buildOverlayDemos(),
  ];

  _SiteRoute _route = _SiteRoute.home;
  _DocsSection _docsSection = _DocsSection.core;
  String _selectedId = 'split_text';
  String _sidebarQuery = '';
  DemoCategory? _sidebarCategoryFilter;
  bool _showCode = false;
  bool _compactViewport = false;
  int _replaySeed = 0;
  final Map<String, Map<String, dynamic>> _paramStore = {};

  final ScrollController _docsScrollCtrl = ScrollController();
  final ScrollController _sidebarScrollCtrl = ScrollController();
  final TextEditingController _sidebarSearchCtrl = TextEditingController();
  final Map<String, GlobalKey> _sidebarItemKeys = {};

  @override
  void dispose() {
    _docsScrollCtrl.dispose();
    _sidebarScrollCtrl.dispose();
    _sidebarSearchCtrl.dispose();
    super.dispose();
  }

  DemoSpec get _current => _allDemos.firstWhere((e) => e.id == _selectedId);

  List<DemoSpec> _demosInSection(_DocsSection section) {
    final ordered = <DemoSpec>[];
    for (final cat in section.categories) {
      ordered.addAll(_allDemos.where((e) => e.category == cat));
    }
    return ordered;
  }

  String _sectionLabel(SiteI18n i18n, _DocsSection section) => switch (section) {
        _DocsSection.core => i18n.navDocs,
        _DocsSection.aiCanvas => i18n.navAiCanvas,
        _DocsSection.widgets => i18n.navWidgets,
      };

  Map<String, dynamic> _paramsFor(DemoSpec demo) {
    return _paramStore.putIfAbsent(demo.id, demo.initialParams);
  }

  void _updateParam(DemoSpec demo, String key, dynamic value) {
    setState(() {
      final map = _paramStore.putIfAbsent(demo.id, demo.initialParams);
      map[key] = value;
    });
  }

  void _resetParams(DemoSpec demo) {
    setState(() {
      _paramStore[demo.id] = demo.initialParams();
      _replaySeed++;
    });
  }

  void _scrollDocsToTop() {
    if (_docsScrollCtrl.hasClients) {
      _docsScrollCtrl.jumpTo(0);
    }
  }

  void _scrollSidebarToTop() {
    if (_sidebarScrollCtrl.hasClients) {
      _sidebarScrollCtrl.jumpTo(0);
    }
  }

  void _ensureSidebarItemVisible(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _sidebarItemKeys[id]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.25,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _clearSidebarSearch() {
    _sidebarQuery = '';
    if (_sidebarSearchCtrl.text.isNotEmpty) {
      _sidebarSearchCtrl.clear();
    }
  }

  void _openDoc(String id, {bool scrollSidebar = true}) {
    final target = _allDemos.firstWhere(
      (e) => e.id == id,
      orElse: () => _allDemos.first,
    );
    final targetSection = _DocsSection.forCategory(target.category);
    setState(() {
      _route = _SiteRoute.docs;
      _docsSection = targetSection;
      _selectedId = target.id;
      if (_sidebarCategoryFilter != null &&
          _sidebarCategoryFilter != target.category) {
        _sidebarCategoryFilter = null;
      }
      if (_sidebarQuery.trim().isNotEmpty) {
        final q = _sidebarQuery.trim().toLowerCase();
        if (!target.title.toLowerCase().contains(q) &&
            !target.subtitle.toLowerCase().contains(q)) {
          _clearSidebarSearch();
        }
      }
      _showCode = false;
      _compactViewport = false;
      _replaySeed++;
    });
    _scrollDocsToTop();
    if (scrollSidebar) {
      _ensureSidebarItemVisible(target.id);
    }
  }

  void _openDocsSection(_DocsSection section) {
    final sectionDemos = _demosInSection(section);
    final keepCurrent = _DocsSection.forCategory(_current.category) == section;
    final targetId = keepCurrent
        ? _current.id
        : sectionDemos.any((e) => e.id == section.defaultDemoId)
            ? section.defaultDemoId
            : sectionDemos.first.id;
    setState(() {
      _route = _SiteRoute.docs;
      _docsSection = section;
      _sidebarCategoryFilter = null;
      _clearSidebarSearch();
      _selectedId = targetId;
      _showCode = false;
      _compactViewport = false;
      _replaySeed++;
    });
    _scrollDocsToTop();
    if (keepCurrent) {
      _ensureSidebarItemVisible(targetId);
    } else {
      _scrollSidebarToTop();
    }
  }

  void _selectSidebarCategory(DemoCategory? cat) {
    final sectionDemos = _demosInSection(_docsSection);
    final targetMatches = cat == null
        ? sectionDemos
        : sectionDemos.where((e) => e.category == cat).toList();
    String nextId = _selectedId;
    var switchedDoc = false;
    if (cat != null && _current.category != cat && targetMatches.isNotEmpty) {
      nextId = targetMatches.first.id;
      switchedDoc = true;
    }
    setState(() {
      _sidebarCategoryFilter = cat;
      if (switchedDoc) {
        _selectedId = nextId;
        _showCode = false;
        _compactViewport = false;
        _replaySeed++;
      }
    });
    _scrollSidebarToTop();
    if (switchedDoc) {
      _scrollDocsToTop();
    }
  }

  void _openSearchPalette() {
    final i18n = SiteI18n.of(context);
    showBitsCommandPalette(
      context: context,
      placeholder: i18n.searchPaletteHint(_allDemos.length),
      items: [
        for (final demo in _allDemos)
          BitsCommandItem(
            id: demo.id,
            title: demo.title,
            subtitle: i18n.demoSubtitle(demo),
            group: i18n.categoryLabel(demo.category),
            icon: _iconForCategory(demo.category),
            onSelect: () => _openDoc(demo.id),
          ),
      ],
    );
  }

  IconData _iconForCategory(DemoCategory c) => switch (c) {
        DemoCategory.text => Icons.text_fields_rounded,
        DemoCategory.cards => Icons.style_outlined,
        DemoCategory.micro => Icons.tune_rounded,
        DemoCategory.cursors => Icons.mouse_outlined,
        DemoCategory.backgrounds => Icons.gradient_rounded,
        DemoCategory.ai => Icons.auto_awesome_outlined,
        DemoCategory.canvas => Icons.grid_view_rounded,
        DemoCategory.workflow => Icons.account_tree_outlined,
        DemoCategory.widgets => Icons.widgets_outlined,
        DemoCategory.foundation => Icons.smart_button_outlined,
        DemoCategory.overlays => Icons.layers_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final pal = SiteAccentPalette.of(theme);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _openSearchPalette,
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openSearchPalette,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: theme.background,
          body: ClickSpark(
            sparkColor: pal.primary,
            sparkCount: 10,
            sparkRadius: 24,
            child: Column(
              children: [
                _buildNavbar(theme),
                Expanded(
                  child: switch (_route) {
                    _SiteRoute.home => FakeBitsHomeView(
                        demos: _allDemos,
                        onOpenDoc: _openDoc,
                        onOpenCatalog: () =>
                            setState(() => _route = _SiteRoute.catalog),
                        onOpenIcons: () =>
                            setState(() => _route = _SiteRoute.icons),
                        onToggleLocale: widget.onToggleLocale,
                      ),
                    _SiteRoute.catalog => AllComponentsCatalogView(
                        demos: _allDemos,
                        onSelectDemo: _openDoc,
                      ),
                    _SiteRoute.icons => FakeBitsIconsBrowserView(
                        onOpenDocs: () => _openDoc('bits_icon'),
                      ),
                    _SiteRoute.docs => _buildDocsView(theme),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavbar(BitsThemeData theme) {
    final i18n = SiteI18n.of(context);
    final pal = SiteAccentPalette.of(theme);
    final screenW = MediaQuery.sizeOf(context).width;
    final compactNav = screenW < 920;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 56,
          padding: EdgeInsets.symmetric(horizontal: compactNav ? 14 : 24),
          color: theme.background,
          child: Row(
            children: [
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _route = _SiteRoute.home),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FakeBitsLogo(
                        size: 26,
                        accentStartColor: pal.primary,
                        accentEndColor: pal.secondary,
                      ),
                      const SizedBox(width: 9),
                      Text(
                        'Fake Bits',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.35,
                          color: theme.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          SizedBox(width: compactNav ? 12 : 20),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _NavLink(
                    label: i18n.navHome,
                    active: _route == _SiteRoute.home,
                    onTap: () => setState(() => _route = _SiteRoute.home),
                  ),
                  const SizedBox(width: 14),
                  _NavLink(
                    label: i18n.navComponents,
                    active: _route == _SiteRoute.catalog,
                    onTap: () => setState(() => _route = _SiteRoute.catalog),
                  ),
                  const SizedBox(width: 14),
                  _NavLink(
                    label: i18n.navIcons,
                    active: _route == _SiteRoute.icons,
                    onTap: () => setState(() => _route = _SiteRoute.icons),
                  ),
                  const SizedBox(width: 14),
                  _NavLink(
                    label: i18n.navDocs,
                    active: _route == _SiteRoute.docs &&
                        _docsSection == _DocsSection.core,
                    onTap: () => _openDocsSection(_DocsSection.core),
                  ),
                  const SizedBox(width: 14),
                  _NavLink(
                    label: i18n.navAiCanvas,
                    active: _route == _SiteRoute.docs &&
                        _docsSection == _DocsSection.aiCanvas,
                    onTap: () => _openDocsSection(_DocsSection.aiCanvas),
                  ),
                  const SizedBox(width: 14),
                  _NavLink(
                    label: i18n.navWidgets,
                    active: _route == _SiteRoute.docs &&
                        _docsSection == _DocsSection.widgets,
                    onTap: () => _openDocsSection(_DocsSection.widgets),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (compactNav)
            BitsIconButton(
              icon: Icons.search_rounded,
              size: BitsButtonSize.sm,
              variant: BitsButtonVariant.outline,
              tooltip: i18n.searchTooltip,
              onPressed: _openSearchPalette,
            )
          else
            _SearchTriggerButton(onTap: _openSearchPalette),
          const SizedBox(width: 8),
          _LocaleToggleButton(
            locale: widget.locale,
            tooltip: i18n.switchLanguageTooltip,
            onTap: widget.onToggleLocale,
          ),
          const SizedBox(width: 8),
          _CompactPresetDropdown(
            preset: widget.preset,
            onSelect: widget.onSelectPreset,
          ),
          const SizedBox(width: 8),
          BitsIconButton(
            icon: widget.isDark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            size: BitsButtonSize.sm,
            variant: BitsButtonVariant.outline,
            tooltip: widget.isDark ? i18n.switchToLight : i18n.switchToDark,
            onPressed: widget.onToggleTheme,
          ),
            ],
          ),
        ),
        // Luminous theme-synced bottom hairline
        Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.border,
                pal.primary.withValues(alpha: pal.isDark ? 0.55 : 0.40),
                pal.secondary.withValues(alpha: pal.isDark ? 0.45 : 0.30),
                theme.border,
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 3-column Animate-UI / Fumadocs style Documentation Explorer.
  Widget _buildDocsView(BitsThemeData theme) {
    final i18n = SiteI18n.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final showRightToc = screenW >= 1180;
    final demo = _current;
    final pagerPool = _sidebarCategoryFilter != null
        ? _demosInSection(_docsSection)
            .where((e) => e.category == _sidebarCategoryFilter)
            .toList()
        : _demosInSection(_docsSection);
    final idx = pagerPool.indexOf(demo);
    final prev = idx > 0 ? pagerPool[idx - 1] : null;
    final next =
        (idx >= 0 && idx < pagerPool.length - 1) ? pagerPool[idx + 1] : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDocsSidebar(theme),
        Expanded(
          child: RepaintBoundary(
            child: ScrollPerfScope(
              child: SingleChildScrollView(
                controller: _docsScrollCtrl,
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Breadcrumb
                    BitsBreadcrumb(
                      items: [
                        BitsBreadcrumbItem(
                          label: _sectionLabel(i18n, _docsSection),
                          onTap: () => _selectSidebarCategory(null),
                        ),
                        BitsBreadcrumbItem(
                          label: i18n.categoryLabel(demo.category),
                          onTap: _docsSection.categories.length > 1
                              ? () => _selectSidebarCategory(demo.category)
                              : null,
                        ),
                        BitsBreadcrumbItem(label: demo.title),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: GradientText(
                            demo.title,
                            textAlign: TextAlign.start,
                            colors: SiteAccentPalette.of(theme).headlineGradient,
                            duration: const Duration(seconds: 8),
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                            ),
                          ),
                        ),
                        BitsBadge(
                          label: demo.badge,
                          color: SiteAccentPalette.of(theme).primary,
                          variant: BitsBadgeVariant.soft,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      i18n.demoSubtitle(demo),
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.55,
                        color: theme.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Preview / Code Toolbar
                    Row(
                      children: [
                        _DocsTabSwitch(
                          showCode: _showCode,
                          onChange: (v) => setState(() => _showCode = v),
                        ),
                        const Spacer(),
                        if (!_showCode) ...[
                          BitsIconButton(
                            icon: _compactViewport
                                ? Icons.desktop_mac_outlined
                                : Icons.phone_iphone_rounded,
                            size: BitsButtonSize.sm,
                            variant: BitsButtonVariant.outline,
                            tooltip: _compactViewport
                                ? i18n.switchDesktopPreview
                                : i18n.switchCompactPreview,
                            onPressed: () => setState(
                              () => _compactViewport = !_compactViewport,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        BitsButton(
                          label: i18n.replayBtn,
                          leadingIcon: Icons.refresh_rounded,
                          size: BitsButtonSize.sm,
                          variant: BitsButtonVariant.outline,
                          onPressed: () => setState(() => _replaySeed++),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Interactive Stage or Code Block
                    Builder(
                      builder: (context) {
                        final liveParams = _paramsFor(demo);
                        final resolvedCode = demo.resolveCode(liveParams);
                        if (_showCode) {
                          return AiCodeBlock(
                            filename: '${demo.id}.dart',
                            language: 'dart',
                            code:
                                "import 'package:fake_bits/fake_bits.dart';\n\n$resolvedCode",
                          );
                        }
                        final stageBg = demo.darkStage
                            ? const Color(0xFF09090B)
                            : theme.surface;
                        final stageContent = demo.fullBleed
                            ? demo.buildStage(context, liveParams, _replaySeed)
                            : Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: demo.buildStage(
                                      context,
                                      liveParams,
                                      _replaySeed,
                                    ),
                                  ),
                                ),
                              );

                        final wrappedStage = DemoParamScope(
                          onUpdateParam: (k, v) => _updateParam(demo, k, v),
                          child: demo.darkStage
                              ? BitsTheme(
                                  data: BitsThemeData.fromPreset(
                                    widget.preset,
                                    brightness: Brightness.dark,
                                    locale: widget.locale,
                                  ),
                                  child: stageContent,
                                )
                              : stageContent,
                        );

                        final pal = SiteAccentPalette.of(theme);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: RepaintBoundary(
                                child: ScrollPausedTicker(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    width: _compactViewport
                                        ? 420
                                        : double.infinity,
                                    height: demo.stageHeight,
                                    child: ElectricBorder(
                                      style: ElectricBorderStyle.comet,
                                      color: pal.primary,
                                      secondaryColor: pal.secondary,
                                      borderRadius:
                                          BorderRadius.circular(theme.radiusLg),
                                      backgroundColor: stageBg,
                                      strokeWidth: 1.35,
                                      glowBlur: pal.isDark ? 10 : 5,
                                      padding: const EdgeInsets.all(1.5),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          (theme.radiusLg - 1.5)
                                              .clamp(0, double.infinity),
                                        ),
                                        child: ColoredBox(
                                          color: stageBg,
                                          child: wrappedStage,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (demo.controls.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              CustomizePanel(
                                controls: demo.controls,
                                values: liveParams,
                                onChanged: (k, v) => _updateParam(demo, k, v),
                                onReset: () => _resetParams(demo),
                              ),
                            ],
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 36),
                    Text(
                      i18n.installationHeading,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.4,
                        color: theme.foreground,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const AiCodeBlock(
                      filename: 'pubspec.yaml',
                      language: 'yaml',
                      showLineNumbers: false,
                      code: '''dependencies:
  fake_bits: ^0.1.0''',
                    ),
                    const SizedBox(height: 28),
                    Text(
                      i18n.usageHeading,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.4,
                        color: theme.foreground,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AiCodeBlock(
                      filename: '${demo.id}_example.dart',
                      language: 'dart',
                      code:
                          "import 'package:fake_bits/fake_bits.dart';\n\n${demo.resolveCode(_paramsFor(demo))}",
                    ),

                    if (demo.props.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      Text(
                        i18n.propsHeading,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.4,
                          color: theme.foreground,
                        ),
                      ),
                      const SizedBox(height: 10),
                      BitsDataTable<DemoPropDoc>(
                        rows: demo.props,
                        columns: [
                          BitsTableColumn(
                            id: 'prop',
                            label: i18n.colProp,
                            flex: 2,
                            cellBuilder: (_, p) => Text(
                              p.name,
                              style: const TextStyle(
                                fontFamily: 'Menlo',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          BitsTableColumn(
                            id: 'type',
                            label: i18n.colType,
                            flex: 2,
                            cellBuilder: (_, p) => Text(
                              p.type,
                              style: TextStyle(
                                fontFamily: 'Menlo',
                                fontSize: 12,
                                color: theme.mutedForeground,
                              ),
                            ),
                          ),
                          BitsTableColumn(
                            id: 'default',
                            label: i18n.colDefault,
                            flex: 1,
                            cellBuilder: (_, p) => Text(
                              p.defaultValue,
                              style: const TextStyle(
                                fontFamily: 'Menlo',
                                fontSize: 12,
                              ),
                            ),
                          ),
                          BitsTableColumn(
                            id: 'desc',
                            label: i18n.colDesc,
                            flex: 3,
                            cellBuilder: (_, p) => Text(
                              p.description,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 36),
                    const BitsDivider(),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        if (prev != null)
                          Expanded(
                            child: _DocPagerCard(
                              direction: i18n.previousLabel,
                              title: prev.title,
                              alignEnd: false,
                              onTap: () => _openDoc(prev.id),
                            ),
                          )
                        else
                          const Spacer(),
                        const SizedBox(width: 16),
                        if (next != null)
                          Expanded(
                            child: _DocPagerCard(
                              direction: i18n.nextLabel,
                              title: next.title,
                              alignEnd: true,
                              onTap: () => _openDoc(next.id),
                            ),
                          )
                        else
                          const Spacer(),
                      ],
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
          ),
          ),
        ),
        if (showRightToc) _buildRightRail(theme),
      ],
    );
  }

  Widget _buildDocsSidebar(BitsThemeData theme) {
    final i18n = SiteI18n.of(context);
    final q = _sidebarQuery.trim().toLowerCase();
    final sectionDemos = _demosInSection(_docsSection);
    final filtered = sectionDemos.where((e) {
      if (_sidebarCategoryFilter != null &&
          e.category != _sidebarCategoryFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.subtitle.toLowerCase().contains(q) ||
          i18n.demoSubtitle(e).toLowerCase().contains(q);
    }).toList();

    final showCategoryPills = _docsSection.categories.length > 1;
    final quickFilterCats = <DemoCategory?>[
      null,
      ..._docsSection.categories,
    ];

    return Container(
      width: 248,
      decoration: BoxDecoration(
        color: theme.background,
        border: Border(right: BorderSide(color: theme.border)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(theme.radiusSm),
                border: Border.all(color: theme.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded,
                      size: 14, color: theme.mutedForeground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _sidebarSearchCtrl,
                      onChanged: (v) => setState(() => _sidebarQuery = v),
                      style: TextStyle(fontSize: 12.5, color: theme.foreground),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: i18n.filterComponentsHint(sectionDemos.length),
                        hintStyle: TextStyle(
                          fontSize: 12.5,
                          color: theme.mutedForeground.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                  ),
                  if (_sidebarQuery.isNotEmpty)
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(_clearSidebarSearch),
                        child: Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: theme.mutedForeground,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (showCategoryPills)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  for (final cat in quickFilterCats)
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _selectSidebarCategory(cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _sidebarCategoryFilter == cat
                                ? theme.foreground
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: _sidebarCategoryFilter == cat
                                  ? theme.foreground
                                  : theme.border,
                            ),
                          ),
                          child: Text(
                            i18n.quickFilterLabel(cat),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: _sidebarCategoryFilter == cat
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: _sidebarCategoryFilter == cat
                                  ? theme.background
                                  : theme.mutedForeground,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: RepaintBoundary(
              child: ListView(
                controller: _sidebarScrollCtrl,
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 28),
              children: [
                for (final cat in _docsSection.categories) ...[
                  if (filtered.any((e) => e.category == cat)) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 14, 10, 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              i18n.categoryLabel(cat),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.85,
                                color: theme.mutedForeground
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                          ),
                          Text(
                            '${filtered.where((e) => e.category == cat).length}',
                            style: TextStyle(
                              fontSize: 10,
                              fontFamily: 'Menlo',
                              color: theme.mutedForeground
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final entry
                        in filtered.where((e) => e.category == cat))
                      _DocsSidebarItem(
                        key: _sidebarItemKeys.putIfAbsent(
                          entry.id,
                          GlobalKey.new,
                        ),
                        title: entry.title,
                        selected: entry.id == _selectedId,
                        onTap: () => _openDoc(entry.id, scrollSidebar: false),
                      ),
                  ],
                ],
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRightRail(BitsThemeData theme) {
    final i18n = SiteI18n.of(context);
    return Container(
      width: 204,
      padding: const EdgeInsets.fromLTRB(18, 32, 20, 24),
      decoration: BoxDecoration(
        color: theme.background,
        border: Border(left: BorderSide(color: theme.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            i18n.onThisPage,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.9,
              color: theme.mutedForeground,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in [
            i18n.previewTab,
            if (_current.controls.isNotEmpty) i18n.customizeTitle,
            i18n.installationHeading,
            i18n.usageHeading,
            if (_current.props.isNotEmpty) i18n.propsHeading,
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                item,
                style: TextStyle(
                  fontSize: 12.5,
                  color: theme.mutedForeground,
                ),
              ),
            ),
          const SizedBox(height: 24),
          const BitsDivider(),
          const SizedBox(height: 18),
          Text(
            i18n.designSystem,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.9,
              color: theme.mutedForeground,
            ),
          ),
          const SizedBox(height: 10),
          for (final p in BitsColorPreset.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onSelectPreset(p),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: widget.preset == p
                          ? theme.foreground.withValues(alpha: 0.06)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(theme.radiusSm),
                    ),
                    child: Text(
                      p.label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: widget.preset == p
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: widget.preset == p
                            ? theme.foreground
                            : theme.mutedForeground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  const _NavLink({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    final pal = SiteAccentPalette.of(t);
    final activeBg = pal.primary.withValues(alpha: pal.isDark ? 0.16 : 0.11);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: widget.active ? activeBg : activeBg.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.active
                  ? pal.primary.withValues(alpha: 0.45)
                  : pal.primary.withValues(alpha: 0.0),
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: widget.active ? FontWeight.w600 : FontWeight.w400,
              color: widget.active
                  ? (pal.isDark ? Colors.white : pal.primary)
                  : _hovered
                      ? t.foreground
                      : t.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchTriggerButton extends StatefulWidget {
  const _SearchTriggerButton({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_SearchTriggerButton> createState() => _SearchTriggerButtonState();
}

class _SearchTriggerButtonState extends State<_SearchTriggerButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(t.radiusSm),
            border: Border.all(
              color: _hovered ? t.borderStrong : t.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_rounded, size: 14, color: t.mutedForeground),
              const SizedBox(width: 8),
              Text(
                i18n.searchDocs,
                style: TextStyle(fontSize: 12.5, color: t.mutedForeground),
              ),
              const SizedBox(width: 18),
              const BitsShortcutHint(
                keys: ['⌘', 'K'],
                size: BitsShortcutSize.sm,
                interactive: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocaleToggleButton extends StatefulWidget {
  const _LocaleToggleButton({
    required this.locale,
    required this.tooltip,
    required this.onTap,
  });

  final BitsLocale locale;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_LocaleToggleButton> createState() => _LocaleToggleButtonState();
}

class _LocaleToggleButtonState extends State<_LocaleToggleButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    final isZh = widget.locale == BitsLocale.zh;
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(t.radiusSm),
              border: Border.all(color: _hovered ? t.borderStrong : t.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '中',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isZh ? FontWeight.w700 : FontWeight.w400,
                    color: isZh ? t.foreground : t.mutedForeground,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '/',
                    style: TextStyle(
                      fontSize: 11,
                      color: t.mutedForeground.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                Text(
                  'EN',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: !isZh ? FontWeight.w700 : FontWeight.w400,
                    color: !isZh ? t.foreground : t.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactPresetDropdown extends StatelessWidget {
  const _CompactPresetDropdown({
    required this.preset,
    required this.onSelect,
  });

  final BitsColorPreset preset;
  final ValueChanged<BitsColorPreset> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    return BitsDropdownMenu(
      alignEnd: true,
      width: 170,
      items: [
        for (final p in BitsColorPreset.values)
          BitsMenuItem(
            label: p.label,
            icon: p == preset ? Icons.check_rounded : Icons.circle_outlined,
            onTap: () => onSelect(p),
          ),
      ],
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(t.radiusSm),
          border: Border.all(color: t.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              preset.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: t.foreground,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down_rounded,
                size: 16, color: t.mutedForeground),
          ],
        ),
      ),
    );
  }
}

class _DocsSidebarItem extends StatefulWidget {
  const _DocsSidebarItem({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_DocsSidebarItem> createState() => _DocsSidebarItemState();
}

class _DocsSidebarItemState extends State<_DocsSidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    final pal = SiteAccentPalette.of(t);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
          decoration: BoxDecoration(
            color: widget.selected
                ? pal.primary.withValues(alpha: pal.isDark ? 0.14 : 0.10)
                : pal.primary.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(t.radiusSm),
            border: Border.all(
              color: widget.selected
                  ? pal.primary.withValues(alpha: 0.35)
                  : pal.primary.withValues(alpha: 0.0),
            ),
          ),
          child: Row(
            children: [
              if (widget.selected) ...[
                Container(
                  width: 3,
                  height: 13,
                  margin: const EdgeInsets.only(right: 7),
                  decoration: BoxDecoration(
                    color: pal.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight:
                        widget.selected ? FontWeight.w600 : FontWeight.w400,
                    color: widget.selected
                        ? (pal.isDark ? Colors.white : pal.primary)
                        : _hovered
                            ? t.foreground.withValues(alpha: 0.9)
                            : t.mutedForeground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocsTabSwitch extends StatelessWidget {
  const _DocsTabSwitch({required this.showCode, required this.onChange});
  final bool showCode;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: t.secondary,
        borderRadius: BorderRadius.circular(t.radiusSm),
        border: Border.all(color: t.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _item(t, i18n.previewTab, !showCode, () => onChange(false)),
          _item(t, i18n.codeTab, showCode, () => onChange(true)),
        ],
      ),
    );
  }

  Widget _item(BitsThemeData t, String label, bool active, VoidCallback onTap) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: active ? t.surface : Colors.transparent,
            borderRadius: BorderRadius.circular((t.radiusSm - 2).clamp(2, 10)),
            border: active ? Border.all(color: t.border) : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? t.foreground : t.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _DocPagerCard extends StatefulWidget {
  const _DocPagerCard({
    required this.direction,
    required this.title,
    required this.alignEnd,
    required this.onTap,
  });

  final String direction;
  final String title;
  final bool alignEnd;
  final VoidCallback onTap;

  @override
  State<_DocPagerCard> createState() => _DocPagerCardState();
}

class _DocPagerCardState extends State<_DocPagerCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = BitsTheme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(t.radiusMd),
            border: Border.all(
              color: _hovered ? t.borderStrong : t.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: widget.alignEnd
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Text(
                widget.direction,
                style: TextStyle(fontSize: 11.5, color: t.mutedForeground),
              ),
              const SizedBox(height: 4),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: t.foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
