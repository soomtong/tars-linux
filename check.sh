#!/usr/bin/env bash
set -uo pipefail

cd "$(dirname "$0")" || exit 1

# 매 회차 전에 지우는 것은 "빌드 산출물"뿐이다.
#
# 지우면 안 되는 것들(전부 .gitignore 대상이라 눈에 안 띈다):
#   terminal/ghostty-src  GitHub tarball로 받아온 vendor 소스 트리
#   terminal/vendor       stb 헤더 둘과 wayland/의 xml 넷(WY-M0 · WY-M2의 xdg-decoration). unifont는 vendor/fonts/에 커밋돼 있다(FR-M0)
#   terminal/zig-pkg      Zig의 프로젝트 로컬 패키지 캐시(toolkit/zig-pkg도 같다 — TK-M0)
# 이 셋은 네트워크가 있어야만 복구되므로, clean 대상에 넣으면 매 회차 수백
# MB를 다시 받고 오프라인에서는 아예 복구가 불가능하다.
clean() {
  rm -rf kernel/build init/zig-out init/.zig-cache terminal/zig-out terminal/.zig-cache toolkit/zig-out toolkit/.zig-cache rain/zig-out rain/.zig-cache out
}

# GL-M0: 체인이 자기가 부팅할 것을 스스로 빌드하는지 확인한다.
#
# clean()이 매 회차 지우던 시절에는 이 검사가 필요 없었다 — 빌드 스텝을
# 빠뜨린 체인은 `cp: cannot stat ...`으로 즉시 죽었다. 실제로 그 죽음이 사고
# 둘을 잡았다(DF-M3의 kms, TF-M4의 terminal 바이너리). clean을 게이트 시작
# 1회로 옮기면 그 체인은 대신 남이 만들어 둔 산출물로 조용히 통과한다.
#
# 그래서 부팅 전에 스크립트를 읽어서 판정한다. 산출물이 신선한지는 보지
# 않는다 — Zig는 내용 해시로 판단해서 touch를 무시하므로 mtime 비교는 내용이
# 같고 mtime만 새것인 상황(git checkout, 편집했다 되돌리기)에서 거짓 실패한다.
# 빌드를 부르기만 하면 반영은 Zig와 make가 보장한다. 부르는지만 본다.
#
# 패턴에 './'가 들어 있는 것은 실행과 언급을 가르기 위함이다
# (input/check.sh:88의 echo 문자열이 실제 예다). 주석 줄을 걸러내는 것은
# 호출을 지우는 대신 #으로 막아 두는 손버릇을 잡기 위함이다.
#
# 빌드 스텝이 새로 생기면 이 목록도 함께 고쳐야 한다.
BUILD_STEPS=(
  'cd ../kernel && ./build.sh)'
  'cd ../init && zig build)'
  './prepare.sh'
  './make_initrd.sh'
)

require_build_steps() {
  local script="$1"
  local step body missing=0

  body="$(grep -vE '^[[:space:]]*#' "$script")"

  for step in "${BUILD_STEPS[@]}"; do
    case "$body" in
      *"$step"*) ;;
      *)
        echo "check FAIL: ${script} never calls '${step}'" >&2
        missing=1
        ;;
    esac
  done

  return "$missing"
}

# GA-M1: 파이프 뒤에서 조기 종료하는 grep을 막는다.
#
# `grep -q`는 첫 매치에서 즉시 나가고, 아직 출력을 쓰고 있던 앞단이
# SIGPIPE로 죽는다. 체인들이 맨 위에 `set -uo pipefail`을 두므로 그 141이
# 파이프라인 전체의 종료 코드가 되고, `if`가 그것을 "안 맞았다"로 읽는다.
# `!`가 붙은 형은 거짓 빨강이 되고 안 붙은 형은 거짓 초록이 된다.
#
# 이 저장소가 같은 함정에 세 번 걸렸다 — tools/check.sh(SM-M0) ·
# hangul/check.sh(SM-M2) · 그리고 GA-M0이 고친 일곱. 세 번 다 주석으로
# 경고를 적어 둔 뒤에 다시 밟았다. 그래서 주석이 아니라 실행으로 막는다.
#
# 패턴을 좁게 쓰면 못 찾는다. SM-M0이 쓴 `\| *grep -[a-z]*q`는 플래그 끝이
# `q`인 것만 찾아 `-aqE` 한 자리를 놓쳤고, 그 한 자리가 2026-09-12의 루트
# 게이트를 빨갛게 만들었다. 그래서 `q`가 플래그 가운데 있어도 잡는다.
#
# `tail`은 대상이 아니다 — 입력을 끝까지 읽으므로 앞단을 죽이지 않는다.
# `head`와 `grep -m N`도 같은 병을 만들지만 이 저장소에 쓰인 자리가 없어
# 범위에 안 넣었다(GA design 결정 3).
EARLY_EXIT_PIPE='\|[^|]*\b(grep|rg)\b[^|]*-[a-zA-Z]*q'

require_no_early_exit_pipe() {
  local script="$1"
  local hits

  # `grep -n`을 먼저 걸고 주석을 나중에 거른다. 순서를 뒤집으면 번호가
  # 원본과 어긋나서 고칠 자리를 못 가리킨다 — require_build_steps가 반대
  # 순서여도 괜찮았던 것은 그 검사가 번호를 안 쓰기 때문이다.
  #
  # 매치가 0이거나 전부 주석이면 이 파이프라인이 0이 아닌 코드로 끝나고,
  # 그것이 "위반 없음"의 정상 경로다. 뒤단에 `-q`가 없으므로 이 줄 자신은
  # 이 검사가 막는 모양이 아니다.
  hits="$(grep -nE "$EARLY_EXIT_PIPE" "$script" | grep -vE '^[0-9]+:[[:space:]]*#')" \
    || return 0

  echo "check FAIL: ${script} pipes into a grep that exits early:" >&2
  echo "$hits" >&2
  echo "  SIGPIPE kills the upstream and pipefail turns 141 into a false verdict." >&2
  echo "  drop the -q and redirect the output to /dev/null instead (GA-M0)." >&2
  return 1
}

# WN-M1: QEMU 호출은 NIC를 명시해야 한다.
#
# QEMU는 NIC 옵션이 없으면 기본 NIC를 하나 붙인다 — pc는 e1000, q35는 e1000e다.
# WN이 e1000e를 켜기 전까지 기존 체인들은 "드라이버가 없어서 못 본다"는 우연에
# 기대어 NIC 없이 돌았다. 켠 뒤로 machine 체인은 모른 채 eth0을 갖고도
# 초록이었다(WN design 실측 7). 이 검사가 그 우연을 명시로 바꾼다.
#
# `-netdev`도 통과다. 그것만 줘도 기본 NIC가 안 붙는다(WN design 실측 5).
#
# 한 호출이 백슬래시로 여러 줄에 이어지므로 줄 단위 grep으로는 못 본다.
# qemu-system-x86_64가 나온 줄부터 백슬래시로 끝나지 않는 줄까지를 하나로 모은다.
# 찍는 번호는 호출이 시작된 줄이다.
require_explicit_nic() {
  local script="$1"
  local hits

  hits="$(awk '
    /^[[:space:]]*#/ { next }
    !open && /qemu-system-x86_64/ { open = 1; start = NR; call = "" }
    open {
      call = call " " $0
      if ($0 !~ /\\[[:space:]]*$/) {
        if (call !~ /-nic none/ && call !~ /-netdev/) print start
        open = 0
      }
    }
  ' "$script")"

  [ -z "$hits" ] && return 0

  echo "check FAIL: ${script} starts QEMU without saying which NIC it gets:" >&2
  echo "  line(s): ${hits//$'\n'/ }" >&2
  echo "  QEMU adds a default NIC (e1000 on pc, e1000e on q35) when none is named." >&2
  echo "  add '-nic none', or '-netdev ...' if the chain wants a network (WN-M1)." >&2
  return 1
}

# 체인마다 연속으로 도는 회차 수. BF-M4부터 3이었고 2026-10-05에 사용자의 결정으로
# 2가 됐다(docs/decisions/feedback_gate_runs.md). 3은 BF design의 관례였고 왜 3인지 잰
# 기록이 없다. 회귀는 늘 1회차가 잡았고(PD-M0의 install 실패도 두 번 다 1회차), 2 · 3회차가
# 잡은 것은 경합이었는데 그때마다 게이트가 빨개져 원인을 가르는 데 한 시간이 들었다.
# 1회차에 빌드가 들어 있어 3회차의 몫은 약 20분(1시간 8분 중)이었다. 경합이 의심되는
# 체인은 그 체인만 따로 여러 번 돌린다(GE-M1 · PE-M0의 방식).
#
# 2026-10-10에 사용자의 결정으로 1이 됐다. 2회로 PD-M2부터 BS-M1까지 지나며 안정됐다는 판단이고,
# 2회차가 잡은 것(AU-M2 pointer · VD-M2 render · TC-M3 config)은 전부 게이트 쪽 경합이었다.
# 가끔 반복을 늘려 확인할 때는 파일을 고치지 않고 `docker run -e RUNS=3 …`으로 준다.
RUNS="${RUNS:-1}"

