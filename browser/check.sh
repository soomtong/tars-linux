#!/usr/bin/env bash
set -uo pipefail

cd "$(dirname "$0")" || exit 1

# CR 체인 — Debian trixie의 Chromium(묶음 browser)이 TARS의 Wayland 서버에 뜬다(CR design, CR-M1 plan 확정 8). 서른일곱째 체인.
#
# 이 게이트가 증명하는 사슬(CR-M1 plan 확정 8의 판정 1~6 — 도는 순서는 1 · 6 · 2 · 3 · 4 · 5):
#   init이 홈 디스크의 묶음 넷(base · gpu · media · browser)을 /usr에 얹고 browser의 etc/를 /etc로 옮긴다(1)
#   → 화면 셸(사용자 cruser — 설정 디스크의 user=)에서 WAYLAND_DISPLAY 없이 부른 tars-browser는 이유 한 줄과 1로 끝난다(6)
#   → tars-browser file://…이 Chromium을 --ozone-platform=wayland --disable-gpu로 띄워, 서버에 app_id chromium-browser의 toplevel ·
#     맨 위 띠의 이름 · 호환 모드 키(tars_menu_v1을 bind하지 않는다) · 그림자 여백을 둔 636 × 772 버퍼가 온다 — 60초 안(2)
#   → 페이지 제목이 창 제목이 되고, screendump의 페이지 좌표 색이 체인이 쓴 HTML과 같으며, 한글 · 한자 상자의 잉크가 noto-cjk의
#     글자다(두부가 아니다 — 아래 "한글 상자")(3)
#   → 렌더러가 seccomp 필터 안(`Seccomp: 2`)에서, 브라우저와 다른 user namespace(uid_map `1000 1000 1`)로 돈다 — 화면 셸(같은 uid)이 /proc로
#     읽는다(4 — CR design 결정 5 · 요구사항 결정 8: sandbox를 끄지 않는다)
#   → (WY-M7) 주소창에 글자를 치면 자동 완성 bubble이 subsurface로 뜨고 Chromium이 살아 있다(3a — 3 뒤 · 4 앞)
#   → (WY-M7) 오른쪽 누름의 문맥 메뉴가 xdg_popup으로 보이고 Esc에 사라진다(3b — 3a 뒤 · 4 앞)
#   → (CR-M2) 셸에서 copy mode로 복사한 주소를 주소창에 Cmd+V로 붙여 연다 — 페이지 스크립트가 `?q=cr`을 제목 `q-cr`과 바탕 8e44ad로(7)
#   → (CR-M2) 주소창에서 Shift+Space · `m f s`가 preedit `한`, 한/영 끄기가 확정하고, Enter의 주소가 제목 `q-한`과 바탕 4169e1이 된다(8)
#   → (CR-M2) `net=dhcp`의 망(바깥 없는 SLIRP + stub)에서 `10.0.2.100/net.html`을 열면 stub이 그 요청을 받고 제목 tars-net · 바탕 d35400(9)
#   → (CR-M2) 주소창의 Cmd+C가 셸 클립보드에 들어가(`clip> … text=http://10.0.2.100/net.html`) 셸의 Cmd+V로 붙는다(10)
#   → (CR-M2) Cmd+Ctrl+F가 Chromium을 자기 workspace로 옮기고(maximized — 화면 전체가 페이지, 주소창이 살고, 오른쪽 누름 메뉴가 뜬다) 다시 누르면
#     원래 column, F11은 같은 길을 fullscreen으로(탭 줄 · 주소창 없음) 오간다(11)
#   → Cmd+Q가 close를 보내 Chromium이 스스로 끝나고(kill 없음) chromium 프로세스가 하나도 남지 않는다(5)
#   → (CA-M1) browser 묶음의 GUI 앱 — 셸에서 `winc <파일> &`이 app_id winc의 616 × 752 창을 띄우고, 파일 끝에 친 `ca12 `와 신세벌 `한`(preedit → 확정)을
#     Ctrl+S로 저장해 파일의 sha256이 기대 바이트와 같고, Cmd+Q에 kill 없이 끝나 winc 프로세스가 0이다(12). 같은 장면을 `plinth <파일.md> &`로(13).
#     기대 바이트 · app_id · 버퍼 크기는 Winc 0.3.798 · Plinth 0.0.10의 것이다(CA design, CA-M1 plan 확정 3 · 5).
#     (CA-M2) 같은 장면에서 앱의 /proc/<pid>/maps에 MonoplexNerd-Regular.ttf가 있다 — 고정폭 글꼴이 browser 묶음의 Monoplex Nerd다
#   → (CA-M2) 화면 셸의 fc-match monospace가 MonoplexNerd-Regular.ttf "Monoplex Nerd"이고 fc-list에 Monoplex 넷(14)
# 도는 순서는 1 · 6 · 2 · 3 · 3a · 3b · 7 · 8 · 9 · 10 · 11 · 4 · 5 · 12 · 13 · 14이다(부팅 하나 — 앞 장면이 깨지면 뒤가 안 돈다. 실패 줄이 판정 번호를 말한다).
#
# 부팅 하나. 설정 디스크 `shell=fish keyboard=apple user=cruser net=dhcp` + 라벨 tars-home의 홈 디스크(display 체인 부팅 3의 모양).
# 망(CR-M2 plan 확정 11, CR design 결정 10): SLIRP `restrict=on`에 guestfwd 하나 — 게스트는 바깥(인터넷 · 컨테이너)에 못 나가고 10.0.2.100:80의
# `http_stub.pl`(연결마다 perl, 요청 줄을 STUBLOG에 적는다)만 본다. Chromium의 배경 요청이 회선에 안 기대고 컨테이너 포트를 안 쓴다. HTTPS는 게이트 밖이다.
# 키보드 apple이라 Cmd는 meta_l이다. 게스트 메모리는 CR_MEM(기본 2048 — CR design 결정 9). 루트 check.sh는 기본값이
# 2048 이상인 체인들을 한 lane에 묶는다(그 lane끼리 큰 게스트 둘이 겹치지 않게). monitor 포트는 45510 — 예약 범위(RP-M0)에서 45509(toolkit)
# 다음이다.
#
# 화면 1280 × 800. Chromium은 셸 오른쪽 column(x 644..1259 · y 20..771, 616 × 752)에 버퍼 636 × 772를 window geometry (10, 10)으로 그리고
# 탭 줄 · 주소창이 위 87픽셀이라 페이지의 원점은 화면 (644, 107)이다. --no-first-run이 이 원점을 지킨다 — 빼면 새 프로필의 첫 실행에
# Debian의 master_preferences가 먹어 북마크 줄과 "Continue where you left off" 안내 줄이 생겨 원점이 (644, 197)로 내려간다(단계 B 실측 6).
#
# 한글 상자. 잉크의 수로는 글자와 두부를 못 가른다 — noto-cjk를 뺀 묶음에서 같은 상자(690, 415, 170 × 75)의 잉크는 2,649, 글자는 2,619였다.
# 가르는 것은 잉크의 색 가짓수다 — 글자는 곡선의 안티에일리어스로 177가지, 두부(곧은 사각형)는 23가지(단계 B 실측 4). 하한 60으로 본다.
#
# 묶음은 make dev-layers가 구운 것이다(make check CHAIN=browser와 make gate가 먼저 부른다). browser는 base와 같은 파일이 지워진 채 구워지므로
# base가 함께 있어야 한다. init은 /home/.tars/layers의 version이 이미지와 같을 때만 얹는다 — 부팅이 하나라 이미지의 버전은 initrd의 init
# 실행 파일에서 읽고(VERSION + 꼬리표), 부팅 첫 줄과 같은지 본다. 홈 디스크(약 840 MiB)는 display 체인처럼 out/에 남는다(루트 게이트의
# clean이 지운다).

if ! (cd ../kernel && ./build.sh); then
  echo "FAIL: kernel build failed"
  exit 1
fi

if ! (cd ../init && zig build); then
  echo "FAIL: init build failed"
  exit 1
fi

if ! (cd ../terminal && ./prepare.sh); then
  echo "FAIL: terminal build failed"
  exit 1
fi

if ! (cd ../kernel && ./make_initrd.sh); then
  echo "FAIL: initrd build failed"
  exit 1
fi

MONITOR_PORT=45510
CR_MEM="${CR_MEM:-2048}"
REPO_ROOT="$(cd .. && pwd)"
XRES=1280
YRES=800
USER_NAME=cruser
# 첫 화면 상한(CR design 결정 9). 부하 없는 TCG 한 CPU에서 콜드 22초였다.
FIRST_SECONDS=60

