import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Descriptor for a bindable `{{key}}` variable inside [AiPromptTemplateLab].
@immutable
class AiPromptVariable {
  const AiPromptVariable({
    required this.key,
    required this.label,
    required this.value,
    this.presets = const [],
    this.accentColor,
  });

  final String key;
  final String label;
  final String value;
  final List<String> presets;
  final Color? accentColor;

  AiPromptVariable copyWith({
    String? key,
    String? label,
    String? value,
    List<String>? presets,
    Color? accentColor,
  }) {
    return AiPromptVariable(
      key: key ?? this.key,
      label: label ?? this.label,
      value: value ?? this.value,
      presets: presets ?? this.presets,
      accentColor: accentColor ?? this.accentColor,
    );
  }
}

/// Interactive `{{variable}}` inline capsule prompt builder & live compiler.
///
/// Parses [template] on the fly into rich prose with glowing interactive
/// `{{variable}}` capsules directly inline. Clicking any capsule opens a
/// Preset Switcher & Custom Value Bar immediately beneath the prompt card,
/// while the bottom telemetry strip tracks live token estimates, variable
/// completeness, clipboard copying, and execution.
class AiPromptTemplateLab extends StatefulWidget {
  const AiPromptTemplateLab({
    super.key,
    this.title = 'Prompt Variable Lab',
    required this.template,
    required this.variables,
    this.onVariableChanged,
    this.onRunPrompt,
    this.runLabel = 'Run Prompt',
    this.showCompiledPreview = true,
  });

  final String title;
  final String template;
  final List<AiPromptVariable> variables;
  final void Function(String key, String value)? onVariableChanged;
  final ValueChanged<String>? onRunPrompt;
  final String runLabel;
  final bool showCompiledPreview;

  @override
  State<AiPromptTemplateLab> createState() => _AiPromptTemplateLabState();
}

class _AiPromptTemplateLabState extends State<AiPromptTemplateLab> {
  static final RegExp _tokenRegex = RegExp(r'\{\{\s*([a-zA-Z0-9_.-]+)\s*\}\}');

  final Map<String, String> _localValues = <String, String>{};
  final TextEditingController _customController = TextEditingController();
  final FocusNode _customFocus = FocusNode();

  String? _activeKey;
  bool _copied = false;
  Timer? _copiedTimer;
  bool _syncingCustomField = false;

  @override
  void initState() {
    super.initState();
    _seedValuesFromWidget();
    _customController.addListener(_onCustomTextChanged);
  }

