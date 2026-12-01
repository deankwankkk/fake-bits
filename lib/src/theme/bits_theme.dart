import 'package:flutter/material.dart';

/// Supported UI locales for [BitsThemeData] built-in strings.
enum BitsLocale {
  en('EN', 'English'),
  zh('中文', '简体中文');

  const BitsLocale(this.shortLabel, this.label);
  final String shortLabel;
  final String label;
}

/// Built-in bilingual UI copy for Flutter Bits library primitives (calendar,
/// pagination, search, command palette, copy actions, etc.).
@immutable
class BitsStrings {
  const BitsStrings({
    required this.monthNames,
    required this.monthShortNames,
    required this.weekdays,
    required this.today,
    required this.clear,
    required this.previousYear,
    required this.nextYear,
    required this.previousMonth,
    required this.nextMonth,
    required this.previousDecade,
    required this.nextDecade,
    required this.search,
    required this.noResults,
    required this.copy,
    required this.copied,
    required this.close,
    required this.goTo,
    required this.page,
  });

  factory BitsStrings.en() => const BitsStrings(
        monthNames: [
          'January', 'February', 'March', 'April', 'May', 'June',
          'July', 'August', 'September', 'October', 'November', 'December',
        ],
        monthShortNames: [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
        ],
        weekdays: ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'],
        today: 'Today',
        clear: 'Clear',
        previousYear: 'Previous year',
        nextYear: 'Next year',
        previousMonth: 'Previous month',
        nextMonth: 'Next month',
        previousDecade: 'Previous 12 years',
        nextDecade: 'Next 12 years',
        search: 'Search...',
        noResults: 'No results found',
        copy: 'Copy',
        copied: 'Copied',
        close: 'Close',
        goTo: 'Go to',
        page: 'page',
      );

  factory BitsStrings.zh() => const BitsStrings(
        monthNames: [
          '1月', '2月', '3月', '4月', '5月', '6月',
          '7月', '8月', '9月', '10月', '11月', '12月',
        ],
        monthShortNames: [
          '1月', '2月', '3月', '4月', '5月', '6月',
          '7月', '8月', '9月', '10月', '11月', '12月',
        ],
        weekdays: ['日', '一', '二', '三', '四', '五', '六'],
        today: '今天',
        clear: '清除',
        previousYear: '上一年',
        nextYear: '下一年',
        previousMonth: '上一月',
        nextMonth: '下一月',
        previousDecade: '前 12 年',
        nextDecade: '后 12 年',
        search: '搜索...',
        noResults: '未找到匹配结果',
        copy: '复制',
        copied: '已复制',
        close: '关闭',
        goTo: '跳至',
        page: '页',
      );

  static BitsStrings forLocale(BitsLocale locale) =>
      locale == BitsLocale.zh ? BitsStrings.zh() : BitsStrings.en();

  final List<String> monthNames;
  final List<String> monthShortNames;
  final List<String> weekdays;
  final String today;
  final String clear;
  final String previousYear;
  final String nextYear;
  final String previousMonth;
  final String nextMonth;
  final String previousDecade;
  final String nextDecade;
  final String search;
  final String noResults;
  final String copy;
  final String copied;
  final String close;
  final String goTo;
  final String page;
}

/// Five curated, distinct design-system aesthetics for [BitsThemeData].
enum BitsColorPreset {
  /// Apple macOS / Liquid Glass: serene warm-cool neutral hierarchy, generous
  /// soft radii, whisper-thin specular highlights, and restrained system blue.
  appleGlass('Apple Glass'),

  /// Linear / Raycast: deep carbon obsidian, razor-fine steel borders,
  /// studio top-edge sheen, and muted Linear indigo-slate accent.
  linear('Linear'),

  /// Swiss Editorial / Notion Paper: archival warm off-white paper, deep ink,
  /// airy spacing, and quiet editorial typography.
  swissPaper('Swiss Paper'),

  /// Teenage Engineering / Braun Industrial: matte anodized aluminum or carbon,
  /// crisp small geometric radii, and high-contrast Signal Orange (#FF4D00).
  industrial('Industrial'),

  /// Vercel / Stripe Crisp Contrast: pure monochrome ink & ivory with sharp
  /// structural hairlines and surgical contrast.
  vercel('Vercel');

  const BitsColorPreset(this.label);
  final String label;
}