# 체인이 쓰는 페이지의 색(테마 · 다른 체인의 색과 겹치지 않는다). 소문자 hex는 ppm_ink의 출력 모양이다.
# `?q=`(CR-M2 판정 7 · 8): 값이 `한`이면 PAGE_Q_KO, 그 밖이면 PAGE_Q_OTHER가 바탕이 된다. net 페이지(stub)의 바탕은 NET_BG(http_stub.pl과 같은 값).
PAGE_Q_KO=4169e1
PAGE_Q_OTHER=8e44ad
NET_BG=d35400
PAGE_BG=2e8b57
PAGE_BOX=c0392b
PAGE_TEXT_BG=f5f5dc
PAGE_TITLE=tars-cr
# 판정 12 · 13(CA-M1)이 저장 뒤 기대하는 파일의 바이트(`printf %b`의 이스케이프) — 시드(`first line\n` · `# Title\n\nfirst line\n`)에 ctrl-end · Enter · `ca12 한`.
# 끝 줄바꿈을 붙이는지 · 빈 줄을 어떻게 두는지는 앱이 정한다 — Winc는 끝 줄바꿈 없이, Plinth는 새 문단 앞에 빈 줄을 두고 끝 줄바꿈 없이 쓴다(CA-M1
# 할 일 4의 첫 판에서 맞았다). 맞지 않으면 체인이 `od -c`를 찍는다. 판이 바뀌면 여기를 먼저 본다(Winc 0.3.798 · Plinth 0.0.10).
CA_WINC_BYTES='first line\n\nca12 한'
CA_PLINTH_BYTES='# Title\n\nfirst line\n\nca12 한'
CA_WINC_SHA="$(printf %b "$CA_WINC_BYTES" | sha256sum | cut -c1-64)"
CA_PLINTH_SHA="$(printf %b "$CA_PLINTH_BYTES" | sha256sum | cut -c1-64)"
# 페이지 원점(644, 107) 기준: 색 상자 (40, 40) 300 × 200, 글자 상자 (40, 300) — 판정은 가장자리를 비켜 안쪽만 본다.
BOX_PROBE="734 197 200 100"
BG_PROBE="1000 400 200 200"
GLYPH_PROBE="690 415 170 75"
GLYPH_COLOURS_MIN=60

SCREENS_DIR="${REPO_ROOT}/out/cr"
mkdir -p "$SCREENS_DIR"
SHOT="${SCREENS_DIR}/shot.ppm"
# 사람이 볼 PNG는 이 회차의 로그 폴더에 남는다(make check · 루트 게이트가 TMPDIR을 그 폴더로 준다).
JUDGE_DIR="${TMPDIR:-/tmp}"

LOG="$(mktemp)"
QEMU_PID=""

cleanup() {
  exec 3<&- 2>/dev/null
  exec 3>&- 2>/dev/null
  if [ -n "$QEMU_PID" ] && kill -0 "$QEMU_PID" 2>/dev/null; then
    kill "$QEMU_PID" 2>/dev/null || true
    wait "$QEMU_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

source ../gate_lib.sh

report_failure() {
  echo "FAIL: $1"
  echo "--- wl> · menu> · init lines ---"
  tlog | grep -aE 'terminal: (wl|menu)> |tars-init: (overlay|layer|layers|user)' | tr -d '\r' | tail -n 40
  echo "--- last screen lines ---"
  joined_screen_dump | tail -n 3
  echo "--- last 40 lines ---"
  tail -n 40 "$LOG"
  exit 1
}

# 로그 어디든 패턴(ERE)이 나타날 때까지 기다린다. 상한은 초(기본 15).
wait_for_log() {
  local pattern="$1" secs="${2:-15}" i
  for i in $(seq 1 $((secs * 10))); do
    if tlog | grep -aE -- "$pattern" >/dev/null; then return 0; fi
    sleep 0.1
  done
  return 1
}

count_log() {
  tlog | grep -acE -- "$1"
}

# 셈이 N 이상이 될 때까지 기다린다. 15초.
wait_for_count() {
  local pattern="$1" want="$2" i n
  for i in $(seq 1 150); do
    n="$(count_log "$pattern")"
    if [ "$n" -ge "$want" ]; then return 0; fi
    sleep 0.1
  done
  return 1
}

# 글자열을 키로 친다(Enter 없이 — 주소창에 치다 한글로 넘어가는 판정 8). 이 체인이 쓰는 글자만 안다 — 모르는 글자는 그 자리에서 실패한다.
type_chars() {
  local s="$1" i ch keys=()
  for (( i = 0; i < ${#s}; i++ )); do
    ch="${s:i:1}"
    case "$ch" in
      [a-z0-9]) keys+=("$ch") ;;
      [A-Z]) keys+=("shift-${ch,,}") ;;
      ' ') keys+=(spc) ;;
      -) keys+=(minus) ;;
      _) keys+=(shift-minus) ;;
      /) keys+=(slash) ;;
      .) keys+=(dot) ;;
      =) keys+=(equal) ;;
      ';') keys+=(semicolon) ;;
      ':') keys+=(shift-semicolon) ;;
      '(') keys+=(shift-9) ;;
      ')') keys+=(shift-0) ;;
      '$') keys+=(shift-4) ;;
      '^') keys+=(shift-6) ;;
      '&') keys+=(shift-7) ;;
      '|') keys+=(shift-backslash) ;;
      \\) keys+=(backslash) ;;
      "'") keys+=(apostrophe) ;;
      '>') keys+=(shift-dot) ;;
      '?') keys+=(shift-slash) ;;
      *) report_failure "type_line does not know the character '${ch}'" ;;
    esac
  done
  type_keys "${keys[@]}"
}

# 글자 한 줄을 치고 Enter.
type_line() {
  type_chars "$1"
  type_keys ret
}

# 상자 안 잉크(바탕과 다른 픽셀)의 수와 그 색의 가짓수 — `ink=N colours=M`.
ink_colours() {
  perl -e '
    my ($f, $x0, $y0, $w, $h, $bg) = @ARGV;
    open(my $fh, "<:raw", $f) or die "$f: $!\n";
    local $/; my $d = <$fh>;
    $d =~ s/\AP6\s+(\d+)\s+\d+\s+\d+\s//s or die "$f: not a P6 ppm\n";
    my $row = $1 * 3; my ($ink, %c) = (0);
    for my $y ($y0 .. $y0 + $h - 1) {
      for my $x ($x0 .. $x0 + $w - 1) { my $p = unpack("H6", substr($d, $y * $row + $x * 3, 3)); next if $p eq $bg; $ink++; $c{$p}++; }
    }
    printf "ink=%d colours=%d\n", $ink, scalar(keys %c);' "$@"
}

# ── 묶음 · 이미지 버전 · 디스크 ──────────────────────────────────────────
for b in base gpu media browser; do
  [ -f "../devlayer/build/${b}.sqfs" ] || report_failure "no devlayer/build/${b}.sqfs — run make dev-layers"
done
# init 실행 파일 안의 버전 글자(VERSION + `+sha` · `-dirty` — init/build.zig의 buildVersion). 가장 긴 것을 고른다.
BASE_VER="$(tr -d ' \t\r\n' < ../VERSION)"
IMAGE_VER="$(gzip -dc ../kernel/initrd.cpio 2>/dev/null | cpio -i --quiet --to-stdout init 2>/dev/null |
  grep -aoE "${BASE_VER//./\\.}(\\+[0-9a-f]+(-dirty)?)?" | awk '{ print length, $0 }' | sort -rn | head -n 1 | cut -d' ' -f2)"
[ -n "$IMAGE_VER" ] || report_failure "could not read the image version (${BASE_VER}…) from the init in kernel/initrd.cpio"

CONFIG_IMG="${REPO_ROOT}/out/cr-config.img"
HOME_IMG="${REPO_ROOT}/out/cr-home.img"
SEED="$(mktemp -d)"
printf '%s\n' 'shell=fish' 'keyboard=apple' "user=${USER_NAME}" 'net=dhcp' > "$SEED/tars.conf"
rm -f "$CONFIG_IMG"
truncate -s 16M "$CONFIG_IMG"
mkfs.ext2 -F -q -m 0 -L tars-cr -d "$SEED" "$CONFIG_IMG"
rm -rf "$SEED"
LAYER_SEED="$(mktemp -d)"
mkdir -p "$LAYER_SEED/.tars/layers" "$LAYER_SEED/cr"
cp ../devlayer/build/base.sqfs ../devlayer/build/gpu.sqfs ../devlayer/build/media.sqfs ../devlayer/build/browser.sqfs "$LAYER_SEED/.tars/layers/"
echo "$IMAGE_VER" > "$LAYER_SEED/.tars/layers/version"
cat > "$LAYER_SEED/cr/page.html" <<EOF
<!doctype html><meta charset="utf-8"><title>${PAGE_TITLE}</title>
<style>html,body{margin:0;height:100%;background:#${PAGE_BG}}
#box{position:absolute;left:40px;top:40px;width:300px;height:200px;background:#${PAGE_BOX}}
#ko{position:absolute;left:40px;top:300px;font:64px sans-serif;color:#000;background:#${PAGE_TEXT_BG};padding:8px}</style>
<div id="box"></div><div id="ko">한글 漢字</div>
<script>
const q = new URLSearchParams(location.search).get('q');
if (q !== null) { document.title = 'q-' + q; document.body.style.background = q === '한' ? '#${PAGE_Q_KO}' : '#${PAGE_Q_OTHER}'; }
</script>
EOF
chmod 0755 "$LAYER_SEED/cr"
chmod 0644 "$LAYER_SEED/cr/page.html"
# 판정 12 · 13(CA-M1)의 편집기가 고쳐 저장할 파일. mkfs.ext4 -d의 소유자는 컨테이너의 root라 cruser가 쓰도록 모드를 연다(plan 확정 3).
mkdir -p "$LAYER_SEED/cr/ca"
printf 'first line\n' > "$LAYER_SEED/cr/ca/note.txt"
printf '# Title\n\nfirst line\n' > "$LAYER_SEED/cr/ca/note.md"
chmod 0777 "$LAYER_SEED/cr/ca"
chmod 0666 "$LAYER_SEED/cr/ca/note.txt" "$LAYER_SEED/cr/ca/note.md"
rm -f "$HOME_IMG"
truncate -s $(( $(du -sm "$LAYER_SEED" | cut -f1) + 128 ))M "$HOME_IMG"
mkfs.ext4 -F -q -L tars-home -d "$LAYER_SEED" "$HOME_IMG"
rm -rf "$LAYER_SEED"
# 망의 stub(CR-M2 plan 확정 11). guestfwd의 cmd는 연결마다 새로 실행된다 — 경로에 쉼표가 없어야 한다(QEMU 옵션은 쉼표로 갈린다).
STUBLOG="$(mktemp)"
case "$PWD/http_stub.pl $STUBLOG" in *,*) report_failure "the stub's path has a comma (${PWD} · ${STUBLOG})" ;; esac
perl -c http_stub.pl 2> /dev/null || report_failure "http_stub.pl does not compile (perl -c)"
echo "=== boot: ${USER_NAME} with the base, gpu, media and browser bundles (version ${IMAGE_VER}, -m ${CR_MEM}), net=dhcp with a stub at 10.0.2.100:80 ==="

