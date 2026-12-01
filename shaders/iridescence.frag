#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform vec2 uMouse;
uniform float uAmplitude;
uniform vec3 uColor;

out vec4 fragColor;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 res = max(uSize, vec2(1.0));
  float mr = min(res.x, res.y);
  vec2 uv = (fragCoord * 2.0 - res) / mr;

  // React smoothly to pointer offset
  vec2 mouseOffset = (uMouse - vec2(0.5)) * uAmplitude;
  uv += mouseOffset * 1.15;

  // Local pointer ripple for tactile oil-slick shimmer
  vec2 mouseUv = (uMouse * res * 2.0 - res) / mr;
  float distToMouse = length(uv - mouseUv);
  float mouseRipple = exp(-distToMouse * 2.8) * uAmplitude * 0.45;
  uv += (uv - mouseUv) * sin(distToMouse * 10.0 - uTime * 2.5) * mouseRipple * 0.25;

  float d = -uTime * 0.45;
  float a = 0.0;
  for (int i = 0; i < 8; i++) {
    float fi = float(i);
    a += cos(fi - d - a * uv.x);
    d += sin(uv.y * fi + a);
  }
  d += uTime * 0.45;

  // Pearlescent interference spectrum
  vec3 col = vec3(
    cos(uv.x * d + a * 0.35) * 0.55 + 0.55,
    cos(uv.y * a + d * 0.25 + 1.05) * 0.55 + 0.55,
    cos((uv.x + uv.y) * (d - a) * 0.5 + 2.1) * 0.55 + 0.55
  );

  // Secondary silky cosine sheen for liquid pearl depth
  col = cos(col * cos(vec3(d, a, 2.5)) * 0.5 + 0.5);
  col = mix(col, col * col * 1.15, 0.25);

  // Subtle highlight glow near cursor
  float specular = exp(-distToMouse * distToMouse * 2.2) * 0.18 * uAmplitude;
  col = clamp(col * uColor + vec3(specular) * (0.6 + 0.4 * uColor), 0.0, 1.0);

  fragColor = vec4(col, 1.0);
}
