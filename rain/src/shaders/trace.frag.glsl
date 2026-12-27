// 앞유리 너머를 path tracing으로 한 표본씩 쌓는다. 장면은 서 있고 바뀌는 것은 네온의 밝기뿐이라, 빛을 낸 쪽마다 나눠 쌓아
// 두면 뒤에서 밝기만 곱해 더할 수 있다(빛은 선형이다).
//   o_calm  rgb = 네온이 아닌 빛, a = 젖은 바닥이 보이는 정도
//   o_neon  r = NO, g = VACANCY가 낸 빛의 양(색은 NEON), b = 표면의 표지, a = 깊이의 역수(둘은 denoise의 길잡이)
in vec2 v_uv;
layout(location = 0) out vec4 o_calm;
layout(location = 1) out vec4 o_neon;
uniform vec2 u_extent;    // 덮는 tan 범위의 반
uniform float u_sample;

// 표본의 자리는 난수가 아니라 고르게 채우는 수열이다(Richtmyer 격자 — 차원마다 소수의 제곱근만큼 나아간다). 화소마다 시작점만
// 난수로 흔들어(Cranley-Patterson) 이웃과 무늬가 맞지 않게 한다. 같은 겹 수에서 잡음이 크게 준다(RN-M1 plan).
const vec3 STEP[16] = vec3[16](
  vec3(0.41421356, 0.73205081, 0.23606798), vec3(0.64575131, 0.31662479, 0.60555128), vec3(0.12310563, 0.35889894, 0.79583152),
  vec3(0.38516481, 0.56776436, 0.08276253), vec3(0.40312424, 0.55743852, 0.85565460), vec3(0.28010989, 0.68114575, 0.81024968),
  vec3(0.18535277, 0.42614977, 0.54400375), vec3(0.88819442, 0.11043358, 0.43398113), vec3(0.84885780, 0.04987562, 0.14889157),
  vec3(0.34408043, 0.44030651, 0.63014581), vec3(0.26942767, 0.44552314, 0.70469991), vec3(0.79002000, 0.20655562, 0.28820573),
  vec3(0.52996409, 0.76696085, 0.84523258), vec3(0.15294644, 0.22847990, 0.45362405), vec3(0.52776701, 0.67478318, 0.82008320),
  vec3(0.89244400, 0.96480000, 0.10680000));
vec3 seed;
int dimension = 0;
vec3 rnd() {
  int k = dimension++ & 15;
  return fract(seed + float(k) * vec3(0.8191725, 0.6710436, 0.5497005) + u_sample * STEP[k]);
}

const int GROUND = 1, FACADE = 2, SLAB = 3, METAL = 4, CABINET = 5, VENDING = 6, CAR = 7, CARGLASS = 8, BULB = 9, CHROME = 10;
const float FRONT_Z = 29.0;      // 모텔 앞벽
const float RAIL_Z = 27.2;       // 이층 복도의 난간
const float UNIT = 3.9;          // 방 하나의 폭
const float TUBE = 0.016;        // 네온관 반지름

struct Hit { float t; vec3 n; int m; };