  @override
  void didUpdateWidget(covariant AiPromptTemplateLab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.variables != widget.variables) {
      for (final variable in widget.variables) {
        final oldVar = oldWidget.variables
            .where((v) => v.key == variable.key)
            .firstOrNull;
        if (oldVar == null || oldVar.value != variable.value) {
          _localValues[variable.key] = variable.value;
        }
      }
      if (_activeKey != null) {
        final active = _findVariable(_activeKey!);
        if (active == null) {
          _activeKey = null;
        } else {
          _syncCustomField(_valueFor(active.key));
        }
      }
    }
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    _customController
      ..removeListener(_onCustomTextChanged)
      ..dispose();
    _customFocus.dispose();
    super.dispose();
  }

  void _seedValuesFromWidget() {
    for (final v in widget.variables) {
      _localValues[v.key] = v.value;
    }
  }

  AiPromptVariable? _findVariable(String key) {
    for (final v in widget.variables) {
      if (v.key == key) return v;
    }
    return null;
  }

  String _valueFor(String key) {
    if (_localValues.containsKey(key)) return _localValues[key]!;
    return _findVariable(key)?.value ?? '';
  }

  void _selectVariable(String key) {
    setState(() {
      if (_activeKey == key) {
        _activeKey = null;
      } else {
        _activeKey = key;
        _syncCustomField(_valueFor(key));
      }
    });
  }

  void _stepActiveVariable(int delta) {
    if (widget.variables.isEmpty) return;
    final currentIdx = widget.variables.indexWhere((v) => v.key == _activeKey);
    final nextIdx = currentIdx < 0
        ? 0
        : (currentIdx + delta) % widget.variables.length;
    final resolvedIdx = nextIdx < 0 ? nextIdx + widget.variables.length : nextIdx;
    final nextKey = widget.variables[resolvedIdx].key;
    setState(() {
      _activeKey = nextKey;
      _syncCustomField(_valueFor(nextKey));
    });
  }

  void _syncCustomField(String value) {
    if (_customController.text == value) return;
    _syncingCustomField = true;
    _customController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _syncingCustomField = false;
  }

  void _onCustomTextChanged() {
    if (_syncingCustomField || _activeKey == null) return;
    _updateVariableValue(_activeKey!, _customController.text, syncField: false);
  }

  void _updateVariableValue(
    String key,
    String value, {
    bool syncField = true,
  }) {
    setState(() {
      _localValues[key] = value;
    });
    if (syncField && _activeKey == key) {
      _syncCustomField(value);
    }
    widget.onVariableChanged?.call(key, value);
  }

  String _compileTemplate() {
    return widget.template.replaceAllMapped(_tokenRegex, (match) {
      final key = match.group(1)!;
      final value = _valueFor(key).trim();
      return value.isEmpty ? '{{$key}}' : value;
    });
  }

  int _estimateTokens(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return math.max(1, (trimmed.length / 3.8).ceil());
  }

  Color _accentForVariable(
    AiPromptVariable variable,
    int index,
    BitsThemeData theme,
    AiNeuralColors ai,
  ) {
    if (variable.accentColor != null) return variable.accentColor!;
    final palette = <Color>[
      ai.cyan,
      ai.violet,
      ai.emerald,
      theme.warning,
      theme.info,
    ];
    return palette[index % palette.length];
  }

  Future<void> _copyCompiled(String compiled) async {
    await Clipboard.setData(ClipboardData(text: compiled));
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() => _copied = false);
    });
  }

  List<InlineSpan> _buildInteractiveSpans(
    BitsThemeData theme,
    AiNeuralColors ai,
  ) {
    final spans = <InlineSpan>[];
    final template = widget.template;
    var cursor = 0;

    for (final match in _tokenRegex.allMatches(template)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(
            text: template.substring(cursor, match.start),
            style: TextStyle(
              color: theme.foreground,
              fontSize: 14,
              height: 1.75,
              fontWeight: FontWeight.w400,
            ),
          ),
        );
      }

      final key = match.group(1)!;
      final idx = widget.variables.indexWhere((v) => v.key == key);
      final variable = idx >= 0
          ? widget.variables[idx]
          : AiPromptVariable(key: key, label: key, value: '');
      final accent = _accentForVariable(
        variable,
        idx >= 0 ? idx : spans.length,
        theme,
        ai,
      );
      final value = _valueFor(key);

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            child: _InlineVariableCapsule(
              variableKey: key,
              value: value,
              accent: accent,
              selected: _activeKey == key,
              onTap: () => _selectVariable(key),
            ),
          ),
        ),
      );

      cursor = match.end;
    }

    if (cursor < template.length) {
      spans.add(
        TextSpan(
          text: template.substring(cursor),
          style: TextStyle(
            color: theme.foreground,
            fontSize: 14,
            height: 1.75,
            fontWeight: FontWeight.w400,
          ),
        ),
      );
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final compiled = _compileTemplate();
    final estimatedTokens = _estimateTokens(compiled);
    final totalVars = widget.variables.length;
    final boundVars = widget.variables
        .where((v) => _valueFor(v.key).trim().isNotEmpty)
        .length;
    final fillRatio = totalVars == 0 ? 1.0 : (boundVars / totalVars);
    final allBound = totalVars > 0 && boundVars == totalVars;

    final activeIndex = _activeKey == null
        ? -1
        : widget.variables.indexWhere((v) => v.key == _activeKey);
    final activeVariable =
        activeIndex >= 0 ? widget.variables[activeIndex] : null;
    final activeAccent = activeVariable == null
        ? ai.cyan
        : _accentForVariable(activeVariable, activeIndex, theme, ai);

    final shellBg = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.50 : 0.34,
    )!;
    final shellBorder = Color.lerp(
      theme.border,
      activeVariable != null ? activeAccent : ai.cyan,
      theme.isDark ? 0.28 : 0.20,
    )!;

    return Container(
      decoration: BoxDecoration(
        color: shellBg,
        borderRadius: theme.borderRadiusLg,
        border: Border.all(color: shellBorder),
        boxShadow: [
          ...theme.floatingShadow,
          BoxShadow(
            color: ai.cyan.withValues(alpha: theme.isDark ? 0.08 : 0.05),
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
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(
                children: [
                  AiPrismOrb(
                    size: 19,
                    active: activeVariable != null,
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.surfaceElevated,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: theme.border),
                    ),
                    child: Text(
                      'Click any {{var}}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.mutedForeground,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Interactive Prose Card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: theme.borderRadiusMd,
                  border: Border.all(
                    color: activeVariable != null
                        ? activeAccent.withValues(
                            alpha: theme.isDark ? 0.45 : 0.35,
                          )
                        : theme.border,
                  ),
                ),
                child: Text.rich(
                  TextSpan(
                    children: _buildInteractiveSpans(theme, ai),
                  ),
                ),
              ),
            ),
            // Preset Switcher & Custom Value Bar (slides open below prompt card)
            AnimatedSize(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: activeVariable == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 0),
                      child: _VariableEditorDrawer(
                        variable: activeVariable,
                        currentValue: _valueFor(activeVariable.key),
                        accent: activeAccent,
                        controller: _customController,
                        focusNode: _customFocus,
                        canCycle: widget.variables.length > 1,
                        onSelectPreset: (preset) =>
                            _updateVariableValue(activeVariable.key, preset),
                        onPrev: () => _stepActiveVariable(-1),
                        onNext: () => _stepActiveVariable(1),
                        onClose: () => setState(() => _activeKey = null),
                      ),
                    ),
            ),
            // Compiled Output Preview Strip
            if (widget.showCompiledPreview) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(11, 8, 11, 9),
                  decoration: BoxDecoration(
                    color: theme.surfaceElevated.withValues(
                      alpha: theme.isDark ? 0.65 : 0.85,
                    ),
                    borderRadius: theme.borderRadiusSm,
                    border: Border.all(
                      color: theme.border.withValues(alpha: 0.85),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.terminal_rounded,
                            size: 12,
                            color: ai.emerald,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'COMPILED OUTPUT',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.mutedForeground,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        compiled,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.foreground.withValues(alpha: 0.88),
                          fontSize: 11.5,
                          height: 1.45,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            // Telemetry & Actions Footer Strip
            Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
              decoration: BoxDecoration(
                color: theme.surfaceElevated.withValues(
                  alpha: theme.isDark ? 0.55 : 0.70,
                ),
                border: Border(
                  top: BorderSide(
                    color: theme.border.withValues(alpha: 0.85),
                  ),
                ),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Telemetry cluster: completeness ring + token estimate
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _CompletenessPill(
                        bound: boundVars,
                        total: totalVars,
                        ratio: fillRatio,
                        complete: allBound,
                      ),
                      _TokenEstimatePill(tokens: estimatedTokens),
                    ],
                  ),
                  // Action cluster: Copy Compiled + Run Prompt
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _CopyCompiledButton(
                        copied: _copied,
                        onTap: () => _copyCompiled(compiled),
                      ),
                      _RunPromptButton(
                        label: widget.runLabel,
                        enabled: widget.onRunPrompt != null || compiled.isNotEmpty,
                        onTap: () => widget.onRunPrompt?.call(compiled),
                      ),
                    ],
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

class _InlineVariableCapsule extends StatefulWidget {
  const _InlineVariableCapsule({
    required this.variableKey,
    required this.value,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String variableKey;
  final String value;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_InlineVariableCapsule> createState() => _InlineVariableCapsuleState();
}

class _InlineVariableCapsuleState extends State<_InlineVariableCapsule> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final isEmpty = widget.value.trim().isEmpty;
    final tint = isEmpty ? theme.warning : widget.accent;

    final bg = widget.selected
        ? tint.withValues(alpha: theme.isDark ? 0.26 : 0.18)
        : _hovered
            ? tint.withValues(alpha: theme.isDark ? 0.20 : 0.14)
            : tint.withValues(alpha: theme.isDark ? 0.13 : 0.09);

    final border = widget.selected
        ? tint.withValues(alpha: theme.isDark ? 0.90 : 0.78)
        : _hovered
            ? tint.withValues(alpha: theme.isDark ? 0.62 : 0.50)
            : tint.withValues(alpha: theme.isDark ? 0.36 : 0.28);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 145),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 2.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: border,
              width: widget.selected ? 1.3 : 1.0,
            ),
            boxShadow: widget.selected || _hovered
                ? [
                    BoxShadow(
                      color: tint.withValues(
                        alpha: widget.selected
                            ? (theme.isDark ? 0.30 : 0.20)
                            : (theme.isDark ? 0.16 : 0.10),
                      ),
                      blurRadius: widget.selected ? 12 : 7,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${widget.variableKey}:',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tint.withValues(alpha: theme.isDark ? 0.85 : 0.90),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  isEmpty ? 'unset' : widget.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isEmpty ? theme.warning : theme.foreground,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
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

class _VariableEditorDrawer extends StatelessWidget {
  const _VariableEditorDrawer({
    required this.variable,
    required this.currentValue,
    required this.accent,
    required this.controller,
    required this.focusNode,
    required this.canCycle,
    required this.onSelectPreset,
    required this.onPrev,
    required this.onNext,
    required this.onClose,
  });

  final AiPromptVariable variable;
  final String currentValue;
  final Color accent;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool canCycle;
  final ValueChanged<String> onSelectPreset;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
      decoration: BoxDecoration(
        color: Color.lerp(
          theme.surface,
          accent,
          theme.isDark ? 0.08 : 0.04,
        ),
        borderRadius: theme.borderRadiusMd,
        border: Border.all(
          color: accent.withValues(alpha: theme.isDark ? 0.48 : 0.36),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.6),
                      blurRadius: 5,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        variable.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '{{${variable.key}}}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accent,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              if (canCycle) ...[
                _MiniIconBtn(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Previous variable',
                  onTap: onPrev,
                ),
                const SizedBox(width: 2),
                _MiniIconBtn(
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Next variable',
                  onTap: onNext,
                ),
                const SizedBox(width: 2),
              ],
              _MiniIconBtn(
                icon: Icons.close_rounded,
                tooltip: 'Close variable editor',
                onTap: onClose,
              ),
            ],
          ),
          if (variable.presets.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final preset in variable.presets)
                  _PresetChip(
                    label: preset,
                    selected: currentValue == preset,
                    accent: accent,
                    onTap: () => onSelectPreset(preset),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: theme.borderRadiusSm,
              border: Border.all(
                color: accent.withValues(alpha: theme.isDark ? 0.36 : 0.28),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.edit_rounded,
                  size: 13,
                  color: accent,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    style: TextStyle(
                      color: theme.foreground,
                      fontSize: 12.5,
                    ),
                    cursorColor: accent,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 7),
                      hintText: 'Type custom value for ${variable.label}...',
                      hintStyle: TextStyle(
                        color: theme.mutedForeground.withValues(alpha: 0.78),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatefulWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_PresetChip> createState() => _PresetChipState();
}

class _PresetChipState extends State<_PresetChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final bg = widget.selected
        ? widget.accent.withValues(alpha: theme.isDark ? 0.24 : 0.15)
        : _hovered
            ? theme.surfaceHover
            : theme.surface;

    final border = widget.selected
        ? widget.accent.withValues(alpha: theme.isDark ? 0.72 : 0.56)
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
              : const Duration(milliseconds: 135),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.selected) ...[
                Icon(Icons.check_rounded, size: 12, color: widget.accent),
                const SizedBox(width: 4),
              ],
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
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniIconBtn extends StatefulWidget {
  const _MiniIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_MiniIconBtn> createState() => _MiniIconBtnState();
}

class _MiniIconBtnState extends State<_MiniIconBtn> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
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
                : const Duration(milliseconds: 120),
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hovered
                  ? theme.surfaceHover
                  : theme.surface.withValues(alpha: 0.0),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(
              widget.icon,
              size: 14,
              color: _hovered ? theme.foreground : theme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletenessPill extends StatelessWidget {
  const _CompletenessPill({
    required this.bound,
    required this.total,
    required this.ratio,
    required this.complete,
  });

  final int bound;
  final int total;
  final double ratio;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final ringColor = complete ? ai.emerald : theme.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 4.5),
      decoration: BoxDecoration(
        color: ringColor.withValues(alpha: theme.isDark ? 0.13 : 0.09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: ringColor.withValues(alpha: theme.isDark ? 0.36 : 0.26),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CustomPaint(
              painter: _RadialRingPainter(
                progress: ratio,
                trackColor: theme.border,
                activeColor: ringColor,
                strokeWidth: 2.2,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$bound/$total bound',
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

class _TokenEstimatePill extends StatelessWidget {
  const _TokenEstimatePill({required this.tokens});

  final int tokens;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, size: 12.5, color: ai.cyan),
          const SizedBox(width: 3.5),
          Text(
            '~$tokens tok',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.mutedForeground,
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

class _CopyCompiledButton extends StatefulWidget {
  const _CopyCompiledButton({
    required this.copied,
    required this.onTap,
  });

  final bool copied;
  final VoidCallback onTap;

  @override
  State<_CopyCompiledButton> createState() => _CopyCompiledButtonState();
}

class _CopyCompiledButtonState extends State<_CopyCompiledButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final bg = widget.copied
        ? ai.emerald.withValues(alpha: theme.isDark ? 0.20 : 0.14)
        : _hovered
            ? theme.surfaceHover
            : theme.surface;

    final border = widget.copied
        ? ai.emerald.withValues(alpha: theme.isDark ? 0.65 : 0.50)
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.copied ? Icons.check_rounded : Icons.copy_rounded,
                size: 13,
                color: widget.copied ? ai.emerald : theme.mutedForeground,
              ),
              const SizedBox(width: 5),
              Text(
                widget.copied ? 'Copied ✓' : 'Copy Compiled',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.copied ? ai.emerald : theme.foreground,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RunPromptButton extends StatefulWidget {
  const _RunPromptButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_RunPromptButton> createState() => _RunPromptButtonState();
}

class _RunPromptButtonState extends State<_RunPromptButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                ai.cyan,
                ai.violet,
              ],
            ),
            borderRadius: theme.borderRadiusSm,
            boxShadow: [
              BoxShadow(
                color: ai.violet.withValues(
                  alpha: _hovered
                      ? (theme.isDark ? 0.45 : 0.34)
                      : (theme.isDark ? 0.25 : 0.18),
                ),
                blurRadius: _hovered ? 14 : 9,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 13.5,
                color: Colors.white,
              ),
              const SizedBox(width: 5),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadialRingPainter extends CustomPainter {
  const _RadialRingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color activeColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..isAntiAlias = true,
    );

    if (progress <= 0) return;
    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.strokeWidth != strokeWidth;
}
