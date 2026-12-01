#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform vec2 uMouse;
uniform float uHueShift;
uniform float uHoverIntensity;

out vec4 fragColor;

vec3 adjustHue(vec3 color, float angle) {
  const vec3 k = vec3(0.57735026919);
  float cosAngle = cos(angle);
  return color * cosAngle +
         cross(k, color) * sin(angle) +
         k * dot(k, color) * (1.0 - cosAngle);
}

vec3 hash33(vec3 p3) {
  p3 = fract(p3 * vec3(0.1031, 0.11369, 0.13787));
  p3 += dot(p3, p3.yxz + 19.19);
  return -1.0 + 2.0 * fract(vec3(p3.x + p3.y, p3.x + p3.z, p3.y + p3.z) * p3.zyx);
}

float snoise3(vec3 p) {
  const float K1 = 0.333333333;
  const float K2 = 0.166666667;
  vec3 i = floor(p + (p.x + p.y + p.z) * K1);
  vec3 d0 = p - (i - (i.x + i.y + i.z) * K2);

  vec3 e = step(vec3(0.0), d0 - d0.yzx);
  vec3 i1 = e * (1.0 - e.zxy);
  vec3 i2 = 1.0 - e.zxy * (1.0 - e);

  vec3 d1 = d0 - (i1 - K2);
  vec3 d2 = d0 - (i2 - K1);
  vec3 d3 = d0 - 0.5;

  vec4 h = max(0.6 - vec4(dot(d0, d0), dot(d1, d1), dot(d2, d2), dot(d3, d3)), 0.0);
  vec4 n = h * h * h * h * vec4(
    dot(d0, hash33(i)),
    dot(d1, hash33(i + i1)),
    dot(d2, hash33(i + i2)),
    dot(d3, hash33(i + 1.0))
  );
  return dot(vec4(31.316), n);
}

float lightFalloff(float intensity, float attenuation, float dist) {
  return intensity / (1.0 + dist * attenuation);
}

float lightFalloffSq(float intensity, float attenuation, float dist) {
  return intensity / (1.0 + dist * dist * attenuation);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 res = max(uSize, vec2(1.0));
  float minDim = min(res.x, res.y);
  vec2 uv = (fragCoord * 2.0 - res) / minDim;

  // Interactive hover distortion + subtle attraction toward pointer
  vec2 mouseCentered = (uMouse * res * 2.0 - res) / minDim;
  float mouseDist = length(uv - mouseCentered);
  float hover = clamp(uHoverIntensity, 0.0, 2.0);

  uv.x += hover * 0.085 * sin(uv.y * 8.0 + uTime * 2.2);
  uv.y += hover * 0.085 * sin(uv.x * 8.0 - uTime * 1.9);
  uv += (uv - mouseCentered) * exp(-mouseDist * 2.2) * hover * 0.06;

  vec3 baseColor1 = adjustHue(vec3(0.611765, 0.262745, 0.996078), uHueShift);
  vec3 baseColor2 = adjustHue(vec3(0.298039, 0.760784, 0.913725), uHueShift);
  vec3 baseColor3 = adjustHue(vec3(0.062745, 0.078431, 0.600000), uHueShift);

  float innerRadius = 0.56;
  float noiseScale = 0.68;

  float ang = atan(uv.y, uv.x + 1e-6);
  float len = length(uv);

  float n0 = snoise3(vec3(uv * noiseScale, uTime * 0.45)) * 0.5 + 0.5;
  float r0 = mix(mix(innerRadius, 1.0, 0.42), mix(innerRadius, 1.0, 0.62), n0);
  float d0 = distance(uv, (r0 / max(len, 1e-4)) * uv);
  float v0 = lightFalloff(1.0 + hover * 0.28, 10.0, d0);
  v0 *= smoothstep(r0 * 1.06, r0, len);

  float cl = cos(ang + uTime * 1.7) * 0.5 + 0.5;

  // Orbiting hot plasma flare along the ring
  float a = uTime * -1.05;
  vec2 flarePos = vec2(cos(a), sin(a)) * r0;
  float dFlare = distance(uv, flarePos);
  float v1 = lightFalloffSq(1.5 + hover * 0.5, 5.2, dFlare);
  v1 *= lightFalloff(1.0, 48.0, d0);

  float v2 = smoothstep(1.0, mix(innerRadius, 1.0, n0 * 0.5), len);
  float v3 = smoothstep(innerRadius, mix(innerRadius, 1.0, 0.52), len);

  vec3 col = mix(baseColor1, baseColor2, cl);
  col = mix(baseColor3, col, v0);
  col = (col + v1) * v2 * v3;

  // Hover energy corona boost
  float corona = exp(-abs(len - r0) * 12.0) * hover * 0.35;
  col += mix(baseColor2, vec3(1.0), 0.35) * corona;

  col = clamp(col, 0.0, 1.0);
  float alpha = clamp(max(col.r, max(col.g, col.b)), 0.0, 1.0);

  // Premultiplied alpha output
  fragColor = vec4(col * alpha, alpha);
}