void ball(vec3 o, vec3 d, vec3 c, float radius, int m, inout Hit hit) {
  vec3 q = o - c;
  float b = dot(q, d), disc = b * b - dot(q, q) + radius * radius;
  if (disc <= 0.0) return;
  float t = -b - sqrt(disc);
  if (t > 1e-3 && t < hit.t) { hit.t = t; hit.m = m; hit.n = (q + d * t) / radius; }
}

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
  // 벽의 등갓 셋과 주차장의 수은등 — 빛의 세기는 lamp와 맞춘다(surface의 BULB).
  if (d.z > 0.0) {
    ball(o, d, vec3(-9.0, 2.55, 28.72), 0.10, BULB, h);
    ball(o, d, vec3(2.7, 2.55, 28.72), 0.10, BULB, h);
    ball(o, d, vec3(10.5, 5.6, 28.72), 0.10, BULB, h);
    ball(o, d, vec3(-12.5, 7.4, 25.5), 0.20, BULB, h);
  }
  // 보도의 턱과, 칸마다 놓인 콘크리트 멈춤턱.
  box(o, inv, vec3(-1.5, 0.07, 27.3), vec3(15.6, 0.075, 0.12), SLAB, h);
  if (d.y < 0.05) for (int k = -1; k < 2; k++) box(o, inv, vec3(-1.55 + 2.9 * float(k), 0.07, 26.0), vec3(0.85, 0.07, 0.09), SLAB, h);
  // 옆에 세운 차 한 대 — 몸통 · 지붕 · 바퀴 사이의 그늘.
  pebble(o, d, inv, vec3(6.6, 0.64, 22.5), vec3(0.92, 0.33, 2.2), vec3(1.05, 0.62, 9.0), CAR, h);
  pebble(o, d, inv, vec3(6.6, 1.05, 22.9), vec3(0.70, 0.36, 1.25), vec3(0.98, 0.50, 1.75), CARGLASS, h);
  box(o, inv, vec3(6.6, 0.17, 22.5), vec3(0.84, 0.20, 1.9), METAL, h);
  box(o, inv, vec3(6.6, 0.50, 20.27), vec3(0.88, 0.075, 0.07), CHROME, h);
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
// 관이 내는 빛. 유리관이라 가장자리는 비스듬히 보여 어둡고, 몇 뼘마다 판에 붙드는 검은 집게가 있다.
vec2 tubeLight(vec2 p) {
  vec2 d = tubes(p) / TUBE;
  vec2 body = sqrt(max(1.0 - d * d, 0.0));
  float clip = smoothstep(0.012, 0.018, abs(mod(p.y + 0.31 * p.x + 0.07, 0.42) - 0.21));
  return NEON_RADIANCE * 1.22 * body * mix(0.25, 1.0, clip);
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
    // 페인트칠한 블록 벽 — 줄눈, 칠의 얼룩, 처마에서 흘러내린 빗물 자국.
    vec2 course = vec2(p.x + 0.2 * mod(floor(p.y / 0.2), 2.0), p.y);
    float joint = min(abs(mod(course.x, 0.4) - 0.2) - 0.0, 0.2);
    joint = min(0.2 - joint, 0.1 - abs(mod(p.y, 0.2) - 0.1));
    float stain = 0.80 + 0.42 * gnoise(p.xy * vec2(3.1, 0.55)) + 0.22 * gnoise(p.xy * vec2(9.0, 1.7));
    vec3 a = vec3(0.30, 0.25, 0.20) * mix(0.62, 1.0, smoothstep(0.004, 0.016, joint)) * clamp(stain, 0.35, 1.15);
    a *= mix(0.55, 1.0, smoothstep(0.0, 0.45, y + 0.12 * gnoise(vec2(p.x * 2.0, fl))));
    vec3 glow = vec3(0);
    float f0 = 0.0, rough = 0.5;
    if (x > 0.35 && x < 1.25 && y < 2.1) {                                                 // 문 — 문틀, 판 넷, 손잡이, 호수
      vec2 w = vec2((x - 0.35) / 0.9, y / 2.1);
      a = vec3(0.05, 0.13, 0.12);
      vec2 cell = abs(fract(w * vec2(2.0, 2.0)) - 0.5);
      float groove = max(cell.x, cell.y);
      a *= groove > 0.34 && groove < 0.38 ? 0.45 : 1.0;
      if (min(w.x, 1.0 - w.x) < 0.05 || w.y > 0.975) a = vec3(0.34, 0.31, 0.26);
      if (length(vec2(x - 1.14, y - 0.98)) < 0.035) a = vec3(0.65, 0.55, 0.35);
      if (abs(x - 0.80) < 0.09 && abs(y - 1.62) < 0.05) a = vec3(0.62, 0.55, 0.36);
      f0 = 0.03; rough = 0.25;
    }
    if (x > 1.9 && x < 2.95 && y > 0.28 && y < 0.70) {                                     // 창 밑의 에어컨
      float slat = step(0.35, fract((y - 0.28) / 0.045));
      a = vec3(0.33, 0.32, 0.29) * (x > 2.62 || x < 1.95 || y > 0.66 ? 1.0 : 0.25 + 0.55 * slat);
      f0 = 0.04; rough = 0.3;
    }
    if (abs(x - 0.12) < 0.045) { a = vec3(0.26, 0.25, 0.23) * (0.7 + 0.3 * cos((x - 0.12) * 34.0)); f0 = 0.04; rough = 0.2; } // 빗물받이 홈통
    if (x > 1.62 && x < 3.22 && y > 0.78 && y < 2.06) {                                    // 창
      vec2 w = vec2((x - 1.62) / 1.6, (y - 0.78) / 1.28);
      bool frame = min(min(w.x, 1.0 - w.x) * 1.6, min(w.y, 1.0 - w.y) * 1.28) < 0.05 || abs(w.x - 0.5) < 0.012;
      if (frame) a = vec3(0.35, 0.34, 0.31);
      else {
        a = vec3(0.02); f0 = 0.04; rough = 0.03;
        float folds = 0.72 + 0.28 * sin(w.x * 74.0 + 3.0 * sin(w.x * 9.0));
        float body = exp(-3.2 * dot(w - vec2(0.42, 0.62), w - vec2(0.42, 0.62)));
        bool lit = (room == -2.0 && fl == 1.0) || (room == 2.0 && fl == 1.0) || (room == -4.0 && fl == 0.0);
        glow = (lit ? vec3(1.0, 0.50, 0.17) * 0.42 : vec3(0.10, 0.09, 0.08) * 0.02 * h.x) * folds * (0.35 + body);
      }
    }
    return Surface(a, rough, f0, glow);
  }
  if (m == SLAB) return Surface(vec3(0.20, 0.19, 0.18) * clamp(0.85 + 0.5 * gnoise(p.xz * vec2(1.7, 4.0) + p.y * 3.0), 0.4, 1.2), 0.16, 0.03, vec3(0));
  if (m == BULB) return Surface(vec3(0.0), 0.5, 0.0, p.x < -12.0 ? vec3(0.42, 0.95, 0.78) * 38.0 : vec3(1.0, 0.56, 0.22) * 17.0);
  if (m == CHROME) return Surface(vec3(0.05), 0.05, 0.55, vec3(0));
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
  // 판을 이은 자리와 볼트, 녹물.
  vec2 q = p.xy - SIGN_CENTER.xy;
  float seam = min(abs(abs(q.x) - 0.95), 9.0);
  a *= mix(0.45, 1.0, smoothstep(0.006, 0.014, seam));
  vec2 bolt = vec2(abs(mod(q.x, 0.62) - 0.31), abs(abs(q.y) - SIGN_HALF.y - 0.05));
  a *= length(bolt) < 0.022 ? 2.2 : 1.0;
  float rust = smoothstep(0.10, 0.45, gnoise(vec2(q.x * 5.0, q.y * 0.7)) + 0.25 * gnoise(q * 9.0));
  a = mix(a, vec3(0.10, 0.045, 0.022), 0.55 * rust);
  return Surface(a * (0.8 + 0.4 * gnoise(p.xy * 3.0)), 0.22, 0.04, vec3(0));
}

