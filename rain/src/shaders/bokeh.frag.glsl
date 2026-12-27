// 렌즈의 초점 — 조리개 원반으로 바깥을 흐린다. 반지름 0이면 그대로.
in vec2 v_uv;
layout(location = 0) out vec4 o_color;
uniform sampler2D u_scene;
uniform vec2 u_radius;      // uv 단위
uniform float u_lod;
const int TAPS = 16;
void main() {
  if (u_radius.x <= 0.0) { o_color = textureLod(u_scene, v_uv, 0.0); return; }
  vec3 sum = vec3(0);
  // 자리마다 조금 돌려 표본의 무늬를 감춘다(가로세로로 고르게 섞이는 값).
  float a = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 0.6;
  for (int i = 0; i < TAPS; i++) {
    float r = sqrt((float(i) + 0.5) / float(TAPS));
    float t = float(i) * 2.39996 + a;
    sum += textureLod(u_scene, v_uv + r * vec2(cos(t), sin(t)) * u_radius, u_lod).rgb;
  }
  o_color = vec4(sum / float(TAPS), 1.0);
}
