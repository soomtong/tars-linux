// 물의 두께(mm) — 물방울 · 자취 · 물막을 한 표면으로 잇는다.
in vec2 v_uv;
layout(location = 0) out vec4 o_height;
uniform sampler2D u_pool;
uniform sampler2D u_film;
uniform float u_time;

void main() {
  vec2 mm = WET_ORIGIN + v_uv * WET_SIZE;
  vec3 pool = texture(u_pool, v_uv).rgb;
  vec2 film = texture(u_film, v_uv).rg;
  // 자취는 마르면서 유리의 결을 따라 구슬로 끊긴다.
  float grain = gnoise(mm * 0.27) + 0.35 * gnoise(mm * 0.6 + 31.0);
  float trail = film.r * (0.92 + mix(0.95, 0.14, smoothstep(0.32, 0.75, film.r)) * grain);
  float p = pool.r + max(trail, 0.0);
  float radius = (pool.g + max(trail, 0.0) * 1.5) / max(p, 1e-4);
  // 홀로 있는 물방울이면 (1 - rho^2)의 둥근 모자가 되고, 겹치면 부드럽게 이어진다.
  float cap = 1.0 - 2.56 * (1.0 - pow(max(p, 1e-6), 1.0 / 3.0));
  float bead = radius * 0.40 * (cap > 0.0 ? cap * inversesqrt(1.0 + 0.25 * cap * cap) : 0.0);
  // 물막: 폭우가 유리를 타고 내리는 면. 세로로 긴 골이 굽이치며 내려간다.
  float f = film.g * film.g;
  // 격자가 눈에 안 띄게 축을 기울이고 서로 비튼다.
  float side = gnoise(vec2(mm.x * 0.019 + mm.y * 0.004, mm.y * 0.011 + u_time * 0.8)) * 26.0;
  float braid = gnoise(vec2((mm.x + side) * 0.046 + mm.y * 0.009, mm.y * 0.019 + u_time * 2.0));
  braid += 0.50 * gnoise(vec2((mm.x - side) * 0.098 - mm.y * 0.017, mm.y * 0.046 + u_time * 4.4 + 7.0));
  braid += 0.13 * gnoise(vec2((mm.x + side * 0.6) * 0.23 + mm.y * 0.03, mm.y * 0.10 + u_time * 9.0 + 17.0));
  // 골을 타고 내려오는 가로 물마루 — 앞이 가파르고 뒤가 길다.
  float wave = gnoise(vec2((mm.x + side) * 0.045, mm.y * 0.095 + u_time * 11.0 + 1.5 * braid + 3.0));
  wave += 0.40 * gnoise(vec2(mm.x * 0.12 - side * 0.05, mm.y * 0.19 + u_time * 19.0 + 2.0 * braid));
  // 평균 두께는 뺀다. 굴절은 기울기만 보고, 16비트 부동소수는 0 근처에서 촘촘하다.
  float sheet = f * (1.35 * braid + 0.42 * wave * (0.6 + 0.8 * braid));
  o_height = vec4(bead + sheet + pool.b * smoothstep(0.15, 0.80, film.g), 0.0, 0.0, 1.0);
}
