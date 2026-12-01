#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uSpinSpeed;
uniform float uContrast;
uniform vec3 uColor1;
uniform vec3 uColor2;
uniform vec3 uColor3;

out vec4 fragColor;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 res = max(uSize, vec2(1.0));

  // Subtle retro-crisp pixel quantization factor (very fine for modern HD look)
  float pixelFilter = 740.0;
  float pixelSize = length(res) / pixelFilter;
  vec2 uv = (floor(fragCoord / max(pixelSize, 1.0)) * max(pixelSize, 1.0) - 0.5 * res) / length(res);
  float uvLen = length(uv);

  // Hypnotic Balatro vortex spin
  float speed = uTime * uSpinSpeed * 0.22 + 302.2;
  float newPixelAngle = atan(uv.y, uv.x + 1e-6) + speed - 0.25 * (20.0 * uvLen + 0.5);
  vec2 mid = res / length(res) * 0.5;
  uv = vec2(
    uvLen * cos(newPixelAngle) + mid.x,
    uvLen * sin(newPixelAngle) + mid.y
  ) - mid;

  uv *= 28.0;
  float warpSpeed = uTime * max(abs(uSpinSpeed), 0.2) * 0.65;
  vec2 uv2 = vec2(uv.x + uv.y);

  for (int i = 0; i < 5; i++) {
    uv2 += sin(max(uv.x, uv.y)) + uv;
    uv += 0.5 * vec2(
      cos(5.1123314 + 0.353 * uv2.y + warpSpeed * 0.131121),
      sin(uv2.x - 0.113 * warpSpeed)
    );
    uv -= cos(uv.x + uv.y) - sin(uv.x * 0.711 - uv.y);
  }

  float contrastMod = 0.25 * uContrast + 0.5 * 0.35 + 1.2;
  float paintRes = min(2.0, max(0.0, length(uv) * 0.035 * contrastMod));
  float c1p = max(0.0, 1.0 - contrastMod * abs(1.0 - paintRes));
  float c2p = max(0.0, 1.0 - contrastMod * abs(paintRes));
  float c3p = 1.0 - min(1.0, c1p + c2p);

  float lig = (0.4 - 0.2) * max(c1p * 5.0 - 4.0, 0.0) + 0.4 * max(c2p * 5.0 - 4.0, 0.0);

  vec3 col = (0.3 / max(uContrast, 0.1)) * uColor1 +
             (1.0 - 0.3 / max(uContrast, 0.1)) *
             (uColor1 * c1p + uColor2 * c2p + uColor3 * c3p) +
             vec3(lig);

  // Soft edge framing vignette
  float vig = smoothstep(1.15, 0.18, uvLen);
  col *= (0.72 + 0.28 * vig);

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
