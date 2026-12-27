// 운전석에서 본 화면 — 시선이 유리의 물을 지나며 꺾여(Snell) 바깥의 어디를 보는지 찾고, 와이퍼와 차 안을 그 앞에 얹는다.
in vec2 v_uv;
layout(location = 0) out vec4 o_color;
uniform sampler2D u_near;       // 정면의 바깥(또렷한 것)
uniform sampler2D u_wide;       // 물방울이 끌어오는 넓은 바깥
uniform sampler2D u_height;
uniform sampler2D u_film;
uniform sampler2D u_lit;
uniform sampler2D u_from;
uniform vec2 u_screen;          // 화면의 tan 반폭 · 반높이
uniform vec2 u_near_extent;
uniform vec2 u_wide_extent;
uniform float u_smear;          // 번짐을 읽는 mip
uniform float u_near_size;      // tan 하나에 든 칸 수
uniform float u_wide_size;
uniform vec2 u_sway;            // 숨 쉬는 머리의 움직임(mm)
uniform vec2 u_blade;           // 셔터가 열린 동안의 날의 각(from, to)
uniform float u_cabin_samples;
uniform float u_time;
uniform float u_defocus;        // 시계가 흐려지는 원반의 반지름(tan)
uniform vec2 u_clock;           // 네 숫자를 이은 수, PM이면 1
uniform float u_neon;           // 간판 전체의 밝기

float height(vec2 mm) { return texture(u_height, wetCoord(mm)).r; }

// width는 이 픽셀이 바깥에서 덮는 넓이(tan).
vec3 outside(vec3 d, float width) {
  if (d.z < 0.12) d.z = 0.12;
  vec2 q = d.xy / d.z;
  vec2 k = abs(q) / u_near_extent;
  float near = 1.0 - smoothstep(0.93, 0.99, max(k.x, k.y));
  vec3 c = vec3(0);
  if (near > 0.0) c += near * textureLod(u_near, q / u_near_extent * 0.5 + 0.5, log2(width * u_near_size)).rgb;
  if (near < 1.0) c += (1.0 - near) * textureLod(u_wide, clamp(q / u_wide_extent, -0.995, 0.995) * 0.5 + 0.5, log2(width * u_wide_size)).rgb;
  return c;
}

float span(float x, float lo, float hi, float soft) { return smoothstep(lo - soft, lo + soft, x) * (1.0 - smoothstep(hi - soft, hi + soft, x)); }

// 도는 날이 셔터가 열린 동안 이 자리를 가린 비율. off는 날의 축에서 옆으로 떨어진 거리, blur는 그동안 날이 지난 거리의 반(mm).
float swept(float off, float blur, float half_mm, float soft_mm) {
  float e = soft_mm + blur;
  return smoothstep(half_mm + e, max(half_mm - e, -e), abs(off)) * min(1.0, (half_mm + soft_mm) / max(blur, 1e-3));
}

// 일곱 획 숫자 하나. p는 0..1 칸.
// soft는 가장자리를 더 펴는 폭.
float digit(vec2 p, int bits, float soft) {
  float d = 9.0;
  vec2 q = p * vec2(1.0, 2.0);
  const float g = 0.14;
  if ((bits & 1) != 0) d = min(d, length(vec2(max(abs(q.x - 0.5) - 0.5 + g, 0.0), q.y - 2.0)));
  if ((bits & 2) != 0) d = min(d, length(vec2(q.x - 1.0, max(abs(q.y - 1.5) - 0.5 + g, 0.0))));
  if ((bits & 4) != 0) d = min(d, length(vec2(q.x - 1.0, max(abs(q.y - 0.5) - 0.5 + g, 0.0))));
  if ((bits & 8) != 0) d = min(d, length(vec2(max(abs(q.x - 0.5) - 0.5 + g, 0.0), q.y)));
  if ((bits & 16) != 0) d = min(d, length(vec2(q.x, max(abs(q.y - 0.5) - 0.5 + g, 0.0))));
  if ((bits & 32) != 0) d = min(d, length(vec2(q.x, max(abs(q.y - 1.5) - 0.5 + g, 0.0))));
  if ((bits & 64) != 0) d = min(d, length(vec2(max(abs(q.x - 0.5) - 0.5 + g, 0.0), q.y - 1.0)));
  return 1.0 - smoothstep(0.03 - soft, 0.17 + soft, d);
}

