import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import '../demos/demo_entry.dart';
import '../l10n/site_i18n.dart';

/// Browse-All Components visual directory (inspired by ui.aceternity.com/components
/// and reactbits.dev/get-started/index) with category filter pills, live search,
/// and interactive Customize indicators.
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
  DemoCategory? _selectedCategory;
  bool _onlyLiveCustomize = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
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

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          i18n.allComponentsTitle,
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1.0,
                            color: theme.foreground,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          i18n.allComponentsSubtitle(widget.demos.length, liveCount),
                          style: TextStyle(
                            fontSize: 14.5,
                            color: theme.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: theme.surface,
                        borderRadius: BorderRadius.circular(theme.radiusSm),
                        border: Border.all(color: theme.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: 15,
                            color: theme.mutedForeground,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              onChanged: (v) => setState(() => _query = v),
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.foreground,
                              ),
                              decoration: InputDecoration(
                                isCollapsed: true,
                                border: InputBorder.none,
                                hintText: i18n.filterComponentsHint(widget.demos.length),
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  color: theme.mutedForeground
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _CatalogFilterPill(
                    label: i18n.filterAll(widget.demos.length),
                    selected: _selectedCategory == null,
                    onTap: () => setState(() => _selectedCategory = null),
                  ),
                  for (final cat in DemoCategory.values)
                    _CatalogFilterPill(
                      label:
                          '${i18n.categoryLabel(cat)} (${widget.demos.where((e) => e.category == cat).length})',
                      selected: _selectedCategory == cat,
                      onTap: () => setState(() => _selectedCategory = cat),
                    ),
                  _CatalogFilterPill(
                    label: i18n.filterLive(liveCount),
                    selected: _onlyLiveCustomize,
                    accent: true,
                    onTap: () => setState(
                      () => _onlyLiveCustomize = !_onlyLiveCustomize,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 980
                      ? 3
                      : (constraints.maxWidth >= 620 ? 2 : 1);
                  const gap = 16.0;
                  final cardW =
                      (constraints.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final d in filtered)
                        SizedBox(
                          width: cardW,
                          child: _CatalogCard(
                            demo: d,
                            onTap: () => widget.onSelectDemo(d.id),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogFilterPill extends StatefulWidget {
  const _CatalogFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool accent;

  @override
  State<_CatalogFilterPill> createState() => _CatalogFilterPillState();
}

class _CatalogFilterPillState extends State<_CatalogFilterPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final activeBg = widget.accent ? theme.primary : theme.foreground;
    final activeFg =
        widget.accent ? theme.primaryForeground : theme.background;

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
            color: widget.selected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: widget.selected || _hovered ? activeBg : theme.border,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
              color: widget.selected
                  ? activeFg
                  : (_hovered ? theme.foreground : theme.mutedForeground),
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogCard extends StatefulWidget {
  const _CatalogCard({
    required this.demo,
    required this.onTap,
  });

  final DemoSpec demo;
  final VoidCallback onTap;

  @override
  State<_CatalogCard> createState() => _CatalogCardState();
}

class _CatalogCardState extends State<_CatalogCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final i18n = SiteI18n.of(context);
    final d = widget.demo;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(theme.radiusLg),
            border: Border.all(
              color: _hovered ? theme.borderStrong : theme.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      i18n.categoryLabel(d.category),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Menlo',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.9,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (d.controls.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: theme.success.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        i18n.liveBadge(d.controls.length),
                        style: TextStyle(
                          fontFamily: 'Menlo',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: theme.success,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: BitsBadge(
                          label: d.badge,
                          variant: BitsBadgeVariant.outline,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      d.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                        color: theme.foreground,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_outward_rounded,
                    size: 15,
                    color: _hovered ? theme.foreground : theme.mutedForeground,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                i18n.demoSubtitle(d),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: theme.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
