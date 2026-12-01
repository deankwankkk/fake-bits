import 'package:fake_bits/fake_bits.dart';
import 'package:flutter/material.dart';

import '../widgets/scroll_perf_scope.dart';

/// Unified luminous visual palette derived from [BitsThemeData.preset] and
/// [BitsThemeData.brightness], keeping shaders, beams, spotlights, electric
/// borders, sparkles, badges, and Logo accents 100% synchronized across
/// every page of the Fake Bits site in both Dark and Light modes.
@immutable
class SiteAccentPalette {
  const SiteAccentPalette({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.auroraStops,
    required this.beamColors,
    required this.sparkleColor,
    required this.headlineGradient,
    required this.heroBase,
    required this.cardBase,
    required this.badgeSurface,
    required this.isDark,
  });

  final Color primary;
  final Color secondary;
  final Color tertiary;
  final List<Color> auroraStops;
  final List<Color> beamColors;
  final Color sparkleColor;
  final List<Color> headlineGradient;
  final Color heroBase;
  final Color cardBase;
  final Color badgeSurface;
  final bool isDark;

  static SiteAccentPalette of(BitsThemeData theme) {
    final dark = theme.isDark;
    return switch (theme.preset) {
      BitsColorPreset.vercel => dark
          ? const SiteAccentPalette(
              primary: Color(0xFF10B981),
              secondary: Color(0xFF06B6D4),
              tertiary: Color(0xFF8B5CF6),
              auroraStops: [
                Color(0xFF10B981),
                Color(0xFF06B6D4),
                Color(0xFF6366F1),
              ],
              beamColors: [
                Color(0xFF2DD4BF),
                Color(0xFF38BDF8),
                Color(0xFFA78BFA),
              ],
              sparkleColor: Color(0xFFD1FAE5),
              headlineGradient: [
                Color(0xFFFFFFFF),
                Color(0xFFE4E4E7),
                Color(0xFF5EEAD4),
                Color(0xFFFFFFFF),
              ],
              heroBase: Color(0xFF040508),
              cardBase: Color(0xFF0B0D12),
              badgeSurface: Color(0xCC0D1117),
              isDark: true,
            )
          : const SiteAccentPalette(
              primary: Color(0xFF059669),
              secondary: Color(0xFF0284C7),
              tertiary: Color(0xFF6366F1),
              auroraStops: [
                Color(0xFF34D399),
                Color(0xFF38BDF8),
                Color(0xFF818CF8),
              ],
              beamColors: [
                Color(0xFF059669),
                Color(0xFF0284C7),
                Color(0xFF6366F1),
              ],
              sparkleColor: Color(0xFF0D9488),
              headlineGradient: [
                Color(0xFF09090B),
                Color(0xFF18181B),
                Color(0xFF0D9488),
                Color(0xFF09090B),
              ],
              heroBase: Color(0xFFF6FAF9),
              cardBase: Color(0xFFFFFFFF),
              badgeSurface: Color(0xE8FFFFFF),
              isDark: false,
            ),
      BitsColorPreset.appleGlass => dark
          ? const SiteAccentPalette(
              primary: Color(0xFF38BDF8),
              secondary: Color(0xFF818CF8),
              tertiary: Color(0xFFF472B6),
              auroraStops: [
                Color(0xFF0EA5E9),
                Color(0xFF6366F1),
                Color(0xFFEC4899),
              ],
              beamColors: [
                Color(0xFF38BDF8),
                Color(0xFF818CF8),
                Color(0xFFF472B6),
              ],
              sparkleColor: Color(0xFFE0F2FE),
              headlineGradient: [
                Color(0xFFFFFFFF),
                Color(0xFFBAE6FD),
                Color(0xFFC4B5FD),
                Color(0xFFFFFFFF),
              ],
              heroBase: Color(0xFF0A0D14),
              cardBase: Color(0xFF131722),
              badgeSurface: Color(0xCC121724),
              isDark: true,
            )
          : const SiteAccentPalette(
              primary: Color(0xFF007AFF),
              secondary: Color(0xFF6366F1),
              tertiary: Color(0xFFEC4899),
              auroraStops: [
                Color(0xFF38BDF8),
                Color(0xFF818CF8),
                Color(0xFFF472B6),
              ],
              beamColors: [
                Color(0xFF007AFF),
                Color(0xFF6366F1),
                Color(0xFFEC4899),
              ],
              sparkleColor: Color(0xFF0284C7),
              headlineGradient: [
                Color(0xFF0F172A),
                Color(0xFF007AFF),
                Color(0xFF4F46E5),
                Color(0xFF0F172A),
              ],
              heroBase: Color(0xFFF3F6FC),
              cardBase: Color(0xFFFFFFFF),
              badgeSurface: Color(0xEBFFFFFF),
              isDark: false,
            ),
      BitsColorPreset.linear => dark
          ? const SiteAccentPalette(
              primary: Color(0xFF818CF8),
              secondary: Color(0xFFC084FC),
              tertiary: Color(0xFF22D3EE),
              auroraStops: [
                Color(0xFF6366F1),
                Color(0xFFA855F7),
                Color(0xFF06B6D4),
              ],
              beamColors: [
                Color(0xFF818CF8),
                Color(0xFFC084FC),
                Color(0xFF38BDF8),
              ],
              sparkleColor: Color(0xFFE0E7FF),
              headlineGradient: [
                Color(0xFFFFFFFF),
                Color(0xFFC7D2FE),
                Color(0xFFD8B4FE),
                Color(0xFFFFFFFF),
              ],
              heroBase: Color(0xFF06070B),
              cardBase: Color(0xFF0E1017),
              badgeSurface: Color(0xCC10121C),
              isDark: true,
            )
          : const SiteAccentPalette(
              primary: Color(0xFF4F46E5),
              secondary: Color(0xFF9333EA),
              tertiary: Color(0xFF0891B2),
              auroraStops: [
                Color(0xFF818CF8),
                Color(0xFFC084FC),
                Color(0xFF38BDF8),
              ],
              beamColors: [
                Color(0xFF4F46E5),
                Color(0xFF9333EA),
                Color(0xFF0891B2),
              ],
              sparkleColor: Color(0xFF6366F1),
              headlineGradient: [
                Color(0xFF0F1020),
                Color(0xFF4F46E5),
                Color(0xFF7E22CE),
                Color(0xFF0F1020),
              ],
              heroBase: Color(0xFFF6F5FC),
              cardBase: Color(0xFFFFFFFF),
              badgeSurface: Color(0xEBFFFFFF),
              isDark: false,
            ),
      BitsColorPreset.swissPaper => dark
          ? const SiteAccentPalette(
              primary: Color(0xFFF59E0B),
              secondary: Color(0xFFFB7185),
              tertiary: Color(0xFF10B981),
              auroraStops: [
                Color(0xFFF59E0B),
                Color(0xFFF43F5E),
                Color(0xFF10B981),
              ],
              beamColors: [
                Color(0xFFFBBF24),
                Color(0xFFFB7185),
                Color(0xFF34D399),
              ],
              sparkleColor: Color(0xFFFEF3C7),
              headlineGradient: [
                Color(0xFFFAF7F2),
                Color(0xFFFDE68A),
                Color(0xFFFDA4AF),
                Color(0xFFFAF7F2),
              ],
              heroBase: Color(0xFF12100E),
              cardBase: Color(0xFF1B1916),
              badgeSurface: Color(0xCC1E1B18),
              isDark: true,
            )
          : const SiteAccentPalette(
              primary: Color(0xFFD97706),
              secondary: Color(0xFFE11D48),
              tertiary: Color(0xFF0D9488),
              auroraStops: [
                Color(0xFFFBBF24),
                Color(0xFFFB7185),
                Color(0xFF34D399),
              ],
              beamColors: [
                Color(0xFFD97706),
                Color(0xFFE11D48),
                Color(0xFF0D9488),
              ],
              sparkleColor: Color(0xFFB45309),
              headlineGradient: [
                Color(0xFF1C1917),
                Color(0xFFB45309),
                Color(0xFFBE123C),
                Color(0xFF1C1917),
              ],
              heroBase: Color(0xFFF9F6EF),
              cardBase: Color(0xFFFFFEFB),
              badgeSurface: Color(0xEBFFFDF9),
              isDark: false,
            ),
      BitsColorPreset.industrial => dark
          ? const SiteAccentPalette(
              primary: Color(0xFFFF4D00),
              secondary: Color(0xFFF59E0B),
              tertiary: Color(0xFF38BDF8),
              auroraStops: [
                Color(0xFFFF4D00),
                Color(0xFFF59E0B),
                Color(0xFF0EA5E9),
              ],
              beamColors: [
                Color(0xFFFF6B2B),
                Color(0xFFFBBF24),
                Color(0xFF38BDF8),
              ],
              sparkleColor: Color(0xFFFFEDD5),
              headlineGradient: [
                Color(0xFFFFFFFF),
                Color(0xFFFED7AA),
                Color(0xFFFF6B2B),
                Color(0xFFFFFFFF),
              ],
              heroBase: Color(0xFF0B0B0C),
              cardBase: Color(0xFF151517),
              badgeSurface: Color(0xCC18181A),
              isDark: true,
            )
          : const SiteAccentPalette(
              primary: Color(0xFFFF4D00),
              secondary: Color(0xFFD97706),
              tertiary: Color(0xFF0284C7),
              auroraStops: [
                Color(0xFFFF6B2B),
                Color(0xFFFBBF24),
                Color(0xFF38BDF8),
              ],
              beamColors: [
                Color(0xFFFF4D00),
                Color(0xFFD97706),
                Color(0xFF0284C7),
              ],
              sparkleColor: Color(0xFFEA580C),
              headlineGradient: [
                Color(0xFF141414),
                Color(0xFFFF4D00),
                Color(0xFF141414),
                Color(0xFF141414),
              ],
              heroBase: Color(0xFFECEAE3),
              cardBase: Color(0xFFF6F5F1),
              badgeSurface: Color(0xEBF6F5F1),
              isDark: false,
            ),
    };
  }
}