# AL-M0: 회차마다 로그 디렉터리를 하나씩 준다(AL design 결정 4). 체인의 `mktemp`이 전부
# `TMPDIR`을 따르므로, 회차의 시리얼 로그가 `<GATE_LOGS>/<체인>-<회차>/` 아래에 모인다.
# 체인은 로그를 지우지 않는다 — 로그의 주인은 이 디렉터리다. 지우지도 않는다.
GATE_LOGS="$(mktemp -d "${TMPDIR:-/tmp}/tars-gate.XXXXXX")"

# GF-M1 결정 4. 컨테이너는 --rm이라 /tmp의 로그는 게이트와 함께 사라진다. 어떻게 끝나든(초록 · 빨강 ·
# Ctrl+C) 트리를 저장소의 out/gate-logs/<시작 시각>/으로 옮긴다 — 간헐은 통과한 판과 빨간 판을 나란히
# 놓고 보는 것이라 통과한 판도 남긴다. 처음부터 bind mount에 쓰지 않는 이유는 QEMU의 -serial file:이
# 작은 write를 많이 내기 때문이다. out/은 clean()이 게이트 시작에 지우므로 앞 게이트의 로그는 다음
# 게이트가 지운다 — 남길 판은 사람이 밖으로 옮긴다.
GATE_STAMP="$(date +%Y%m%d-%H%M%S)"
keep_logs() {
  local start dest
  start="$(date +%s)"
  dest="out/gate-logs/${GATE_STAMP}"
  mkdir -p out/gate-logs
  if mv "$GATE_LOGS" "$dest" 2>/dev/null; then
    echo "time: logs $(( $(date +%s) - start ))s"
    echo "logs moved to ${dest}"
  else
    echo "logs stayed in ${GATE_LOGS} (mv failed)"
  fi
}
trap keep_logs EXIT

# GP-M0: 회차마다 걸린 초를 적는다(체인 · 회차 · 초, 탭으로 가른다). 체인별 시간을 같은
# 게이트 안에서 잰 적이 없어서, 병렬의 하한(가장 긴 체인)을 추정이 아니라 이 표로 정한다.
# 첫 체인의 1회차는 clean 직후의 cold 빌드를 품는다.
TIMES="${GATE_LOGS}/times.tsv"
: > "$TIMES"

# 느린 회차부터 찍고 합계를 낸다. 빨간 게이트에서도 불러 어디까지 몇 초였는지 남긴다.
print_times() {
  echo "=== time per run (seconds, slowest first) ==="
  sort -t $'\t' -k3,3 -rn "$TIMES" | awk -F '\t' '{ printf "%6d  %s run %s\n", $3, $1, $2 }'
  awk -F '\t' '{ s += $3 } END { printf "%6d  total of %d runs\n", s, NR }' "$TIMES"
}

# 그 회차의 로그에서 남의 줄이 끼어든 줄과 잘린 줄을 센다(gate_lib.sh의 cut_log_lines).
# terminal(AL-M0)과 init(AL-M1)이 한 줄을 write 한 번으로 내므로 A(terminal의 줄 가운데의
# init)도 B(init의 줄 가운데의 terminal)도 생길 수 없고, C(2048에서 잘린 줄)는 게이트의 줄이
# 그만큼 길지 않으므로 생기면 안 된다. 셋 가운데 하나라도 있으면 그 회차가 FAIL이다. 체인이
# 빨개도 세어서 찍는다 — 빨간 까닭이 이 자름일 수 있다.
count_cut_lines() {
  local dir="$1" label="$2" cut a b c
  cut="$(LOG=/dev/null bash -c 'source ./gate_lib.sh; cut_log_lines "$1"' _ "$dir")"
  a="$(grep -c '^A ' <<<"$cut")"
  b="$(grep -c '^B ' <<<"$cut")"
  c="$(grep -c '^C ' <<<"$cut")"
  echo "${label}: cut log lines A=${a} B=${b} C=${c} (${dir})"
  if [ "$a" -ne 0 ] || [ "$b" -ne 0 ] || [ "$c" -ne 0 ]; then
    echo "${label} FAIL: serial lines were cut (A: tars-init inside terminal, B: terminal inside tars-init, C: over 2048 bytes):"
    grep -E '^[ABC] ' <<<"$cut"
    return 1
  fi
  return 0
}

# GF-M0 결정 2. 회차 뒤에도 kernel/initrd.cpio가 prebuild가 만든 그 파일인가. 다르면 누군가 다시
# 만들었다는 뜻이다(rename은 inode를 바꾼다). INITRD_INODE는 prebuild 뒤에 적는다.
check_initrd_inode() {
  local label="$1" now
  now="$(stat -c %i kernel/initrd.cpio)"
  if [ "$now" != "$INITRD_INODE" ]; then
    echo "${label} FAIL: kernel/initrd.cpio was rebuilt during the run (inode ${INITRD_INODE} -> ${now})"
    return 1
  fi
  return 0
}

# DR-M1 결정 7. 회차의 시리얼 로그마다 terminal의 `verify>` 줄을 읽는다. terminal은 verify가 켜지면
# 프레임마다 같은 프레임을 그림자 버퍼에 통째로 한 번 더 그려 실제 fb와 비교한 줄을 찍는다(main.zig의
# verifyFrame) — `ok`가 아닌 줄 하나가 잔상이다. 한 줄도 없는 것도 빨강이다. initrd의 표식(make_initrd.sh,
# TARS_RENDER_VERIFY)이 조용히 빠지면 모든 체인이 "통과"로 읽히기 때문이다 — 다만 프레임을 그린 회차에서만이다
# (`terminal: render> first frame`이 있는 로그). boot 체인은 DRM 없이 부팅해 terminal이 OpenFailed로 죽는 것을 보므로
# 프레임도 verify 줄도 없는 것이 맞다. 부팅의 `on bytes=` 한 줄도 받는다. 커널 printk가 자른 줄은 tlog가 잇는다
# (파일 찾기는 cut_log_lines와 같다). make check CHAIN=x에는 이 판정이 없다 — 그 로그를 읽는 한 줄은 lessons
# "범용 명령"에 있다.
VERIFY_OK_LINE='^[^ ]+: terminal: verify> (on bytes=[0-9]+|ok us=[0-9]+)$'
check_verify_lines() {
  local dir="$1" label="$2" files lines total bad rendered
  files="$(grep -rlaE '^terminal: ' "$dir")" || files=""
  rendered="$(grep -rla 'terminal: render> first frame' "$dir")" || rendered=""
  lines="$(
    IFS=$'\n'
    for f in $files; do
      # 시리얼의 CR은 tr로 뗀다 — GNU grep의 ERE는 `\r`를 모른다(BSD grep은 안다. 호스트의 자가검사만 통과하고
      # 컨테이너의 진입 검사가 빨갰던 자리).
      LOG="$f" bash -c 'source ./gate_lib.sh; tlog | grep -a "terminal: verify>" | from_terminal' | tr -d '\r' | sed "s|^|${f}: |"
    done
  )"
  total="$(grep -ac . <<<"$lines")"
  bad="$(grep -avE "$VERIFY_OK_LINE" <<<"$lines" | grep -a .)" || bad=""
  echo "${label}: verify lines ${total} (${dir})"
  if [ "$total" -eq 0 ]; then
    if [ -z "$rendered" ]; then
      echo "${label}: no frame was rendered, so no verify line is expected"
      return 0
    fi
    echo "${label} FAIL: frames were rendered but no terminal: verify> line — the initrd marker (TARS_RENDER_VERIFY) is off"
    return 1
  fi
  if [ -n "$bad" ]; then
    echo "${label} FAIL: render verify saw frames that differ from a full redraw (first 20):"
    head -20 <<<"$bad"
    return 1
  fi
  return 0
}

run_chain() {
  local name="$1"
  local script="$2"
  local dir ok start secs

  for i in $(seq 1 "$RUNS"); do
    echo "=== ${name} run ${i}/${RUNS} ==="
    dir="${GATE_LOGS}/${name}-${i}"
    mkdir -p "$dir"
    ok=1
    start="$(date +%s)"
    TMPDIR="$dir" "$script" || ok=0
    count_cut_lines "$dir" "${name} run ${i}/${RUNS}" || ok=0
    check_initrd_inode "${name} run ${i}/${RUNS}" || ok=0
    check_verify_lines "$dir" "${name} run ${i}/${RUNS}" || ok=0
    secs=$(( $(date +%s) - start ))
    printf '%s\t%s\t%s\n' "$name" "$i" "$secs" >> "$TIMES"
    echo "time: ${name} run ${i}/${RUNS} ${secs}s"
    if [ "$ok" -ne 1 ]; then
      echo "${name} FAIL: run ${i}/${RUNS} failed"
      exit 1
    fi
    echo "=== ${name} run ${i}/${RUNS} PASSED ==="
  done

  echo "${name} PASS: ${RUNS}/${RUNS} consecutive runs succeeded"
}

