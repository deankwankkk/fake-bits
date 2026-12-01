#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uScale;
uniform float uOpacity;
uniform vec3 uColor;

out vec4 fragColor;

mat2 rot2d(float a) {
  float c = cos(a);
  float s = sin(a);
  return mat2(c, -s, s, c);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 res = max(uSize, vec2(1.0));
  float scale = max(uScale, 0.15);
  vec2 uv = (fragCoord - 0.5 * res) / (res.y * scale);

  // Volumetric plasma raymarching through folded trigonometric energy fields
  vec3 rayDir = normalize(vec3(uv, 1.0));
  vec3 accum = vec3(0.0);
  float t = 0.0;
  float time = uTime * 0.65;

  for (int i = 0; i < 20; i++) {
    vec3 p = rayDir * t;
    p.z += time * 1.4;

    // Swirl space around Z axis
    float twist = 0.35 * sin(time * 0.45 + p.z * 0.22) + p.z * 0.18;
    p.xy = rot2d(twist) * p.xy;

    // Gyroid-inspired volumetric plasma density
    vec3 q = p * 1.35 + vec3(
      sin(p.y * 1.6 + time),
      cos(p.z * 1.4 - time * 0.8),
      sin(p.x * 1.5 + time * 0.6)
    ) * 0.55;

    float g = abs(dot(sin(q), cos(q.yzx)));
    float density = 0.025 + 0.18 * abs(g - 0.52);

    // Hot filament emission along thin energy sheets
    float glow = 0.018 / (density * density + 0.012);
    float phase = p.z * 0.35 + g * 2.2 + time * 0.5;
    vec3 spectral = 0.55 + 0.45 * cos(phase + vec3(0.0, 1.1, 2.3));
    vec3 tint = mix(uColor, spectral * (0.65 + 0.55 * uColor), 0.42);

    // Distance attenuation keeps center luminous and edges atmospheric
    float atten = exp(-t * 0.16);
    accum += tint * glow * atten * 0.045;

    t += max(density * 0.85, 0.14);
  }

  // Soft tone-mapping & luminous core lift
  vec3 col = 1.0 - exp(-accum * 1.35);
  float radial = length(uv);
  float vignette = clamp(1.15 - radial * 0.42, 0.15, 1.0);
  col *= vignette;

  // Subtle bright highlight in the hottest filaments
  float luma = dot(col, vec3(0.299, 0.587, 0.114));
  col += vec3(0.95, 0.92, 1.0) * pow(clamp(luma, 0.0, 1.0), 3.0) * 0.25;

  float alpha = clamp(uOpacity, 0.0, 1.0);
  // Premultiplied alpha
  fragColor = vec4(clamp(col, 0.0, 1.0) * alpha, alpha);
}
