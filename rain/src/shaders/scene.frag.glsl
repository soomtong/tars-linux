// 이 순간의 바깥 — 쌓아 둔 빛에 네온의 밝기를 곱해 더하고, 젖은 바닥의 파문과 떨어지는 비를 얹는다.
in vec2 v_uv;
layout(location = 0) out vec4 o_color;
uniform sampler2D u_calm;     // trace의 합
uniform sampler2D u_neon;
uniform vec2 u_extent;
uniform float u_samples;
uniform float u_time;
uniform vec2 u_power;         // NO, VACANCY
uniform float u_base;         // 이 판이 쌓은 빛보다 작으면 그만큼 거친 mip에서 읽는다

vec3 light(vec2 uv, float lod) {
  vec2 n = textureLod(u_neon, uv, lod).rg;
  return (textureLod(u_calm, uv, lod).rgb + NEON * dot(n, u_power)) / u_samples;
}

// 빗방울이 웅덩이에 만드는 고리의 기울기.
vec2 rings(vec2 p, float t) {
  vec2 s = vec2(0);
  for (int k = 0; k < 2; k++) {
    vec2 q = p * (k == 0 ? 2.6 : 4.1) + float(k) * 17.3;
    vec2 c = floor(q);
    float beat = t * 2.4 + dice(c, 11.0).x;
    vec4 h = dice(c, 20.0 + mod(floor(beat), 512.0));
    vec2 d = q - c - 0.25 - 0.5 * h.xy;
    float r = length(d), age = fract(beat);
    float w = sin((r - age * 0.5) * 44.0) * exp(-144.0 * (r - age * 0.5) * (r - age * 0.5)) * (1.0 - age);
    s += d / max(r, 1e-3) * w;
  }
  return s;
}

// 떨어지는 비 한 겹. 노출 동안 떨어진 길이만큼의 줄이고, 밝기는 뒤의 빛을 모은 것이다.
float streaks(vec2 ray, float scale, float speed, float k) {
  vec2 p = vec2(ray.x + ray.y * 0.055 * (1.0 + 0.3 * sin(k * 9.0)), ray.y) * scale;
  float col = floor(p.x);
  vec4 h = dice(vec2(col, k), 31.0);
  p.y = p.y * 0.085 + u_time * speed * (0.85 + 0.3 * h.x) + h.y * 40.0;
  vec4 g = dice(vec2(col, floor(p.y)), 37.0 + k);
  float x = abs(fract(p.x) - 0.2 - 0.6 * g.x), y = fract(p.y);
  float body = smoothstep(0.0, 0.10, y) * smoothstep(0.10 + 0.30 * g.y, 0.05 + 0.20 * g.y, y);
  return smoothstep(0.085, 0.0, x) * body * step(0.35, g.z);
}

void main() {
  vec2 ray = (v_uv * 2.0 - 1.0) * u_extent;
  vec4 calm = textureLod(u_calm, v_uv, u_base), neon = textureLod(u_neon, v_uv, u_base);
  float ground = calm.a / u_samples;
  vec3 c = (calm.rgb + NEON * dot(neon.rg, u_power)) / u_samples;
  vec3 d = normalize(vec3(ray.x, ray.y - LOOK_DOWN, 1.0 + LOOK_DOWN * ray.y));
  if (ground > 0.5 && d.y < -0.02) {
    vec3 p = vec3(0, EYE_HEIGHT, 0) + d * (-EYE_HEIGHT / d.y);
    float fade = exp(-max(p.z - 8.0, 0.0) * 0.045);
    vec2 slope = rings(p.xz, u_time) * 0.16 * fade
               + 0.010 * vec2(gnoise(p.xz * 3.0 + u_time * vec2(0.7, 1.9)), gnoise(p.xz * 3.4 - u_time * vec2(1.6, 0.6)));
    vec3 r = reflect(d, normalize(vec3(-slope.x, 1.0, -slope.y)));
    r.y = max(r.y, 1e-3);
    // 간판의 판에 닿으면 그것이, 아니면 모텔 앞벽이 비친다.
    float t = (SIGN_CENTER.z - p.z) / max(r.z, 1e-3);
    vec3 q = p + r * t;
    if (t < 0.0 || any(greaterThan(abs(q.xy - SIGN_CENTER.xy), SIGN_HALF + 0.17))) q = p + r * ((29.0 - p.z) / max(r.z, 1e-3));
    q.y -= EYE_HEIGHT;
    vec2 seen = vec2(q.x, q.y + LOOK_DOWN * q.z) / (q.z - LOOK_DOWN * q.y);
    float f = 0.02 + 0.98 * pow(1.0 - clamp(-d.y, 0.0, 1.0), 5.0);
    float wet = neon.b / u_samples;                                      // denoise가 새겨 둔 것
    vec2 uv = seen / u_extent * 0.5 + 0.5;
    // 파문이 화소보다 잘면 반사가 넓게 퍼진다.
    float spread = max(length(dFdx(uv)), length(dFdy(uv))) * float(textureSize(u_calm, 0).x);
    c = mix(c, light(clamp(uv, 0.0, 1.0), clamp(log2(max(spread, 1.0)), 1.2, 4.0)) * f + c * 0.25, wet * 0.72 * ground);
    c += light(clamp(uv, 0.0, 1.0), 4.0) * dot(slope, slope) * 9.0;       // 튀는 물의 반짝임
  }
  // 비는 앞뒤의 빛을 온몸으로 꺾어 모은다 — 둘레의 흐린 밝기에 비례해 보인다.
  vec3 around = light(v_uv, 6.0) * 1.65 + 0.004;
  // 물방울에 줄어 맺히는 넓은 판에서는 빗줄기가 한 칸보다 가늘다 — 평균 밝기만 준다.
  float s = 0.035;
  if (u_extent.x < 1.0)
    s = streaks(ray, 26.0, 1.7, 1.0) * 0.30 + streaks(ray, 58.0, 2.6, 2.0) * 0.34
      + streaks(ray, 104.0, 3.8, 3.0) * 0.32 + streaks(ray, 170.0, 5.0, 4.0) * 0.26 + streaks(ray, 262.0, 6.6, 5.0) * 0.20;
  // 바닥에서 튀어 오른 물보라 — 무릎 높이까지 흐린 띠로 깔리고 바람에 밀린다.
  float lift = (ray.y - LOOK_DOWN + EYE_HEIGHT / 23.0) * 34.0;
  if (abs(lift) < 2.4) {
    float spray = exp(-lift * lift) * (0.55 + 0.9 * gnoise(vec2(ray.x * 16.0 - u_time * 0.8, ray.y * 40.0 + u_time * 0.3)));
    s += max(spray, 0.0) * 0.30;
  }
  o_color = vec4(c * 0.97 + around * s, 1.0);
}
