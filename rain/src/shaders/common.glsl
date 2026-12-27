// 모든 셰이더의 머리 아래 붙는다. GLASS_* · SIGN_* · BLADE_* · WET_* 상수는 renderer.zig가 domain에서 만들어 이 앞에 둔다.
const float PI = 3.14159265;
const vec3 NEON = vec3(1.0, 0.038, 0.016);      // 네온 가스의 붉은 주황(640nm 근처)을 Rec.709 선형으로
const float N_WATER = 1.333;

// ── 난수 · 노이즈 ──
uvec3 pcg3(uvec3 v) {
  v = v * 1664525u + 1013904223u;
  v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
  v ^= v >> 16u;
  v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
  return v;
}
vec3 hash3(vec2 p, float k) {
  return vec3(pcg3(uvec3(ivec3(ivec2(floor(p)), int(k)) + 32768))) * (1.0 / 4294967296.0);
}
// 격자의 난수 표(lattice.frag가 한 번 만든다). 한 칸에 이 자리와 오른쪽 자리의 기울기 — 픽셀마다 정수 곱셈으로 셈하면
// Gen9에서 그림 전체의 반이 난수 값이다. 256칸마다 되풀이된다.
uniform highp sampler2D u_lattice;
vec4 lattice(ivec2 i) { return texelFetch(u_lattice, i & 255, 0); }
// 칸 하나의 고른 난수 넷, 0..1. k로 다른 표처럼 쓴다.
vec4 dice(vec2 p, float k) { return lattice(ivec2(p) * ivec2(2, 1) + ivec2(37, 91) * int(k)) * 0.5 + 0.5; }
// 기울기 노이즈(5차 보간 — 굴절이 미분을 보므로 미분까지 매끄러워야 한다). 대략 -0.7..0.7.
float gnoise(vec2 p) {
  vec2 i = floor(p), f = p - i;
  vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  vec4 low = lattice(ivec2(i)), high = lattice(ivec2(i) + ivec2(0, 1));
  vec4 x = vec4(f.x, f.y, f.x - 1.0, f.y);
  vec4 l = low * x, h = high * (x - vec4(0, 1, 0, 1));
  return mix(mix(l.x + l.y, l.z + l.w, u.x), mix(h.x + h.y, h.z + h.w, u.x), u.y);
}

// 주차장 바닥의 젖은 정도 — 1이면 물이 고인 자리.
float puddle(vec2 p) { return smoothstep(0.02, 0.16, gnoise(p * vec2(0.42, 0.30)) + 0.35 * gnoise(p * 1.3)); }

// ── 앞유리 ──
const vec3 GLASS_N = vec3(0.0, GLASS_COS, GLASS_SIN);    // 바깥쪽
const vec3 GLASS_UP = vec3(0.0, GLASS_SIN, -GLASS_COS);  // 유리를 따라 위
vec2 glassPoint(vec2 ray) {
  float reach = GLASS_DISTANCE * GLASS_SIN / (GLASS_COS * ray.y + GLASS_SIN);
  return vec2(ray.x * reach, ray.y * reach * GLASS_SIN - (reach - GLASS_DISTANCE) * GLASS_COS);
}
vec2 wetCoord(vec2 mm) { return (mm - WET_ORIGIN) / WET_SIZE; }