qemu-system-x86_64 \
  -netdev "user,id=n0,restrict=on,guestfwd=tcp:10.0.2.100:80-cmd:perl $PWD/http_stub.pl $STUBLOG" \
  -device virtio-net-pci,netdev=n0 \
  -m "$CR_MEM" \
  -kernel ../kernel/build/arch/x86/boot/bzImage \
  -initrd ../kernel/initrd.cpio \
  -append "console=ttyS0" \
  -vga none \
  -device virtio-gpu-pci,xres=${XRES},yres=${YRES} \
  -display none \
  -drive file="$CONFIG_IMG",if=virtio,format=raw \
  -drive file="$HOME_IMG",if=virtio,format=raw \
  -usb -device usb-mouse \
  -serial file:"$LOG" \
  -monitor tcp:127.0.0.1:${MONITOR_PORT},server,nowait \
  -no-reboot &
QEMU_PID=$!

ready=0
for _ in $(seq 1 120); do
  if grep -a "terminal: screen>" "$LOG" >/dev/null; then ready=1; break; fi
  if ! kill -0 "$QEMU_PID" 2>/dev/null; then break; fi
  sleep 1
done
[ "$ready" = "1" ] || report_failure "terminal never rendered a prompt"
wait_for_screen "${USER_NAME}@tars" || report_failure "the ${USER_NAME} prompt never showed up"

connected=0
for _ in $(seq 1 20); do
  if exec 3<>"/dev/tcp/127.0.0.1/${MONITOR_PORT}"; then connected=1; break; fi
  sleep 0.5
done
[ "$connected" = "1" ] || report_failure "could not connect to the QEMU monitor on port ${MONITOR_PORT}"

grep -aF "tars-init: starting as PID 1 (TARS ${IMAGE_VER})" "$LOG" > /dev/null ||
  report_failure "the image says $(grep -aoE 'starting as PID 1 \(TARS [^)]+\)' "$LOG" | head -n 1), the bundles were written for ${IMAGE_VER}"

# ── 판정 1: 묶음 넷이 /usr에 ──────────────────────────────────────────────
echo "=== (1) the base, gpu, media and browser bundles are laid over /usr ==="
wait_for_log 'tars-init: overlay /usr from 4 layers in [0-9]+ms' || report_failure "(1) init did not lay four bundles over /usr"
wait_for_log 'tars-init: layer browser: [0-9]+ files into /etc' || report_failure "(1) the browser bundle's etc/ was not copied into /etc"
echo "(1) $(tlog | grep -aoE 'tars-init: overlay /usr from 4 layers in [0-9]+ms' | head -n 1), $(tlog | grep -aoE 'layer browser: [0-9]+ files into /etc' | head -n 1)"

# ── 판정 6: Wayland 없이 부른 문은 이유와 1 ────────────────────────────────
echo "=== (6) tars-browser without WAYLAND_DISPLAY says why and exits 1 ==="
# shellcheck disable=SC2016 # 게스트의 fish가 펼칠 글자다.
type_line 'env -u WAYLAND_DISPLAY tars-browser; echo cr6-$status'
wait_for_screen "tars-browser: no Wayland display \\(WAYLAND_DISPLAY=''" || report_failure "(6) tars-browser did not say there is no Wayland display"
wait_for_screen 'cr6-1' || report_failure "(6) tars-browser did not exit 1 without a Wayland display"
echo "(6) no WAYLAND_DISPLAY: one line and exit 1"

# ── 판정 2: Chromium이 toplevel · 이름 · 호환 키 · 636 × 772 ─────────────────
echo "=== (2) tars-browser file://… is a chromium-browser window with a 636x772 buffer within ${FIRST_SECONDS}s ==="
t0="$(date +%s)"
type_line 'tars-browser file:///home/cr/page.html 2> /tmp/cr.log &'
wait_for_log 'terminal: wl> title id=[0-9]+ app_id=chromium-browser ' "$FIRST_SECONDS" || report_failure "(2) no chromium-browser toplevel in ${FIRST_SECONDS}s"
CR_ID="$(tlog | grep -aoE 'terminal: wl> title id=[0-9]+ app_id=chromium-browser ' | head -n 1 | sed -E 's/.*id=([0-9]+) .*/\1/')"
wait_for_log "terminal: wl> commit id=${CR_ID} buf=636x772 scale=1 at=0,0" "$FIRST_SECONDS" ||
  report_failure "(2) chromium's window ${CR_ID} committed no 636x772 buffer in ${FIRST_SECONDS}s"
FIRST_S=$(( $(date +%s) - t0 ))
wait_for_log "terminal: menu> bar id=${CR_ID} name=chromium-browser " || report_failure "(2) the top band does not name chromium-browser"
wait_for_log "terminal: wl> keys to=${CR_ID} mode=compat" || report_failure "(2) chromium's keys are not in compat mode"
echo "(2) window ${CR_ID}: app_id chromium-browser, the band names it, keys in compat mode, 636x772 committed ${FIRST_S}s after the command"

# ── 판정 3: 제목 · 페이지 좌표 색 · 한글 상자 ───────────────────────────────
echo "=== (3) the page title is the window title, the page's colours are where the HTML put them, the Hangul box is inked by a real font ==="
wait_for_log "terminal: wl> title id=${CR_ID} app_id=chromium-browser title=${PAGE_TITLE} - Chromium" "$FIRST_SECONDS" ||
  report_failure "(3) the window title never became '${PAGE_TITLE} - Chromium'"
# 그리기가 끝났는지는 모른다 — 판정이 모두 맞는 덤프가 두 장 잇달아 같을 때까지(60초).
page_state() {
  # shellcheck disable=SC2086 # 상자 넷은 낱말로 갈라 넘긴다.
  echo "box[$(ppm_ink "$SHOT" $BOX_PROBE)] bg[$(ppm_ink "$SHOT" $BG_PROBE)] glyph[$(ink_colours "$SHOT" $GLYPH_PROBE "$PAGE_TEXT_BG")]"
}
page_ok() {
  local s="$1" colours
  [[ "$s" == "box[bg=${PAGE_BOX} ink=0] bg[bg=${PAGE_BG} ink=0] glyph[ink="* ]] || return 1
  colours="${s##*colours=}"
  colours="${colours%]}"
  [[ "$s" != *"glyph[ink=0 "* ]] && [ "$colours" -ge "$GLYPH_COLOURS_MIN" ]
}
prev=""
stable=0
for _ in $(seq 1 $((FIRST_SECONDS * 2))); do
  screendump "$SHOT" || report_failure "(3) screendump did not write ${SHOT}"
  PAGE_STATE="$(page_state)"
  if page_ok "$PAGE_STATE" && [ "$PAGE_STATE" = "$prev" ]; then stable=1; break; fi
  prev="$PAGE_STATE"
  sleep 0.5
done
[ "$stable" = "1" ] || report_failure "(3) the page never settled on its colours (last: ${PAGE_STATE}; want box ${PAGE_BOX}, bg ${PAGE_BG}, glyph colours >= ${GLYPH_COLOURS_MIN})"
cp "$SHOT" "${SCREENS_DIR}/first.ppm"
convert "$SHOT" "${JUDGE_DIR}/cr-first.png" || report_failure "(3) could not write ${JUDGE_DIR}/cr-first.png"
convert "$SHOT" -crop 616x665+644+107 +repage -scale 200% "${JUDGE_DIR}/cr-page-2x.png" || report_failure "(3) could not write ${JUDGE_DIR}/cr-page-2x.png"
echo "(3) ${PAGE_STATE}; the screens are ${JUDGE_DIR}/cr-first.png and cr-page-2x.png"

