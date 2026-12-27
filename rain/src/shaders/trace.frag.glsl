// 앞유리 너머를 path tracing으로 한 표본씩 쌓는다. 장면은 서 있고 바뀌는 것은 네온의 밝기뿐이라, 빛을 낸 쪽마다 나눠 쌓아
// 두면 뒤에서 밝기만 곱해 더할 수 있다(빛은 선형이다).
//   o_calm  rgb = 네온이 아닌 빛, a = 젖은 바닥이 보이는 정도
//   o_neon  r = NO, g = VACANCY가 낸 빛의 양(색은 NEON)
in vec2 v_uv;
layout(location = 0) out vec4 o_calm;
layout(location = 1) out vec4 o_neon;
uniform vec2 u_extent;    // 덮는 tan 범위의 반
uniform float u_sample;

uvec3 seed;
vec3 rnd() { seed = pcg3(seed + 0x9E3779B9u); return vec3(seed) * (1.0 / 4294967296.0); }

const int GROUND = 1, FACADE = 2, SLAB = 3, METAL = 4, CABINET = 5, VENDING = 6, CAR = 7, CARGLASS = 8;
const float FRONT_Z = 29.0;      // 모텔 앞벽
const float RAIL_Z = 27.2;       // 이층 복도의 난간
const float UNIT = 3.9;          // 방 하나의 폭
const float TUBE = 0.016;        // 네온관 반지름

struct Hit { float t; vec3 n; int m; };

void box(vec3 o, vec3 inv, vec3 c, vec3 h, int m, inout Hit hit) {
  vec3 a = (c - h - o) * inv, b = (c + h - o) * inv;
  vec3 lo = min(a, b), hi = max(a, b);
  float n = max(max(lo.x, lo.y), lo.z), f = min(min(hi.x, hi.y), hi.z);
  if (n < f && n > 1e-3 && n < hit.t) {
    hit.t = n; hit.m = m;
    hit.n = -sign(inv) * step(vec3(n - 1e-5), lo);
    hit.n = normalize(hit.n);
  }
}

// 상자와 타원체가 겹친 자리 — 귀가 둥근 덩어리.
void pebble(vec3 o, vec3 d, vec3 inv, vec3 c, vec3 h, vec3 radii, int m, inout Hit hit) {
  vec3 a = (c - h - o) * inv, b = (c + h - o) * inv, lo = min(a, b), hi = max(a, b);
  vec3 eo = (o - c) / radii, ed = d / radii;
  float ea = dot(ed, ed), eb = dot(eo, ed), disc = eb * eb - ea * (dot(eo, eo) - 1.0);
  if (disc <= 0.0) return;
  float flat_ = max(max(lo.x, lo.y), lo.z), round_ = (-eb - sqrt(disc)) / ea, n = max(flat_, round_);
  if (n < min(min(min(hi.x, hi.y), hi.z), (-eb + sqrt(disc)) / ea) && n > 1e-3 && n < hit.t) {
    hit.t = n; hit.m = m;
    hit.n = round_ > flat_ ? normalize((eo + ed * n) / radii) : normalize(-sign(inv) * step(vec3(flat_ - 1e-5), lo));
  }
}

// 난간 · 기둥은 얇은 평면의 무늬다.
bool railing(vec2 p) {
  float post = abs(mod(p.x + 1.1, UNIT) - UNIT * 0.5);
  if (post < 0.07 && p.y < 6.2) return true;
  if (p.y < 3.1 || p.y > 4.15) return false;
  if (p.y > 4.08 || p.y < 3.2) return true;
  return abs(mod(p.x, 0.16) - 0.08) < 0.014;
}

