// 기울기 노이즈의 격자 — 칸마다 고른 난수 둘(-1..1), 이 칸의 것과 오른쪽 칸의 것.
layout(location = 0) out vec4 o_lattice;
void main() {
  ivec2 i = ivec2(gl_FragCoord.xy);
  o_lattice = vec4(hash3(vec2(i), 7.0).xy, hash3(vec2((i.x + 1) & 255, i.y), 7.0).xy) * 2.0 - 1.0;
}