# ── 판정 3a: 주소창에 글자를 쳐도 안 죽는다(WY-M7 단계 A, plan 확정 10) ──────────────────────────
#
# Cmd+L(호환 모드라 Ctrl+L — 주소창) · `a`이면 자동 완성 bubble이 뜬다 — Chromium은 그것을 toplevel surface의 subsurface(desync)로 그린다
# (WY-M7 전에는 `wl_subcompositor`가 없어 여기서 죽었다). 서버의 `wl> subsurface … map` 줄, `wl> gone pid=` 0, 화면 셸에서 본 crash report 0,
# 그리고 bubble 첫 줄의 오른쪽(글자가 없는 자리 — 화면 (1000, 112) 150 × 10)이 페이지 색 2e8b57에서 바뀐다. Esc 둘(목록 닫기 · 주소 되돌리기).
echo "=== (3a) typing in the address bar opens the suggestion bubble as a subsurface and chromium lives ==="
BUBBLE_PROBE="1000 112 150 10"
# shellcheck disable=SC2086 # 상자는 낱말로 갈라 넘긴다.
BEFORE3A="$(ppm_ink "$SHOT" $BUBBLE_PROBE)"
[ "$BEFORE3A" = "bg=${PAGE_BG} ink=0" ] || report_failure "(3a) the probe ${BUBBLE_PROBE} is not the page colour before typing (${BEFORE3A})"
# Ctrl+L의 포커스 이동은 Chromium 안에서 비동기다 — 주소창이 text input을 켤 때(`ti enable`, purpose 5 = url)까지 기다린 뒤 친다. 안 기다리면 `a`가
# 페이지로 간다(1회차).
EN3A="$(count_log "terminal: wl> ti enable to=${CR_ID}([^0-9]|$)")"
type_keys meta_l-l
wait_for_count "terminal: wl> ti enable to=${CR_ID}([^0-9]|$)" $((EN3A + 1)) || report_failure "(3a) Cmd+L did not focus the address bar (no new 'wl> ti enable to=${CR_ID}')"
type_keys a
wait_for_log "terminal: wl> subsurface id=${CR_ID} sub=[0-9]+ new parent=main" || report_failure "(3a) no 'wl> subsurface id=${CR_ID} … new parent=main' after typing a"
wait_for_log "terminal: wl> subsurface id=${CR_ID} sub=[0-9]+ map " || report_failure "(3a) the bubble was never mapped"
AFTER3A=""
for _ in $(seq 1 20); do
  sleep 0.5
  screendump "$SHOT" || report_failure "(3a) screendump did not write ${SHOT}"
  # shellcheck disable=SC2086
  AFTER3A="$(ppm_ink "$SHOT" $BUBBLE_PROBE)"
  [ "$AFTER3A" != "bg=${PAGE_BG} ink=0" ] && break
done
[ "$AFTER3A" != "bg=${PAGE_BG} ink=0" ] || report_failure "(3a) the bubble is not on the screen (the probe is still the page colour)"
cp "$SHOT" "${SCREENS_DIR}/bubble.ppm"
convert "$SHOT" "${JUDGE_DIR}/cr-bubble.png" || report_failure "(3a) could not write ${JUDGE_DIR}/cr-bubble.png"
convert "$SHOT" -crop 480x320+734+40 +repage -scale 200% "${JUDGE_DIR}/cr-bubble-2x.png" || report_failure "(3a) could not write ${JUDGE_DIR}/cr-bubble-2x.png"
sleep 2
[ "$(count_log 'terminal: wl> gone pid=')" -eq 0 ] || report_failure "(3a) a Wayland client went away after typing in the address bar"
MAP3A="$(tlog | grep -aoE "terminal: wl> subsurface id=${CR_ID} sub=[0-9]+ map [^|]*" | head -n 1 | tr -d '\r')"
type_keys esc esc
wait_for_log "terminal: wl> subsurface id=${CR_ID} sub=[0-9]+ (unmap|gone)" || report_failure "(3a) Esc did not take the bubble away"
ACT3A="terminal: wl> configure id=${CR_ID} w=616 h=752 act=0"
n_act3a="$(count_log "$ACT3A")"
type_keys meta_l-bracket_left
wait_for_count "$ACT3A" $((n_act3a + 1)) || report_failure "(3a) Cmd+[ did not take the keyboard from chromium"
# shellcheck disable=SC2016 # 게스트의 fish가 펼칠 글자다.
type_line 'echo cr3a-(count (ls $HOME'"'"'/.config/chromium/Crash Reports/pending'"'"' 2>/dev/null))'
wait_for_screen 'cr3a-[0-9]+' || report_failure "(3a) the crash report count did not come"
[ "$(joined_screen_dump | grep -aoE 'cr3a-[0-9]+' | tail -n 1)" = "cr3a-0" ] || report_failure "(3a) chromium wrote a crash report"
ACT3B="terminal: wl> configure id=${CR_ID} w=616 h=752 act=1"
n_act3b="$(count_log "$ACT3B")"
type_keys meta_l-bracket_right
wait_for_count "$ACT3B" $((n_act3b + 1)) || report_failure "(3a) Cmd+] did not give chromium the keyboard back"
echo "(3a) ${MAP3A#terminal: }; probe ${BEFORE3A} -> ${AFTER3A}; no client gone, no crash report; the screens are ${JUDGE_DIR}/cr-bubble.png and cr-bubble-2x.png"

# ── 판정 3b: 문맥 메뉴가 보인다(WY-M7 단계 B, plan 확정 10) ──────────────────────────
#
# USB 마우스(WY-M7 단계 B에서 이 체인에 더함 — 움직이기 전에는 화살표가 없어 판정 2 · 3은 그대로다)로 페이지 (1000, 500)을 오른쪽 누름. Chromium의 문맥 메뉴
# (319 × 319, anchor bottom_left · gravity bottom_right · ca 41)는 아래 경계(격자 끝 772)에 걸려 flip_y로 누른 자리 위에, 오른쪽 화면 끝에 걸려 slide_x로 왼쪽에
# 선다 — geometry 화면 (961, 181)~(1279, 499)(호스트 표의 셈, Chromium 판에 따라 크기가 바뀔 수 있다). 상자는 그 안 오른쪽 가운데 `1150 300 40 10` —
# 페이지 색 2e8b57에서 바뀌고, Esc에 Chromium이 popup을 지우면 페이지 색으로 돌아온다(통째 프레임).
echo "=== (3b) a right click opens chromium's context menu as an xdg_popup, Esc takes it away ==="
hmp() {
  echo "$1" >&3
  sleep 0.05
}
last_at() {
  tlog | grep -a 'terminal: pointer> at ' | tail -n 1 | tr -d '\r'
}
wait_for_at() {
  local pattern="$1" i line
  for i in $(seq 1 150); do
    line="$(last_at)"
    if grep -aqE -- "$pattern" <<<"$line"; then return 0; fi
    sleep 0.1
  done
  return 1
}
# wayland 체인의 move_to와 같다(첫 움직임 전에는 가운데 (640, 400)에서).
move_to() {
  local tx="$1" ty="$2" line cx=640 cy=400 dx dy sx sy
  line="$(last_at)"
  if [ -n "$line" ]; then
    cx="$(sed -E 's/.* x=([0-9]+) .*/\1/' <<<"$line")"
    cy="$(sed -E 's/.* y=([0-9]+) .*/\1/' <<<"$line")"
  fi
  dx=$((tx - cx))
  dy=$((ty - cy))
  while [ "$dx" -ne 0 ] || [ "$dy" -ne 0 ]; do
    sx=$dx; [ "$sx" -gt 100 ] && sx=100; [ "$sx" -lt -100 ] && sx=-100
    sy=$dy; [ "$sy" -gt 100 ] && sy=100; [ "$sy" -lt -100 ] && sy=-100
    hmp "mouse_move $sx $sy"
    dx=$((dx - sx))
    dy=$((dy - sy))
  done
  wait_for_at "^terminal: pointer> at x=${tx} y=${ty} "
}
MENU_PROBE="1150 300 40 10"
move_to 1000 500 || report_failure "(3b) the pointer did not reach 1000,500"
sleep 1
screendump "$SHOT" || report_failure "(3b) screendump did not write ${SHOT}"
# shellcheck disable=SC2086 # 상자는 낱말로 갈라 넘긴다.
BEFORE3B="$(ppm_ink "$SHOT" $MENU_PROBE)"
[ "$BEFORE3B" = "bg=${PAGE_BG} ink=0" ] || report_failure "(3b) the probe ${MENU_PROBE} is not the page colour before the click (${BEFORE3B})"
hmp "mouse_button 2"
hmp "mouse_button 0"
wait_for_log "terminal: wl> popup id=${CR_ID} pop=[0-9]+ new parent=main " || report_failure "(3b) the right click opened no popup"
wait_for_log "terminal: wl> popup id=${CR_ID} pop=[0-9]+ map " || report_failure "(3b) the context menu was never mapped"
AFTER3B=""
for _ in $(seq 1 20); do
  sleep 0.5
  screendump "$SHOT" || report_failure "(3b) screendump did not write ${SHOT}"
  # shellcheck disable=SC2086
  AFTER3B="$(ppm_ink "$SHOT" $MENU_PROBE)"
  [ "$AFTER3B" != "bg=${PAGE_BG} ink=0" ] && break
