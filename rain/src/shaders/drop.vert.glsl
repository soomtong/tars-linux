// 물방울 하나의 퍼텐셜, 또는 물결 하나.
layout(location = 0) in vec4 a_drop;     // u, v, 반지름, 빠르기(음수면 물결 — 나이)
layout(location = 1) in vec2 a_nature;   // 개성, 나이
out vec2 v_q;
flat out vec4 v_drop;
flat out vec2 v_nature;
void main() {
  vec2 k = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) * 2.0 - 1.0;
  float r = a_drop.z;
  float spread = a_drop.w < 0.0 ? 15.0 : r * 1.62 * (1.0 + 0.45 * exp(-a_nature.y * 16.0));
  float pull = a_drop.w > 0.0 ? 1.0 + min(a_drop.w / 260.0, 0.8) : 1.0;
  v_q = k * (a_drop.w < 0.0 ? 15.0 : 1.62);
  v_drop = a_drop; v_nature = a_nature;
  vec2 mm = a_drop.xy + k * vec2(spread, spread * pull);
  gl_Position = vec4(wetCoord(mm) * 2.0 - 1.0, 0.0, 1.0);
}