// 여럿 가운데 하나를 비율대로 고르는 한 걸음. 쓴 난수는 다시 0..1로 펴서 다음에 쓴다.
bool keep(inout float x, float share) {
  bool yes = x < share;
  x = clamp(yes ? x / share : (x - share) / max(1.0 - share, 1e-6), 0.0, 0.9999);
  return yes;
}

// 방향 l의 빛이 v 쪽으로 나가는 비율(cos를 곱한 것) — 퍼지는 반사와 물 묻은 겉면의 거친 반사. 겉면의 기울기는 표준편차가
// rough인 정규분포다(아래의 표본법과 같다).
float response(vec3 n, vec3 v, vec3 l, float albedo, float rough, float f0) {
  float nl = dot(n, l), nv = max(dot(n, v), 0.02);
  if (nl <= 0.0) return 0.0;
  vec3 h = normalize(l + v);
  float c2 = max(dot(n, h), 1e-3); c2 *= c2;
  float d = exp(-(1.0 - c2) / (c2 * 2.0 * rough * rough)) / (2.0 * PI * rough * rough * c2 * c2);
  float f = f0 > 0.0 ? f0 + (1.0 - f0) * pow(1.0 - clamp(dot(v, h), 0.0, 1.0), 5.0) : 0.0;
  float k = rough * 0.8;
  return albedo * nl / PI * (1.0 - f) + f * d * nl / (4.0 * mix(nl, 1.0, k) * mix(nv, 1.0, k));
}