done
[ "$AFTER3B" != "bg=${PAGE_BG} ink=0" ] || report_failure "(3b) the context menu is not on the screen (the probe is still the page colour)"
cp "$SHOT" "${SCREENS_DIR}/menu.ppm"
convert "$SHOT" "${JUDGE_DIR}/cr-menu.png" || report_failure "(3b) could not write ${JUDGE_DIR}/cr-menu.png"
NEW3B="$(tlog | grep -aoE "terminal: wl> popup id=${CR_ID} pop=[0-9]+ new [^|]*" | head -n 1 | tr -d '\r')"
type_keys esc
wait_for_log "terminal: wl> popup id=${CR_ID} pop=[0-9]+ gone" || report_failure "(3b) Esc did not take the context menu away"
GONE3B=""
for _ in $(seq 1 20); do
  sleep 0.5
  screendump "$SHOT" || report_failure "(3b) screendump did not write ${SHOT}"
  # shellcheck disable=SC2086
  GONE3B="$(ppm_ink "$SHOT" $MENU_PROBE)"
  [ "$GONE3B" = "bg=${PAGE_BG} ink=0" ] && break
done
[ "$GONE3B" = "bg=${PAGE_BG} ink=0" ] || report_failure "(3b) the page did not come back under the closed menu (${GONE3B})"
[ "$(count_log 'terminal: wl> gone pid=')" -eq 0 ] || report_failure "(3b) a Wayland client went away"
echo "(3b) ${NEW3B#terminal: }; probe ${BEFORE3B} -> ${AFTER3B} -> ${GONE3B}; the screen is ${JUDGE_DIR}/cr-menu.png"

# ── CR-M2 판정 7~11의 도움 ─────────────────────────────────────────────────
# 셸에 칠 것이 있으면 한글을 끈다(WY-M7의 교훈 — 한글이 켜진 채 친 명령). 마지막 `hangul> on=` 줄이 true일 때만 Shift+Space.
hangul_off() {
  local label="$1" offs
  if tlog | tr -d '\r' | grep -aoE 'terminal: hangul> on=(true|false)' | tail -n 1 | grep -a 'on=true' > /dev/null; then
    offs="$(count_log 'terminal: hangul> on=false')"
    type_keys shift-spc
    wait_for_count 'terminal: hangul> on=false' $((offs + 1)) || report_failure "(${label}) Shift+Space did not turn hangul off"
  fi
}
# 키보드를 셸로(Cmd+[ — Chromium column이 act=0) · Chromium으로(Cmd+] — act=1). column의 configure 줄로 기다린다.
to_shell() {
  local n
  n="$(count_log "terminal: wl> configure id=${CR_ID} w=616 h=752 act=0")"
  type_keys meta_l-bracket_left
  wait_for_count "terminal: wl> configure id=${CR_ID} w=616 h=752 act=0" $((n + 1)) || report_failure "($1) Cmd+[ did not take the keyboard from chromium"
}
to_chromium() {
  local n
  n="$(count_log "terminal: wl> configure id=${CR_ID} w=616 h=752 act=1")"
  type_keys meta_l-bracket_right
  wait_for_count "terminal: wl> configure id=${CR_ID} w=616 h=752 act=1" $((n + 1)) || report_failure "($1) Cmd+] did not give chromium the keyboard"
}
# Cmd+L — 주소창이 text input을 켤 때(`ti enable`)까지 기다린다(포커스 이동은 Chromium 안에서 비동기 — 판정 3a).
address_bar() {
  local n
  n="$(count_log "terminal: wl> ti enable to=${CR_ID}([^0-9]|$)")"
  type_keys meta_l-l
  wait_for_count "terminal: wl> ti enable to=${CR_ID}([^0-9]|$)" $((n + 1)) || report_failure "($1) Cmd+L did not focus the address bar"
}
# 상자 하나가 한 색이 될 때까지 덤프한다(10초). 마지막 덤프는 SHOT에 남는다.
wait_colour() {
  local label="$1" box="$2" want="$3" got="" x y w h
  read -r x y w h <<<"$box"
  for _ in $(seq 1 20); do
    screendump "$SHOT" || report_failure "(${label}) screendump did not write ${SHOT}"
    got="$(ppm_ink "$SHOT" "$x" "$y" "$w" "$h")"
    [ "$got" = "bg=${want} ink=0" ] && return 0
    sleep 0.5
  done
  echo "(${label}) at ${box}: ${got}, want bg=${want} ink=0"
  return 1
}
# 판정 7~11의 초(장면마다 — measurements 118).
scene_t0() { SCENE_T0="$(date +%s)"; }
scene_s() { echo $(( $(date +%s) - SCENE_T0 )); }

