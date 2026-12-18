#!/usr/bin/env bash
# 도구가 직접 내는 .deb 하나를 도구 디렉터리에 푼다 — manifest.toml의 `hook = "deb"`(CA-M1 plan 확정 1).
#
#   deb.sh <deb> <묶음 뿌리> <도구 디렉터리(뿌리 기준, 예: usr/local/lib/winc-0.3.798)>
#
# 푸는 것만으로 설치가 끝나는 .deb만 받는다 — control 묶음에 control · md5sums 밖의 것(preinst · postinst · prerm · postrm ·
# triggers · config …)이 있으면 멈춘다. 그런 패키지는 debian 줄(apt)로 거둔다.
# 싣는 것은 둘이다: usr/bin/의 파일은 bin/에 나란히(deb와 같은 배치 — winc는 곁의 winc-pty를 쓴다), usr/share/doc/<패키지>/는
# share/doc/로(LICENSE · NOTICE). 그 밖의 것(.desktop · 아이콘 · 파일 관리자 메뉴 · mime)은 TARS에 읽는 것이 없어 싣지 않고
# 한 줄로 알린다. 패키지 이름도 실행 파일 목록도 여기 박지 않는다 — 무엇을 /usr/local/bin에 링크할지는 manifest의 exe=가 정한다.
set -euo pipefail

deb="${1:?usage: deb.sh <deb> <root> <dir>}"
root="${2:?}"
dir="${3:?}"
dest="${root}/${dir}"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

extra="$(dpkg-deb --ctrl-tarfile "${deb}" | tar -t | sed 's|^\./||' | grep -v -x -e '' -e 'control' -e 'md5sums' || true)"
[[ -z "${extra}" ]] || { echo "the control part holds $(tr '\n' ' ' <<<"${extra}")— a .deb with maintainer files goes through apt" >&2; exit 1; }

dpkg-deb -x "${deb}" "${work}/x"
[[ -d "${work}/x/usr/bin" ]] || { echo "no usr/bin/ in the .deb" >&2; exit 1; }
docs=()
for d in "${work}/x/usr/share/doc/"*; do [[ -d "${d}" ]] && docs+=("${d}"); done
((${#docs[@]} == 1)) || { echo "usr/share/doc/ holds ${#docs[@]} directories, expected one" >&2; exit 1; }

mkdir -p "${dest}/bin" "${dest}/share/doc"
cp -a "${work}/x/usr/bin/." "${dest}/bin/"
cp -a "${docs[0]}" "${dest}/share/doc/"

left="$(cd "${work}/x" && find . \( -type f -o -type l \) -printf '%P\n' | cut -d/ -f1-3 | sort -u |
  grep -v -e '^usr/bin/' -e '^usr/share/doc$' | tr '\n' ' ')"
echo "bin: $(find "${dest}/bin" -mindepth 1 -maxdepth 1 -printf '%f\n' | sort | tr '\n' ' ')doc: $(basename "${docs[0]}")"
echo "left out: ${left:-(nothing)}"