/// Reusable atmospheric sub-page header banner (used on Catalog & Icons pages)
/// powered by `AceternityBackgroundBeams` + `SparklesCore` + `GradientText`,
/// 100% reactive to both Light/Dark mode and all 5 presets.
class SiteAtmosphericBanner extends StatelessWidget {
  const SiteAtmosphericBanner({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.eyebrowIcon,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final BitsIconData? eyebrowIcon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final pal = SiteAccentPalette.of(theme);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: pal.heroBase,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: pal.primary.withValues(alpha: pal.isDark ? 0.28 : 0.22),
          ),
        ),
        child: Stack(
          children: [
            // Soft preset-tinted radial top-left atmospheric glow
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.75, -0.85),
                      radius: 1.45,
                      colors: [
                        pal.primary.withValues(alpha: pal.isDark ? 0.22 : 0.14),
                        pal.secondary.withValues(alpha: pal.isDark ? 0.10 : 0.06),
                        pal.heroBase.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Animated curved beam web (pauses cleanly while scrolling)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: ScrollPausedTicker(
                    child: AceternityBackgroundBeams(
                      beamCount: 6,
                      speed: 0.85,
                      trackOpacity: pal.isDark ? 0.14 : 0.09,
                      strokeWidth: 1.0,
                      backgroundColor: Colors.transparent,
                      beamColors: pal.beamColors,
                    ),
                  ),
                ),
              ),
            ),
            // Twinkling ambient sparkles (pauses cleanly while scrolling)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: ScrollPausedTicker(
                    child: SparklesCore(
                      particleDensity: 14,
                      minSize: 0.6,
                      maxSize: 1.8,
                      speed: 0.7,
                      particleColor: pal.sparkleColor,
                      backgroundColor: Colors.transparent,
                      enableHoverRepulse: false,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
              child: Wrap(
                spacing: 16,
                runSpacing: 14,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pal.badgeSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: pal.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (eyebrowIcon != null) ...[
                                BitsIcon(
                                  eyebrowIcon!,
                                  size: 14,
                                  primaryColor: theme.foreground,
                                  secondaryColor: pal.primary,
                                  trigger: BitsIconTrigger.loop,
                                  delay: const Duration(milliseconds: 1400),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Text(
                                eyebrow,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: pal.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        GradientText(
                          title,
                          textAlign: TextAlign.start,
                          colors: pal.headlineGradient,
                          duration: const Duration(seconds: 7),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.9,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.55,
                            color: theme.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