# ── 판정 7: 셸 → Chromium — copy mode로 복사한 주소를 주소창에 붙여 연다(CR-M2 plan 확정 12) ─────────────────────
#
# 3b 끝에 키보드는 Chromium이다. 셸에 `echo file:///home/cr/page.html?q=cr`(fish는 `?`를 글롭으로 안 읽는다) → copy mode(`Cmd+Shift+C` · `k` · `Shift+V` · `y`)로
# 그 출력 줄 → `clip> len=30 text=…`. Cmd+]이면 서버 사본이 키보드 enter 앞에 offer로 간다(`wl> offer to=ID len=30`). Cmd+L · Cmd+V(호환 모드라 Ctrl+V) →
# `wl> receive … len=30 first=30` → Enter → 페이지 스크립트가 제목 `q-cr`(`wl> title` — TITLE_LINES 16) · 바탕 8e44ad.
echo "=== (7) a URL copied in the shell is pasted into chromium's address bar and opened ==="
scene_t0
Q_CR="file:///home/cr/page.html?q=cr"
to_shell 7
hangul_off 7
type_line "echo ${Q_CR}"
wait_for_screen '\| file:///home/cr/page\.html\?q=cr' || report_failure "(7) the shell did not print the URL"
CLIPS="$(count_log 'terminal: clip> len=')"
type_keys meta_l-shift-c
type_keys k shift-v y
wait_for_count 'terminal: clip> len=' $((CLIPS + 1)) || report_failure "(7) copy mode did not copy the line"
wait_for_log "terminal: clip> len=${#Q_CR} text=file:///home/cr/page\\.html\\?q=cr" || report_failure "(7) the shell clipboard is not '${Q_CR}' ($(tlog | grep -aoE 'terminal: clip> len=[0-9]+ text=[^|]*' | tail -n 1 | tr -d '\r'))"
OFFERS="$(count_log "terminal: wl> offer to=${CR_ID} len=${#Q_CR}([^0-9]|$)")"
to_chromium 7
wait_for_count "terminal: wl> offer to=${CR_ID} len=${#Q_CR}([^0-9]|$)" $((OFFERS + 1)) || report_failure "(7) no 'wl> offer to=${CR_ID} len=${#Q_CR}' when chromium got the keyboard"
address_bar 7
# 붙인 글은 `receive` 뒤 파이프로 비동기로 들어간다 — Enter가 먼저 닿으면 빈 주소창에서 끝난다(1회차). 글이 주소창에 들어가면 자동 완성 bubble이
# 매핑된다 — 그것을 기다린 뒤 친다.
MAPS7="$(count_log "terminal: wl> subsurface id=${CR_ID} sub=[0-9]+ map ")"
type_keys meta_l-v
wait_for_log "terminal: wl> receive to=${CR_ID} mime=text/plain;charset=utf-8 len=${#Q_CR} first=${#Q_CR}" || report_failure "(7) chromium did not take the pasted URL (no 'wl> receive … len=${#Q_CR}')"
wait_for_count "terminal: wl> subsurface id=${CR_ID} sub=[0-9]+ map " $((MAPS7 + 1)) || report_failure "(7) the pasted URL did not show in the address bar (no suggestion bubble)"
sleep 0.5
type_keys ret
wait_for_log "terminal: wl> title id=${CR_ID} app_id=chromium-browser title=q-cr - Chromium" 15 || report_failure "(7) the pasted URL did not open (no title 'q-cr - Chromium')"
# shellcheck disable=SC2086 # 상자는 낱말로 갈라 넘긴다.
wait_colour 7 "$BG_PROBE" "$PAGE_Q_OTHER" || report_failure "(7) the page did not turn ${PAGE_Q_OTHER}"
S7="$(scene_s)"
echo "(7) clip> ${#Q_CR} bytes -> offer -> receive -> 'q-cr - Chromium', bg ${PAGE_Q_OTHER} (${S7}s)"

# ── 판정 8: 주소창의 한글 — 조합 · 확정이 주소가 된다(CR-M2 plan 확정 12) ──────────────────────────────
#
# Cmd+L · `file:///home/cr/page.html?q=`(영문) → Shift+Space(한글) · 신세벌 `m f s` → `wl> ime to=ID commit=(none) preedit=한` → Shift+Space(한/영 끄기가 확정)
# → `ime … commit=한 preedit=(none)` → Enter → 제목 `q-한 - Chromium` · 바탕 4169e1. 주소창 글자의 픽셀 판정은 넣지 않는다(조사 2부 — 색 37가지, 확정이
# 주소로 돌아 제목 · 색에 나오는 것이 더 강하다). 사람용 PNG 둘(preedit 밑줄 · 확정 뒤, 주소창 띠 2배).
echo "=== (8) Hangul typed in the address bar composes, commits and becomes the URL ==="
scene_t0
address_bar 8
type_chars 'file:///home/cr/page.html?q='
ONS="$(count_log 'terminal: hangul> on=true')"
type_keys shift-spc
wait_for_count 'terminal: hangul> on=true' $((ONS + 1)) || report_failure "(8) Shift+Space did not turn hangul on"
type_keys m f s
wait_for_log "terminal: wl> ime to=${CR_ID} commit=\\(none\\) preedit=한" || report_failure "(8) m f s did not compose 한 for chromium"
# 사람용 그림 — Chromium이 preedit을 다시 그릴 때까지(TCG에서 1초는 모자랐다 — 옛 주소가 찍혔다).
sleep 3
screendump "$SHOT" || report_failure "(8) screendump did not write ${SHOT}"
convert "$SHOT" -crop 616x120+644+40 +repage -scale 200% "${JUDGE_DIR}/cr-ko-preedit-2x.png" || report_failure "(8) could not write ${JUDGE_DIR}/cr-ko-preedit-2x.png"
type_keys shift-spc
wait_for_log "terminal: wl> ime to=${CR_ID} commit=한 preedit=\\(none\\)" || report_failure "(8) turning hangul off did not commit 한"
sleep 3
screendump "$SHOT" || report_failure "(8) screendump did not write ${SHOT}"
convert "$SHOT" -crop 616x120+644+40 +repage -scale 200% "${JUDGE_DIR}/cr-ko-commit-2x.png" || report_failure "(8) could not write ${JUDGE_DIR}/cr-ko-commit-2x.png"
type_keys ret
wait_for_log "terminal: wl> title id=${CR_ID} app_id=chromium-browser title=q-한 - Chromium" 15 || report_failure "(8) the Hangul URL did not open (no title 'q-한 - Chromium')"
wait_colour 8 "$BG_PROBE" "$PAGE_Q_KO" || report_failure "(8) the page did not turn ${PAGE_Q_KO}"
S8="$(scene_s)"
echo "(8) preedit 한 -> commit 한 -> 'q-한 - Chromium', bg ${PAGE_Q_KO} (${S8}s); the screens are ${JUDGE_DIR}/cr-ko-preedit-2x.png and cr-ko-commit-2x.png"

# ── 판정 9: net 페이지 — 바깥 없는 SLIRP의 stub(CR-M2 plan 확정 11 · 12) ──────────────────────────────
#
# `net=dhcp`의 DHCP가 끝났다는 줄(`link> state eth0 up=1 v4=1` — 셸 프롬프트 전에 이미 선다, 조사 2부)을 보고, 주소창에 `10.0.2.100/net.html` Enter →
# stub 로그의 `GET /net.html HTTP/1.1`(HTTPS를 먼저 시도한 흔적은 없었다 — 조사 2부) · 제목 `tars-net - Chromium` · 바탕 d35400.
echo "=== (9) the net page comes from the stub at 10.0.2.100 over the restricted SLIRP ==="
scene_t0
wait_for_log 'terminal: link> state eth0 up=1 v4=1' 60 || report_failure "(9) eth0 never got an address (no 'link> state eth0 up=1 v4=1')"
address_bar 9
type_line '10.0.2.100/net.html'
got9=0
for _ in $(seq 1 150); do
  if grep -a 'GET /net.html HTTP/1.1' "$STUBLOG" > /dev/null; then got9=1; break; fi
  sleep 0.1
done
[ "$got9" = 1 ] || report_failure "(9) the stub got no 'GET /net.html' ($(tr '\n' ' ' < "$STUBLOG"))"
wait_for_log "terminal: wl> title id=${CR_ID} app_id=chromium-browser title=tars-net - Chromium" 15 || report_failure "(9) the net page's title did not come"
wait_colour 9 "$BG_PROBE" "$NET_BG" || report_failure "(9) the net page is not ${NET_BG}"
S9="$(scene_s)"
echo "(9) stub: $(sed -E 's/^[0-9]+\.[0-9]+ //' "$STUBLOG" | tr '\n' ';'); 'tars-net - Chromium', bg ${NET_BG} (${S9}s)"

# ── 판정 10: Chromium → 셸 — 주소창의 Cmd+C가 셸에 붙는다(CR-M2 plan 확정 12) ──────────────────────────────
#
# Cmd+L · Cmd+C(호환 Ctrl+C) → `wl> selection from=ID mime=text/plain;charset=utf-8` · `clip> len=26 text=http://10.0.2.100/net.html`(scheme이 붙는다 — 조사 2부)
# → Cmd+[ → `echo ` + Cmd+V → `clip> paste len=26 bracketed=1` → Enter → 화면에 그 주소(출력 줄).
echo "=== (10) the address copied in chromium is pasted into the shell ==="
scene_t0
NET_URL="http://10.0.2.100/net.html"
address_bar 10
CLIPS="$(count_log 'terminal: clip> len=')"
type_keys meta_l-c
wait_for_log "terminal: wl> selection from=${CR_ID} mime=text/plain;charset=utf-8" || report_failure "(10) chromium's Cmd+C set no selection"
wait_for_count 'terminal: clip> len=' $((CLIPS + 1)) || report_failure "(10) the selection did not reach the shell clipboard"
wait_for_log "terminal: clip> len=${#NET_URL} text=http://10\\.0\\.2\\.100/net\\.html" || report_failure "(10) the shell clipboard is not '${NET_URL}' ($(tlog | grep -aoE 'terminal: clip> len=[0-9]+ text=[^|]*' | tail -n 1 | tr -d '\r'))"
type_keys esc
to_shell 10
hangul_off 10
type_chars 'echo '
type_keys meta_l-v
wait_for_log "terminal: clip> paste len=${#NET_URL} bracketed=1" || report_failure "(10) the shell's Cmd+V pasted no ${#NET_URL} bytes"
type_keys ret
wait_for_screen '\| http://10\.0\.2\.100/net\.html' || report_failure "(10) the shell did not print the pasted URL"
S10="$(scene_s)"
echo "(10) selection -> clip> ${#NET_URL} bytes -> paste -> the shell printed ${NET_URL} (${S10}s)"

# ── 판정 11: 풀스크린 — 자기 workspace(CR-M2 plan 확정 1~5 · 12, report-a 8절) ──────────────────────────────
#
# 페이지는 net(바탕 d35400). Cmd+Ctrl+F → `wl> fullscreen id=ID on ws=2 from=1 by=key` · configure 1280 × 800 · 버퍼 1280 × 800(그림자 없음) — maximized라 탭 줄 ·
# 주소창이 위 88픽셀에 살고 페이지가 화면 전체다: 옛 셸 column 자리 (100, 600, 200 × 150)와 BG_PROBE가 d35400. 주소창이 산다(Cmd+L에 `ti enable`, Esc).
# 오른쪽 누름(700, 400) → `wl> popup … new` · 메뉴 안 (900, 500, 40 × 10)이 페이지 색에서 바뀐다 → Esc → 사라짐. Cmd+Ctrl+F → `off ws=1 slot=1 by=key` · column
# configure 616 × 752 · BG_PROBE d35400 · 셸 쪽 (100, 600)은 페이지 색이 아니다. F11 → `on … by=client`(fullscreen — 탭 줄 · 주소창이 없어 (1000, 20, 200 × 20)까지 d35400,
# F11 안내 bubble (441, 45) 397 × 51은 피한다) → F11 → `off … by=client` · column. 화살표는 (700, 400)에 남는다(상자들은 그 자리를 피한다).
echo "=== (11) Cmd+Ctrl+F moves chromium to its own workspace and back, and so does F11 ==="
scene_t0
SHELL_PROBE="100 600 200 150"
TOP_PROBE="1000 20 200 20"
MENU11_PROBE="900 500 40 10"
to_chromium 11
CONF_COL="$(count_log "terminal: wl> configure id=${CR_ID} w=616 h=752 act=1")"
type_keys meta_l-ctrl-f
wait_for_log "terminal: wl> fullscreen id=${CR_ID} on ws=2 from=1 by=key" || report_failure "(11) Cmd+Ctrl+F did not move chromium (no 'wl> fullscreen id=${CR_ID} on ws=2 from=1 by=key')"
wait_for_log "terminal: wl> configure id=${CR_ID} w=1280 h=800 act=1" || report_failure "(11) no 1280x800 configure for chromium"
wait_for_log "terminal: wl> commit id=${CR_ID} buf=1280x800 scale=1 at=0,0" || report_failure "(11) chromium drew no 1280x800 buffer"
wait_colour 11 "$SHELL_PROBE" "$NET_BG" || report_failure "(11) the page does not fill the old shell column (maximized)"
wait_colour 11 "$BG_PROBE" "$NET_BG" || report_failure "(11) the page is not at ${BG_PROBE} (maximized)"
# shellcheck disable=SC2086
[ "$(ppm_ink "$SHOT" $TOP_PROBE)" != "bg=${NET_BG} ink=0" ] || report_failure "(11) the tab strip is gone in the maximized state"
cp "$SHOT" "${SCREENS_DIR}/maximized.ppm"
convert "$SHOT" "${JUDGE_DIR}/cr-maximized.png" || report_failure "(11) could not write ${JUDGE_DIR}/cr-maximized.png"
address_bar 11
type_keys esc
move_to 700 400 || report_failure "(11) the pointer did not reach 700,400"
POPS="$(count_log "terminal: wl> popup id=${CR_ID} pop=[0-9]+ new parent=main ")"
hmp "mouse_button 2"
hmp "mouse_button 0"
wait_for_count "terminal: wl> popup id=${CR_ID} pop=[0-9]+ new parent=main " $((POPS + 1)) || report_failure "(11) the right click opened no popup on the own workspace"
AFTER11=""
for _ in $(seq 1 20); do
  sleep 0.5
  screendump "$SHOT" || report_failure "(11) screendump did not write ${SHOT}"
  # shellcheck disable=SC2086
  AFTER11="$(ppm_ink "$SHOT" $MENU11_PROBE)"
  [ "$AFTER11" != "bg=${NET_BG} ink=0" ] && break
done
[ "$AFTER11" != "bg=${NET_BG} ink=0" ] || report_failure "(11) the context menu is not on the screen"
convert "$SHOT" "${JUDGE_DIR}/cr-maximized-menu.png" || report_failure "(11) could not write ${JUDGE_DIR}/cr-maximized-menu.png"
GONES="$(count_log "terminal: wl> popup id=${CR_ID} pop=[0-9]+ gone")"
type_keys esc
wait_for_count "terminal: wl> popup id=${CR_ID} pop=[0-9]+ gone" $((GONES + 1)) || report_failure "(11) Esc did not take the context menu away"
wait_colour 11 "$MENU11_PROBE" "$NET_BG" || report_failure "(11) the page did not come back under the closed menu"
type_keys meta_l-ctrl-f
wait_for_log "terminal: wl> fullscreen id=${CR_ID} off ws=1 slot=1 by=key" || report_failure "(11) the second Cmd+Ctrl+F did not bring chromium back"
wait_for_count "terminal: wl> configure id=${CR_ID} w=616 h=752 act=1" $((CONF_COL + 1)) || report_failure "(11) chromium did not get its column configure back"
wait_colour 11 "$BG_PROBE" "$NET_BG" || report_failure "(11) the column is not the page again"
# shellcheck disable=SC2086
[ "$(ppm_ink "$SHOT" $SHELL_PROBE)" != "bg=${NET_BG} ink=0" ] || report_failure "(11) the shell side is still the page"
type_keys f11
wait_for_log "terminal: wl> fullscreen id=${CR_ID} on ws=2 from=1 by=client" || report_failure "(11) F11 did not move chromium (no '… on ws=2 from=1 by=client')"
wait_colour 11 "$TOP_PROBE" "$NET_BG" || report_failure "(11) F11 left the tab strip on the screen"
wait_colour 11 "$SHELL_PROBE" "$NET_BG" || report_failure "(11) the page does not fill the screen (F11)"
convert "$SHOT" "${JUDGE_DIR}/cr-f11.png" || report_failure "(11) could not write ${JUDGE_DIR}/cr-f11.png"
type_keys f11
wait_for_log "terminal: wl> fullscreen id=${CR_ID} off ws=1 slot=1 by=client" || report_failure "(11) the second F11 did not bring chromium back"
wait_for_count "terminal: wl> configure id=${CR_ID} w=616 h=752 act=1" $((CONF_COL + 2)) || report_failure "(11) chromium did not get its column configure back after F11"
wait_colour 11 "$BG_PROBE" "$NET_BG" || report_failure "(11) the column is not the page again after F11"
[ "$(count_log 'terminal: wl> gone pid=')" -eq 0 ] || report_failure "(11) a Wayland client went away"
S11="$(scene_s)"
echo "(11) Cmd+Ctrl+F: ws 2 maximized (page over the whole screen, address bar, context menu) and back; F11: fullscreen and back (${S11}s); the screens are ${JUDGE_DIR}/cr-maximized.png, cr-maximized-menu.png and cr-f11.png"

# ── 판정 4: 렌더러의 sandbox ──────────────────────────────────────────────
#
# 화면 셸은 Chromium과 같은 uid라 /proc/<pid>/status · uid_map · ns/user가 읽힌다(단계 B 실측 2). 렌더러는 `--type=renderer`, 브라우저는
# 가장 오래된 /usr/lib/chromium/chromium이다. 한 줄로 찍는다 — 렌더러의 `Seccomp: 2` 셈(1), 두 user ns, 렌더러의 uid_map.
echo "=== (4) the renderer runs under a seccomp filter in a user namespace of its own ==="
ACT0="terminal: wl> configure id=${CR_ID} w=616 h=752 act=0"
n_act0="$(count_log "$ACT0")"
type_keys meta_l-bracket_left
wait_for_count "$ACT0" $((n_act0 + 1)) || report_failure "(4) Cmd+[ did not take the keyboard from chromium"
# shellcheck disable=SC2016 # 게스트의 fish가 펼칠 글자다.
type_line 'set r (pgrep -f type=renderer | head -n 1); set b (pgrep -o -f lib/chromium/chromium); echo cr4a $r (grep -c '"'"'^Seccomp:\s2$'"'"' /proc/$r/status); echo cr4b (readlink /proc/$r/ns/user) (readlink /proc/$b/ns/user); echo cr4c (cat /proc/$r/uid_map)'
# 셋으로 나눠 찍는다 — Chromium의 열이 서 있어 셸은 화면의 반쪽(약 77칸)이고, 한 줄로는 꺾인다.
wait_for_screen 'cr4c +[0-9]+ +[0-9]+ +[0-9]+' || report_failure "(4) the renderer's /proc lines did not come"
DUMP="$(joined_screen_dump | tail -n 1)"
read -r _ R_PID R_SECCOMP <<<"$(grep -aoE 'cr4a [0-9]+ [0-9]+' <<<"$DUMP" | tail -n 1)"
read -r _ R_NS B_NS <<<"$(grep -aoE 'cr4b user:\[[0-9]+\] user:\[[0-9]+\]' <<<"$DUMP" | tail -n 1)"
read -r _ R_MAP_IN R_MAP_OUT R_MAP_N <<<"$(grep -aoE 'cr4c +[0-9]+ +[0-9]+ +[0-9]+' <<<"$DUMP" | tail -n 1)"
SB_LINE="renderer ${R_PID:-?} seccomp ${R_SECCOMP:-?} ${R_NS:-?} browser ${B_NS:-?} uid_map ${R_MAP_IN:-?} ${R_MAP_OUT:-?} ${R_MAP_N:-?}"
[ -n "${R_PID:-}" ] && [ -n "${B_NS:-}" ] || report_failure "(4) could not read the renderer's lines (${SB_LINE})"
[ "$R_SECCOMP" = 1 ] || report_failure "(4) renderer ${R_PID} is not under a seccomp filter (${SB_LINE})"
[ "$R_NS" != "$B_NS" ] || report_failure "(4) renderer ${R_PID} shares the browser's user namespace ${B_NS}"
[ "$R_MAP_IN $R_MAP_OUT $R_MAP_N" = "1000 1000 1" ] || report_failure "(4) renderer ${R_PID}'s uid_map is '${R_MAP_IN} ${R_MAP_OUT} ${R_MAP_N}', want '1000 1000 1'"
echo "(4) renderer ${R_PID}: Seccomp 2, ${R_NS} (the browser is in ${B_NS}), uid_map ${R_MAP_IN} ${R_MAP_OUT} ${R_MAP_N}"

# ── 판정 5: Cmd+Q — Chromium이 스스로 끝나고 아무것도 안 남는다 ───────────────
echo "=== (5) Cmd+Q closes chromium, it leaves by itself and no chromium process is left ==="
ACT1="terminal: wl> configure id=${CR_ID} w=616 h=752 act=1"
n_act1="$(count_log "$ACT1")"
type_keys meta_l-bracket_right
wait_for_count "$ACT1" $((n_act1 + 1)) || report_failure "(5) Cmd+] did not give chromium the keyboard"
type_keys meta_l-q
wait_for_log "terminal: wl> close id=${CR_ID}" || report_failure "(5) Cmd+Q sent no 'wl> close id=${CR_ID}'"
wait_for_log "terminal: wl> unmap id=${CR_ID} " || report_failure "(5) chromium's window did not go"
wait_for_log 'terminal: wl> gone pid=[0-9]+' || report_failure "(5) chromium's client never went"
wait_for_screen "${USER_NAME}@tars" || report_failure "(5) the shell prompt is not back"
# 프로세스가 0이 될 때까지 본다 — 0이 된 뒤에 kill 줄이 없으면 kill은 없었다(서버는 kill 전에 그 줄을 찍는다).
left=""
for i in $(seq 1 20); do
  type_line "echo cr5-${i}-(pgrep -c -f lib/chromium)"
  wait_for_screen "cr5-${i}-[0-9]+" || report_failure "(5) the shell did not answer the process count"
  left="$(joined_screen_dump | grep -aoE "cr5-${i}-[0-9]+" | tail -n 1)"
  left="${left##*-}"
  [ "$left" = 0 ] && break
  sleep 0.5
done
[ "$left" = 0 ] || report_failure "(5) ${left} chromium process(es) still running after Cmd+Q"
if tlog | grep -aE 'terminal: wl> kill ' > /dev/null; then
  report_failure "(5) chromium was killed — it should have left on close"
fi
echo "(5) close · unmap · gone, no kill, no chromium process left"

# ── CA-M1 판정 12 · 13의 도움 — browser 묶음의 GUI 앱(CPUI로 그리는 편집기) ─────────────────────
# ca_app <판정 번호> <명령 · app_id · 프로세스 이름> <파일> <저장 뒤 파일의 sha256>
# 화면 셸에서 띄운다 → app_id 창 · 616 × 752 버퍼 → 파일 끝에서 Enter · `ca12 ` · 신세벌 `m f s`의 preedit `한` → 확정 → Ctrl+S →
# 셸로 돌아와 파일의 sha256(다르면 `od -c`를 찍고 실패) → 앱으로 가 Cmd+Q → close · unmap · gone, 그 이름의 프로세스 0.
# 두 앱은 셸의 job에서 떨어져 돈다(CA design 확인 3 — `fish: Job … has ended`가 곧 찍힌다) — 끝은 job이 아니라 pgrep으로 본다.
ca_app() {
  local n="$1" app="$2" file="$3" want="$4" id t0 first gone0 got i left rss font
  gone0="$(count_log 'terminal: wl> gone pid=')"
  t0="$(date +%s)"
  type_line "${app} ${file} &"
  wait_for_log "terminal: wl> title id=[0-9]+ app_id=${app} " "$FIRST_SECONDS" || report_failure "(${n}) no ${app} toplevel in ${FIRST_SECONDS}s"
  id="$(tlog | grep -aoE "terminal: wl> title id=[0-9]+ app_id=${app} " | head -n 1 | sed -E 's/.*id=([0-9]+) .*/\1/')"
  wait_for_log "terminal: wl> commit id=${id} buf=616x752 scale=1 at=0,0" "$FIRST_SECONDS" ||
    report_failure "(${n}) ${app} never committed a 616x752 buffer"
  first=$(( $(date +%s) - t0 ))
  type_keys ctrl-end ret
  type_chars 'ca12 '
  type_keys shift-spc m f s
  wait_for_log "terminal: wl> ime to=${id} commit=\\(none\\) preedit=한" || report_failure "(${n}) m f s did not compose 한 for ${app}"
  type_keys shift-spc
  wait_for_log "terminal: wl> ime to=${id} commit=한 preedit=\\(none\\)" || report_failure "(${n}) Shift+Space did not commit 한 into ${app}"
  type_keys ctrl-s
  sleep 1
  screendump "$SHOT" || report_failure "(${n}) screendump did not write ${SHOT}"
  convert "$SHOT" -crop 616x752+644+20 +repage -scale 200% "${JUDGE_DIR}/ca-${app}-2x.png" || report_failure "(${n}) could not write ca-${app}-2x.png"
  type_keys meta_l-bracket_left
  got=""
  for i in 1 2 3 4 5; do
    type_line "echo ca${n}-${i}-(sha256sum ${file} | string sub -l 64)"
    wait_for_screen "ca${n}-${i}-[0-9a-f]{64}" || report_failure "(${n}) the shell did not answer the sha256 of ${file}"
    got="$(joined_screen_dump | grep -aoE "ca${n}-${i}-[0-9a-f]{64}" | tail -n 1)"
    got="${got##*-}"
    [ "$got" = "$want" ] && break
    sleep 1
  done
  if [ "$got" != "$want" ]; then
    type_line "od -c ${file}"
    sleep 1.5
    joined_screen_dump | tail -n 1 | tr '|' '\n' | tail -n 8
    report_failure "(${n}) ${file} saved by ${app} has sha256 ${got}, expected ${want}"
  fi
  type_line "grep -h VmRSS /proc/(pgrep -x ${app})/status"
  wait_for_screen 'VmRSS: +[0-9]+ kB' || report_failure "(${n}) no VmRSS for ${app}"
  rss="$(joined_screen_dump | grep -aoE 'VmRSS: +[0-9]+ kB' | tail -n 1 | tr -s ' ')"
  # (CA-M2 plan 할 일 3) 앱의 고정폭 글꼴이 Monoplex Nerd다 — fontconfig의 monospace로 고른 파일이 앱의 maps에 올라 있다.
  type_line "echo ca${n}f-(grep -c MonoplexNerd-Regular.ttf /proc/(pgrep -x ${app})/maps)"
  wait_for_screen "ca${n}f-[0-9]+" || report_failure "(${n}) the shell did not answer the maps count"
  font="$(joined_screen_dump | grep -aoE "ca${n}f-[0-9]+" | tail -n 1 | sed 's/.*-//')"
  [ "$font" -ge 1 ] || report_failure "(${n}) ${app} has not mapped MonoplexNerd-Regular.ttf — its monospace font is something else"
  type_keys meta_l-bracket_right
  type_keys meta_l-q
  wait_for_log "terminal: wl> close id=${id}" || report_failure "(${n}) Cmd+Q sent no 'wl> close id=${id}'"
  wait_for_log "terminal: wl> unmap id=${id} " || report_failure "(${n}) ${app}'s window did not go"
  wait_for_count 'terminal: wl> gone pid=' $((gone0 + 1)) || report_failure "(${n}) ${app}'s client never went"
  wait_for_screen "${USER_NAME}@tars" || report_failure "(${n}) the shell prompt is not back"
  left=""
  for i in $(seq 1 20); do
    type_line "echo ca${n}l-${i}-(pgrep -c -x ${app})"
    wait_for_screen "ca${n}l-${i}-[0-9]+" || report_failure "(${n}) the shell did not answer the process count"
    left="$(joined_screen_dump | grep -aoE "ca${n}l-${i}-[0-9]+" | tail -n 1)"
    left="${left##*-}"
    [ "$left" = 0 ] && break
    sleep 0.5
  done
  [ "$left" = 0 ] || report_failure "(${n}) ${left} ${app} process(es) still running after Cmd+Q"
  if tlog | grep -aE 'terminal: wl> kill ' > /dev/null; then
    report_failure "(${n}) ${app} was killed — it should have left on close"
  fi
  echo "(${n}) ${app}: window in ${first}s, 한 composed and committed, saved bytes match (${want:0:12}…), ${rss}, MonoplexNerd-Regular.ttf mapped; Cmd+Q closes it with no kill and no process left"
}

# ── 판정 12: Winc(CA-M1 plan 확정 3) ───────────────────────────────────────
echo "=== (12) winc opens a file, takes Hangul, saves it and leaves on Cmd+Q ==="
ca_app 12 winc /home/cr/ca/note.txt "$CA_WINC_SHA"

# ── 판정 13: Plinth(CA-M1 plan 확정 3) ─────────────────────────────────────
echo "=== (13) plinth opens a Markdown file, takes Hangul, saves it and leaves on Cmd+Q ==="
ca_app 13 plinth /home/cr/ca/note.md "$CA_PLINTH_SHA"

# ── 판정 14: 코딩 글꼴 Monoplex(CA-M2 plan 확정 4) ─────────────────────────
# fontconfig의 monospace 첫 자리가 Monoplex Nerd이고(files/browser의 52-tars-monoplex.conf가 60-latin의 DejaVu Sans Mono를 이긴다),
# hook font가 링크한 TTF 넷(Nerd · Wide Nerd의 Regular · Bold)이 fc-list에 보인다.
echo "=== (14) monospace is Monoplex Nerd, and the four Monoplex faces are listed ==="
type_line 'echo ca14-(fc-match monospace)'
wait_for_screen 'ca14-[^ ]+: "' || report_failure "(14) the shell did not answer fc-match monospace"
mono="$(joined_screen_dump | grep -aoE 'ca14-[^ ]+: "[^"]+"' | tail -n 1)"
[[ "$mono" == 'ca14-MonoplexNerd-Regular.ttf: "Monoplex Nerd"' ]] || report_failure "(14) fc-match monospace gave '${mono#ca14-}', expected MonoplexNerd-Regular.ttf: \"Monoplex Nerd\""
type_line 'echo ca14n-(fc-list | grep -c Monoplex)'
wait_for_screen 'ca14n-[0-9]+' || report_failure "(14) the shell did not answer the fc-list count"
faces="$(joined_screen_dump | grep -aoE 'ca14n-[0-9]+' | tail -n 1)"
[ "${faces#ca14n-}" = 4 ] || report_failure "(14) fc-list shows ${faces#ca14n-} Monoplex faces, expected 4"
echo "(14) ${mono#ca14-}, ${faces#ca14n-} Monoplex faces in fc-list"

# ── render verify ─────────────────────────────────────────────────────────
if tlog | grep -a 'terminal: verify> mismatch' > /dev/null; then
  report_failure "render verify saw a mismatch"
fi
echo "render verify lines $(count_log 'terminal: verify> '), no mismatch"

echo "PASS: CR-M1 · CR-M2 — four bundles over /usr; tars-browser without a Wayland display says why and exits 1; in the screen shell it starts Debian's Chromium on TARS's Wayland server as a chromium-browser window with a 636x772 buffer in ${FIRST_S}s; the page title, the HTML's colours and a Hangul and Hanzi box drawn by noto-cjk are on the screen; a URL copied in the shell opens from the address bar (${S7}s), Hangul typed there commits into the URL (${S8}s), the net page comes from the stub over the restricted SLIRP (${S9}s), the address copied in chromium pastes into the shell (${S10}s), Cmd+Ctrl+F and F11 move it to its own workspace and back (${S11}s); the renderer runs under seccomp in a user namespace of its own; Cmd+Q closes it with no kill and no process left; CA-M1 — winc and plinth (the bundle's CPUI apps) open a file in a window of their own, take Hangul, save the expected bytes and leave on Cmd+Q; CA-M2 — monospace is Monoplex Nerd (fc-match, four faces in fc-list) and both apps map MonoplexNerd-Regular.ttf"
