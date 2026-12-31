#!/usr/bin/env bash
# 글꼴 zip 하나를 도구 디렉터리에 풀고 fontconfig가 찾는 자리에 링크한다 — manifest.toml의 `hook = "font"`(CA-M2 plan 확정 2).
#
#   font.sh <zip> <묶음 뿌리> <도구 디렉터리(뿌리 기준, 예: usr/local/lib/monoplex-3.4)>
#
# zip 안의 *.ttf · *.otf만 꺼내 <도구 디렉터리>/share/fonts/에 둔다(zip 안의 디렉터리는 버린다). 그리고 파일마다
# /usr/local/share/fonts/<파일>에 상대 링크를 둔다 — Debian의 fonts.conf가 <dir>/usr/local/share/fonts</dir>를 본다. 실행 파일이
# 없으므로 /usr/local/bin에는 아무것도 링크하지 않는다(build.sh는 hook 줄에 "링크 0개"를 허락한다). 글꼴 이름 · 판은 여기 박지 않는다.
# 글꼴이 하나도 없거나, 같은 이름의 링크가 이미 있으면(다른 글꼴 줄과 겹치면) 멈춘다. OFL 글꼴의 라이선스 글은 zip에 없을 수 있어
# devlayer/files/<묶음>/의 도구 디렉터리에 둔다.
set -euo pipefail

zip="${1:?usage: font.sh <zip> <root> <dir>}"
root="${2:?}"
dir="${3:?}"
dest="${root}/${dir}/share/fonts"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
# 목록을 변수로 먼저 받는다(`unzip | grep`의 SIGPIPE가 pipefail로 올라오지 않게 — freedoom.sh와 같다).
list="$(unzip -Z1 "${zip}")"
mapfile -t fonts < <(grep -iE '\.(ttf|otf)$' <<<"${list}" || true)
((${#fonts[@]} > 0)) || { echo "no .ttf or .otf in the zip" >&2; exit 1; }
unzip -q -j "${zip}" "${fonts[@]}" -d "${work}"

mkdir -p "${dest}" "${root}/usr/local/share/fonts"
names=()
for f in "${fonts[@]}"; do
  name="${f##*/}"
  [[ -s "${work}/${name}" ]] || { echo "${f} did not come out of the zip" >&2; exit 1; }
  link="${root}/usr/local/share/fonts/${name}"
  [[ ! -e "${link}" && ! -L "${link}" ]] || { echo "/usr/local/share/fonts/${name} is taken" >&2; exit 1; }
  install -m 0644 "${work}/${name}" "${dest}/"
  # /usr/local/share/fonts/ → ../../ 가 /usr/local/이다.
  ln -s "../../${dir#usr/local/}/share/fonts/${name}" "${link}"
  names+=("${name}")
done
echo "fonts: ${names[*]} in /${dir}/share/fonts, linked from /usr/local/share/fonts"