Hit trace(vec3 o, vec3 d) {
  Hit h = Hit(1e9, vec3(0), 0);
  vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0))) * 1e-9);
  if (d.y < 0.0) { h.t = -o.y * inv.y; h.n = vec3(0, 1, 0); h.m = GROUND; }
  float t = (FRONT_Z - o.z) * inv.z;
  if (t > 1e-3 && t < h.t) {
    vec3 p = o + d * t;
    if (p.x > -17.0 && p.x < 14.0 && p.y < 6.4) { h.t = t; h.n = vec3(0, 0, -1); h.m = FACADE; }
  }
  t = (RAIL_Z - o.z) * inv.z;
  if (t > 1e-3 && t < h.t) {
    vec3 p = o + d * t;
    if (p.x > -17.0 && p.x < 14.0 && p.y > 0.0 && railing(p.xy)) { h.t = t; h.n = vec3(0, 0, -sign(d.z)); h.m = METAL; }
  }
  box(o, inv, vec3(-1.5, 3.0, 28.1), vec3(15.6, 0.11, 0.95), SLAB, h);
  box(o, inv, vec3(-1.5, 6.4, 28.6), vec3(16.0, 0.13, 1.75), SLAB, h);
  box(o, inv, vec3(SIGN_CENTER.xy, SIGN_CENTER.z + 0.2), vec3(SIGN_HALF + 0.17, 0.17), CABINET, h);
  box(o, inv, vec3(SIGN_CENTER.x - 1.7, 0.9, SIGN_CENTER.z + 0.2), vec3(0.09, 0.95, 0.09), METAL, h);
  box(o, inv, vec3(SIGN_CENTER.x + 1.7, 0.9, SIGN_CENTER.z + 0.2), vec3(0.09, 0.95, 0.09), METAL, h);
  box(o, inv, vec3(6.9, 0.95, 28.4), vec3(0.47, 0.93, 0.4), VENDING, h);
  // 옆에 세운 차 한 대 — 몸통 · 지붕 · 바퀴 사이의 그늘.
  pebble(o, d, inv, vec3(6.6, 0.64, 22.5), vec3(0.92, 0.33, 2.2), vec3(1.05, 0.62, 9.0), CAR, h);
  pebble(o, d, inv, vec3(6.6, 1.05, 22.9), vec3(0.70, 0.36, 1.25), vec3(0.98, 0.50, 1.75), CARGLASS, h);
  box(o, inv, vec3(6.6, 0.17, 22.5), vec3(0.84, 0.20, 1.9), METAL, h);
  return h;
}
bool blocked(vec3 o, vec3 d, float far) { return trace(o, d).t < far; }

// ── 글자 ──
float seg(vec2 p, vec2 a, vec2 b) {
  p -= a; b -= a;
  return length(p - b * clamp(dot(p, b) / dot(b, b), 0.0, 1.0));
}
const vec2 LETTER = vec2(0.25, 0.44);     // 글자의 반폭 · 반높이(m)
float round_o(vec2 p) {                    // 둥근 상자의 외곽선
  vec2 q = abs(p) - LETTER + 0.2;
  return abs(length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.2);
}
float glyph(int c, vec2 p) {
  float a = LETTER.x, b = LETTER.y;
  if (c == 0) return min(min(seg(p, vec2(-a, -b), vec2(-a, b)), seg(p, vec2(-a, b), vec2(a, -b))), seg(p, vec2(a, -b), vec2(a, b))); // N
  if (c == 1) return round_o(p);                                                                                                      // O
  if (c == 2) return min(seg(p, vec2(-a, b), vec2(0, -b)), seg(p, vec2(a, b), vec2(0, -b)));                                          // V
  if (c == 3) return min(min(seg(p, vec2(-a, -b), vec2(0, b)), seg(p, vec2(a, -b), vec2(0, b))), seg(p, vec2(-a * 0.62, -b * 0.25), vec2(a * 0.62, -b * 0.25))); // A
  if (c == 4) {                                                                                                                       // C
    if (p.x > 0.0 && abs(p.y) < 0.2) return length(vec2(p.x - a, abs(p.y) - 0.2));
    return round_o(p);
  }
  return min(min(seg(p, vec2(-a, b), vec2(0, 0.02)), seg(p, vec2(a, b), vec2(0, 0.02))), seg(p, vec2(0, 0.02), vec2(0, -b)));          // Y
}
const int WORDS[9] = int[9](0, 1, 2, 3, 4, 3, 0, 4, 5);          // NO / VACANCY
const float ROW = 0.565, PITCH = 0.74;
vec2 letterAt(int i) {
  return i < 2 ? vec2((float(i) - 0.5) * PITCH, ROW) : vec2((float(i) - 5.0) * PITCH, -ROW);
}
// 판 위의 자리 p(간판 가운데 기준)에서 두 낱말의 관까지의 거리.
vec2 tubes(vec2 p) {
  vec2 d = vec2(9.0);
  for (int k = 0; k < 2; k++) {
    float n = k == 0 ? 0.5 : 3.0, y = k == 0 ? ROW : -ROW;
    float i = clamp(round(p.x / PITCH + n), 0.0, 2.0 * n);
    int c = WORDS[int(i) + k * 2];
    d[k] = glyph(c, p - vec2((i - n) * PITCH, y));
  }
  return d;
}
const float NEON_RADIANCE = 34.0;
// 관이 내는 빛. width가 관보다 크면 같은 빛의 양을 넓게 편다 — 거친 반사의 잡음을 줄인다.
vec2 tubeLight(vec2 p, float width) {
  vec2 d = tubes(p);
  if (width < TUBE) return NEON_RADIANCE * (1.0 - smoothstep(TUBE * 0.75, TUBE * 1.1, d));
  return NEON_RADIANCE * 2.0 * TUBE / (width * 1.7725) * exp(-d * d / (width * width));
}

