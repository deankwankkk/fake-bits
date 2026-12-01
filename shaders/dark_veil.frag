#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uHueShift;
uniform float uNoiseIntensity;
uniform float uScanlineIntensity;

out vec4 fragColor;

vec3 adjustHue(vec3 color, float angle) {
  const vec3 k = vec3(0.57735026919);
  float cosAngle = cos(angle);
  return color * cosAngle +
         cross(k, color) * sin(angle) +
         k * dot(k, color) * (1.0 - cosAngle);
}

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 res = max(uSize, vec2(1.0));
  vec2 uv = (fragCoord * 2.0 - res) / min(res.x, res.y);
  vec2 screenUv = fragCoord / res;

  // Layered neural-wave silk ribbons inspired by React Bits Dark Veil
  float t = uTime * 0.42;
  vec2 p = uv * 1.15;

  float field = 0.0;
  float amp = 0.55;
  float freq = 1.1;

  for (int i = 0; i < 6; i++) {
    float fi = float(i);
    float angle = 0.45 * fi + t * 0.14;
    float c = cos(angle);
    float s = sin(angle);
    p = mat2(c, -s, s, c) * p;
    p += vec2(
      sin(p.y * freq + t * (0.8 + fi * 0.18)),
      cos(p.x * freq - t * (0.65 + fi * 0.15))
    ) * 0.32;
    field += sin(p.x * 1.4 + p.y * 1.1 + t) * amp;
    amp *= 0.62;
    freq *= 1.38;
  }

  // Flowing atmospheric ribbons with silky glowing crests
  float ribbon1 = exp(-abs(sin(uv.y * 2.1 + field * 1.15 + t * 0.35)) * 3.6);
  float ribbon2 = exp(-abs(cos(uv.x * 1.7 - uv.y * 1.3 + field * 0.9 - t * 0.28)) * 4.4);
  float mist = smoothstep(-0.8, 1.1, field) * 0.48;

  // Dark obsidian-violet palette
  vec3 deepBg = vec3(0.025, 0.012, 0.055);
  vec3 violetVeil = vec3(0.32, 0.14, 0.68);
  vec3 lavenderGlow = vec3(0.62, 0.40, 0.98);
  vec3 indigoAccent = vec3(0.18, 0.24, 0.72);

  vec3 col = deepBg;
  col += violetVeil * mist;
  col += mix(violetVeil, lavenderGlow, 0.55) * ribbon1 * 0.58;
  col += mix(indigoAccent, lavenderGlow, 0.4) * ribbon2 * 0.34;

  // Apply smooth hue shift
  col = max(adjustHue(col, uHueShift), vec3(0.0));

  // Subtle CRT scanlines
  float scan = sin(fragCoord.y * 2.4) * 0.5 + 0.5;
  float scanMod = mix(1.0, 0.78 + 0.22 * scan, clamp(uScanlineIntensity, 0.0, 1.0));
  col *= scanMod;

  // Fine animated film grain
  float grain = (hash21(fragCoord + fract(uTime * 17.3) * 100.0) - 0.5) * uNoiseIntensity * 0.14;
  col += vec3(grain);

  // Moody radial vignette
  float vignette = smoothstep(1.35, 0.22, length((screenUv - 0.5) * 1.7));
  col *= (0.45 + 0.55 * vignette);

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
