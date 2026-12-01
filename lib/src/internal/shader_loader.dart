import 'dart:ui' as ui;

/// Caches compiled [ui.FragmentProgram] instances across widget rebuilds
/// and gracefully degrades when a runtime does not support fragment shaders.
abstract final class BitsShaderLoader {
  static final Map<String, Future<ui.FragmentProgram?>> _cache = {};

  static const String holoFoil = 'packages/fake_bits/shaders/holo_foil.frag';
  static const String aurora = 'packages/fake_bits/shaders/aurora.frag';
  static const String silk = 'packages/fake_bits/shaders/silk.frag';
  static const String iridescence =
      'packages/fake_bits/shaders/iridescence.frag';
  static const String liquidChrome =
      'packages/fake_bits/shaders/liquid_chrome.frag';
  static const String plasma = 'packages/fake_bits/shaders/plasma.frag';
  static const String balatro = 'packages/fake_bits/shaders/balatro.frag';
  static const String orb = 'packages/fake_bits/shaders/orb.frag';
  static const String darkVeil = 'packages/fake_bits/shaders/dark_veil.frag';

  static Future<ui.FragmentProgram?> load(String assetKey) {
    return _cache.putIfAbsent(assetKey, () async {
      try {
        return await ui.FragmentProgram.fromAsset(assetKey);
      } catch (_) {
        return null;
      }
    });
  }
}