# BF 체인은 limine ISO 부팅 경로를, TF 체인은 부팅 이후의 전체 런타임
# (DRM 렌더링 + evdev 입력 + PTY 셸)을 검증한다. 한때 있던 DF 체인
# (display/check.sh)과 kernel/check.sh는 ZM-M2에서 파일까지 지웠다 — 은퇴
# 사유는 docs/decisions/project_gate_chain_composition.md 참고.
#
# CP 체인은 영속 저장소를 본다. 세 체인 중 유일하게 -drive로 디스크를 물고
# 부팅하며, 나머지 둘은 디스크 없이 부팅해도 통과해야 한다는 것 자체가
# 검사 대상이다(설정 저장소가 없다고 부팅이 막히면 안 된다).
#
# CP-M1부터 이 체인만 회차당 QEMU를 두 번 띄운다. 영속성은 한 번의
# 부팅으로 증명할 수 없기 때문이다 — 1차가 쓴 파일을 2차가 읽는다. 그래서
# 루트 게이트 한 번의 총 부팅 횟수는 9회가 아니라 12회다.
#
# CP-M2부터는 그 1차 부팅에서 monitor sendkey로 게스트 셸에 직접 타이핑해
# 설정을 고친다. 그래서 이 체인만 회차당 20초쯤 더 걸린다.
#
# TC-M0부터 그 타이핑에 tars-config가 든다. 1차가 그 명령으로 seed를 보고 · 틀린
# 값을 거절당하고 · 한 줄을 바꿔 되읽고 · check하며, 2차가 3차를 위해 tars.conf에
# 줄을 더하는 것도 echo가 아니라 그 명령이다 — 3차가 그 값을 읽는 것이 "이 명령이
# 쓴 것을 다음 부팅이 읽는다"는 판정이다.
#
# IP 체인은 키보드 입력 정책을 본다. CP처럼 monitor sendkey로 게스트에
# 타이핑한다.
#
# IP-M2부터 이 체인도 회차당 QEMU를 두 번 띄운다. 1차는 디스크 없이
# 떠서 Ctrl+C · TERM · 방향키 · Option/Cmd를 보고, 2차는 keyboard=pc가 이미
# 적힌 디스크를 물고 떠서 그 한 줄이 Alt와 Meta를 맞바꾸는 것을 본다.
# 부팅을 하나 더 붙인 이유는 디스크가 없으면 설정이 영원히 기본값(apple)이라
# pc 경로를 구조적으로 밟을 수 없기 때문이다 — 게이트가 못 보는 것은
# 게이트가 통과시킨다.
#
# 그래서 루트 게이트 한 번의 총 부팅 횟수는 15회에서 18회가 된다.
# 이 체인에서 비싼 쪽은 부팅(~4초)이 아니라 타이핑(글자당 0.3초)이다.
#
# PM 체인은 전원 관리를 본다. 게스트 셸에 `kill -TERM 1`을 타이핑하고,
# PID 1이 자식을 정리한 뒤 reboot(2)를 부르는 것까지 로그로 확인한다.
# 이 체인만 shell=bash가 적힌 디스크를 물고 뜬다 — kill이 initrd에
# 바이너리로 없어서 빌트인이 확실한 셸이 필요하기 때문이다.
#
# PM-M1부터 이 체인도 회차당 QEMU를 두 번 띄운다. 1차는 -no-reboot을 단
# 채로 끄는 경로를(kill -TERM 1 → HALT), 2차는 그것을 뺀 채로 되살리는
# 경로를 본다(설정 편집 → ctrl-alt-delete → 재부팅 → 새 설정으로 zsh). 두
# 부팅의 QEMU 옵션이 이렇게 갈리는 것이 PM을 기존 체인에 얹지 않은 이유다.
#
# 그래서 총 부팅 횟수는 18회에서 24회가 된다.
#
# BF 체인도 PM-M1부터 몇 초 길어진다. 배너 뒤에 감독 루프가 /terminal을
# 포기하는 것까지 기다리기 때문이다 — 재시작 backoff가 1초라 3초 남짓이다.
#
# HD 체인은 하드웨어 탐색과 전원 버튼을 본다. 여섯 체인 중 유일하게 게스트에
# 한 글자도 타이핑하지 않는다 — 종료 명령이 QEMU monitor의 system_powerdown
# 으로 오기 때문이다. 디스크도 물지 않는다(전원 버튼은 설정과 무관하다).
# 회차당 부팅 1회라 총 부팅 횟수는 24회에서 27회가 된다.
#
# PM 체인과 나란히 놓으면 자리가 분명해진다. PM은 셸에서 시작하는 종료를,
# HD는 바깥에서 눌린 버튼으로 시작하는 종료를 본다. 마지막 절반은 같고 첫
# 절반이 다르다.
#
# HD-M2가 감독 루프를 poll 구조로 바꿨다는 것도 여기 적어 둔다. 그 변경은
# 이 체인들 전부가 딛고 선 코드를 건드린 것이라, 앞으로 그 자리를
# 고치는 사람은 HD 체인 하나만 보아서는 안 된다 — BF의 "started terminal
# 정확히 3회"와 PM의 "종료 중 되살리지 않는다"가 그 코드의 진짜 계약이다.
#
# TR 체인은 색상 렌더링을 본다. 다른 여섯 체인과 다른 점은 화면의 픽셀을
# 직접 되읽는다는 것이다 — 나머지는 전부 로그 문자열만 본다. 게스트에
# printf 한 줄을 타이핑하고, 파서가 뽑은 색(style>)과 프레임버퍼에 실제로
# 들어간 색(pixel>)이 같은지를 대조한다. 회차당 부팅 1회라 총 부팅 횟수는
# 27회에서 30회가 된다.
#
# 이 체인이 더하는 비용의 대부분은 부팅이 아니라 커널 빌드 3회(약 2분
# 40초)다. 2026-08-22에 CONFIG_PRINTK_TIME을 켜서 잰 결과 부팅 하나가
# 1.5초라는 것이 밝혀졌다(docs/decisions/project_kernel_config.md).
# HI 체인은 한글 입력을 본다. CM 체인과 판정 도구가 같다 — `key>` 줄 개수의
# 음성 검사가 이 체인의 값이고, 조합 중인 자모가 PTY로 새는 것이 이
# 기능의 가장 흔한 실패 방식이다.
#
# 여기만 쓰는 도구가 하나 있다: 반전된 셀의 개수다. 한글은 두 칸이라
# (HI-M0 실측 3) 조합 중에는 커서가 두 칸을 먹는데, 하나만 반전되면 게스트
# 화면에서 글자의 오른쪽 절반이 사라진다. 로그만 보는 게이트가 그 사고를
# 잡는 길이 그 개수다.
#
# 회차당 부팅 1회라 총 부팅 횟수는 30회에서 33회가 된다.
#
# RM 체인은 실머신 노트북으로 가는 길을 본다. 아홉 체인과 갈리는 자리가
# 셋이다.
#   1. 펌웨어가 SeaBIOS가 아니라 UEFI(OVMF)다. 노트북은 예외 없이 UEFI다.
#   2. 픽셀이 virtio-gpu가 아니라 EFI GOP 프레임버퍼 위의 simpledrm에서
#      온다. DRM_I915도 AMDGPU도 안 켰다 — 안 켜도 된다는 것이 RM의 실측이다.
#   3. 키보드가 PS/2가 아니라 USB HID다. i8042=off로 PS/2를 아예 끄지
#      않으면 init이 그쪽을 먼저 골라서 USB 경로가 안 밟힌다.
#
# 부트로더를 실제로 지나는 두 체인 중 하나다(다른 하나가 BF). 나머지 여덟은
# -kernel로 limine을 통째로 건너뛴다.
#
# 회차당 부팅 1회라 총 부팅 횟수는 33회에서 36회가 된다.
#
# UT 체인은 게스트가 명령을 이름으로 찾는가를 본다. 열 체인과 갈리는
# 자리가 하나뿐인데 그것이 크다 — 나머지 열은 게스트 명령을 전부 절대
# 경로로 친다. docs/decisions/project_guest_environment.md가 IP-M0에서
# "PATH가 없으니 절대 경로로 쓰라"고 적은 그대로이고, 이 체인이 그 문서의
# "결과 1"을 닫는다.
#
# 부팅 전에 initrd 목록을 먼저 훑는 것도 여기의 특징이다(IP 체인과 같은
# 수법). 파일이 없으면 부팅 20초를 안 쓰고 그 자리에서 죽는다.
#
# UT-M1부터 그 목록이 make_initrd.sh와 같은 파일에서 온다
# (kernel/guest_tools.sh). 체인이 도구 이름을 다시 적지 않으므로 목록과
# 검사가 어긋날 자리가 없다 — 대신 그 검사는 "목록이 완전한가"는 못 본다.
# tools/check.sh의 검사 1 주석이 그 경계를 적어 뒀다.
#
# 회차당 부팅 1회라 총 부팅 횟수는 36회에서 39회가 된다.
#
# NW 체인은 게스트의 네트워크를 본다. 열두 체인 중 유일하게 -netdev를 달고
# 뜬다 — 나머지 열하나는 NIC가 아예 없다(NW design 결정 3). 처음에는 커널에
# virtio-net 하나만 켠 것이 그 성질을 지탱했고 이 체인의 검사 11이 음성을
# 확인했다. WN-M1이 노트북형 드라이버를 켜면서 둘 다 바뀌었다 — 이제 나머지
# 체인이 -nic none을 명시하고 require_explicit_nic가 그것을 지킨다.
#
# 설정을 주는 방식도 이 체인만 다르다. 다른 체인들은 빈 디스크를 물리거나
# 게스트에서 타이핑으로 쓰는데, 이 체인은 net=dhcp 한 줄을 미리 담아 굽는다
# (net/make_disk.sh의 debugfs). 그래서 부팅 하나로 tars.conf의 키를 실제로
# 읽는다.
#
# 판정이 바깥 인터넷에 안 닿는다. QEMU의 guestfwd가 10.0.2.100:8080으로
# 오는 연결을 가로채 체인이 만든 파일을 흘려 넣고, 게스트가 nc로 그 글자를
# 읽는다 — 회선이 흔들려도 이 게이트의 답은 안 바뀐다(NW design 결정 7).
#
# 우리 코드가 하는 일은 dhcpcd를 띄우는 로그 한 줄이 전부다(started service dhcpcd.
# DS-M1부터 감독자가 띄운다).
# 처음에는 링크를 올리는 줄이 하나 더 있었는데 WN-M2가 그것도 dhcpcd에게
# 넘겼다. 인터페이스를 고르는 것도, 주소도 기본 경로도 /etc/resolv.conf도
# dhcpcd가 쓴다. 그래서 이 체인의 검사 대부분은 우리 코드가 아니라 그 경계가
# 제대로 그어졌는지를 본다.
#
# 회차당 부팅 1회라 총 부팅 횟수는 39회에서 42회가 된다.
#
# DI 체인은 설치를 본다. machine 체인처럼 OVMF로 ISO를 부팅하고, 빈 NVMe에
# tars-install로 설치한 뒤 -cdrom을 떼고 그 디스크만으로 뜬다. 그 다음 ISO로
# 다시 떠서 갱신하고(설정이 남는다), --wipe로 다시 설치한다(설정이 사라진다).
# 콘솔 셸에 시리얼 FIFO로 치는 유일한 체인이다 — 판정이 terminal 화면이 아니라
# tars-install이 찍는 목록이라서다(DI-M1 plan의 "정한 것" 6).
#
# 회차당 부팅 6회(전부 OVMF)라 총 부팅 횟수가 18회 는다. DC-M1이 부팅 7(-kernel로
# 설치된 디스크를 늦은 USB로 붙인다)을 더해 회차당 7회가 됐다.
#
# WN 체인은 노트북형 유선 NIC를 본다. net 체인이 virtio 위에서 프로토콜을
# 본다면 이쪽은 드라이버와 장치다. device 체인처럼 게스트에 한 글자도 안 치고
# 판정이 전부 시리얼 로그다 — dhcpcd가 -j /dev/console로 모든 줄을 콘솔에
# 쓰므로 가능하다. machine · install처럼 q35지만 -kernel로 뜬다.
#
# 부팅이 둘이다. A는 처음부터 붙은 e1000e가 eth0으로 lease를 받는 것을, B는
# NIC 없이 뜬 기계에 monitor의 device_add로 usb-net을 꽂아 부팅 때 뜬 그
# dhcpcd가 usb0으로 lease를 받는 것을 본다. B의 판정은 -j 줄머리의 pid
# 대조다 — 같은 dhcpcd가 잡았다는 것이 udev 없는 핫플러그의 증거다.
#
# 회차당 부팅 2회(각 30초 안팎)라 총 부팅 횟수가 여섯 는다.
#
# SV 체인은 init이 /config/services.d의 실행 파일을 골라 띄우고 감독하는가를
# 본다. device 체인처럼 판정이 시리얼 로그와 바깥에서 붙은 TCP다. SV-M2가 sshd 부팅
# 둘을, CT-M2가 tars-service 부팅 하나를 더해 회차당 부팅 4회(합 3분 안팎)다 — 총
# 부팅 횟수가 열둘 는다.
#
# PD 체인은 terminal이 포인터 장치를 스스로 찾아 열고 닫는가를 본다. USB 마우스를
# 하나 붙여 뜨고(-usb -device usb-mouse) monitor의 mouse_move · mouse_button으로
# 움직이며, device_add · device_del로 부팅 뒤에 꽂고 뺀다. PD-M1부터 화살표가
# 포인터를 따라오고 휠이 패널을 움직인다. PD-M2부터 누르면 포커스가 옮겨 가고,
# 끌어 고른 글자가 뗄 때 클립보드에 들어간다. 판정은 terminal의 pointer> ·
# scroll> · copy> · clip> · pane> 줄과 screendump 넷(perl로 화살표 색을 센다)이다.
# PD-M3이 부팅 하나를 더했다 — 설정 디스크의 tp-replay가 uinput으로 터치패드를
# 만들어 이동 · 탭 · 두 손가락 스크롤을 되감고, 같은 부팅에서 psmouse가 QEMU의
# PS/2 마우스를 잡는다. 부팅 전에 커널의 터치패드 심볼과 장치 표를 본다.
# PD-M4가 부팅 B에 마우스 보고를 더했다 — 설정 디스크의 프로브가 마우스 모드를
# 켜고 terminal이 보낸 바이트를 cat -v로 찍고, vim이 mouse=a로 클릭을 받는다.
# 회차당 부팅 2회.
#
# WP 체인은 패널 분할 · 닫기 · 순환과 워크스페이스를 본다. CB-M0이 클립보드의
# 범위를 더했다 — 부팅 A(디스크 없음, shared)에서 한 패널 · 워크스페이스에서
# 잡은 줄을 다른 곳에 붙여 실행하고, 부팅 B(설정 디스크의 clipboard=pane)에서
# 다른 패널의 Cmd+V가 비는 것을 본다. 회차당 부팅 2회.
#
# AU 체인은 소리를 본다. q35에 HDA 컨트롤러와 스피커 · 마이크 코덱(hda-micro)을 붙여
# 뜨고, 설정 디스크의 services.d/probe가 aplay · speaker-test · arecord를 사람이 치는
# 그대로 친다. QEMU의 오디오 백엔드가 컨테이너의 alsa-lib이고 그 file 플러그인이
# 스피커로 나온 샘플을 파일에 받고 파일의 샘플을 마이크로 넣으므로, 판정이 값까지
# 같은지로 닫힌다. 게스트에 한 글자도 안 친다. 부팅이 믹서를 켜고 끌 때 적는 것(AU-M1)을
# 같은 디스크로 두 번 떠서 보고, 설정 디스크 없이 한 번 더 뜬다. 넷째 부팅은 monitor(45491)로
# USB 스피커를 꽂고 뽑아 기본 카드가 따라가는 것을 본다(AU-M2). 회차당 부팅 4회.
#
# VD 체인은 받아쓰기를 본다. 게스트의 tars-dictate가 마이크(audio 체인과 같은 HDA와
# file 플러그인)에서 녹음해 전사 API에 올리고 받은 글자를 낸다. API는 Groq가 아니라
# 컨테이너의 perl stub이다 — QEMU의 guestfwd가 게스트의 10.0.2.100:8080 연결마다 띄운다.
# 설정 디스크의 services.d/probe가 사람이 셸에서 하는 일(설정 파일을 고치고 치고 Ctrl+C)을
# 열 갈래로 하고, stub은 받은 WAV의 샘플까지 로그에 적는다. curl이 인증 기관 목록을 읽는지는
# 컨테이너의 openssl s_server(45492)로 본다. 게스트에 한 글자도 안 친다. 회차당 부팅 1회.
#
# BS 체인은 상태 줄의 배터리 칸을 본다. 커널에 내장된 test_power가 가짜 배터리를 만들고 내장
# cmdline이 그것을 꺼 둔다. 부팅 A(monitor 45494)에서 셸로 test_power의 파라미터를 쓰면
# terminal이 uevent를 보고 다시 훑고, 오른쪽 끝의 칸이 뜨고 · 바뀌고 · 사라진다. 판정은
# terminal의 battery> 줄과 status> battery 줄(띠에서 색 셋의 픽셀을 센 것)이다. 부팅 B는
# -append로 켠 배터리가 첫 프레임에 이미 칸으로 있는 것을 본다. 회차당 부팅 2회.
#
# BT 체인은 블루투스를 본다. 커널에 내장된 가상 HCI(/dev/vhci) 위에 BlueZ의 btvirt(설정 디스크,
# sysroot에서)가 컨트롤러 둘을 만들고, 디스크의 bluetooth=on을 본 init이 dbus · bluetoothd를
# 감독 목록에 넣는다. 프로브(services.d/bt)가 두 컨트롤러를 Just Works로 페어링하고 bluetoothd를
# 재시작하고 tars-config로 끈다 — 판정은 init · 래퍼 · 커널의 줄과 프로브의 bt-probe: 줄, 그리고
# /config/bluetooth에 남은 키 파일이다. 부팅 B는 디스크 없이 떠서 기본값(꺼짐)의 음성을 본다.
# 게스트에 한 글자도 안 치고 monitor도 없다. 회차당 부팅 2회.
#
# PM 체인은 Homebrew를 본다. 바깥 망에 기대는 첫 체인이다(PM design 확인 6 · 위험 1) — QEMU 전에
# 컨테이너가 github.com · ghcr.io를 치고, 안 닿으면 `pm: external network unavailable`로 빨개진다.
# ISO로 tars-install --yes를 한 디스크를 SLIRP NIC와 함께 다시 띄우고, 시리얼 root 셸이 setpriv로
# 사용자 tars가 되어 공식 install.sh(HEAD)를 그대로 돌린다. 판정은 /bin 링크 · 도구 · git https ·
# Installation successful! · brew --version · brew config(portable-ruby)다. 포트를 안 쓴다. 회차당
# 부팅 2회, 그 가운데 install.sh가 TCG에서 몇 분이다(PM-M0 측정 2).
#
# MI 체인은 mise를 본다. PM 다음으로 바깥 망에 기대는 둘째 체인이다(MI design 위험 1) — QEMU 전에
# 컨테이너가 mise.run · mise.jdx.dev · github.com · nodejs.org를 치고, 안 닿으면 `mise: external network
# unavailable`로 빨개진다. PM과 같은 두 부팅에서 사용자 tars가 공식 mise.run으로 ~/.local/bin/mise를 깔고
# `mise use -g node@lts`로 node를 받아 돌린다. sudo가 없고 포트를 안 쓴다. 회차당 부팅 2회.
#
# HS 체인은 HiDPI 배율을 본다. virtio-gpu를 2880 × 1800(xres · yres)으로 물려, display_scale=auto가
# 배율 2를 고르고 격자가 논리 1440 × 900의 것인지, screendump가 전부 2 × 2 블록이고 키를 친 뒤의 부분
# 프레임도 물리 화면에 닿는지(한글 한 글자의 잉크가 terminal의 `ink>`의 네 배) 본다. 부팅 B는 설정
# 디스크의 display_scale=1이 auto를 이기는 것과 tars-config set · reload terminal이 배율을 바꾸는 것을
# 본다. monitor 45502를 두 부팅이 차례로 쓴다. 회차당 부팅 2회.
#
# LP 체인은 절전을 본다. q35에 S3를 켜고(ICH9-LPC.disable_s3=0) 시리얼 셸에서 /usr/bin/suspend를 친다.
# PID 1이 SIGUSR1을 받아 deep으로 자고, QMP query-status가 suspended, system_wakeup 뒤 `resumed after Nms`가
# 2초 잔 것을 BOOTTIME으로 보이고, 셸이 다시 답하고 terminal이 살아 있는지 본다. 뚜껑은 QEMU에 없어
# devices_test가 본다. QMP 45503. 회차당 부팅 1회.
#
# TP 체인은 개발 도구 층을 본다. 묶음 둘(base · lang-jvm)을 실은 ISO(out/tars-dev.iso)로 설치하고, 디스크로 다시
# 떠 init이 loop · squashfs · overlay로 /usr에 얹은 위에서 사용자로 gcc · make · javac · java · jwebserver를 망 없이
# (-nic none) 돌린다. 갱신과 깨진 묶음 하나도 본다. 묶음은 make gate가 먼저 부르는 make dev-layers가 굽는다 — 이
# 체인은 devlayer/build.sh로 새 initrd와 다시 대조만 한다. monitor 45504(부팅 2의 화면). 회차당 부팅 4회.
#
# FU 체인은 전체 화면을 본다. 설정 디스크의 fullscreen=on으로 띄워 첫 프레임부터 격자가 160 × 50(1280 × 800, 여백 0)이고
# 상태 줄이 없고 프롬프트가 (0, 0)부터 찍히며 셸의 $LINES $COLUMNS가 50 160인지, 여백으로 시작한 부팅에서 Cmd+Ctrl+F가
# 같은 셸을 두고 47 × 155 ↔ 50 × 160을 오가는지, tars-config set · reload terminal이 그 값을 싣는지 본다. monitor 45505.
# 회차당 부팅 2회.
#
# CO 체인은 커서 모양의 기본값을 본다. 설정 디스크의 cursor_shape=bar가 argv 15번 칸으로 terminal에 닿아 첫 프롬프트의
# 커서가 bar 띠인지, 프로그램의 CSI 2 SP q가 이기고 CSI 0 SP q가 bar로 되돌리는지, vim을 나와도 bar인지, tars-config set ·
# reload terminal이 underline으로 다시 띄우는지 본다. 숨김(DECTCEM)은 render 체인이 본다. monitor 45506. 회차당 부팅 1회.
#
# DY 체인은 화면 양보를 본다. 셸이 사용자(설정 디스크의 user= · tars-home 디스크)로 뜬 부팅에서 /dev/dri와
# /run/tars/display.sock이 root:video 660이고 셸이 video의 구성원이며 card0의 fd가 셸로 새지 않는지, 그리고
# `tars-fullscreen tars-kms-fill`이 화면 전체를 한 색으로 칠하고(screendump) 끝나면 · SIGKILL로 죽으면 terminal이
# 되찾는지, 양보 중의 출력이 복귀 뒤 보이는지, 둘째 요청이 busy인지, 그 내내 terminal이 안 죽는지 본다. DY-M1: 양보 동안만
# /dev/input/event*가 손님 uid 것이고 친 키가 셸이 아니라 앱에 가는지, Ctrl+Cmd+Backspace가 SIGTERM · 2초 뒤 SIGKILL로 돌아오는지,
# 부팅 2(root 셸)에서 양보 중에 다시 뜬 terminal이 죽지 않고 기다렸다 되찾는지. DY-M2: 부팅 3(홈 디스크에 base · gpu 묶음)에서
# `tars-gpu-demo`가 SDL3 KMSDRM · OpenGL ES(llvmpipe)로 그리고 키를 udevd 없이 받는지. monitor 45507. 회차당 부팅 3회.
#
# TK 체인은 툴킷(`toolkit/`)을 본다. 셸에서 띄운 `tars-tk-demo`가 원래 모드(tars_menu_v1)로 셸 오른쪽 column이 되어 616 × 752를
# 받고, 둥근 사각형(z2d)과 Pretendard 글자를 안티에일리어스로 그리며(screendump 좌표 색), Cmd+R의 1240 폭에 다시 그리고, 그린
# 수만큼만 commit하고(idle 0), Cmd+Q에 스스로 끝나는지. 결정 4의 1배 PNG를 회차 로그 폴더에 남긴다. monitor 45509. 회차당 부팅 1회.
#
# CR 체인은 Chromium을 본다. 홈 디스크에 base · gpu · media · browser 묶음을 얹은 사용자 셸(설정 디스크의 user=)에서 `tars-browser file://…`이
# Debian trixie의 Chromium을 Wayland 창(app_id chromium-browser, 636 × 772 버퍼)으로 60초 안에 띄우고, 페이지 좌표 색과 noto-cjk의 한글 ·
# 한자 글자(두부가 아님 — 잉크의 색 가짓수)가 화면에 있는지, 렌더러가 seccomp 필터 안에서 브라우저와 다른 user namespace로 도는지
# (/proc — 화면 셸의 권한으로), Cmd+Q에 스스로 끝나 프로세스가 안 남는지, Wayland 없이 부른 문이 이유와 1로 끝나는지 본다. 게스트
# 메모리 2048(CR_MEM)이라 devtools와 같은 줄에서 돈다(아래 big_memory). monitor 45510. 회차당 부팅 1회.
#
# 이름과 경로를 한 곳에 모은다. 진입 검사와 실행이 같은 목록을 쓰므로,
# 체인을 더하거나 뺄 때 고칠 자리가 하나다.
CHAINS=(
  "BF-M4:./boot/check.sh"
  "TF-M4:./terminal/check.sh"
  "CP-M2:./config/check.sh"
  "IP-M2:./input/check.sh"
  "PM-M1:./power/check.sh"
  "HD-M2:./device/check.sh"
  "TR-M2:./render/check.sh"
  "CM-M2:./copy/check.sh"
  "HI-M3:./hangul/check.sh"
  "RM-M1:./machine/check.sh"
  "UT-M3:./tools/check.sh"
  "TD-M2:./net/check.sh"
  "DC-M2:./install/check.sh"
  "WN-M3:./nic/check.sh"
  "FW-M2:./firewall/check.sh"
  "CT-M2:./service/check.sh"
  "WL-M3:./wifi/check.sh"
  "CB-M0:./pane/check.sh"
  "PD-M4:./pointer/check.sh"
  "AU-M3:./audio/check.sh"
  "VD-M0:./dictation/check.sh"
  "BS-M1:./battery/check.sh"
  "BT-M2:./bluetooth/check.sh"
  "KH-M2:./keyboard/check.sh"
  "HP-M2:./home/check.sh"
  "PM-M0:./pm/check.sh"
  "MI-M0:./mise/check.sh"
  "HS-M0:./hidpi/check.sh"
  "DB-M0:./dualboot/check.sh"
  "LP-M1:./sleep/check.sh"
  "TP-M1:./devtools/check.sh"
  "FU-M1:./fullscreen/check.sh"
  "CO-M1:./cursor/check.sh"
  "DY-M2:./display/check.sh"
  "WY-M2:./wayland/check.sh"
  "TK-M0:./toolkit/check.sh"
  "CR-M1:./browser/check.sh"
)

