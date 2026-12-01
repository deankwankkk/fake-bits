import 'package:fake_bits/fake_bits.dart';
import 'package:flutter/material.dart';

import '../demos/demo_entry.dart';
import '../l10n/site_i18n.dart';
import '../theme/site_palette.dart';
import 'catalog_visual_preview.dart';

/// Browse-All Components visual showcase gallery (inspired by
/// ui.aceternity.com/components and reactbits.dev) with live visual thumbnail
/// previews, lazy `SliverGrid` virtualization, category filter pills, live
/// search, and interactive Customize indicators.
class AllComponentsCatalogView extends StatefulWidget {
  const AllComponentsCatalogView({
    super.key,
    required this.demos,
    required this.onSelectDemo,
  });

  final List<DemoSpec> demos;
  final ValueChanged<String> onSelectDemo;

  @override
  State<AllComponentsCatalogView> createState() =>
      _AllComponentsCatalogViewState();
}

class _AllComponentsCatalogViewState extends State<AllComponentsCatalogView> {
  final TextEditingController _searchCtrl = TextEditingController();
  DemoCategory? _selectedCategory;
  bool _onlyLiveCustomize = false;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    final pal = SiteAccentPalette.of(theme);
    final q = _query.trim().toLowerCase();

    final filtered = widget.demos.where((d) {
      if (_selectedCategory != null && d.category != _selectedCategory) {
        return false;
      }
      if (_onlyLiveCustomize && d.controls.isEmpty) return false;
      if (q.isEmpty) return true;
      return d.title.toLowerCase().contains(q) ||
          d.subtitle.toLowerCase().contains(q) ||
          i18n.demoSubtitle(d).toLowerCase().contains(q) ||
          d.badge.toLowerCase().contains(q) ||
          d.category.label.toLowerCase().contains(q) ||
          i18n.categoryLabel(d.category).toLowerCase().contains(q);
    }).toList();

