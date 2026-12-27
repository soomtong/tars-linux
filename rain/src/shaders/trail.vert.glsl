// 흐른 물방울의 자취 하나 — 캡슐.
layout(location = 0) in vec4 a_path;     // from.uv, to.uv (mm)
layout(location = 1) in float a_radius;
out vec2 v_mm;
flat out vec4 v_path;
flat out float v_radius;
void main() {
  vec2 k = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  vec2 lo = min(a_path.xy, a_path.zw) - a_radius, hi = max(a_path.xy, a_path.zw) + a_radius;
  v_mm = mix(lo, hi, k);
  v_path = a_path; v_radius = a_radius;
  gl_Position = vec4(wetCoord(v_mm) * 2.0 - 1.0, 0.0, 1.0);
}