# 진입 검사는 첫 부팅 전에 열 개를 전부 훑는다. 하나라도 빠뜨렸으면
# 게이트를 시작하지 않는다 — 한 체인에서 멈추지 않고 끝까지 훑는 것은
# 고칠 자리를 한 번에 다 보여주기 위함이다.
entry_failed=0
for entry in "${CHAINS[@]}"; do
  require_build_steps "${entry#*:}" || entry_failed=1
  require_no_early_exit_pipe "${entry#*:}" || entry_failed=1
  require_explicit_nic "${entry#*:}" || entry_failed=1
done

# TC-M3 Task 5b · AL-M1. gate_lib.sh의 joined_screen_dump가 커널이 자른 줄을 잇는가. QEMU
# 없이 고정된 조각으로 본다 — 안 잘린 dump, 커널 printk가 자른 dump, 커널이 자르고 뒤 조각
# 앞에 init의 온전한 줄이 온 dump가 전부 같은 한 줄이 되어야 한다. 이 함수가 잇지 못하면
# 그 화면의 마지막 dump를 기다리는 검사가 30초 뒤에 거짓으로 빨갛다(TC-M3 루트 게이트
# 2회차, config 7차). 그리고 화면 글자로 `tars-init: `가 끝에 보이는 dump는 그대로여야
# 한다 — AL-M1 전에는 init의 줄이 dump 가운데를 자를 수 있어서 그 꼬리를 떼어 냈고, 그
# 규칙이 진짜 화면 글자까지 떼었다. init의 줄이 write 한 번이 된 뒤로 그런 자름은 없다
# (AL design 결정 5). 게이트를 시작하기 전에 0.1초로 잡는다.
require_screen_dump_joins() {
  local dir want got name
  dir="$(mktemp -d)"
  printf 'terminal: screen> a | (none)# whence -w fzf-history-widget | fzf-history-widget: function | (none)# \r\n' > "$dir/clean"
  printf 'terminal: screen> a | (none)# whence -w fzf[   7.359211] random: crng init done\r\n-history-widget | fzf-history-widget: function | (none)# \r\n' > "$dir/printk"
  printf 'terminal: screen> a | (none)# whence -w fzf[   7.359211] random: crng init done\r\ntars-init: audio: no sound card within 5000ms, the mixer is left alone\n-history-widget | fzf-history-widget: function | (none)# \r\n' > "$dir/printk_init"
  # RS-M2. 콘솔 fish의 프롬프트(줄바꿈 없이 끝난다)에 dump의 머리가 붙은 줄.
  printf '\033]133;A;special_key=1root@(none) ~# \033[K\033[=5u=terminal: screen> a | (none)# whence -w fzf-history-widget | fzf-history-widget: function | (none)# \r\n' > "$dir/console"
  want="$(LOG="$dir/clean" bash -c 'source ./gate_lib.sh; joined_screen_dump')"
  for name in printk printk_init console; do
    got="$(LOG="$dir/$name" bash -c 'source ./gate_lib.sh; joined_screen_dump')"
    if [ "$got" != "$want" ]; then
      echo "check FAIL: gate_lib.sh joined_screen_dump does not rejoin a screen> line cut by ${name}:" >&2
      echo "  want [${want}]" >&2
      echo "  got  [${got}]" >&2
      rm -rf "$dir"
      return 1
    fi
  done
  # GF-M2. tlog는 screen>이 아닌 terminal 줄도 잇는다 — 꼬리에서 잘린 pointer> at 줄(나머지는 빈 줄)이
  # 제 모양으로 돌아오고, 뗀 커널 조각은 바로 뒤에 제 줄로 다시 나온다(pointer가 커널 줄을 센다).
  printf 'terminal: pointer> at x=679 y=499 buttons=0 wheel=0 shown=1 ink=118[   12.315317] random: crng init done\r\n\r\n' > "$dir/tail_cut"
  want="$(printf 'terminal: pointer> at x=679 y=499 buttons=0 wheel=0 shown=1 ink=118\r\n[   12.315317] random: crng init done')"
  got="$(LOG="$dir/tail_cut" bash -c 'source ./gate_lib.sh; tlog')"
  if [ "$got" != "$want" ]; then
    echo "check FAIL: gate_lib.sh tlog does not rejoin a pointer> line cut at its tail, or drops the kernel fragment:" >&2
    echo "  want [${want}]" >&2
    echo "  got  [${got}]" >&2
    rm -rf "$dir"
    return 1
  fi
  got="$(LOG="$dir/printk" bash -c 'source ./gate_lib.sh; tlog' | grep -ac 'random: crng init done')"
  if [ "$got" != 1 ]; then
    echo "check FAIL: gate_lib.sh tlog should re-emit the kernel line that cut a screen> dump exactly once, got ${got}" >&2
    rm -rf "$dir"
    return 1
  fi
  printf 'terminal: screen> (none)# grep audio /tmp/serial.log | tars-init: audio: no sound card\r\nterminal: style> 0,0 fg=8ABEB7 bg=102030\r\n' > "$dir/text"
  want="$(printf 'terminal: screen> (none)# grep audio /tmp/serial.log | tars-init: audio: no sound card\r')"
  got="$(LOG="$dir/text" bash -c 'source ./gate_lib.sh; joined_screen_dump')"
  rm -rf "$dir"
  if [ "$got" != "$want" ]; then
    echo "check FAIL: gate_lib.sh joined_screen_dump changes a screen> line whose text ends in tars-init:" >&2
    echo "  want [${want}]" >&2
    echo "  got  [${got}]" >&2
    return 1
  fi
  # RS-M3. from_terminal은 붙은 조각을 떼고, 온전한 줄은 글자에 `terminal: `이 또 있어도 그대로 둔다.
  want="$(printf 'terminal: pointer> at x=650 y=405\nterminal: screen> a terminal: b\n')"
  got="$(printf '\033]133;A;root@(none) ~# \033[=5u=terminal: pointer> at x=650 y=405\nterminal: screen> a terminal: b\n' | bash -c 'source ./gate_lib.sh; from_terminal')"
  if [ "$got" != "$want" ]; then
    echo "check FAIL: gate_lib.sh from_terminal does not strip what the console shell glued in front:" >&2
    echo "  want [${want}]" >&2
    echo "  got  [${got}]" >&2
    return 1
  fi
  return 0
}
require_screen_dump_joins || entry_failed=1

