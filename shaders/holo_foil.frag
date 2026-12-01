#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uPointer;         // Normalized 0..1
uniform float uHover;          // 0..1 smooth hover presence
uniform float uTime;           // Seconds
uniform float uHoloIntensity;  // 0..2
uniform float uGlareOpacity;   // 0..1
uniform float uSparkleIntensity; // 0..1.5

out vec4 fragColor;

// Cosine rainbow palette for vivid prismatic diffraction
vec3 prismPalette(float t) {
  vec3 a = vec3(0.55, 0.55, 0.60);
  vec3 b = vec3(0.45, 0.45, 0.45);
  vec3 c = vec3(1.0, 1.0, 1.0);
  vec3 d = vec3(0.00, 0.33, 0.67);
  return a + b * cos(6.28318 * (c * t + d));
}

float hash21(vec2 p) {
  p = fract(p * vec2(234.34, 435.345));
  p += dot(p, p + 34.23);
  return fract(p.x * p.y);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = fragCoord / max(uSize, vec2(1.0));
  vec2 aspect = vec2(uSize.x / max(uSize.y, 1.0), 1.0);

  // Pointer offset from center (-0.5 .. 0.5)
  vec2 tilt = uPointer - 0.5;

  // Distance to live pointer in aspect-corrected space
  vec2 delta = (uv - uPointer) * aspect;
  float dist = length(delta);

  // 1. Prismatic holographic rainbow sweep driven by viewing angle + diagonal grating
  float diag = uv.x * 1.15 + uv.y * 0.85;
  float angleShift = tilt.x * 2.4 - tilt.y * 1.9;
  float fineGrating = sin((uv.x * 1.4 - uv.y * 0.9) * 140.0 + angleShift * 8.0) * 0.5 + 0.5;
  float wave = sin(diag * 7.0 + angleShift * 3.2 + uTime * 0.35) * 0.12;
  vec3 rainbow1 = prismPalette(diag * 1.25 + angleShift * 0.85 + wave);
  vec3 rainbow2 = prismPalette(diag * 2.4 - angleShift * 1.35 + 0.25);

  // Foil sheen band that glides diagonally across the card with the cursor
  float bandCoord = dot(uv - uPointer, normalize(vec2(0.75, 0.66)));
  float holoBand = exp(-bandCoord * bandCoord * 10.0);
  float secondaryBand = exp(-pow(bandCoord + 0.38, 2.0) * 18.0) * 0.55;
  float foilMask = (0.28 + 0.72 * holoBand + secondaryBand) * (0.72 + 0.28 * fineGrating);

  vec3 holoColor = mix(rainbow1, rainbow2, 0.38 + 0.25 * fineGrating);
  float holoAlpha = foilMask * 0.42 * uHoloIntensity * (0.14 + 0.86 * uHover);

  // 2. Micro-sparkle holo glitter crystals reacting to pointer proximity
  vec2 sparkleGrid = floor(fragCoord / 3.5);
  float rnd = hash21(sparkleGrid);
  float sparkleTrigger = step(0.955, rnd);
  float twinkle = pow(0.5 + 0.5 * sin(rnd * 80.0 + tilt.x * 26.0 + tilt.y * 22.0 + uTime * 1.6), 4.0);
  float sparkleFocus = exp(-dist * dist * 4.5);
  float sparkle = sparkleTrigger * twinkle * sparkleFocus * uSparkleIntensity * uHover;
  vec3 sparkleColor = mix(vec3(1.0), prismPalette(rnd * 3.0 + angleShift), 0.55);

  // 3. Soft radial specular glare spotlight following the cursor
  float glareCore = exp(-dist * dist * 5.2);
  float glareSoft = exp(-dist * dist * 1.7) * 0.35;
  float glare = (glareCore * 0.75 + glareSoft) * uGlareOpacity * uHover;
  vec3 glareColor = vec3(1.0, 0.99, 0.98);

  // 4. Iridescent edge rim highlight
  float edgeDist = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
  float rim = smoothstep(0.055, 0.0, edgeDist) * (0.22 + 0.78 * exp(-dist * 1.6)) * uHover * 0.55;
  vec3 rimColor = mix(rainbow1, vec3(1.0), 0.45);

  vec3 totalRgb = holoColor * holoAlpha
                + sparkleColor * sparkle * 0.95
                + glareColor * glare * 0.65
                + rimColor * rim;

  float totalAlpha = clamp(holoAlpha + sparkle * 0.8 + glare * 0.55 + rim, 0.0, 0.92);

  // Premultiplied alpha output
  fragColor = vec4(totalRgb, totalAlpha);
}
