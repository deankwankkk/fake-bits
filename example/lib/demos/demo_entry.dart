import 'package:flutter/material.dart';

/// Unified functional component taxonomy merging React Bits, Aceternity UI,
/// Foundation UI, AI, Infinite Canvas, Workflows, and Micro-Widgets.
enum DemoCategory {
  text('TEXT ANIMATIONS'),
  cards('CARDS & 3D'),
  micro('MICRO INTERACTIONS'),
  cursors('ANIMATIONS & CURSORS'),
  backgrounds('BACKGROUNDS & SHADERS'),
  ai('AI COMPONENTS'),
  canvas('INFINITE CANVAS'),
  workflow('WORKFLOWS'),
  widgets('MICRO WIDGETS'),
  foundation('FOUNDATION CORE'),
  overlays('OVERLAYS & DATA');

  const DemoCategory(this.label);
  final String label;
}

class DemoPropDoc {
  const DemoPropDoc(this.name, this.type, this.defaultValue, this.description);

  final String name;
  final String type;
  final String defaultValue;
  final String description;
}

enum DemoControlKind { slider, toggle, select, color }

/// Declarative live Customize control rendered beneath the Docs preview stage
/// (inspired by reactbits.dev's interactive Customize panel).
class DemoControl {
  const DemoControl._({
    required this.key,
    required this.label,
    required this.kind,
    required this.defaultValue,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.unit = '',
    this.decimals = 2,
    this.options = const [],
    this.swatches = const [],
  });

  const DemoControl.slider({
    required String key,
    required String label,
    required double defaultValue,
    required double min,
    required double max,
    int? divisions,
    String unit = '',
    int decimals = 1,
  }) : this._(
          key: key,
          label: label,
          kind: DemoControlKind.slider,
          defaultValue: defaultValue,
          min: min,
          max: max,
          divisions: divisions,
          unit: unit,
          decimals: decimals,
        );

  const DemoControl.toggle({
    required String key,
    required String label,
    required bool defaultValue,
  }) : this._(
          key: key,
          label: label,
          kind: DemoControlKind.toggle,
          defaultValue: defaultValue,
        );

  const DemoControl.select({
    required String key,
    required String label,
    required String defaultValue,
    required List<String> options,
  }) : this._(
          key: key,
          label: label,
          kind: DemoControlKind.select,
          defaultValue: defaultValue,
          options: options,
        );

  const DemoControl.color({
    required String key,
    required String label,
    required Color defaultValue,
    List<Color> swatches = const [
      Color(0xFFFFFFFF),
      Color(0xFF06B6D4),
      Color(0xFF3B82F6),
      Color(0xFF8B5CF6),
      Color(0xFF10B981),
      Color(0xFFF59E0B),
      Color(0xFFEF4444),
      Color(0xFFEC4899),
    ],
  }) : this._(
          key: key,
          label: label,
          kind: DemoControlKind.color,
          defaultValue: defaultValue,
          swatches: swatches,
        );

  final String key;
  final String label;
  final DemoControlKind kind;
  final dynamic defaultValue;
  final double min;
  final double max;
  final int? divisions;
  final String unit;
  final int decimals;
  final List<String> options;
  final List<Color> swatches;
}

class DemoSpec {
  const DemoSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.category,
    this.builder,
    this.liveBuilder,
    this.code = '',
    this.codeBuilder,
    this.controls = const [],
    this.fullBleed = false,
    this.darkStage = false,
    this.stageHeight = 460,
    this.props = const [],
  }) : assert(
          builder != null || liveBuilder != null,
          'DemoSpec requires either builder or liveBuilder',
        );

  final String id;
  final String title;
  final String subtitle;
  final String badge;
  final DemoCategory category;
  final Widget Function(BuildContext context, int replaySeed)? builder;
  final Widget Function(
    BuildContext context,
    Map<String, dynamic> params,
    int replaySeed,
  )? liveBuilder;
  final String code;
  final String Function(Map<String, dynamic> params)? codeBuilder;
  final List<DemoControl> controls;
  final bool fullBleed;
  final bool darkStage;
  final double stageHeight;
  final List<DemoPropDoc> props;

  Map<String, dynamic> initialParams() {
    return {
      for (final c in controls) c.key: c.defaultValue,
    };
  }

  Widget buildStage(
    BuildContext context,
    Map<String, dynamic> params,
    int replaySeed,
  ) {
    if (liveBuilder != null) {
      return liveBuilder!(context, params, replaySeed);
    }
    return builder!(context, replaySeed);
  }

  String resolveCode(Map<String, dynamic> params) {
    if (codeBuilder != null) {
      return codeBuilder!(params);
    }
    return code;
  }
}

/// Allows interactive stage widgets (e.g., SloshGauge drag/presets) to sync
/// state changes back into the live Customize panel bidirectionally.
class DemoParamScope extends InheritedWidget {
  const DemoParamScope({
    super.key,
    required this.onUpdateParam,
    required super.child,
  });

  final void Function(String key, dynamic value) onUpdateParam;

  static void Function(String key, dynamic value)? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<DemoParamScope>()
        ?.onUpdateParam;
  }

  @override
  bool updateShouldNotify(DemoParamScope oldWidget) =>
      onUpdateParam != oldWidget.onUpdateParam;
}