// 면 위의 한 자리에 바로 닿는 빛. 광원마다 가림 없이 기여를 셈하고 그 비율로 하나를 골라 가림을 본다(RIS). 거친 반사까지 여기서
// 셈하므로, 튕긴 광선이 우연히 관이나 등에 맞기를 기다리지 않는다.
void direct(vec3 p, vec3 n, vec3 v, int m, Surface s, vec3 weight, inout vec3 calm, inout vec2 neon) {
  vec3 r = rnd();
  float grey = dot(s.albedo, vec3(0.3, 0.5, 0.2)), wide = max(s.rough, 0.16);
  if (m == CABINET && n.z < -0.5) {
    // 관은 판에서 5cm 떠 있다 — 긴 관이 가까운 판에 주는 빛.
    vec2 d = tubes(p.xy - SIGN_CENTER.xy);
    neon += weight.x * s.albedo.x * NEON_RADIANCE * TUBE * 0.05 / (d * d + 0.0025) * 0.6;
  } else {
    float total = 0.0, chosen = 0.0; int i = 0;
    for (int k = 0; k < 9; k++) {
      vec3 q = vec3(SIGN_CENTER.xy + letterAt(k), SIGN_CENTER.z - 0.05) - p;
      float d2 = dot(q, q); q /= sqrt(d2);
      float w = (response(n, v, q, s.albedo.x, wide, s.f0) + 1e-4) * max(0.15 + 0.85 * q.z, 0.0) * step(0.0, q.z) / d2;
      total += w;
      float share = w / max(total, 1e-12);
      if (keep(r.x, share)) { i = k; chosen = w; }
    }
    if (chosen > 0.0) {
      vec3 l = vec3(SIGN_CENTER.xy + letterAt(i) + (r.yz * 2.0 - 1.0) * LETTER, SIGN_CENTER.z - 0.05) - p;
      float d2 = dot(l, l); l /= sqrt(d2);
      float c = response(n, v, l, s.albedo.x, s.rough, s.f0) * max(0.15 + 0.85 * l.z, 0.0) * step(0.0, l.z);
      if (c > 0.0 && !blocked(p + n * 2e-3, l, sqrt(d2) - 0.02)) {
        float e = total / chosen * NEON_RADIANCE * TUBE * 2.0 * 2.2 * c / d2 * weight.x;
        if (i < 2) neon.x += e; else neon.y += e;
      }
    }
  }
  r = rnd();
  vec3 at = vec3(0), power = vec3(0);
  float total = 0.0, chosen = 0.0; int which = 0;
  for (int k = 0; k < LAMPS; k++) {
    vec3 q, w; lamp(k, q, w);
    vec3 l = q - p;
    float d2 = dot(l, l), g = dot(w, vec3(0.3, 0.5, 0.2)) * (response(n, v, l / sqrt(d2), grey, wide, s.f0) + 1e-4) / d2;
    total += g;
    float share = g / max(total, 1e-12);
    if (keep(r.x, share)) { at = q; power = w; chosen = g; which = k; }
  }
  if (chosen <= 0.0) return;      // 반올림 탓에 아무것도 안 뽑히는 일이 백만 번에 몇 번 있다 — 0으로 나누면 흰 점이 남는다
  vec3 l = at + (vec3(r.yz, r.x) - 0.5) * (which == 4 ? vec3(0.78, 1.6, 0.02) : vec3(0.2)) - p;
  float d2 = dot(l, l); l /= sqrt(d2);
  if (dot(n, l) <= 0.0 || blocked(p + n * 2e-3, l, sqrt(d2) - 0.35)) return;
  float shiny = response(n, v, l, 0.0, s.rough, s.f0);
  calm += weight * power * (s.albedo * dot(n, l) / PI + shiny) * total / chosen / d2;
}

// 비 속의 공기가 등 둘레에 만드는 빛무리. 점광원의 한 번 산란을 시선을 따라 적분한 닫힌 꼴로 광원마다의 몫을 셈하고, 그
// 비율로 하나를 고른 뒤 시선 위의 한 자리를 각도로 고르게 뽑아(equiangular sampling, Kulla 2012) 거기서 등이 보이는지
// 본다 — 간판과 기둥과 난간이 공기에 그늘을 드리운다.
float airlight(vec3 o, vec3 d, vec3 p, float far) {
  float b = dot(p - o, d);
  float h = max(length(p - o - d * b), 0.10);
  return (atan((far - b) / h) + atan(b / h)) / h;
}
bool lit(vec3 o, vec3 d, vec3 p, float far, float x) {
  float b = dot(p - o, d);
  float h = max(length(p - o - d * b), 0.10);
  vec3 at = o + d * clamp(b + h * tan(mix(-atan(b / h), atan((far - b) / h), x)), 0.05, far);
  vec3 l = p - at;
  float reach = length(l);
  return reach < 0.5 || !blocked(at, l / reach, reach - 0.42);
}
void air(vec3 o, vec3 d, float far, inout vec3 calm, inout vec2 neon) {
  vec3 r = rnd();
  vec3 at = vec3(0), power = vec3(0);
  float total = 0.0, chosen = 0.0;
  for (int k = 0; k < LAMPS - 1; k++) {
    vec3 q, w; lamp(k, q, w);
    float g = airlight(o, d, q, far) * dot(w, vec3(0.3, 0.5, 0.2));
    total += g;
    if (keep(r.x, g / max(total, 1e-12))) { at = q; power = w; chosen = g; }
  }
  if (chosen > 0.0 && lit(o, d, at, far, r.y)) calm += power * airlight(o, d, at, far) * total / chosen * 0.0013;
  r = rnd();
  total = chosen = 0.0;
  int i = 0;
  for (int k = 0; k < 9; k++) {
    float g = airlight(o, d, vec3(SIGN_CENTER.xy + letterAt(k), SIGN_CENTER.z - 0.05), far);
    total += g;
    if (keep(r.x, g / max(total, 1e-12))) { i = k; chosen = g; }
  }
  // 글자는 앞으로만 비친다 — 간판 뒤의 공기는 판의 그늘이다.
  if (lit(o, d, vec3(SIGN_CENTER.xy + letterAt(i), SIGN_CENTER.z - 0.05), far, r.y)) {
    if (i < 2) neon.x += total * 0.0048; else neon.y += total * 0.0048;
  }
}