# AL-M0. 회차마다 끼어든 줄을 세는 cut_log_lines가 실제로 잡는가. QEMU 없이 TC-M3 루트
# 게이트 로그의 실제 줄 넷으로 본다 — init의 줄이 자른 `pointer>` 줄(A), terminal의 줄이
# 붙은 init의 줄(B), init이 제 글로 `terminal: `을 쓰는 온전한 줄(셈 밖), 화면 글자에
# `widget: function`이 든 온전한 `screen>` 줄(셈 밖). AL-M1이 다섯째를 더했다 — 2048에서
# 잘려 ` [cut]`으로 끝나는 init의 줄(C). 못 잡으면 게이트가 회차마다 "0"이라고 거짓말을 한다.
require_cut_lines_found() {
  local dir got want
  dir="$(mktemp -d)"
  printf 'terminal: pointer> at x=1279 y=799 buttons=0 wheel=0 shown=1 ink=tars-init: audio: no sound card within 5000ms, the mixer is left alone\n' > "$dir/a"
  printf 'tars-init: login shell /usr/bin/bash, ssh env in /etc/ssh/sshd_config.d/tars-env.confterminal: screen> root@(none) ~# \r\n' > "$dir/b"
  printf 'tars-init: reload terminal: pid 39, shell /usr/bin/fish keyboard=pc hangul=shin_pcs latin=qwerty toggles=hangul_key,shift_space,capslock_tap,lctrl_tap,esc_latin clipboard=pane mouse_scroll=normal touchpad_scroll=natural mouse_accel=0 touchpad_accel=0 display_scale=auto fullscreen=off cursor_shape=block\n' > "$dir/legit"
  printf 'terminal: screen> (none)# whence -w fzf-history-widget | fzf-history-widget: function | (none)# \r\n' > "$dir/clean"
  printf 'tars-init: config line without = ignored: xxxxxxxx [cut]\n' > "$dir/c"
  got="$(LOG=/dev/null bash -c 'source ./gate_lib.sh; cut_log_lines "$1"' _ "$dir" | cut -d: -f1 | sort | tr '\n' ' ')"
  want="A ${dir}/a B ${dir}/b C ${dir}/c "
  rm -rf "$dir"
  if [ "$got" != "$want" ]; then
    echo "check FAIL: gate_lib.sh cut_log_lines does not find the cut lines:" >&2
    echo "  want [${want}]" >&2
    echo "  got  [${got}]" >&2
    return 1
  fi
  return 0
}
require_cut_lines_found || entry_failed=1

