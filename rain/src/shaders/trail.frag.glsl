in vec2 v_mm;
flat in vec4 v_path;
flat in float v_radius;
layout(location = 0) out vec4 o_film;
void main() {
  vec2 p = v_mm - v_path.xy, b = v_path.zw - v_path.xy;
  float d = length(p - b * clamp(dot(p, b) / max(dot(b, b), 1e-6), 0.0, 1.0)) / v_radius;
  o_film = vec4(0.95 * smoothstep(1.0, 0.25, d), 0.0, 0.0, 0.0);     // GL_MAX로 섞는다
}
