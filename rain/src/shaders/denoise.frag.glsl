// 쌓은 빛의 잡음을 지운다 — 구멍을 벌려 가며 겹쳐 거는 5 x 5 필터(edge-avoiding a-trous wavelet, Dammertz 2010).
// 표면의 표지나 깊이가 다른 이웃, 밝기가 잡음보다 크게 다른 이웃은 섞지 않는다. 한 번만 하는 일이다.
in vec2 v_uv;
layout(location = 0) out vec4 o_calm;
layout(location = 1) out vec4 o_neon;
uniform sampler2D u_calm;
uniform sampler2D u_neon;
uniform float u_step;
uniform float u_samples;
uniform vec2 u_extent;
uniform float u_last;           // 마지막 단계면 1 — 바닥의 결을 새긴다

vec3 tone(vec4 calm, vec4 neon) { return sqrt(vec3(dot(calm.rgb, vec3(0.4, 0.4, 0.2)), neon.rg) / u_samples); }
void main() {
  ivec2 at = ivec2(gl_FragCoord.xy), size = textureSize(u_calm, 0) - 1;
  vec4 c0 = texelFetch(u_calm, at, 0), n0 = texelFetch(u_neon, at, 0);
  vec3 t0 = tone(c0, n0);
  // 바닥은 거친 반사의 잡음이 커서 넓게, 나머지는 무늬를 지키려고 좁게.
  float loose = mix(0.022, 0.075, c0.a / u_samples) / sqrt(u_step) * sqrt(48.0 / u_samples);
  vec4 calm = vec4(0), neon = vec4(0);
  float sum = 0.0;
  for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
    ivec2 q = clamp(at + ivec2(x, y) * int(u_step), ivec2(0), size);
    vec4 c = texelFetch(u_calm, q, 0), n = texelFetch(u_neon, q, 0);
    vec3 dt = tone(c, n) - t0;
    float k = (3.0 - abs(float(x))) * (3.0 - abs(float(y)));
    float mark = abs(n.b - n0.b) / u_samples, depth = abs(n.a / max(n0.a, 1e-9) - 1.0);
    k *= exp(-dot(dt, dt) / (loose * loose) - mark * 40.0 - depth * 12.0 / u_step);
    calm += c * k; neon += n * k; sum += k;
  }
  o_calm = vec4(calm.rgb / sum, c0.a);
  o_neon = vec4(neon.rg / sum, n0.ba);
  if (u_last < 0.5) return;
  // 여기부터 o_neon.b는 표지가 아니라 바닥의 젖은 정도다(scene이 읽는다).
  float wet = 0.0;
  vec2 ray = (v_uv * 2.0 - 1.0) * u_extent;
  float fall = LOOK_DOWN - ray.y;
  if (c0.a > 0.0 && fall > 0.02) {
    // 아스팔트의 골재 — 물 밖으로 나온 알갱이가 저마다 다른 쪽으로 빛을 되쏜다. 잡음을 지운 뒤에 새기므로 함께 뭉개지지 않는다.
    vec2 p = vec2(ray.x, 1.0 + LOOK_DOWN * ray.y) * (EYE_HEIGHT / fall);
    wet = puddle(p);
    float foot = p.y * p.y / EYE_HEIGHT * dFdy(v_uv.y) * 2.0 * u_extent.y;      // 화소 하나가 덮는 깊이(m)
    float fine = gnoise(p * vec2(44.0, 17.0)) * smoothstep(0.075, 0.02, foot) + 0.8 * gnoise(p * vec2(19.0, 6.5)) * smoothstep(0.2, 0.05, foot);
    float grain = 1.0 + (1.5 * fine + 3.2 * max(fine - 0.28, 0.0)) * (1.0 - 0.85 * wet) * step(p.y, 27.0);
    grain = mix(1.0, max(grain, 0.25), c0.a / u_samples);
    o_calm.rgb *= grain; o_neon.rg *= grain;
  }
  o_neon.b = wet * u_samples;
}