# DR-M1. check_verify_lines가 거짓 초록을 내지 않는지 가짜 회차 넷으로 본다 — ok만 있는 회차는 통과,
# mismatch가 섞인 회차와 프레임은 그렸는데 verify 줄이 없는 회차는 빨강, 프레임을 안 그린 회차(boot 체인)는
# 통과. 커널 printk가 자른 ok 줄은 이어서 ok로 읽는다.
require_verify_verdict() {
  local dir
  dir="$(mktemp -d)"
  mkdir -p "$dir/pass" "$dir/mismatch" "$dir/none" "$dir/norender"
  printf 'terminal: verify> on bytes=4096000\r\nterminal: verify> ok us=2[   3.141592] random: crng init done\r\n345\r\nterminal: screen> a\r\n' > "$dir/pass/serial"
  printf 'terminal: verify> ok us=2345\r\nterminal: verify> mismatch rows=1 first=7 us=2400\r\n' > "$dir/mismatch/serial"
  printf 'tars-init: boot\nterminal: render> first frame 2345us\r\nterminal: screen> a\r\n' > "$dir/none/serial"
  printf 'tars-init: boot\ntars-init: giving up on terminal after 3 fast exits\n' > "$dir/norender/serial"
  if ! check_verify_lines "$dir/pass" verify-pass > /dev/null; then
    echo "check FAIL: check_verify_lines rejects a run whose verify lines are all ok" >&2
    rm -rf "$dir"
    return 1
  fi
  if check_verify_lines "$dir/mismatch" verify-mismatch > /dev/null; then
    echo "check FAIL: check_verify_lines passes a run with a mismatch line" >&2
    rm -rf "$dir"
    return 1
  fi
  if check_verify_lines "$dir/none" verify-none > /dev/null; then
    echo "check FAIL: check_verify_lines passes a run that rendered frames without any verify line" >&2
    rm -rf "$dir"
    return 1
  fi
  if ! check_verify_lines "$dir/norender" verify-norender > /dev/null; then
    echo "check FAIL: check_verify_lines rejects a run that never rendered a frame" >&2
    rm -rf "$dir"
    return 1
  fi
  rm -rf "$dir"
  return 0
}
require_verify_verdict || entry_failed=1