/// Unified design tokens for the Flutter Bits Foundation UI & Motion system.
@immutable
class BitsThemeData {
  const BitsThemeData({
    required this.preset,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceHover,
    required this.border,
    required this.borderStrong,
    required this.foreground,
    required this.mutedForeground,
    required this.primary,
    required this.primaryForeground,
    required this.secondary,
    required this.secondaryForeground,
    required this.accent,
    required this.destructive,
    required this.destructiveForeground,
    required this.success,
    required this.warning,
    required this.info,
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
    this.locale = BitsLocale.en,
  });

  factory BitsThemeData.fromPreset(
    BitsColorPreset preset, {
    required Brightness brightness,
    BitsLocale locale = BitsLocale.en,
  }) {
    final isDark = brightness == Brightness.dark;
    final base = switch (preset) {
      BitsColorPreset.appleGlass =>
        isDark ? BitsThemeData._appleDark() : BitsThemeData._appleLight(),
      BitsColorPreset.linear =>
        isDark ? BitsThemeData._linearDark() : BitsThemeData._linearLight(),
      BitsColorPreset.swissPaper =>
        isDark ? BitsThemeData._swissDark() : BitsThemeData._swissLight(),
      BitsColorPreset.industrial =>
        isDark ? BitsThemeData._industrialDark() : BitsThemeData._industrialLight(),
      BitsColorPreset.vercel =>
        isDark ? BitsThemeData._vercelDark() : BitsThemeData._vercelLight(),
    };
    return locale == BitsLocale.en ? base : base.copyWith(locale: locale);
  }

  factory BitsThemeData.dark({
    BitsColorPreset preset = BitsColorPreset.linear,
    Color? primary,
    BitsLocale locale = BitsLocale.en,
  }) {
    final base = BitsThemeData.fromPreset(
      preset,
      brightness: Brightness.dark,
      locale: locale,
    );
    if (primary == null) return base;
    return base.copyWith(primary: primary);
  }

  factory BitsThemeData.light({
    BitsColorPreset preset = BitsColorPreset.appleGlass,
    Color? primary,
    BitsLocale locale = BitsLocale.en,
  }) {
    final base = BitsThemeData.fromPreset(
      preset,
      brightness: Brightness.light,
      locale: locale,
    );
    if (primary == null) return base;
    return base.copyWith(primary: primary);
  }

