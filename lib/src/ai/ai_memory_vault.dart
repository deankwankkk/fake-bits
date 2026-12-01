import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Persistence scope for a memory capsule stored inside [AiMemoryVault].
enum AiMemoryScope {
  global('Global', 'Applies across all workspaces & sessions'),
  workspace('Workspace', 'Scoped to the active project & repo'),
  session('Session', 'Ephemeral memory for the current thread');

  const AiMemoryScope(this.label, this.description);

  final String label;
  final String description;
}

/// Immutable descriptor for a long-term or session memory capsule inside
/// [AiMemoryVault].
@immutable
class AiMemoryEntry {
  const AiMemoryEntry({
    required this.id,
    required this.title,
    required this.content,
    this.scope = AiMemoryScope.workspace,
    this.confidence = 0.94,
    this.pinned = false,
    this.updatedLabel = 'Just now',
    this.tags = const [],
  });

  final String id;
  final String title;
  final String content;
  final AiMemoryScope scope;

  /// Extraction / recall confidence from `0.0` to `1.0`.
  final double confidence;
  final bool pinned;
  final String updatedLabel;
  final List<String> tags;

  AiMemoryEntry copyWith({
    String? id,
    String? title,
    String? content,
    AiMemoryScope? scope,
    double? confidence,
    bool? pinned,
    String? updatedLabel,
    List<String>? tags,
  }) {
    return AiMemoryEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      scope: scope ?? this.scope,
      confidence: confidence ?? this.confidence,
      pinned: pinned ?? this.pinned,
      updatedLabel: updatedLabel ?? this.updatedLabel,
      tags: tags ?? this.tags,
    );
  }
}

/// AI Long-Term Memory & Persona Knowledge Vault.
///
/// Displays structured neural memory capsules filterable by [AiMemoryScope],
/// complete with confidence telemetry micro-bars, violet-ringed pinning,
/// animated forget/delete transitions, and an inline Quick Inject Memory bar.
class AiMemoryVault extends StatefulWidget {
  const AiMemoryVault({
    super.key,
    required this.entries,
    this.onTogglePin,
    this.onDelete,
    this.onAddMemory,
    this.title = 'Neural Memory Vault',
    this.initialScope,
    this.emptyLabel = 'No memory capsules in this scope yet',
    this.injectHint = 'Inject a preference, rule, or persona fact...',
  });

  final List<AiMemoryEntry> entries;
  final ValueChanged<AiMemoryEntry>? onTogglePin;
  final ValueChanged<AiMemoryEntry>? onDelete;
  final ValueChanged<String>? onAddMemory;
  final String title;
  final AiMemoryScope? initialScope;
  final String emptyLabel;
  final String injectHint;

  @override
  State<AiMemoryVault> createState() => _AiMemoryVaultState();
}

class _AiMemoryVaultState extends State<AiMemoryVault> {
  AiMemoryScope? _selectedScope;
  final TextEditingController _injectController = TextEditingController();
  final FocusNode _injectFocus = FocusNode();

  final Set<String> _removingIds = <String>{};
  final Set<String> _locallyDeletedIds = <String>{};
  final Map<String, bool> _localPinOverrides = <String, bool>{};
  final List<AiMemoryEntry> _locallyInjected = <AiMemoryEntry>[];
  final Map<String, Timer> _removeTimers = <String, Timer>{};

  bool _injectFocused = false;
  bool _hasInjectText = false;
  int _localInjectSeq = 0;

  @override
  void initState() {
    super.initState();
    _selectedScope = widget.initialScope;
    _injectFocus.addListener(_handleFocusChange);
    _injectController.addListener(_handleTextChange);
  }