    final liveCount = widget.demos.where((d) => d.controls.isNotEmpty).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final horizontalPad = maxW > 1244 ? (maxW - 1180) / 2 : 28.0;
        final contentW = maxW - horizontalPad * 2;
        final cols = contentW >= 960
            ? 3
            : contentW >= 620
                ? 2
                : 1;
        const spacing = 18.0;
        final cardW = (contentW - spacing * (cols - 1)) / cols;
        // 158px live visual preview + ~118px metadata footer
        final aspectRatio = (cardW / 276.0).clamp(0.85, 1.85);

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                28,
                horizontalPad,
                20,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SiteAtmosphericBanner(
                      eyebrow: i18n.pick(
                        '${widget.demos.length} LIVE VISUAL PREVIEWS · $liveCount PLAYGROUNDS',
                        '${widget.demos.length} 个可视化组件预览 · $liveCount 个实时调参实验室',
                      ),
                      eyebrowIcon: BitsIcons.grid,
                      title: i18n.allComponentsTitle,
                      subtitle: i18n.allComponentsSubtitle(
                        widget.demos.length,
                        liveCount,
                      ),
                      trailing: SizedBox(
                        width: 268,
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          decoration: BoxDecoration(
                            color: pal.badgeSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: pal.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 15,
                                color: pal.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: (v) =>
                                      setState(() => _query = v),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: theme.foreground,
                                  ),
                                  decoration: InputDecoration(
                                    isCollapsed: true,
                                    border: InputBorder.none,
                                    hintText: i18n.filterComponentsHint(
                                      widget.demos.length,
                                    ),
                                    hintStyle: TextStyle(
                                      fontSize: 13,
                                      color: theme.mutedForeground
                                          .withValues(alpha: 0.75),
                                    ),
                                  ),
                                ),
                              ),
                              if (_query.isNotEmpty)
                                MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: GestureDetector(
                                    onTap: () {
                                      _searchCtrl.clear();
                                      setState(() => _query = '');
                                    },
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
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _FilterChip(
                          label: i18n.filterAll(widget.demos.length),
                          selected:
                              _selectedCategory == null && !_onlyLiveCustomize,
                          accentColor: pal.primary,
                          onTap: () => setState(() {
                            _selectedCategory = null;
                            _onlyLiveCustomize = false;
                          }),
                        ),
                        _FilterChip(
                          label: i18n.filterLive(liveCount),
                          selected: _onlyLiveCustomize,
                          accentColor: pal.primary,
                          onTap: () => setState(
                            () => _onlyLiveCustomize = !_onlyLiveCustomize,
                          ),
                        ),
                        for (final cat in DemoCategory.values)
                          _FilterChip(
                            label:
                                '${i18n.categoryLabel(cat)} (${widget.demos.where((d) => d.category == cat).length})',
                            selected: _selectedCategory == cat,
                            accentColor: pal.primary,
                            onTap: () => setState(
                              () => _selectedCategory =
                                  _selectedCategory == cat ? null : cat,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      i18n.pick(
                        'Showing ${filtered.length} components · Click any visual card to inspect & customize',
                        '当前展示 ${filtered.length} 个可视化组件 · 点击任意卡片进入实时调参与代码页',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (filtered.isEmpty)
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPad,
                  vertical: 40,
                ),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BitsIcon(
                          BitsIcons.search,
                          size: 40,
                          secondaryColor: pal.primary,
                          trigger: BitsIconTrigger.loop,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          i18n.pick('No matching components', '未找到匹配的组件'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: theme.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  0,
                  horizontalPad,
                  56,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    mainAxisSpacing: spacing,
                    crossAxisSpacing: spacing,
                    childAspectRatio: aspectRatio,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final d = filtered[index];
                      return _CatalogVisualCard(
                        key: ValueKey('cat_card_${d.id}'),
                        demo: d,
                        onTap: () => widget.onSelectDemo(d.id),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FilterChip extends StatefulWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  State<_FilterChip> createState() => _FilterChipState();
}

class _FilterChipState extends State<_FilterChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final activeBg = widget.accentColor;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: widget.selected
                ? activeBg.withValues(alpha: theme.isDark ? 0.22 : 0.14)
                : activeBg.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: widget.selected
                  ? activeBg
                  : _hovered
                      ? activeBg.withValues(alpha: 0.55)
                      : theme.border,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
              color: widget.selected
                  ? (theme.isDark ? Colors.white : activeBg)
                  : _hovered
                      ? theme.foreground
                      : theme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogVisualCard extends StatefulWidget {
  const _CatalogVisualCard({
    super.key,
    required this.demo,
    required this.onTap,
  });

  final DemoSpec demo;
  final VoidCallback onTap;

  @override
  State<_CatalogVisualCard> createState() => _CatalogVisualCardState();
}

class _CatalogVisualCardState extends State<_CatalogVisualCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    final pal = SiteAccentPalette.of(theme);
    final d = widget.demo;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: SpotlightCard(
        padding: EdgeInsets.zero,
        borderRadius: BorderRadius.circular(18),
        backgroundColor: theme.surface,
        borderColor: theme.border,
        spotlightColor: pal.primary,
        spotlightOpacity: pal.isDark ? 0.18 : 0.11,
        borderGlowOpacity: 0.72,
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Visual Preview Window
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(17),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedScale(
                      scale: _hovered ? 1.035 : 1.0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: CatalogVisualPreview(
                        demo: d,
                        palette: pal,
                      ),
                    ),
                    // Subtle bottom divider hairline between preview & caption
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(height: 1, color: theme.border),
                    ),
                    // Top-right floating LIVE / Badge pill
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7.5,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: pal.badgeSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: d.controls.isNotEmpty
                                ? pal.primary.withValues(alpha: 0.55)
                                : theme.border,
                          ),
                        ),
                        child: Text(
                          d.controls.isNotEmpty
                              ? i18n.liveBadge(d.controls.length)
                              : d.badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Menlo',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: d.controls.isNotEmpty
                                ? pal.primary
                                : theme.foreground,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Compact Metadata Footer
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          d.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: theme.foreground,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedSlide(
                        offset: _hovered
                            ? const Offset(0.12, -0.12)
                            : Offset.zero,
                        duration: const Duration(milliseconds: 160),
                        child: Icon(
                          Icons.arrow_outward_rounded,
                          size: 15,
                          color: _hovered ? pal.primary : theme.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    i18n.demoSubtitle(d),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: theme.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
