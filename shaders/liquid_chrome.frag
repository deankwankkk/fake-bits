#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform vec2 uMouse;
uniform float uAmplitude;
uniform vec3 uBaseColor;

out vec4 fragColor;

vec3 renderChrome(vec2 uv) {
  vec2 p = uv;

  // Pointer-centered molten mercury ripple
  vec2 aspect = vec2(uSize.x / max(uSize.y, 1.0), 1.0);
  vec2 mouseCentered = (uMouse * 2.0 - 1.0) * aspect;
  vec2 diff = p - mouseCentered;
  float dist = length(diff);
  float rippleDecay = exp(-dist * 4.5);
  float rippleWave = sin(dist * 14.0 - uTime * 3.8) * rippleDecay * uAmplitude * 0.35;
  p += normalize(diff + vec2(1e-5)) * rippleWave;

  // Iterative liquid chrome domain warp
  float amp = max(uAmplitude, 0.05);
  for (int i = 1; i < 9; i++) {
    float fi = float(i);
    p.x += (amp / fi) * cos(fi * 2.6 * p.y + uTime * 0.9 + fi * 0.4);
    p.y += (amp / fi) * cos(fi * 2.6 * p.x + uTime * 0.85 - fi * 0.3);
  }

  // Sharp molten metallic crests and deep reflective troughs
  float wave = sin(uTime * 0.7 - p.y - p.x);
  float denom = max(abs(wave), 0.08);
  vec3 metallic = uBaseColor / denom;

  // Tone-map bright chrome highlights softly into liquid silver sheen
  metallic = metallic / (1.0 + metallic * 0.65);

  // Specular ridge accent
  float sheen = pow(clamp(1.0 - abs(wave), 0.0, 1.0), 5.0);
  metallic += vec3(0.85, 0.92, 1.0) * sheen * 0.35;

  // Subtle pointer caustic boost
  metallic += (uBaseColor + vec3(0.35)) * rippleDecay * 0.22;

  return clamp(metallic, 0.0, 1.0);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 res = max(uSize, vec2(1.0));
  vec2 uv = (fragCoord * 2.0 - res) / res.y;

  // Subtle chromatic dispersion across liquid mercury facets
  float disp = 0.0045 * (0.5 + uAmplitude);
  float r = renderChrome(uv + vec2(disp, 0.0)).r;
  float g = renderChrome(uv).g;
  float b = renderChrome(uv - vec2(disp, 0.0)).b;

  vec3 col = vec3(r, g, b);
  fragColor = vec4(col, 1.0);
}