const vec2 CLOCK_UNIT = vec2(0.0075, 0.0135);   // 숫자 한 칸의 폭과 높이(tan)
const int CLOCK_TAPS = 24;
const int SEVEN[10] = int[10](0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F);
// 표시판의 글자, 이를테면 "AM 02:00". k는 숫자 칸 단위. 두 점은 1초에 한 번 깜빡인다.
float clockFace(vec2 k, float soft) {
  k.x -= k.y * 0.10;
  vec2 p = k / 0.6;                                      // AM · PM은 숫자의 0.6배 크기로 밑줄을 맞춘다
  float on = digit(p, u_clock.y > 0.5 ? 0x73 : 0x77, soft);
  p.x -= 1.65;
  vec2 v = vec2(abs(p.x - 0.5), p.y * 2.0 - 1.1);        // M의 가운데 골
  float valley = (1.0 - smoothstep(0.03 - soft, 0.17 + soft, abs(v.y - v.x * 1.5) * 0.55)) * (1.0 - smoothstep(0.5, 0.55 + soft, v.x));
  on += max(digit(p, 0x36, soft), valley);
  k.x -= 2.75;
  vec2 dots = vec2(k.x - 3.03, abs(k.y - 0.5) - 0.2) * vec2(0.55, 1.0);
  on += (1.0 - smoothstep(0.05 - soft * 0.5, 0.11 + soft * 0.5, length(dots))) * step(fract(u_time), 0.55);
  int n = int(u_clock.x + 0.5);
  on += digit(k, SEVEN[n / 1000], soft) + digit(k - vec2(1.55, 0), SEVEN[n / 100 % 10], soft);
  return on + digit(k - vec2(3.55, 0), SEVEN[n / 10 % 10], soft) + digit(k - vec2(5.10, 0), SEVEN[n % 10], soft);
}

// 유리와 물과 와이퍼를 지나 보이는 바깥.
vec3 throughGlass(vec2 ray, vec2 mm) {
  // 표면의 기울기. 간격은 높이 지도의 한 칸 남짓.
  const float e = 0.34;
  float hl = height(mm - vec2(e, 0)), hr = height(mm + vec2(e, 0)), hd = height(mm - vec2(0, e)), hu = height(mm + vec2(0, e));
  vec2 slope = vec2(hr - hl, hu - hd) / (2.0 * e);
  float film = texture(u_film, wetCoord(mm)).g;
  vec3 n = normalize(GLASS_N - slope.x * vec3(1, 0, 0) - slope.y * GLASS_UP);

  // 유리의 두 면은 나란해 방향을 안 바꾼다. 꺾는 것은 안쪽 면과 물의 겉면이다. 빛깔마다 굴절률이 조금 다르다.
  vec3 d = normalize(vec3(ray + u_sway * 2e-5, 1.0));
  // 들어갈 때와 나올 때의 굴절률이 같아야 평평한 물이 빛깔을 나누지 않는다.
  const vec3 N = N_WATER + vec3(-0.003, 0.0, 0.005);
  vec3 inside = refract(d, -GLASS_N, 1.0 / N.g);
  vec3 g = refract(inside, -n, N.g), r = g, b = g;
  // 거의 평평한 물에서는 빛깔의 갈라짐이 반 화소가 안 된다 — 한 번만 꺾고 한 번만 읽는다. 맑게 닦인 유리의 대부분이 여기다.
  bool split = dot(slope, slope) > 4e-4;
  if (split) {
    r = refract(refract(d, -GLASS_N, 1.0 / N.r), -n, N.r);
    b = refract(refract(d, -GLASS_N, 1.0 / N.b), -n, N.b);
  }
  float cosw = max(dot(inside, n), 0.0);
  float through = 1.0;
  if (dot(g, g) < 0.5 || dot(b, b) < 0.5 || dot(r, r) < 0.5) {
    // 전반사 — 물방울의 가장자리. 유리 안쪽으로 되돌아온 어둠에 가까운 빛.
    r = g = b = normalize(reflect(inside, -n) * vec3(1, 1, -1) + vec3(0, 0, 0.6));
    through = 0.22;
  } else {
    float c = max(dot(g, n), 0.0);
    through = 0.98 * (1.0 - pow(1.0 - c, 5.0));
  }
  vec2 q = g.xy / max(g.z, 0.12);
  // 화면보다 작은 물방울 경계에서 기울기가 튀지 않게 누른다.
  // 폭우의 물막은 매끈하지 않다 — 화면보다 잔 물결이 상을 적어도 이만큼 뭉갠다.
  float least = 0.0115 * film * film;
  float width = clamp(sqrt(max(dot(dFdx(q), dFdx(q)), dot(dFdy(q), dFdy(q)))), max(least, 1e-5), 0.030);
  vec3 c = outside(g, width);
  if (split) c.rb = vec2(outside(r, width).r, outside(b, width).b);
  c *= through;

  // 방울이 유리에 닿는 선은 화면의 한 픽셀보다 가파르다 — 거기서는 빛이 옆으로 다 새어 어둡다. 표면이 오목하게 꺾인 자리가 그 선이다.
  c *= 1.0 - 0.80 * smoothstep(0.03, 0.17, hl + hr + hd + hu - 4.0 * height(mm));

  // 와이퍼는 유리 바깥에 있다 — 앞쪽 물에 살짝 흐려진 검은 윤곽과, 간판을 등진 가장자리의 빛.
  float cover = 0.0, rim = 0.0;
  float mid = 0.5 * (u_blade.x + u_blade.y);
  vec2 along = vec2(cos(mid), sin(mid));
  // 쉬는 날(각이 0 아래)은 보닛 아래에 있다.
  if (mid > 0.0) for (int i = 0; i < 2; i++) {
    vec2 p = mm + slope * 4.0 - BLADE_PIVOT[i];
    float l = length(p), a = along.x * p.y - along.y * p.x, blur = 0.5 * abs(u_blade.y - u_blade.x) * l;
    if (dot(along, p) < 0.0 || abs(a) > 60.0 + blur) continue;
    float rubber = swept(a, blur, 4.0, 0.8) * span(l, BLADE_REACH.x, BLADE_REACH.y, 1.5);
    float frame = swept(a + 9.0, blur, 5.5, 1.2) * span(l, BLADE_REACH.x + 24.0, BLADE_REACH.y - 24.0, 3.0);
    float arm = swept(a + 19.0, blur, 8.5 - 0.012 * l, 1.8) * span(l, 0.0, 0.62 * BLADE_REACH.y, 3.0);
    cover = max(cover, max(rubber, max(frame, arm)));
    rim = max(rim, swept(a + 14.0, blur, 0.7, 0.6) * frame + swept(a + 26.0, blur, 0.7, 0.8) * arm);
  }
  // 닦인 유리에 남은 얇은 물의 결은 날이 지나간 호를 따라 눕는다. 센 빛은 그 결의 직각, 곧 날의 축을 지나는 방향으로 번져 늘어난다.
  float thin = 1.0 - smoothstep(0.25, 0.8, film);
  if (thin > 0.0) {
    vec2 spoke = mm - BLADE_PIVOT[mm.x < BLADE_PIVOT[1].x ? 0 : 1];
    spoke = normalize(spoke) * vec2(1.0, 1.05) / (GLASS_DISTANCE * u_near_extent * 2.0);
    vec2 home = q / u_near_extent * 0.5 + 0.5;
    vec3 smear = vec3(0);
    float reach = 3.0, share = 1.0;
    for (int i = 0; i < 4; i++) {
      float lod = u_smear + 0.62 * float(i);
      smear += share * (textureLod(u_near, home + spoke * reach, lod).rgb + textureLod(u_near, home - spoke * reach, lod).rgb);
      reach *= 1.75; share *= 0.55;
    }
    c += smear * 0.016 * thin;
  }

  return mix(c, textureLod(u_wide, vec2(0.5, 0.55), 6.0).rgb * (0.010 + 0.16 * rim), cover);
}

