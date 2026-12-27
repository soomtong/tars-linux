// 퍼텐셜을 더하면 가까운 물방울이 목으로 이어진다. 반지름은 무게를 곱해 함께 더해 두고 height에서 나눈다.
in vec2 v_q;
flat in vec4 v_drop;
flat in vec2 v_nature;
layout(location = 0) out vec4 o_pool;    // r = 퍼텐셜, g = 퍼텐셜 * 반지름, b = 물결의 높이
void main() {
  if (v_drop.w < 0.0) {
    float age = -v_drop.w, r = length(v_q), front = 2.0 + age * 34.0;
    float w = sin((r - front) * 2.1) * exp(-pow((r - front) * 0.42, 2.0)) * (1.0 - age / RIPPLE_LIFE);
    o_pool = vec4(0.0, 0.0, 0.045 * v_drop.z * w, 0.0);
    return;
  }
  float a = atan(v_q.y, v_q.x), n = v_nature.x * 40.0;
  // 실제 물방울은 둥글지 않다 — 유리의 결에 걸린 만큼 찌그러진다.
  float bent = 1.0 + 0.10 * sin(2.0 * a + n) + 0.065 * sin(3.0 * a + n * 2.3) + 0.035 * sin(5.0 * a + n * 3.7);
  // 흐르는 것은 아래가 둥글고 위가 가늘다.
  float tail = v_drop.w > 0.0 ? 1.0 + 0.35 * min(v_drop.w / 150.0, 1.0) * max(v_q.y, 0.0) * abs(v_q.x) : 1.0;
  float d = length(v_q) * bent * tail / 1.6;
  float g = 1.0 - min(d * d, 1.0);
  g = g * g * g;
  o_pool = vec4(g, g * v_drop.z, 0.0, 0.0);
}