// ── 네온이 아닌 등 ──
const int LAMPS = 6;
void lamp(int i, out vec3 p, out vec3 power) {
  if (i == 0)      { p = vec3(-12.5, 7.4, 25.5); power = vec3(0.42, 0.95, 0.78) * 15.0; }  // 수은등
  else if (i == 1) { p = vec3(-9.0, 2.55, 28.5); power = vec3(1.0, 0.56, 0.22) * 2.2; }   // 문 옆 등 셋
  else if (i == 2) { p = vec3(2.7, 2.55, 28.5);  power = vec3(1.0, 0.56, 0.22) * 1.7; }
  else if (i == 3) { p = vec3(10.5, 5.6, 28.5);  power = vec3(1.0, 0.60, 0.26) * 1.9; }
  else if (i == 4) { p = vec3(6.9, 1.1, 27.75);  power = vec3(0.50, 0.78, 1.0) * 2.6; }   // 자판기
  else             { p = vec3(6.0, 9.0, -14.0);  power = vec3(1.0, 0.55, 0.20) * 16.0; }  // 등 뒤 길가의 나트륨등
}

vec3 sky(vec3 d) {
  return vec3(0.0085, 0.0092, 0.0125) + vec3(0.017, 0.012, 0.009) * exp(-max(d.y, 0.0) * 6.0);
}

struct Surface { vec3 albedo; float rough; float f0; vec3 glow; };
float puddle(vec2 p) { return smoothstep(0.02, 0.16, gnoise(p * vec2(0.42, 0.30)) + 0.35 * gnoise(p * 1.3)); }