# AL-M0. 시리얼에 쓰는 helper `logline.zig`는 terminal과 init에 바이트까지 같은 사본
# 둘이다(AL design 결정 1). 공용 모듈로 두지 않은 대신 여기서 어긋남을 막는다.
require_same_logline() {
  cmp terminal/src/logline.zig init/src/logline.zig >/dev/null && return 0
  echo "check FAIL: terminal/src/logline.zig and init/src/logline.zig differ:" >&2
  diff terminal/src/logline.zig init/src/logline.zig >&2
  echo "  they are one file in two places; copy the edited one over the other (AL design 1)." >&2
  return 1
}
require_same_logline || entry_failed=1

# AL-M0. 게스트에서 도는 파일은 `std.debug.print`를 안 쓴다(AL design 결정 3). 그 함수는
# 한 줄을 64바이트씩 write 여럿으로 내고, 그 사이에 남의 줄이 끼어든다 — 쓸 것은
# `logline.print`다. `*_test.zig`는 호스트에서만 돌아 대상이 아니다. 주석 줄도 뺀다
# (`logline.zig`가 그 이름을 설명에 쓴다). 별명(`const print = std.debug.print;`)도 이
# 패턴에 걸린다. AL-M1이 init/src를 더했다 — `tars-config` · `tars-service` · `tars-install`도
# 같은 디렉터리라 함께 덮인다.
LOGLINE_DIRS=(terminal/src init/src)
require_no_debug_print() {
  local hits
  hits="$(find "${LOGLINE_DIRS[@]}" -name '*.zig' ! -name '*_test.zig' -print0 \
    | xargs -0 grep -HnE 'std\.debug\.print' | grep -vE '^[^:]+:[0-9]+:[[:space:]]*//')" \
    || return 0
  echo "check FAIL: guest code writes serial lines with std.debug.print:" >&2
  echo "$hits" >&2
  echo "  use logline.print; std.debug.print splits a line into 64-byte writes (AL design 3)." >&2
  return 1
}
require_no_debug_print || entry_failed=1

# 체인이 source하는 공용 파일과 이 파일 자신도 같은 규칙을 받는다. 자기를
# 넣으면 미래에 EARLY_EXIT_PIPE를 고쳐 자기가 자기에게 걸리는 순간 게이트가
# 즉시 빨개져서 드러나고, 빼 두면 이 파일에 새로 들어오는 파이프라인을
# 아무도 안 본다 — 조용한 쪽보다 시끄러운 쪽이 낫다.
for extra in ./gate_lib.sh ./check.sh; do
  require_no_early_exit_pipe "$extra" || entry_failed=1
done

# 문구가 둘을 덮는다. 빌드 스텝을 빠뜨린 체인은 남이 만들어 둔 산출물로
# 거짓 초록이 되고, 조기 종료 파이프는 거짓 판정이 된다 — 둘 다 게이트가
# 거짓을 말하는 한 종류다.
if [ "$entry_failed" -ne 0 ]; then
  echo "TARS check FAIL: the entry checks found something that would make a run lie" >&2
  exit 1
fi

# RP-M0: 체인 포트가 컨테이너의 ephemeral 범위에서 빠졌는지 본다.
#
# 체인의 monitor · TLS 포트(45455~)는 ip_local_port_range(32768~60999) 안에 있다. 예약이
# 없으면 동시에 도는 다른 lane의 나가는 연결이 그 번호를 출발 포트로 받고, 그 순간 체인의
# bind()가 진다(UB-M2 2회차의 VD-M0 `openssl s_server died at startup`). 예약은 docker run의
# --sysctl로만 걸린다 — 컨테이너 안의 /proc/sys는 읽기 전용이다. 여기서는 읽기만 한다.
#
# 포함 관계가 아니라 같은 문자열인지를 본다. Makefile의 RESERVED_PORTS와 이 값은 함께 바뀌어야
# 하고, 한쪽만 바뀌면 여기가 빨개진다. 빌드보다 먼저 부르는 것은 10분 뒤가 아니라 몇 초 안에
# 알게 하려는 것이다.
RESERVED_PORTS_WANT=45455-45599
require_reserved_ports() {
  local have
  have="$(cat /proc/sys/net/ipv4/ip_local_reserved_ports 2>/dev/null)"
  [ "$have" = "$RESERVED_PORTS_WANT" ] && return 0

  echo "check FAIL: ip_local_reserved_ports is '${have}', want '${RESERVED_PORTS_WANT}'" >&2
  echo "  the chain ports sit inside the ephemeral range, so another lane's outgoing" >&2
  echo "  connection can take one and the chain's bind() fails (RP-M0)." >&2
  echo "  run the gate with 'make gate', or add to docker run:" >&2
  echo "    --sysctl net.ipv4.ip_local_reserved_ports=${RESERVED_PORTS_WANT}" >&2
  return 1
}

require_reserved_ports || exit 1

# GL-M0: clean은 여기서 한 번만 부른다. 예전에는 run_chain이 회차마다 불렀고
# 그것이 게이트 54분 중 약 45분을 만들었다(같은 산출물을 24번 빌드했다).
#
# 반복이 잡는 것은 부팅과 게스트 입력의 flakiness이지 빌드 재현성이
# 아니다 — 같은 소스를 같은 컨테이너에서 다시 빌드하는 것이라 1회차가 통과한
# 것을 뒤 회차가 실패시킬 경로가 사실상 없다. 반복의 목적을 부팅에 돌려주는
# 변경이지 반복을 줄이는 변경이 아니다(반복을 3에서 2로 줄인 것은 RUNS의 주석).
clean

