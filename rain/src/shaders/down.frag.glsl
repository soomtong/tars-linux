// 번짐을 만드는 축소 — 열세 자리의 텐트.
in vec2 v_uv;
layout(location = 0) out vec4 o_color;
uniform sampler2D u_source;
uniform vec2 u_texel;
void main() {
  vec3 c = texture(u_source, v_uv).rgb * 0.125;
  for (int i = 0; i < 4; i++) {
    vec2 s = vec2((i & 1) * 2 - 1, (i >> 1) * 2 - 1);
    c += texture(u_source, v_uv + s * u_texel).rgb * 0.125;
    c += texture(u_source, v_uv + s * u_texel * 2.0).rgb * 0.03125;
    c += texture(u_source, v_uv + (i < 2 ? vec2(s.x, 0) : vec2(0, (i & 1) * 2 - 1)) * u_texel * 2.0).rgb * 0.0625;
  }
  o_color = vec4(min(c, vec3(64.0)), 1.0);
}