  // 1. Apple macOS / Liquid Glass
  factory BitsThemeData._appleDark() => const BitsThemeData(
        preset: BitsColorPreset.appleGlass,
        brightness: Brightness.dark,
        background: Color(0xFF141416),
        surface: Color(0xFF1C1C1F),
        surfaceElevated: Color(0xFF252529),
        surfaceHover: Color(0xFF2C2C31),
        border: Color(0xFF2E2E34),
        borderStrong: Color(0xFF42424A),
        foreground: Color(0xFFF5F5F7),
        mutedForeground: Color(0xFF98989F),
        primary: Color(0xFF0A84FF),
        primaryForeground: Color(0xFFFFFFFF),
        secondary: Color(0xFF26262A),
        secondaryForeground: Color(0xFFECECEF),
        accent: Color(0xFF64D2FF),
        destructive: Color(0xFFFF453A),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF30D158),
        warning: Color(0xFFFF9F0A),
        info: Color(0xFF0A84FF),
        radiusSm: 10.0,
        radiusMd: 14.0,
        radiusLg: 20.0,
      );

  factory BitsThemeData._appleLight() => const BitsThemeData(
        preset: BitsColorPreset.appleGlass,
        brightness: Brightness.light,
        background: Color(0xFFF5F5F7),
        surface: Color(0xFFFFFFFF),
        surfaceElevated: Color(0xFFFBFBFD),
        surfaceHover: Color(0xFFEFEFF2),
        border: Color(0xFFE3E3E8),
        borderStrong: Color(0xFFC7C7CC),
        foreground: Color(0xFF1D1D1F),
        mutedForeground: Color(0xFF6E6E73),
        primary: Color(0xFF0071E3),
        primaryForeground: Color(0xFFFFFFFF),
        secondary: Color(0xFFEFEFF2),
        secondaryForeground: Color(0xFF1D1D1F),
        accent: Color(0xFF0071E3),
        destructive: Color(0xFFD70015),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF248A3D),
        warning: Color(0xFFB25000),
        info: Color(0xFF0071E3),
        radiusSm: 10.0,
        radiusMd: 14.0,
        radiusLg: 20.0,
      );

  // 2. Linear / Raycast Precision
  factory BitsThemeData._linearDark() => const BitsThemeData(
        preset: BitsColorPreset.linear,
        brightness: Brightness.dark,
        background: Color(0xFF08090A),
        surface: Color(0xFF0F1012),
        surfaceElevated: Color(0xFF16171B),
        surfaceHover: Color(0xFF1D1F25),
        border: Color(0xFF22242A),
        borderStrong: Color(0xFF333640),
        foreground: Color(0xFFF7F8F8),
        mutedForeground: Color(0xFF8A8F98),
        primary: Color(0xFF5E6AD2),
        primaryForeground: Color(0xFFFFFFFF),
        secondary: Color(0xFF16171B),
        secondaryForeground: Color(0xFFD0D6E0),
        accent: Color(0xFF828FFF),
        destructive: Color(0xFFE5484D),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF46A758),
        warning: Color(0xFFE5A00D),
        info: Color(0xFF5E6AD2),
        radiusSm: 7.0,
        radiusMd: 10.0,
        radiusLg: 14.0,
      );

  factory BitsThemeData._linearLight() => const BitsThemeData(
        preset: BitsColorPreset.linear,
        brightness: Brightness.light,
        background: Color(0xFFF9F9FB),
        surface: Color(0xFFFFFFFF),
        surfaceElevated: Color(0xFFF3F4F6),
        surfaceHover: Color(0xFFECEEF2),
        border: Color(0xFFE5E7EB),
        borderStrong: Color(0xFFD1D5DB),
        foreground: Color(0xFF111318),
        mutedForeground: Color(0xFF6B7280),
        primary: Color(0xFF4F5BD5),
        primaryForeground: Color(0xFFFFFFFF),
        secondary: Color(0xFFF3F4F6),
        secondaryForeground: Color(0xFF1F232B),
        accent: Color(0xFF4F5BD5),
        destructive: Color(0xFFDC2626),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF16A34A),
        warning: Color(0xFFD97706),
        info: Color(0xFF4F5BD5),
        radiusSm: 7.0,
        radiusMd: 10.0,
        radiusLg: 14.0,
      );

  // 3. Swiss Editorial / Notion Paper
  factory BitsThemeData._swissDark() => const BitsThemeData(
        preset: BitsColorPreset.swissPaper,
        brightness: Brightness.dark,
        background: Color(0xFF141312),
        surface: Color(0xFF1B1A18),
        surfaceElevated: Color(0xFF242220),
        surfaceHover: Color(0xFF2D2A27),
        border: Color(0xFF2D2A26),
        borderStrong: Color(0xFF44403B),
        foreground: Color(0xFFF4F1EA),
        mutedForeground: Color(0xFF9F998E),
        primary: Color(0xFFE8E2D6),
        primaryForeground: Color(0xFF141312),
        secondary: Color(0xFF22201D),
        secondaryForeground: Color(0xFFE7E2D8),
        accent: Color(0xFFC86D51),
        destructive: Color(0xFFD9534F),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF5A9A6E),
        warning: Color(0xFFD19A45),
        info: Color(0xFF6E93B5),
        radiusSm: 6.0,
        radiusMd: 9.0,
        radiusLg: 12.0,
      );

  factory BitsThemeData._swissLight() => const BitsThemeData(
        preset: BitsColorPreset.swissPaper,
        brightness: Brightness.light,
        background: Color(0xFFF9F7F2),
        surface: Color(0xFFFFFEFB),
        surfaceElevated: Color(0xFFF2EFE8),
        surfaceHover: Color(0xFFEBE7DE),
        border: Color(0xFFE5E0D6),
        borderStrong: Color(0xFFCDC6B8),
        foreground: Color(0xFF191816),
        mutedForeground: Color(0xFF736D63),
        primary: Color(0xFF191816),
        primaryForeground: Color(0xFFFFFEFB),
        secondary: Color(0xFFF2EFE8),
        secondaryForeground: Color(0xFF24221F),
        accent: Color(0xFFB84A2C),
        destructive: Color(0xFFB83227),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF2C6E49),
        warning: Color(0xFFA6631B),
        info: Color(0xFF2D5B88),
        radiusSm: 6.0,
        radiusMd: 9.0,
        radiusLg: 12.0,
      );

  // 4. Teenage Engineering / Braun Industrial
  factory BitsThemeData._industrialDark() => const BitsThemeData(
        preset: BitsColorPreset.industrial,
        brightness: Brightness.dark,
        background: Color(0xFF0E0E0E),
        surface: Color(0xFF161616),
        surfaceElevated: Color(0xFF1F1F1F),
        surfaceHover: Color(0xFF292929),
        border: Color(0xFF2E2E2E),
        borderStrong: Color(0xFF474747),
        foreground: Color(0xFFF2F2EE),
        mutedForeground: Color(0xFF8C8C86),
        primary: Color(0xFFFF4D00),
        primaryForeground: Color(0xFFFFFFFF),
        secondary: Color(0xFF1F1F1F),
        secondaryForeground: Color(0xFFE5E5DF),
        accent: Color(0xFFFF4D00),
        destructive: Color(0xFFE52E2E),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF16A34A),
        warning: Color(0xFFF59E0B),
        info: Color(0xFF2563EB),
        radiusSm: 4.0,
        radiusMd: 6.0,
        radiusLg: 8.0,
      );

  factory BitsThemeData._industrialLight() => const BitsThemeData(
        preset: BitsColorPreset.industrial,
        brightness: Brightness.light,
        background: Color(0xFFECEBE6),
        surface: Color(0xFFF6F5F1),
        surfaceElevated: Color(0xFFE3E1DA),
        surfaceHover: Color(0xFFDAD8D0),
        border: Color(0xFFD1CFC7),
        borderStrong: Color(0xFF9F9D94),
        foreground: Color(0xFF141413),
        mutedForeground: Color(0xFF62615B),
        primary: Color(0xFFFF4D00),
        primaryForeground: Color(0xFFFFFFFF),
        secondary: Color(0xFFE2E0D8),
        secondaryForeground: Color(0xFF141413),
        accent: Color(0xFF141413),
        destructive: Color(0xFFC81E1E),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF15803D),
        warning: Color(0xFFB45309),
        info: Color(0xFF1D4ED8),
        radiusSm: 4.0,
        radiusMd: 6.0,
        radiusLg: 8.0,
      );

  // 5. Vercel / Stripe Crisp Contrast
  factory BitsThemeData._vercelDark() => const BitsThemeData(
        preset: BitsColorPreset.vercel,
        brightness: Brightness.dark,
        background: Color(0xFF000000),
        surface: Color(0xFF0A0A0A),
        surfaceElevated: Color(0xFF141414),
        surfaceHover: Color(0xFF1F1F1F),
        border: Color(0xFF242424),
        borderStrong: Color(0xFF3D3D3D),
        foreground: Color(0xFFEDEDED),
        mutedForeground: Color(0xFF888888),
        primary: Color(0xFFFFFFFF),
        primaryForeground: Color(0xFF000000),
        secondary: Color(0xFF141414),
        secondaryForeground: Color(0xFFEDEDED),
        accent: Color(0xFF0070F3),
        destructive: Color(0xFFEE0000),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF0070F3),
        warning: Color(0xFFF5A623),
        info: Color(0xFF0070F3),
        radiusSm: 6.0,
        radiusMd: 10.0,
        radiusLg: 14.0,
      );

  factory BitsThemeData._vercelLight() => const BitsThemeData(
        preset: BitsColorPreset.vercel,
        brightness: Brightness.light,
        background: Color(0xFFFFFFFF),
        surface: Color(0xFFFAFAFA),
        surfaceElevated: Color(0xFFF2F2F2),
        surfaceHover: Color(0xFFEAEAEA),
        border: Color(0xFFEAEAEA),
        borderStrong: Color(0xFFCCCCCC),
        foreground: Color(0xFF000000),
        mutedForeground: Color(0xFF666666),
        primary: Color(0xFF000000),
        primaryForeground: Color(0xFFFFFFFF),
        secondary: Color(0xFFF4F4F4),
        secondaryForeground: Color(0xFF000000),
        accent: Color(0xFF0070F3),
        destructive: Color(0xFFE00000),
        destructiveForeground: Color(0xFFFFFFFF),
        success: Color(0xFF0070F3),
        warning: Color(0xFFD97706),
        info: Color(0xFF0070F3),
        radiusSm: 6.0,
        radiusMd: 10.0,
        radiusLg: 14.0,
      );

  final BitsColorPreset preset;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceHover;
  final Color border;
  final Color borderStrong;
  final Color foreground;
  final Color mutedForeground;
  final Color primary;
  final Color primaryForeground;
  final Color secondary;
  final Color secondaryForeground;
  final Color accent;
  final Color destructive;
  final Color destructiveForeground;
  final Color success;
  final Color warning;
  final Color info;
  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final BitsLocale locale;

  bool get isDark => brightness == Brightness.dark;
  bool get isZh => locale == BitsLocale.zh;
  BitsStrings get strings => BitsStrings.forLocale(locale);

  BorderRadius get borderRadiusSm => BorderRadius.circular(radiusSm);
  BorderRadius get borderRadiusMd => BorderRadius.circular(radiusMd);
  BorderRadius get borderRadiusLg => BorderRadius.circular(radiusLg);

  BitsThemeData copyWith({
    BitsColorPreset? preset,
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceHover,
    Color? border,
    Color? borderStrong,
    Color? foreground,
    Color? mutedForeground,
    Color? primary,
    Color? primaryForeground,
    Color? secondary,
    Color? secondaryForeground,
    Color? accent,
    Color? destructive,
    Color? destructiveForeground,
    Color? success,
    Color? warning,
    Color? info,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    BitsLocale? locale,
  }) {
    return BitsThemeData(
      preset: preset ?? this.preset,
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceHover: surfaceHover ?? this.surfaceHover,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      foreground: foreground ?? this.foreground,
      mutedForeground: mutedForeground ?? this.mutedForeground,
      primary: primary ?? this.primary,
      primaryForeground: primaryForeground ?? this.primaryForeground,
      secondary: secondary ?? this.secondary,
      secondaryForeground: secondaryForeground ?? this.secondaryForeground,
      accent: accent ?? this.accent,
      destructive: destructive ?? this.destructive,
      destructiveForeground:
          destructiveForeground ?? this.destructiveForeground,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
      locale: locale ?? this.locale,
    );
  }

  List<BoxShadow> get floatingShadow => isDark
      ? const [
          BoxShadow(color: Color(0x55000000), blurRadius: 20, offset: Offset(0, 8)),
          BoxShadow(color: Color(0x28000000), blurRadius: 4, offset: Offset(0, 1)),
        ]
      : const [
          BoxShadow(color: Color(0x10000000), blurRadius: 16, offset: Offset(0, 6)),
          BoxShadow(color: Color(0x08000000), blurRadius: 3, offset: Offset(0, 1)),
        ];

  ThemeData toMaterialTheme() {
    const noOverlay = WidgetStatePropertyAll<Color>(Colors.transparent);
    const zeroElevation = WidgetStatePropertyAll<double>(0);
    const flatButtonStyle = ButtonStyle(
      overlayColor: noOverlay,
      shadowColor: noOverlay,
      surfaceTintColor: noOverlay,
      elevation: zeroElevation,
      splashFactory: NoSplash.splashFactory,
    );

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: background,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      shadowColor: Colors.transparent,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: primaryForeground,
        secondary: accent,
        onSecondary: primaryForeground,
        error: destructive,
        onError: destructiveForeground,
        surface: surface,
        onSurface: foreground,
        surfaceTint: Colors.transparent,
      ),
      dividerColor: border,
      textButtonTheme: const TextButtonThemeData(style: flatButtonStyle),
      elevatedButtonTheme: const ElevatedButtonThemeData(style: flatButtonStyle),
      outlinedButtonTheme: const OutlinedButtonThemeData(style: flatButtonStyle),
      filledButtonTheme: const FilledButtonThemeData(style: flatButtonStyle),
      iconButtonTheme: const IconButtonThemeData(style: flatButtonStyle),
      checkboxTheme: const CheckboxThemeData(overlayColor: noOverlay),
      switchTheme: const SwitchThemeData(overlayColor: noOverlay),
      radioTheme: const RadioThemeData(overlayColor: noOverlay),
      tabBarTheme: const TabBarThemeData(
        overlayColor: noOverlay,
        splashFactory: NoSplash.splashFactory,
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      listTileTheme: const ListTileThemeData(
        tileColor: Colors.transparent,
        selectedTileColor: Colors.transparent,
      ),
    );
  }
}

/// Inherited theme provider for Flutter Bits widgets.
class BitsTheme extends InheritedWidget {
  const BitsTheme({
    super.key,
    required this.data,
    required super.child,
  });

  final BitsThemeData data;

  static BitsThemeData of(BuildContext context) {
    final inherited = context.dependOnInheritedWidgetOfExactType<BitsTheme>();
    if (inherited != null) return inherited.data;
    final brightness = Theme.of(context).brightness;
    return brightness == Brightness.dark
        ? BitsThemeData.dark()
        : BitsThemeData.light();
  }

  @override
  bool updateShouldNotify(BitsTheme oldWidget) => oldWidget.data != data;
}
