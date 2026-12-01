#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uScale;
uniform float uNoiseIntensity;
uniform float uRotation;
uniform vec3 uColor;

out vec4 fragColor;

const float E_CONST = 2.71828182845904523536;

float grainNoise(vec2 texCoord) {
  float G = E_CONST;
  vec2 r = (G * sin(G * texCoord));
  return fract(r.x * r.y * (1.0 + texCoord.x));
}

vec2 rotateUvs(vec2 uv, float angle) {
  float c = cos(angle);
  float s = sin(angle);
  mat2 rot = mat2(c, -s, s, c);
  return rot * uv;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = fragCoord / max(uSize, vec2(1.0));
  vec2 centered = rotateUvs(uv * uScale, uRotation);
  vec2 tex = centered;
  float tOffset = uTime;

  tex.y += 0.03 * sin(8.0 * tex.x - tOffset);

  float pattern = 0.6 +
      0.4 * sin(5.0 * (tex.x + tex.y +
                       cos(3.0 * tex.x + 5.0 * tex.y) +
                       0.02 * tOffset) +
                sin(20.0 * (tex.x + tex.y - 0.1 * tOffset)));

  float rnd = grainNoise(fragCoord);
  vec3 col = clamp(uColor * pattern - vec3(rnd / 15.0) * uNoiseIntensity, 0.0, 1.0);
  fragColor = vec4(col, 1.0);
}
