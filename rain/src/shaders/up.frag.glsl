// 작은 판의 번짐을 큰 판에 더한다(GL_ONE, GL_ONE 섞기).
in vec2 v_uv;
layout(location = 0) out vec4 o_color;
uniform sampler2D u_source;
uniform vec2 u_texel;
uniform float u_gain;
void main() {
  vec3 c = texture(u_source, v_uv).rgb * 0.25;
  for (int i = 0; i < 4; i++) {
    vec2 s = vec2((i & 1) * 2 - 1, (i >> 1) * 2 - 1);
    c += texture(u_source, v_uv + s * u_texel).rgb * 0.0625;
    c += texture(u_source, v_uv + (i < 2 ? vec2(s.x, 0) : vec2(0, (i & 1) * 2 - 1)) * u_texel).rgb * 0.125;
  }
  o_color = vec4(c * u_gain, 1.0);
}