void main() {
  vec2 ray = (v_uv * 2.0 - 1.0) * u_screen;
  vec2 mm = glassPoint(ray) + u_sway;
  vec4 lit = texture(u_lit, v_uv) / u_cabin_samples;
  vec3 c = lit.a < 0.996 ? throughGlass(ray, mm) : vec3(0);

  // 차 안. 간판의 빛은 유리의 물이 렌즈처럼 모으고 흩은 무늬로 닿는다.
  if (lit.a > 0.002) {
    vec3 back = texture(u_from, v_uv).rgb / u_cabin_samples;
    vec2 from = back.rg / lit.a;
    const float w = 4.5;
    float bend = (height(from + vec2(w, 0)) + height(from - vec2(w, 0)) + height(from + vec2(0, w)) + height(from - vec2(0, w)) - 4.0 * height(from)) / (w * w);
    float focus = clamp(1.0 / max(1.0 + 30.0 * bend, 0.25), 0.3, 3.5);
    vec3 sky = textureLod(u_wide, vec2(0.5, 0.56), 7.0).rgb;
    vec3 clock = vec3(0.10, 1.0, 0.72);
    vec3 cabin = NEON * lit.r * focus * u_neon * 1.35 + sky * lit.g * 1.6 + clock * lit.b * 6.0 + vec3(1.0, 0.50, 0.17) * back.b;
    // 시계. 앞유리와 거의 같은 거리라, 렌즈가 간판에 맞으면 물방울과 함께 흐려진다 — 조리개 원반으로 펴서 읽는다.
    vec2 k = (ray - vec2(0.1915, -0.1905)) / CLOCK_UNIT;
    float on = 0.0;
    if (k.x > -1.5 && k.x < 10.5 && abs(k.y - 0.5) < 1.6) {
      // 표본 사이의 틈은 글자의 가장자리를 그만큼 펴서 메운다.
      float soft = 0.28 * u_defocus / CLOCK_UNIT.x;
      int taps = u_defocus > 1e-4 ? CLOCK_TAPS : 1;
      for (int i = 0; i < taps; i++) {
        float t = float(i) * 2.39996;
        on += clockFace(k + sqrt((float(i) + 0.5) / float(taps)) * u_defocus * vec2(cos(t), sin(t)) / CLOCK_UNIT, soft);
      }
      on /= float(taps);
    }
    cabin += clock * on * 1.1;
    c = c * (1.0 - lit.a) + cabin;
  }
  o_color = vec4(max(c, 0.0), 1.0);
}