Surface surface(int m, vec3 p) {
  if (m == GROUND) {
    float wet = puddle(p.xz);
    float grain = 0.75 + 0.5 * hash3(p.xz * 70.0, 1.0).x;
    vec3 a = vec3(0.035, 0.035, 0.038) * grain;
    float line = abs(mod(p.x + 1.5, 2.9) - 1.45);
    if (line < 0.055 && p.z > 21.5 && p.z < 26.3) a = vec3(0.32, 0.31, 0.27) * (0.6 + 0.4 * grain);
    if (p.z > 27.0) a = vec3(0.13, 0.125, 0.12);
    return Surface(a * mix(1.0, 0.6, wet), mix(0.17, 0.035, wet), 0.02, vec3(0));
  }
  if (m == FACADE) {
    float fl = p.y > 3.0 ? 1.0 : 0.0;
    float y = p.y - fl * 3.1;
    float room = floor((p.x + 1.1) / UNIT);
    float x = p.x + 1.1 - room * UNIT;
    vec3 h = hash3(vec2(room, fl), 3.0);
    vec3 a = vec3(0.30, 0.25, 0.20) * (0.93 + 0.07 * step(0.04, mod(p.y, 0.24)));
    vec3 glow = vec3(0);
    if (x > 0.35 && x < 1.25 && y < 2.1) a = vec3(0.05, 0.13, 0.12);                       // 문
    if (x > 1.62 && x < 3.22 && y > 0.78 && y < 2.06) {                                    // 창
      vec2 w = vec2((x - 1.62) / 1.6, (y - 0.78) / 1.28);
      bool frame = min(min(w.x, 1.0 - w.x) * 1.6, min(w.y, 1.0 - w.y) * 1.28) < 0.05 || abs(w.x - 0.5) < 0.012;
      if (frame) a = vec3(0.35, 0.34, 0.31);
      else {
        a = vec3(0.02);
        float folds = 0.72 + 0.28 * sin(w.x * 74.0 + 3.0 * sin(w.x * 9.0));
        float body = exp(-3.2 * dot(w - vec2(0.42, 0.62), w - vec2(0.42, 0.62)));
        bool lit = (room == -2.0 && fl == 1.0) || (room == 2.0 && fl == 1.0) || (room == -4.0 && fl == 0.0);
        glow = (lit ? vec3(1.0, 0.50, 0.17) * 0.42 : vec3(0.10, 0.09, 0.08) * 0.02 * h.x) * folds * (0.35 + body);
      }
    }
    return Surface(a, 0.5, 0.0, glow);
  }
  if (m == SLAB) return Surface(vec3(0.20, 0.19, 0.18), 0.4, 0.0, vec3(0));
  if (m == METAL) return Surface(vec3(0.10, 0.10, 0.10), 0.3, 0.04, vec3(0));
  if (m == VENDING) {
    vec2 q = p.xy - vec2(6.9, 0.95);
    float face = step(abs(q.x), 0.40) * step(abs(q.y), 0.84) * step(p.z, 28.01);
    float shelf = 0.35 + 0.65 * step(0.09, mod(q.y + 0.02, 0.27));
    vec3 cans = 0.45 + 0.55 * hash3(floor(vec2(q.x / 0.10, q.y / 0.27)) + 40.0, 5.0);
    return Surface(vec3(0.10, 0.12, 0.16), 0.3, 0.04, face * (q.y > 0.5 ? vec3(0.55, 0.80, 1.0) * 1.5 : vec3(0.60, 0.82, 1.0) * cans * shelf * 0.8));
  }
  if (m == CAR) {
    bool tail = p.z < 20.35 && abs(abs(p.x - 6.6) - 0.7) < 0.14 && abs(p.y - 0.70) < 0.07;
    return Surface(tail ? vec3(0.25, 0.02, 0.02) : vec3(0.03, 0.035, 0.05), 0.06, 0.05, vec3(0));
  }
  if (m == CARGLASS) return Surface(vec3(0.01), 0.03, 0.05, vec3(0));
  // 간판 상자: 칠이 바랜 짙은 철판.
  float edge = step(SIGN_HALF.x + 0.10, abs(p.x - SIGN_CENTER.x)) + step(SIGN_HALF.y + 0.10, abs(p.y - SIGN_CENTER.y));
  vec3 a = edge > 0.0 ? vec3(0.30, 0.28, 0.25) : vec3(0.045, 0.05, 0.055);
  return Surface(a * (0.8 + 0.4 * gnoise(p.xy * 3.0)), 0.35, 0.03, vec3(0));
}

// 면 위의 한 자리에 바로 닿는 빛. 네온은 글자 하나, 등은 하나를 골라 본다.
void direct(vec3 p, vec3 n, int m, vec3 albedo, vec3 weight, inout vec3 calm, inout vec2 neon) {
  vec3 r = rnd();
  bool face = m == CABINET && n.z < -0.5;
  if (face) {
    // 관은 판에서 5cm 떠 있다 — 긴 관이 가까운 판에 주는 빛.
    vec2 d = tubes(p.xy - SIGN_CENTER.xy);
    neon += weight.x * albedo.x * NEON_RADIANCE * TUBE * 0.05 / (d * d + 0.0025) * 0.6;
  } else {
    int i = int(min(r.x * 9.0, 8.0));
    vec3 l = vec3(SIGN_CENTER.xy + letterAt(i) + (r.yz * 2.0 - 1.0) * LETTER, SIGN_CENTER.z - 0.05) - p;
    float d2 = dot(l, l); l /= sqrt(d2);
    float c = dot(n, l) * max(0.15 + 0.85 * l.z, 0.0) * step(0.0, l.z);
    if (c > 0.0 && !blocked(p + n * 2e-3, l, sqrt(d2) - 0.02)) {
      float e = 9.0 * NEON_RADIANCE * TUBE * 2.0 * 2.2 * c / (d2 * PI) * albedo.x * weight.x;
      if (i < 2) neon.x += e; else neon.y += e;
    }
  }
  vec3 q, power;
  lamp(int(min(rnd().x * float(LAMPS), float(LAMPS) - 1.0)), q, power);
  vec3 l = q + (rnd() - 0.5) * 0.25 - p;
  float d2 = dot(l, l); l /= sqrt(d2);
  float c = dot(n, l);
  if (c > 0.0 && !blocked(p + n * 2e-3, l, sqrt(d2) - 0.3)) calm += weight * albedo * power * float(LAMPS) * c / (d2 * PI);
}

