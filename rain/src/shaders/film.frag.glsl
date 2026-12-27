// 유리에 얇게 퍼진 물의 한 걸음.
//   r  자취 — 흐른 물방울이 남긴 길(drop의 퍼텐셜과 같은 단위). 마르며 끊긴다.
//   g  물막 0..1 — 폭우에 유리를 덮고 흐르는 물의 두께.
in vec2 v_uv;
layout(location = 0) out vec4 o_film;
uniform sampler2D u_film;
uniform vec2 u_texel;
uniform float u_dt;
uniform float u_growth;       // 물막이 다시 덮이는 빠르기(1/s)
uniform vec2 u_blade;         // 날이 돈 각(from, to)
uniform float u_residue;      // 날이 남기는 막

void main() {
  vec4 c = texture(u_film, v_uv);
  vec2 mm = WET_ORIGIN + v_uv * WET_SIZE;
  float ring = 0.25 * (texture(u_film, v_uv + vec2(u_texel.x, 0)).r + texture(u_film, v_uv - vec2(u_texel.x, 0)).r
                     + texture(u_film, v_uv + vec2(0, u_texel.y)).r + texture(u_film, v_uv - vec2(0, u_texel.y)).r);
  // 표면장력이 가장자리를 다듬고, 두꺼운 길은 빨리 · 얇은 길은 천천히 빠진다.
  float trail = mix(c.r, ring, 1.0 - exp(-u_dt * 5.0));
  trail *= exp(-u_dt * mix(0.32, 1.5, smoothstep(0.25, 0.75, trail)));
  float place = 0.75 + 0.7 * gnoise(mm * vec2(0.045, 0.016));
  float film = c.g + (1.0 - c.g) * u_growth * place * u_dt;
  if (u_blade.x != u_blade.y) {
    for (int i = 0; i < 2; i++) {
      vec2 q = mm - BLADE_PIVOT[i];
      float r = length(q), a = atan(q.y, q.x);
      if (a < min(u_blade.x, u_blade.y) || a > max(u_blade.x, u_blade.y) + 2.0 / r) continue;
      // 돌아서는 끝의 경계는 지도의 한 칸보다 부드럽게 — 계단이 유리 위에 남지 않게.
      float w = clamp((max(u_blade.x, u_blade.y) - a) * r * 0.6 + 1.0, 0.0, 1.0);
      if (r > BLADE_REACH.x && r < BLADE_REACH.y + 5.0) {
        float bank = smoothstep(BLADE_REACH.y - 1.5, BLADE_REACH.y + 1.0, r) * (1.0 - smoothstep(BLADE_REACH.y + 2.0, BLADE_REACH.y + 5.0, r));
        float inside = 1.0 - smoothstep(BLADE_REACH.y - 1.0, BLADE_REACH.y + 1.0, r);
        // 고무의 결이 남기는 가는 호 — 날이 낡아 몇 줄은 물을 놓친다.
        float worn = smoothstep(0.36, 0.62, gnoise(vec2(r * 0.34, a * 1.5 + 9.0)));
        float fine = 0.5 + 0.5 * gnoise(vec2(r * 0.42 + 50.0, a * 2.5));
        trail = mix(trail, 0.30 * worn * fine, w * inside);
        film = mix(film, u_residue * (0.80 + 0.4 * fine) + 0.10 * worn, w * inside);
        trail = max(trail, 0.62 * bank * w);          // 날 끝이 밀어낸 물의 둑
      }
    }
  }
  o_film = vec4(trail, film, 0.0, 1.0);
}
