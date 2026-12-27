// 차 안 — 계기판 · 운전대 · 룸미러 · 기둥. 서 있으므로 한 번만 쌓는다. 눈 가까이라 조리개로 흐려진다.
//   o_lit    r = 간판 쪽에서 오는 빛, g = 바깥의 흐린 빛, b = 시계의 빛, a = 가린 정도
//   o_from   rg = 그 빛이 지나온 유리의 자리(mm) — composite가 물의 초점 무늬를 거기서 읽는다. b = 룸미러에 비친 등 뒤의 등
in vec2 v_uv;
layout(location = 0) out vec4 o_lit;
layout(location = 1) out vec4 o_from;
uniform vec2 u_extent;
uniform float u_sample;

float slab(vec3 p, vec3 h, float r) { vec3 q = abs(p) - h + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
float rod(vec3 p, vec3 a, vec3 b, float r) { p -= a; b -= a; return length(p - b * clamp(dot(p, b) / dot(b, b), 0.0, 1.0)) - r; }
const vec3 CLOCK = vec3(0.128, -0.107, 0.585);
vec2 map(vec3 p) {
  // 계기판: 앞유리 쪽으로 낮아지는 등.
  float crown = -0.121 - 0.10 * p.x * p.x - 0.25 * max(p.z - 0.60, 0.0) - 2.2 * pow(max(0.50 - p.z, 0.0), 2.0);
  vec2 d = vec2((p.y - crown) * 0.8, 1.0);
  vec3 q = (p - vec3(0.0, -0.140, 0.475)) / vec3(0.150, 0.044, 0.075);
  d.x = min(d.x, (length(q) - 1.0) * 0.042);                                    // 계기 덮개
  d.x = min(d.x, slab(p - CLOCK - vec3(0, 0.0, 0.016), vec3(0.030, 0.0125, 0.016), 0.005));
  vec3 w = p - vec3(0.0, -0.238, 0.352);                                         // 운전대
  float tilt = 0.42; w.yz = mat2(cos(tilt), -sin(tilt), sin(tilt), cos(tilt)) * w.yz;
  float wheel = length(vec2(length(w.xy) - 0.178, w.z)) - 0.0125;
  if (wheel < d.x) d = vec2(wheel, 2.0);
  float mirror = slab(p - vec3(0.151, 0.094, 0.42), vec3(0.060, 0.021, 0.009), 0.012);
  mirror = min(mirror, rod(p, vec3(0.151, 0.10, 0.43), vec3(0.15, 0.16, 0.46), 0.006));
  if (mirror < d.x) d = vec2(mirror, 3.0);
  float pillar = rod(p, vec3(-0.268, -0.16, 0.645), vec3(-0.170, 0.21, 0.415), 0.013);
  pillar = min(pillar, (0.0995 + 0.05 * p.x * p.x - p.y) * 0.9 + max(p.z - 0.47, 0.0));      // 천장 끝
  if (pillar < d.x) d = vec2(pillar, 4.0);
  return d;
}
vec3 normal(vec3 p) {
  vec2 e = vec2(4e-4, 0.0);
  return normalize(vec3(map(p + e.xyy).x - map(p - e.xyy).x, map(p + e.yxy).x - map(p - e.yxy).x, map(p + e.yyx).x - map(p - e.yyx).x));
}
float march(vec3 o, vec3 d, float far) {
  float t = 0.004;
  for (int i = 0; i < 72; i++) {
    float h = map(o + d * t).x;
    if (h < 2e-4) return t;
    t += h;
    if (t > far) break;
  }
  return -1.0;
}
void main() {
  vec3 r = vec3(pcg3(uvec3(uvec2(gl_FragCoord.xy), uint(u_sample) + 77u))) * (1.0 / 4294967296.0);
  vec3 r2 = vec3(pcg3(uvec3(uvec2(gl_FragCoord.xy), uint(u_sample) + 4177u))) * (1.0 / 4294967296.0);
  vec2 ray = (v_uv * 2.0 - 1.0 + (r2.xy - 0.5) * 2.0 * vec2(dFdx(v_uv.x), dFdy(v_uv.y))) * u_extent;
  // 바깥에 맞은 조리개.
  vec2 lens = sqrt(r.x) * vec2(cos(r.y * 2.0 * PI), sin(r.y * 2.0 * PI)) * 0.0015;
  vec3 o = vec3(lens, 0.0), d = normalize(vec3(ray, 1.0));
  float t = 0.24;
  bool hit = false;
  vec2 m = vec2(0);
  for (int i = 0; i < 90; i++) {
    m = map(o + d * t);
    if (m.x < 3e-4) { hit = true; break; }
    t += m.x;
    if (t > 0.82) break;
  }
  o_lit = vec4(0); o_from = vec4(0);
  if (!hit) return;
  vec3 p = o + d * t, n = normal(p);
  float grain = 0.86 + 0.28 * hash3(p.xz * 900.0, 2.0).x;
  float albedo = m.y == 3.0 ? 0.03 : m.y == 2.0 ? 0.045 : m.y == 4.0 ? 0.16 : 0.055 * grain;
  float gloss = m.y == 2.0 ? 0.10 : m.y == 3.0 ? 0.12 : 0.045;
  // 간판의 빛은 물을 지나며 흩어져 몇 도 넓이로 온다.
  vec3 l = normalize(vec3(-0.035, 0.115, 1.0) + (vec3(r.z, r2.z, 0.5) - 0.5) * vec3(0.55, 0.42, 0.0));
  vec3 half_ = normalize(l - d);
  float open = march(p + n * 1.5e-3, l, 0.5) < 0.0 ? 1.0 : 0.0;
  float sheen = gloss * pow(max(dot(n, half_), 0.0), 36.0) * (0.25 + 4.0 * pow(1.0 - max(dot(-d, half_), 0.0), 5.0));
  o_lit.r = open * (albedo * max(dot(n, l), 0.0) + sheen);
  o_lit.g = albedo * (0.5 + 0.5 * dot(n, normalize(vec3(0, 0.7, 0.7)))) + 0.02 * gloss;
  vec3 c = CLOCK + vec3(0, 0, -0.004) - p;
  o_lit.b = albedo * max(dot(n, normalize(c)), 0.0) * 0.00035 / (dot(c, c) + 1e-4);
  float amber = 0.0;
  if (m.y == 3.0 && n.z < -0.8) {
    // 룸미러에는 뒷유리가 비친다 — 길가의 나트륨등에 젖은 흐린 창.
    vec2 q = (p.xy - vec2(0.148, 0.094)) / vec2(0.044, 0.0115);
    float window = smoothstep(1.15, 0.75, max(abs(q.x + 0.25 * q.y), abs(q.y)));
    float beads = 0.5 + 0.9 * gnoise(p.xy * vec2(420.0, 260.0)) + 0.5 * gnoise(p.xy * vec2(900.0, 700.0));
    amber = window * (0.004 + 0.10 * max(beads, 0.0) * exp(-3.5 * dot(q - vec2(-0.35, 0.1), q - vec2(-0.35, 0.1))));
  }
  o_lit.a = 1.0;
  // 유리의 자리는 가운데 방향으로만 구한다. 흔든 방향의 평균은 물방울만 한 잡음을 남겨 초점 무늬가 알갱이가 된다.
  vec3 mean = normalize(vec3(-0.035, 0.115, 1.0));
  float up = (GLASS_DISTANCE * 0.001 * GLASS_SIN - dot(GLASS_N, p)) / dot(GLASS_N, mean);
  vec3 g = (p + mean * up) * 1000.0;
  o_from = vec4(g.x, dot(g - vec3(0, 0, GLASS_DISTANCE), GLASS_UP), amber, 0.0);
}