void main() {
  ivec2 px = ivec2(gl_FragCoord.xy);
  seed = vec3(pcg3(uvec3(px, 13))) * (1.0 / 4294967296.0);
  vec3 r = rnd();
  // 화소 안에서 삼각 필터로 흔든다.
  vec2 j = vec2(r.x + r.y, rnd().x + r.z) - 1.0;
  vec2 ray = (v_uv * 2.0 - 1.0) * u_extent + j * vec2(dFdx(v_uv.x), dFdy(v_uv.y)) * 2.0 * u_extent * 0.75;
  vec3 o = vec3(0.0, EYE_HEIGHT, 0.0);
  vec3 d = normalize(vec3(ray.x, ray.y - LOOK_DOWN, 1.0 + LOOK_DOWN * ray.y));

  vec3 calm = vec3(0), weight = vec3(1);
  vec2 neon = vec2(0);
  float ground = 0.0, mark = 0.0;
  Hit h = trace(o, d);
  float seen = min(h.t, 90.0);
  air(o, d, seen, calm, neon);
  // 한 번 퍼진 빛이 다시 웅덩이에 모이는 경로는 드물고 아주 밝아 점으로 남는다. 지나온 면만큼 다음 면도 거칠다고 본다(path regularization).
  float blurred = 0.0;
  for (int bounce = 0; bounce < 3; bounce++) {
    if (h.m == 0) { calm += weight * sky(d); break; }
    vec3 p = o + d * h.t;
    vec3 n = h.n;
    Surface s = surface(h.m, p);
    s.rough = max(s.rough, blurred);
    if (bounce == 0) { mark = float(h.m) + 0.5 * s.rough + 0.25 * dot(s.albedo, vec3(1)) + abs(n.x) * 0.3 + abs(n.y) * 0.2; ground = h.m == GROUND ? 1.0 : 0.0; }
    // 등과 관은 direct가 이미 셈했다 — 튕긴 광선이 맞은 것은 다시 더하지 않는다.
    if (bounce == 0 || (h.m != VENDING && h.m != BULB)) calm += weight * s.glow;
    if (bounce == 0 && h.m == CABINET && n.z < -0.5) neon += tubeLight(p.xy - SIGN_CENTER.xy);
    if (bounce == 2) break;
    r = rnd();
    float g = sqrt(-2.0 * log(max(r.x, 1e-6))) * s.rough, a = r.y * 2.0 * PI;
    vec3 tx = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0))), ty = cross(n, tx);
    vec3 m = normalize(n + tx * g * cos(a) + ty * g * sin(a));
    vec3 rd = reflect(d, m);
    float f = s.f0 > 0.0 ? s.f0 + (1.0 - s.f0) * pow(1.0 - clamp(-dot(d, m), 0.0, 1.0), 5.0) : 0.0;
    if (dot(rd, n) <= 0.0) f = 0.0;
    direct(p, n, -d, h.m, s, weight, calm, neon);
    float pick = f > 0.0 ? clamp(f + 0.2, 0.25, 0.9) : 0.0;
    if (r.z < pick) { weight *= f / pick; d = rd; blurred = s.rough; }
    else {
      blurred = 0.35;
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
  o_neon = vec4(min(neon, vec2(48.0)), mark, 1.0 / seen);
}
