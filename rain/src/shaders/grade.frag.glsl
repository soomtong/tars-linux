// 필름 — 번짐을 섞고, 밝은 네온이 붉은빛에서 살구빛으로 타오르게 눌러 담고, 입자를 얹는다.
in vec2 v_uv;
layout(location = 0) out vec4 o_color;
uniform sampler2D u_image;
uniform sampler2D u_bloom;
uniform float u_exposure;
uniform float u_fade;
uniform float u_frame;
uniform float u_aspect;
void main() {
  vec3 c = texture(u_image, v_uv).rgb * 0.90 + texture(u_bloom, v_uv).rgb * 0.045;
  vec2 q = (v_uv - 0.5) * vec2(u_aspect, 1.0);
  c *= u_exposure * mix(1.0, 0.42, smoothstep(0.25, 1.15, length(q)));
  // 한 빛깔만 아주 밝으면 필름의 다른 층도 조금씩 감광한다.
  float peak = max(c.r, max(c.g, c.b));
  c += peak * 0.030 * smoothstep(4.0, 30.0, peak) * vec3(0.0, 1.0, 0.75);
  c = 1.0 - exp(-c * (1.0 + 0.35 * c / (1.0 + c)));
  c = pow(c, vec3(1.06)) * u_fade;
  vec3 s = mix(12.92 * c, 1.055 * pow(max(c, 1e-5), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
  float g = hash3(gl_FragCoord.xy, 100.0 + u_frame).x + hash3(gl_FragCoord.xy, 5100.0 + u_frame).y - 1.0;
  s += g * (0.020 * sqrt(max(s.g + s.r * 0.5, 0.0)) * u_fade + 1.0 / 255.0);
  o_color = vec4(s, 1.0);
}