// 비 속의 공기가 등 둘레에 만드는 빛무리 — 점광원의 한 번 산란을 시선을 따라 적분한 닫힌 꼴.
float airlight(vec3 o, vec3 d, vec3 p, float far) {
  float b = dot(p - o, d);
  float h = max(length(p - o - d * b), 0.10);
  return (atan((far - b) / h) + atan(b / h)) / h;
}

void main() {
  ivec2 px = ivec2(gl_FragCoord.xy);
  seed = uvec3(px, int(u_sample) * 7919 + 13);
  vec3 r = rnd();
  // 화소 안에서 삼각 필터로 흔든다.
  vec2 j = vec2(r.x + r.y, rnd().x + r.z) - 1.0;
  vec2 ray = (v_uv * 2.0 - 1.0) * u_extent + j * vec2(dFdx(v_uv.x), dFdy(v_uv.y)) * 2.0 * u_extent * 0.75;
  vec3 o = vec3(0.0, EYE_HEIGHT, 0.0);
  vec3 d = normalize(vec3(ray.x, ray.y - LOOK_DOWN, 1.0 + LOOK_DOWN * ray.y));

  vec3 calm = vec3(0), weight = vec3(1);
  vec2 neon = vec2(0);
  float ground = 0.0;
  Hit h = trace(o, d);
  float seen = min(h.t, 90.0);
  for (int i = 0; i < LAMPS - 1; i++) { vec3 q, w; lamp(i, q, w); calm += w * airlight(o, d, q, seen) * 0.0011; }
  for (int i = 0; i < 9; i++) {
    float a = airlight(o, d, vec3(SIGN_CENTER.xy + letterAt(i), SIGN_CENTER.z - 0.05), seen) * 0.0042;
    if (i < 2) neon.x += a; else neon.y += a;
  }
  for (int bounce = 0; bounce < 3; bounce++) {
    if (h.m == 0) { calm += weight * sky(d); break; }
    vec3 p = o + d * h.t;
    vec3 n = h.n;
    Surface s = surface(h.m, p);
    if (bounce == 0 && h.m == GROUND) ground = 1.0;
    calm += weight * s.glow;
    if (h.m == CABINET && n.z < -0.5) neon += weight.x * tubeLight(p.xy - SIGN_CENTER.xy, bounce == 0 ? 0.0 : 0.10);
    if (bounce == 2) break;
    r = rnd();
    float g = sqrt(-2.0 * log(max(r.x, 1e-6))) * s.rough, a = r.y * 2.0 * PI;
    vec3 tx = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0))), ty = cross(n, tx);
    vec3 m = normalize(n + tx * g * cos(a) + ty * g * sin(a));
    vec3 rd = reflect(d, m);
    float f = s.f0 > 0.0 ? s.f0 + (1.0 - s.f0) * pow(1.0 - clamp(-dot(d, m), 0.0, 1.0), 5.0) : 0.0;
    if (dot(rd, n) <= 0.0) f = 0.0;
    direct(p, n, h.m, s.albedo, weight * (1.0 - f), calm, neon);
    float pick = f > 0.0 ? clamp(f + 0.2, 0.25, 0.9) : 0.0;
    if (r.z < pick) { weight *= f / pick; d = rd; }
    else {
      vec3 q = rnd();
      float z = 1.0 - 2.0 * q.x, ph = q.y * 2.0 * PI;
      d = normalize(n + vec3(sqrt(max(1.0 - z * z, 0.0)) * vec2(cos(ph), sin(ph)), z) * 0.999);
      weight *= s.albedo * (1.0 - f) / (1.0 - pick);
    }
    o = p + n * 2e-3;
    h = trace(o, d);
  }
  // 드문 밝은 표본이 점으로 남지 않게 누른다.
  o_calm = vec4(min(calm, vec3(24.0)), ground);
  o_neon = vec4(min(neon, vec2(48.0)), 0.0, 1.0);
}