  @override
  void didUpdateWidget(covariant AiMemoryVault oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entries != widget.entries) {
      final liveIds = {for (final e in widget.entries) e.id};
      _removingIds.removeWhere((id) => !liveIds.contains(id));
      _locallyDeletedIds.removeWhere((id) => !liveIds.contains(id));
      for (final entry in widget.entries) {
        final prev = oldWidget.entries
            .where((e) => e.id == entry.id)
            .firstOrNull;
        if (prev != null && prev.pinned != entry.pinned) {
          _localPinOverrides.remove(entry.id);
        }
      }
    }
  }

  void _handleFocusChange() {
    if (!mounted) return;
    setState(() => _injectFocused = _injectFocus.hasFocus);
  }

  void _handleTextChange() {
    if (!mounted) return;
    final hasText = _injectController.text.trim().isNotEmpty;
    if (hasText != _hasInjectText) {
      setState(() => _hasInjectText = hasText);
    }
  }

  @override
  void dispose() {
    for (final timer in _removeTimers.values) {
      timer.cancel();
    }
    _removeTimers.clear();
    _injectFocus
      ..removeListener(_handleFocusChange)
      ..dispose();
    _injectController
      ..removeListener(_handleTextChange)
      ..dispose();
    super.dispose();
  }

  List<AiMemoryEntry> get _effectiveEntries {
    final result = <AiMemoryEntry>[];
    for (final entry in [..._locallyInjected, ...widget.entries]) {
      if (_locallyDeletedIds.contains(entry.id)) continue;
      final pinOverride = _localPinOverrides[entry.id];
      result.add(
        pinOverride != null ? entry.copyWith(pinned: pinOverride) : entry,
      );
    }
    // Pinned capsules float to the top while preserving relative order.
    final pinned = <AiMemoryEntry>[];
    final unpinned = <AiMemoryEntry>[];
    for (final item in result) {
      if (item.pinned) {
        pinned.add(item);
      } else {
        unpinned.add(item);
      }
    }
    return [...pinned, ...unpinned];
  }

  void _handleTogglePin(AiMemoryEntry entry) {
    final toggled = entry.copyWith(pinned: !entry.pinned);
    if (widget.onTogglePin != null) {
      widget.onTogglePin!(toggled);
    } else {
      setState(() {
        _localPinOverrides[entry.id] = toggled.pinned;
      });
    }
  }

  void _handleDelete(AiMemoryEntry entry) {
    if (_removingIds.contains(entry.id)) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _finalizeDelete(entry);
      return;
    }

    setState(() => _removingIds.add(entry.id));
    _removeTimers[entry.id]?.cancel();
    _removeTimers[entry.id] = Timer(const Duration(milliseconds: 220), () {
      _removeTimers.remove(entry.id);
      if (!mounted) return;
      _finalizeDelete(entry);
    });
  }

  void _finalizeDelete(AiMemoryEntry entry) {
    if (widget.onDelete != null) {
      setState(() => _removingIds.remove(entry.id));
      widget.onDelete!(entry);
    } else {
      setState(() {
        _removingIds.remove(entry.id);
        _locallyInjected.removeWhere((e) => e.id == entry.id);
        _locallyDeletedIds.add(entry.id);
      });
    }
  }

  void _handleInjectSubmit() {
    final raw = _injectController.text.trim();
    if (raw.isEmpty) return;

    _injectController.clear();
    if (widget.onAddMemory != null) {
      widget.onAddMemory!(raw);
    } else {
      final scope = _selectedScope ?? AiMemoryScope.workspace;
      final splitIndex = raw.indexOf(':');
      final title = splitIndex > 2 && splitIndex < 36
          ? raw.substring(0, splitIndex).trim()
          : (raw.length > 34 ? '${raw.substring(0, 34).trim()}...' : raw);
      final content = splitIndex > 2 && splitIndex < 36
          ? raw.substring(splitIndex + 1).trim()
          : raw;
      setState(() {
        _localInjectSeq++;
        _locallyInjected.insert(
          0,
          AiMemoryEntry(
            id: 'local_mem_$_localInjectSeq',
            title: title,
            content: content.isEmpty ? raw : content,
            scope: scope,
            confidence: 0.98,
            updatedLabel: 'Just now',
            tags: const ['injected'],
          ),
        );
      });
    }
  }

  Color _scopeAccent(AiMemoryScope scope, AiNeuralColors ai) {
    return switch (scope) {
      AiMemoryScope.global => ai.violet,
      AiMemoryScope.workspace => ai.cyan,
      AiMemoryScope.session => ai.emerald,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final allEntries = _effectiveEntries;
    final filtered = _selectedScope == null
        ? allEntries
        : allEntries.where((e) => e.scope == _selectedScope).toList();
    final pinnedCount = allEntries.where((e) => e.pinned).length;

    final surfaceBg = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.50 : 0.34,
    )!;
    final borderColor = Color.lerp(
      theme.border,
      ai.violet,
      theme.isDark ? 0.22 : 0.16,
    )!;

    return Container(
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: theme.borderRadiusLg,
        border: Border.all(color: borderColor),
        boxShadow: [
          ...theme.floatingShadow,
          BoxShadow(
            color: ai.violet.withValues(alpha: theme.isDark ? 0.08 : 0.05),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: theme.borderRadiusLg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Subtle luminous neural spectrum hairline along top edge
            Container(
              height: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    ai.cyan.withValues(alpha: theme.isDark ? 0.85 : 0.65),
                    ai.violet.withValues(alpha: theme.isDark ? 0.90 : 0.75),
                    ai.emerald.withValues(alpha: theme.isDark ? 0.80 : 0.60),
                  ],
                ),
              ),
            ),
            // Top Vault Header + Scope Filter Capsules
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 11),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      AiPrismOrb(
                        size: 20,
                        active: _injectFocused || pinnedCount > 0,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.foreground,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _VaultCountPill(
                        total: allEntries.length,
                        pinned: pinnedCount,
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _ScopeFilterCapsule(
                        label: 'All',
                        count: allEntries.length,
                        selected: _selectedScope == null,
                        accent: theme.primary,
                        onTap: () => setState(() => _selectedScope = null),
                      ),
                      for (final scope in AiMemoryScope.values)
                        _ScopeFilterCapsule(
                          label: scope.label,
                          count: allEntries
                              .where((e) => e.scope == scope)
                              .length,
                          selected: _selectedScope == scope,
                          accent: _scopeAccent(scope, ai),
                          onTap: () => setState(() => _selectedScope = scope),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              height: 1,
              color: theme.border.withValues(alpha: theme.isDark ? 0.8 : 0.9),
            ),
            // Memory Capsule List
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: filtered.isEmpty
                  ? _VaultEmptyState(
                      label: widget.emptyLabel,
                      scope: _selectedScope,
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < filtered.length; i++)
                          _AnimatedMemoryCapsuleSlot(
                            key: ValueKey(filtered[i].id),
                            removing: _removingIds.contains(filtered[i].id),
                            disableAnimations: disableAnimations,
                            isLast: i == filtered.length - 1,
                            child: _MemoryCapsuleCard(
                              entry: filtered[i],
                              scopeAccent:
                                  _scopeAccent(filtered[i].scope, ai),
                              onTogglePin: () => _handleTogglePin(filtered[i]),
                              onDelete: () => _handleDelete(filtered[i]),
                            ),
                          ),
                      ],
                    ),
            ),
            // Bottom Quick Inject Memory Bar
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: BoxDecoration(
                color: theme.surfaceElevated.withValues(
                  alpha: theme.isDark ? 0.55 : 0.72,
                ),
                border: Border(
                  top: BorderSide(
                    color:
                        theme.border.withValues(alpha: theme.isDark ? 0.8 : 0.9),
                  ),
                ),
              ),
              child: _QuickInjectBar(
                controller: _injectController,
                focusNode: _injectFocus,
                focused: _injectFocused,
                hasText: _hasInjectText,
                hintText: widget.injectHint,
                targetScope: _selectedScope ?? AiMemoryScope.workspace,
                scopeAccent: _scopeAccent(
                  _selectedScope ?? AiMemoryScope.workspace,
                  ai,
                ),
                onSubmit: _handleInjectSubmit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VaultCountPill extends StatelessWidget {
  const _VaultCountPill({
    required this.total,
    required this.pinned,
  });

  final int total;
  final int pinned;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: ai.violet.withValues(alpha: theme.isDark ? 0.14 : 0.09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: ai.violet.withValues(alpha: theme.isDark ? 0.36 : 0.26),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5.5,
            height: 5.5,
            decoration: BoxDecoration(
              color: ai.cyan,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: ai.cyan.withValues(alpha: 0.6),
                  blurRadius: 5,
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Text(
            pinned > 0 ? '$total · $pinned pinned' : '$total memories',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.foreground,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopeFilterCapsule extends StatefulWidget {
  const _ScopeFilterCapsule({
    required this.label,
    required this.count,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_ScopeFilterCapsule> createState() => _ScopeFilterCapsuleState();
}

class _ScopeFilterCapsuleState extends State<_ScopeFilterCapsule> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final bg = widget.selected
        ? widget.accent.withValues(alpha: theme.isDark ? 0.18 : 0.12)
        : _hovered
            ? theme.surfaceHover
            : theme.surfaceElevated.withValues(
                alpha: theme.isDark ? 0.65 : 0.85,
              );
    final border = widget.selected
        ? widget.accent.withValues(alpha: theme.isDark ? 0.62 : 0.48)
        : _hovered
            ? theme.borderStrong
            : theme.border;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 150),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
            boxShadow: widget.selected
                ? [
                    BoxShadow(
                      color: widget.accent.withValues(
                        alpha: theme.isDark ? 0.20 : 0.12,
                      ),
                      blurRadius: 10,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: widget.selected
                      ? widget.accent
                      : widget.accent.withValues(alpha: 0.65),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5.5),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.selected
                      ? theme.foreground
                      : theme.mutedForeground,
                  fontSize: 11.5,
                  fontWeight:
                      widget.selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '${widget.count}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.selected
                      ? widget.accent
                      : theme.mutedForeground.withValues(alpha: 0.78),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedMemoryCapsuleSlot extends StatelessWidget {
  const _AnimatedMemoryCapsuleSlot({
    super.key,
    required this.removing,
    required this.disableAnimations,
    required this.isLast,
    required this.child,
  });

  final bool removing;
  final bool disableAnimations;
  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 210);

    return AnimatedSize(
      duration: duration,
      curve: Curves.easeInOutCubic,
      alignment: Alignment.topCenter,
      child: removing
          ? const SizedBox.shrink()
          : AnimatedOpacity(
              duration: duration,
              opacity: removing ? 0.0 : 1.0,
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
                child: child,
              ),
            ),
    );
  }
}

class _MemoryCapsuleCard extends StatefulWidget {
  const _MemoryCapsuleCard({
    required this.entry,
    required this.scopeAccent,
    required this.onTogglePin,
    required this.onDelete,
  });

  final AiMemoryEntry entry;
  final Color scopeAccent;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  @override
  State<_MemoryCapsuleCard> createState() => _MemoryCapsuleCardState();
}

class _MemoryCapsuleCardState extends State<_MemoryCapsuleCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final pinned = widget.entry.pinned;
    final confidence = widget.entry.confidence.clamp(0.0, 1.0);
    final confidencePct = (confidence * 100).round();

    final cardBg = pinned
        ? Color.lerp(
            theme.surface,
            ai.violet,
            theme.isDark ? 0.09 : 0.045,
          )!
        : _hovered
            ? Color.lerp(
                theme.surface,
                widget.scopeAccent,
                theme.isDark ? 0.06 : 0.03,
              )!
            : theme.surface;

    final cardBorder = pinned
        ? ai.violet.withValues(alpha: theme.isDark ? 0.62 : 0.48)
        : _hovered
            ? widget.scopeAccent.withValues(alpha: theme.isDark ? 0.42 : 0.34)
            : theme.border;

    final confidenceColor = confidence >= 0.85
        ? ai.emerald
        : confidence >= 0.65
            ? theme.warning
            : theme.destructive;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 170),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.fromLTRB(11, 10, 10, 10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: theme.borderRadiusMd,
          border: Border.all(
            color: cardBorder,
            width: pinned ? 1.25 : 1.0,
          ),
          boxShadow: pinned
              ? [
                  BoxShadow(
                    color: ai.violet.withValues(
                      alpha: theme.isDark ? 0.22 : 0.12,
                    ),
                    blurRadius: 14,
                    spreadRadius: -2,
                  ),
                ]
              : const [],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Capsule Meta Header: scope dot & tag, timestamp, confidence, actions
            Row(
              children: [
                // Scope Tag Capsule
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.5,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: widget.scopeAccent.withValues(
                            alpha: theme.isDark ? 0.16 : 0.11,
                          ),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: widget.scopeAccent.withValues(
                              alpha: theme.isDark ? 0.38 : 0.28,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: widget.scopeAccent,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: widget.scopeAccent
                                        .withValues(alpha: 0.55),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4.5),
                            Flexible(
                              child: Text(
                                widget.entry.scope.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: widget.scopeAccent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          widget.entry.updatedLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.mutedForeground,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Confidence micro-bar + percentage
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 28,
                      height: 4,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(
                              color: theme.border.withValues(
                                alpha: theme.isDark ? 0.75 : 0.85,
                              ),
                            ),
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: confidence,
                              child: ColoredBox(color: confidenceColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$confidencePct%',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: confidenceColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 6),
                // Pin micro-action
                _CapsuleMicroButton(
                  tooltip: pinned ? 'Unpin memory' : 'Pin memory',
                  icon: pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                  active: pinned,
                  activeColor: ai.violet,
                  hoverColor: ai.violet,
                  onTap: widget.onTogglePin,
                ),
                const SizedBox(width: 3),
                // Forget/Delete micro-action
                _CapsuleMicroButton(
                  tooltip: 'Forget memory',
                  icon: Icons.delete_outline_rounded,
                  active: false,
                  activeColor: theme.destructive,
                  hoverColor: theme.destructive,
                  onTap: widget.onDelete,
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              widget.entry.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.foreground,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 3.5),
            Text(
              widget.entry.content,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.mutedForeground,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            if (widget.entry.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: [
                  for (final tag in widget.entry.tags)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.surfaceElevated,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: theme.border.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Text(
                        '#$tag',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.mutedForeground,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CapsuleMicroButton extends StatefulWidget {
  const _CapsuleMicroButton({
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.hoverColor,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool active;
  final Color activeColor;
  final Color hoverColor;
  final VoidCallback onTap;

  @override
  State<_CapsuleMicroButton> createState() => _CapsuleMicroButtonState();
}

class _CapsuleMicroButtonState extends State<_CapsuleMicroButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final bg = widget.active
        ? widget.activeColor.withValues(alpha: theme.isDark ? 0.22 : 0.14)
        : _hovered
            ? widget.hoverColor.withValues(alpha: theme.isDark ? 0.16 : 0.10)
            : theme.surface.withValues(alpha: 0.0);

    final border = widget.active
        ? widget.activeColor.withValues(alpha: theme.isDark ? 0.55 : 0.42)
        : _hovered
            ? widget.hoverColor.withValues(alpha: theme.isDark ? 0.35 : 0.25)
            : theme.border.withValues(alpha: 0.0);

    final iconColor = widget.active
        ? widget.activeColor
        : _hovered
            ? widget.hoverColor
            : theme.mutedForeground;

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 140),
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: border),
            ),
            child: Icon(widget.icon, size: 13.5, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _VaultEmptyState extends StatelessWidget {
  const _VaultEmptyState({
    required this.label,
    required this.scope,
  });

  final String label;
  final AiMemoryScope? scope;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: theme.isDark ? 0.5 : 0.75),
        borderRadius: theme.borderRadiusMd,
        border: Border.all(
          color: theme.border.withValues(alpha: 0.75),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            size: 20,
            color: ai.violet.withValues(alpha: 0.75),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.mutedForeground,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (scope != null) ...[
            const SizedBox(height: 3),
            Text(
              scope!.description,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.mutedForeground.withValues(alpha: 0.75),
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickInjectBar extends StatefulWidget {
  const _QuickInjectBar({
    required this.controller,
    required this.focusNode,
    required this.focused,
    required this.hasText,
    required this.hintText,
    required this.targetScope,
    required this.scopeAccent,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool focused;
  final bool hasText;
  final String hintText;
  final AiMemoryScope targetScope;
  final Color scopeAccent;
  final VoidCallback onSubmit;

  @override
  State<_QuickInjectBar> createState() => _QuickInjectBarState();
}

class _QuickInjectBarState extends State<_QuickInjectBar> {
  bool _btnHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final barBorder = widget.focused
        ? ai.cyan.withValues(alpha: theme.isDark ? 0.65 : 0.55)
        : theme.border;

    return AnimatedContainer(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 160),
      padding: const EdgeInsets.fromLTRB(10, 5, 5, 5),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: barBorder),
        boxShadow: widget.focused
            ? [
                BoxShadow(
                  color: ai.cyan.withValues(alpha: theme.isDark ? 0.16 : 0.10),
                  blurRadius: 12,
                ),
              ]
            : const [],
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: widget.scopeAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              onSubmitted: (_) => widget.onSubmit(),
              style: TextStyle(
                color: theme.foreground,
                fontSize: 12.5,
              ),
              cursorColor: ai.cyan,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
                hintText: widget.hintText,
                hintStyle: TextStyle(
                  color: theme.mutedForeground.withValues(alpha: 0.78),
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          MouseRegion(
            cursor: widget.hasText
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) => setState(() => _btnHovered = true),
            onExit: (_) => setState(() => _btnHovered = false),
            child: GestureDetector(
              onTap: widget.hasText ? widget.onSubmit : null,
              child: AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6.5,
                ),
                decoration: BoxDecoration(
                  gradient: widget.hasText
                      ? LinearGradient(
                          colors: [
                            ai.cyan,
                            ai.violet,
                          ],
                        )
                      : null,
                  color: widget.hasText
                      ? null
                      : theme.surfaceElevated,
                  borderRadius: theme.borderRadiusSm,
                  border: Border.all(
                    color: widget.hasText
                        ? ai.cyan.withValues(alpha: 0.0)
                        : theme.border,
                  ),
                  boxShadow: widget.hasText && _btnHovered
                      ? [
                          BoxShadow(
                            color: ai.cyan.withValues(alpha: 0.35),
                            blurRadius: 10,
                          ),
                        ]
                      : const [],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 13.5,
                      color: widget.hasText
                          ? Colors.white
                          : theme.mutedForeground,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'Inject',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: widget.hasText
                            ? Colors.white
                            : theme.mutedForeground,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