# DR-M1 결정 7. 아래 prebuild의 make_initrd.sh가 initrd에 render verify의 표식(/etc/tars/render-verify)을
# 넣는다 — 모든 체인의 모든 프레임이 `terminal: verify>` 줄을 찍고 check_verify_lines가 회차마다 읽는다.
# 변수 하나로 스물세 체인과 ISO 줄이 함께 켜지는 것은 initrd를 여기서 한 번만 묶기 때문이다. make iso ·
# probe/run.sh에는 이 변수가 없어 배포 ISO와 측정은 꺼진 채다.
export TARS_RENDER_VERIFY=1

# GP-M2: 체인을 동시에 돌린다(docs/plans/2026-10-10-tars-gate-parallel-gp-m2.md).
#
# 빌드 단계. 체인이 부르는 빌드 명령은 종류가 아홉이고 그중 여덟을 여기서 한 번 돌려
# 둔다(TK-M0이 아홉째 — toolkit 체인의 `zig build test`. toolkit의 `zig build`는 prepare.sh
# 안이다). 그러면 동시에 도는 체인들의 빌드 호출은 전부 캐시 적중이라 같은 트리에 아무도
# 안 쓴다. 체인이 빌드를 부르는 구조(require_build_steps)는 그대로다. 남는 하나
# (make_iso.sh)는 아래 ISO 줄 안의 일이다. 이 단계 뒤에는 `skipping make`가 체인 수 ×
# RUNS여야 한다 — 첫 체인도 커널을 안 빌드했다는 뜻이다.
prebuild() {
  (cd kernel && ./build.sh) &&
    (cd init && zig build && zig build test) &&
    (cd terminal && ./prepare.sh && zig build test) &&
    (cd toolkit && zig build test) &&
    (cd kernel && ./make_initrd.sh) &&
    (cd boot && ./build.sh)
}

echo "=== prebuild ==="
start="$(date +%s)"
if ! prebuild > "${GATE_LOGS}/prebuild.out" 2>&1; then
  cat "${GATE_LOGS}/prebuild.out"
  echo "TARS check FAIL: prebuild failed (logs in ${GATE_LOGS})"
  exit 1
fi
echo "time: prebuild $(( $(date +%s) - start ))s"

# GF-M0 결정 1 · 2. 여기부터 initrd는 읽기만 한다. 변수는 체인이 부르는 make_initrd.sh가 보고, inode는
# 회차마다 대조한다 — 글자는 건너뛰었다는 주장이고 inode는 안 썼다는 사실이다.
export TARS_PREBUILT_INITRD=1
INITRD_INODE="$(stat -c %i kernel/initrd.cpio)"

# 줄(lane). 한 줄 안의 체인은 차례로 돌고 줄끼리 동시에 돈다. 대부분의 체인은 혼자 한
# 줄이다. make_iso.sh를 부르는 체인(boot · machine · install)은 한 줄로 묶는다 — 셋이
# out/tars.iso를 제자리에 쓰고 그것으로 부팅하며, boot/build.sh가 limine 도구를
# `make -B`로 매번 다시 빌드한다. 이름을 적지 않고 스크립트를 읽어 찾으므로 ISO 체인이
# 늘어도 안 빠진다. 줄은 CHAINS 순서이고 ISO 줄은 그 첫 체인의 자리에 선다.
calls_make_iso() {
  grep -v '^[[:space:]]*#' "$1" | grep 'make_iso\.sh' > /dev/null
}

# CR-M1. 게스트 메모리가 큰 체인(`<X>_MEM="${<X>_MEM:-N}"`의 기본값 N이 2048 이상 — devtools의 TP_MEM, browser의 CR_MEM)도 한 줄로
# 묶는다. 아래 JOBS의 셈은 줄 하나를 1GiB로 잡는데 `-m 2048` 게스트의 QEMU RSS는 2.2GiB를 넘는다(CR-M1 단계 B 실측 — 게스트 페이지
# 캐시까지 찬다). 그런 게스트 하나는 남겨 둔 1.5GiB 안에 들지만 둘이 겹치면 넘는다 — 그래서 둘이 동시에 뜨지 않게 같은 줄에 둔다.
# devtools는 ISO 줄에 있으므로 그 줄에 붙는다. 이름이 아니라 스크립트를 읽는 것은 calls_make_iso와 같다.
big_memory() {
  local n
  n="$(grep -v '^[[:space:]]*#' "$1" | sed -nE 's/^[A-Z_]+_MEM="\$\{[A-Z_]+_MEM:-([0-9]+)\}".*/\1/p' | head -n 1)"
  [ -n "$n" ] && [ "$n" -ge 2048 ]
}

LANES=()
iso_lane=-1
big_lane=-1
for entry in "${CHAINS[@]}"; do
  if calls_make_iso "${entry#*:}"; then
    if [ "$iso_lane" -lt 0 ]; then
      iso_lane=${#LANES[@]}
      LANES+=("$entry")
    else
      LANES[iso_lane]+=" $entry"
    fi
    big_memory "${entry#*:}" && [ "$big_lane" -lt 0 ] && big_lane=$iso_lane
  elif big_memory "${entry#*:}" && [ "$big_lane" -ge 0 ]; then
    LANES[big_lane]+=" $entry"
  else
    big_memory "${entry#*:}" && big_lane=${#LANES[@]}
    LANES+=("$entry")
  fi
done

# 한 줄을 끝까지 돈다. 빨간 체인이 있어도 줄의 나머지를 돌고, 그 이름을 failed에 적는다.
# run_chain의 `exit 1`은 괄호의 subshell만 끝낸다.
FAILED="${GATE_LOGS}/failed"
: > "$FAILED"
run_lane() {
  local entry
  for entry in $1; do
    ( run_chain "${entry%%:*}" "${entry#*:}" ) || echo "${entry%%:*}" >> "$FAILED"
  done
}

# 동시에 JOBS개의 줄. 기본값은 이 컨테이너가 보는 메모리에서 계산한다 — OrbStack에 준
# 메모리가 장비마다 다르기 때문이다. 줄 하나를 1GiB로 잡고(GP-M2 실측: QEMU 하나 RSS 최대
# 686MiB, 다섯이 떴을 때 VM 3.3GiB) 1.5GiB를 남긴다. 4GB면 2, 8GB 이상이면 6이다. 6이
# 상한인 것은 GP-M0의 CPU 평균 57%로 6개가 코어 약 3.5개 몫이기 때문이고, 코어 수도
# 넘지 않는다. `-e JOBS=N`이 계산보다 앞선다(`-e JOBS=1`이면 한 줄씩).
# 줄의 출력은 파일에 모았다가 그 줄이 끝날 때 한 덩어리로 찍는다 — 체인의 로그가 서로
# 섞이지 않게.
MEM_MIB=$(( $(awk '/^MemTotal:/ { print $2 }' /proc/meminfo) / 1024 ))
CPUS="$(nproc)"
default_jobs() {
  local j=6 by_mem=$(( (MEM_MIB - 1536) / 1024 ))
  [ "$by_mem" -lt "$j" ] && j="$by_mem"
  [ "$CPUS" -lt "$j" ] && j="$CPUS"
  [ "$j" -lt 1 ] && j=1
  echo "$j"
}
JOBS="${JOBS:-$(default_jobs)}"
declare -A LANE_OF_PID=()
running=0

start_lane() {
  local n="$1"
  echo "=== lane ${n} start: ${LANES[n]} ==="
  run_lane "${LANES[n]}" > "${GATE_LOGS}/lane-${n}.out" 2>&1 &
  LANE_OF_PID[$!]="$n"
  running=$(( running + 1 ))
}

finish_one() {
  local pid n
  wait -n -p pid
  n="${LANE_OF_PID[$pid]}"
  running=$(( running - 1 ))
  cat "${GATE_LOGS}/lane-${n}.out"
}

echo "=== ${#LANES[@]} lanes, ${JOBS} at a time (memory ${MEM_MIB} MiB, ${CPUS} cpus) ==="
start="$(date +%s)"
for n in "${!LANES[@]}"; do
  while [ "$running" -ge "$JOBS" ]; do
    finish_one
  done
  start_lane "$n"
done
while [ "$running" -gt 0 ]; do
  finish_one
done
echo "time: lanes $(( $(date +%s) - start ))s"

print_times
if [ -s "$FAILED" ]; then
  echo "TARS check FAIL: $(tr '\n' ' ' < "$FAILED")(logs in ${GATE_LOGS})"
  exit 1
fi
echo "TARS check PASS: all chains ${RUNS}/${RUNS} consecutive runs succeeded (logs in ${GATE_LOGS})"
