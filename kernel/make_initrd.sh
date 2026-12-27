#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")" || exit 1

# GF-M0 결정 3. 출력 경로. 기본은 공유 산출물 initrd.cpio이고, tools 검사 1d는 자기 사본을 준다.
INITRD_OUT="${INITRD_OUT:-initrd.cpio}"

# GF-M0 결정 1. 루트 게이트는 prebuild에서 한 번 만든 뒤 이 변수를 둔다. 그 뒤의 체인 22개가 저마다
# 다시 만들면 최대 JOBS개가 같은 파일을 동시에 rename하고, bind mount에서는 그 순간 open()이
# ENOENT를 받는다(BV-M0 루트 게이트 1회차의 PM). 사본을 달라는 호출(INITRD_OUT)은 건너뛰지 않는다.
if [ -n "${TARS_PREBUILT_INITRD:-}" ] && [ "$INITRD_OUT" = initrd.cpio ] && [ -f initrd.cpio ]; then
  echo "skipping initrd (prebuilt by the root gate)"
  exit 0
fi

# initrd에 들어가는 유저랜드는 전부 x86_64다. 빌드 컨테이너는 ZM-M3부터
# arm64라서 컨테이너 자신의 /usr/bin/fish를 복사할 수 없다 — Dockerfile이
# 구워둔 amd64 sysroot에서만 가져온다. 여기서 실패하면 게이트가 엉뚱한
# 곳(부팅 후 로더 에러)에서 죽으므로 시작 전에 확인한다.
SYSROOT="${AMD64_SYSROOT:-/usr/local/amd64-sysroot}"
if [ ! -d "$SYSROOT" ]; then
  echo "make_initrd: amd64 sysroot not found at ${SYSROOT}" >&2
  exit 1
fi

# WL-M1. 무선 · 소리 · 블루투스 firmware cpio(AU-M3 · BT-M1). 이 파일의 끝에서 initrd 뒤에 이어 붙인다.
# 목록이 안 바뀌었으면 곧바로 끝난다(그 스크립트의 스탬프).
./vendor_firmware.sh

WORKDIR="$(mktemp -d)"
# GP-M1: initrd는 이 임시 파일에 다 만든 뒤 맨 끝에서 `mv`로 바꿔치기한다. rename이
# 원자적이려면 같은 파일시스템이어야 하므로 /tmp가 아니라 출력 파일 옆에 둔다(경로는 INITRD_OUT, GF-M0).
OUT="$(mktemp "${INITRD_OUT}.XXXXXX")"
trap 'rm -rf "$WORKDIR" "$OUT"' EXIT

# "찾는 곳"과 "넣는 곳"을 분리한다.
#
# 찾는 곳: sysroot는 .deb를 푼 자리라 usrmerge 규칙대로 /usr/lib/... 이다.
# 넣는 곳: initrd 안은 /lib/x86_64-linux-gnu로 고정한다 — 옛 방식(ldd)이
#          알려준 경로가 /lib/... 이었고 지금 부팅되는 initrd가 그 모양이다.
# 둘을 같게 만들면(=찾은 자리에 그대로 복사) 게스트 로더는 /usr/lib도 뒤지니
# 부팅은 되겠지만, 파일 경로가 통째로 바뀌어 옛 initrd와 대조가 불가능해진다.
LIB_DEST=/lib/x86_64-linux-gnu

find_in_sysroot() {
  local soname="$1" dir
  for dir in /usr/lib/x86_64-linux-gnu /lib/x86_64-linux-gnu /usr/lib64 /lib64; do
    if [ -e "${SYSROOT}${dir}/${soname}" ]; then
      echo "${SYSROOT}${dir}/${soname}"
      return 0
    fi
  done
  return 1
}

# 예전에는 ldd를 썼다. ldd는 대상 바이너리를 실제 동적 로더에 태워서 답을
# 얻는 것이라, arm64 호스트에서 x86_64 바이너리에는 쓸 수 없다. readelf는
# 파일을 읽기만 하므로 아키텍처와 무관하다. 대신 두 가지를 직접 해야 한다 —
# (1) 인터프리터는 DT_NEEDED가 아니라 PT_INTERP에 있어서 따로 봐야 하고,
# (2) 의존의 의존은 재귀로 따라가야 한다. ldd는 둘 다 대신 해줬었다.
copy_lib_deps() {
  local bin="$1" interp src soname dest

  # GE-M0. ELF가 아닌 파일은 따라갈 DT_NEEDED가 없다. guest_tools.sh의 which는
  # #! /bin/sh 스크립트라서, 이 검사 없이 들어오면 빌드는 살지만 아래 readelf -d가
  # `readelf: Error: Not an ELF file - it has the wrong magic bytes at the start`를
  # stderr에 찍는다(ELF 헤더 64바이트보다 작은 파일이면 `Failed to read file header`다 —
  # GE-M0 실측 4). 빌드가 사는
  # 것은 우연이다 — .interp 줄은 2>/dev/null || true로 막혀 있고, readelf -d는
  # for의 단어 목록 안이라 set -e가 그 실패를 안 본다. 실패가 아닌데 실패처럼 생긴
  # 줄이 빌드 로그에 남으면 진짜 에러가 그 사이에 묻힌다.
  #
  # magic 4바이트(7f 45 4c 46)만 본다. readelf -h로 묻지 않는 이유는 망가진
  # ELF(복사가 끊긴 바이너리)까지 조용히 건너뛰기 때문이다 — 그런 파일은 지금처럼
  # 아래 readelf까지 가서 에러를 내야 한다. od를 거치는 이유는 첫 4바이트에 NUL이
  # 있는 파일이면 bash가 명령 치환에서 `ignored null byte` 경고를 찍기 때문이다.
  # 스크립트의 인터프리터(#! 줄)는 따라가지 않는다(GE design 결정 2 · 비목표 3).
  # tools/check.sh 검사 1c가 이 검사를 지킨다.
  if [ "$(head -c 4 "$bin" | od -An -tx1 | tr -d ' \n')" != 7f454c46 ]; then
    return 0
  fi

  interp="$(readelf -p .interp "$bin" 2>/dev/null | grep -oE '/[^ ]*ld-linux[^ ]*' || true)"
  if [ -n "$interp" ] && [ ! -e "${WORKDIR}${interp}" ]; then
    if ! src="$(find_in_sysroot "$(basename "$interp")")"; then
      echo "make_initrd: cannot resolve interpreter ${interp} (needed by ${bin})" >&2
      exit 1
    fi
    mkdir -p "${WORKDIR}$(dirname "$interp")"
    cp "$src" "${WORKDIR}${interp}"
  fi

  # HP-M2. RUNPATH. sudo와 그 plugin `sudoers.so`가 `RUNPATH /usr/libexec/sudo`를 갖고 자기
  # 라이브러리 `libsudo_util.so.0`을 표준 자리가 아니라 거기 둔다 — find_in_sysroot는 그것을
  # 못 찾는다. 절대 경로 하나인 RUNPATH이고 sysroot의 그 자리에 SONAME이 있으면 initrd에도
  # 같은 자리에 둔다(로더가 거기서 찾는다). `$ORIGIN`이나 여러 경로는 다루지 않는다 — 그런
  # 바이너리가 오면 아래의 표준 탐색으로 떨어지고, 못 찾으면 지금처럼 빌드가 죽는다.
  # HP-M2 때 initrd의 ELF 240개 중 RUNPATH · RPATH를 가진 것은 0개였다 — 이 분기는 sudo가 처음이다.
  local runpath
  runpath="$(readelf -d "$bin" | sed -n 's/.*(RUNPATH).*\[\(.*\)\]/\1/p')"
  case "$runpath" in *:* | *'$'* | [!/]*) runpath= ;; esac

  for soname in $(readelf -d "$bin" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p'); do
    # 로더는 위에서 PT_INTERP가 지정한 자리(/lib64)에 이미 넣었다. DT_NEEDED에
    # 로더를 또 적어두는 바이너리가 있는데, 그대로 처리하면 /lib/x86_64-linux-gnu
    # 에 사본이 하나 더 생긴다. ldd는 SONAME을 절대 경로로 해석해 돌려주므로
    # 이 중복이 드러나지 않았다.
    case "$soname" in ld-linux*) continue ;; esac

    if [ -n "$runpath" ] && [ -e "${SYSROOT}${runpath}/${soname}" ]; then
      dest="${WORKDIR}${runpath}/${soname}"
      if [ ! -e "$dest" ]; then
        mkdir -p "${WORKDIR}${runpath}"
        cp -L "${SYSROOT}${runpath}/${soname}" "$dest"
        copy_lib_deps "$dest"
      fi
      continue
    fi

    dest="${WORKDIR}${LIB_DEST}/${soname}"
    if [ ! -e "$dest" ]; then
      if ! src="$(find_in_sysroot "$soname")"; then
        echo "make_initrd: cannot resolve ${soname} (needed by ${bin}) in ${SYSROOT}" >&2
        echo "             add the package that provides it to devcontainer/Dockerfile" >&2
        exit 1
      fi
      mkdir -p "${WORKDIR}${LIB_DEST}"
      cp "$src" "$dest"
      copy_lib_deps "$src"
    fi
  done
}

# UT-M0이 /bin · /tmp · /etc 셋을 더한다. 지금까지 없었고, 그 없음이 git에
# 그대로 걸린다(design 실측 2).
#
#   /bin   → #!/bin/sh 스크립트와 git의 셸 서브커맨드가 이 경로를 컴파일
#            타임에 박아 두고 찾는다. UT-M0부터 sh 하나만 사는 디렉터리였고,
#            PM-M0부터는 Debian과 같은 usrmerge 링크(/bin → usr/bin)다 —
#            Homebrew install.sh가 /bin/mkdir · /bin/chown · /bin/chgrp ·
#            /bin/touch를 절대 경로로 부른다(PM design 확인 1, 결정 2).
#   /tmp   → git도 편집기도 임시 파일을 여기 만든다. 없으면 조용히 실패한다.
#   /etc   → passwd·group. whoami가 이름을 내고, git이 커밋 작성자를
#            유추할 자리다.
#   /home  → 설치된 디스크의 p3(ext4 tars-home)가 붙는 자리(HP-M0). 안 붙은
#            부팅에서는 tmpfs의 빈 디렉터리다.
mkdir -p "$WORKDIR/usr/bin" "$WORKDIR/proc" "$WORKDIR/sys" "$WORKDIR/dev" \
         "$WORKDIR/config" "$WORKDIR/home" "$WORKDIR/tmp" "$WORKDIR/etc"
ln -s usr/bin "$WORKDIR/bin"

# /tmp는 아무나 쓰고 남의 것은 못 지운다. 게스트가 지금은 root 하나뿐이라
# 동작 차이가 없지만, 이 비트가 없는 /tmp를 보고 겁내는 프로그램이 있다.
chmod 1777 "$WORKDIR/tmp"

cp ../init/zig-out/bin/init "$WORKDIR/init"
chmod 0755 "$WORKDIR/init"

# DI-M1: 설치기. init과 같은 zig build가 만들고 같은 이유로 정적이라
# copy_lib_deps가 필요 없다. 부르는 도구 셋(sfdisk · mkfs.vfat · mke2fs)은
# guest_tools.sh의 층 7이 싣는다. /usr/bin인 이유는 tq-probe와 같다 — 게스트의
# PATH가 /usr/local/bin:/usr/bin:/bin이다.
cp ../init/zig-out/bin/tars-install "$WORKDIR/usr/bin/tars-install"
chmod 0755 "$WORKDIR/usr/bin/tars-install"

# CT-M1: 서비스 제어 명령. tars-install과 같은 까닭으로 정적이고 /usr/bin이다.
cp ../init/zig-out/bin/tars-service "$WORKDIR/usr/bin/tars-service"
chmod 0755 "$WORKDIR/usr/bin/tars-service"

# TC-M0: /config/tars.conf를 보고 고치는 명령. tars-service와 같은 까닭으로 정적이고
# /usr/bin이다.
cp ../init/zig-out/bin/tars-config "$WORKDIR/usr/bin/tars-config"
chmod 0755 "$WORKDIR/usr/bin/tars-config"

# DY-M0: 화면 양보의 실행기와 시험 프로그램. tars-service와 같은 까닭으로 정적이고 /usr/bin이다.
cp ../init/zig-out/bin/tars-fullscreen "$WORKDIR/usr/bin/tars-fullscreen"
chmod 0755 "$WORKDIR/usr/bin/tars-fullscreen"
cp ../init/zig-out/bin/tars-kms-fill "$WORKDIR/usr/bin/tars-kms-fill"
chmod 0755 "$WORKDIR/usr/bin/tars-kms-fill"
# DY-M2: SDL3으로 그리는 데모. 이것만 glibc 동적이다 — gpu 묶음의 libSDL3.so.0을 dlopen하므로(init/build.zig).
# NEEDED는 libc · libdl(dlopen — glibc 2.34부터 빈 껍데기)이고 아래 copy_lib_deps가 싣는다. 묶음이 없으면 그 이유를
# 한 줄 찍고 끝난다.
cp ../init/zig-out/bin/tars-gpu-demo "$WORKDIR/usr/bin/tars-gpu-demo"
chmod 0755 "$WORKDIR/usr/bin/tars-gpu-demo"
# RN-M0: 앞유리의 비를 GPU로 그리는 20초짜리 데모(rain/, terminal/prepare.sh 끝이 짓는다). tars-gpu-demo와 같은 사슬 —
# glibc 동적이고 SDL3 · EGL은 gpu 묶음의 것을 dlopen한다. /usr/bin인 이유도 같다(게이트 판정이 셸에서 부른다, initrd 기준 A).
cp ../rain/zig-out/bin/tars-rain-demo "$WORKDIR/usr/bin/tars-rain-demo"
chmod 0755 "$WORKDIR/usr/bin/tars-rain-demo"
# WY-M0: 게이트의 Wayland 테스트 클라이언트(WY design 결정 13). terminal의 build에서 나온다(서버와 같은 스캐너).
# tars-gpu-demo처럼 glibc 동적이고, NEEDED의 libwayland-client.so.0(과 그 libffi.so.8)은 아래 copy_lib_deps가 싣는다.
# /usr/bin인 이유는 tars-kms-fill과 같다 — 게이트 판정이 셸에서 부른다(initrd 기준 A).
cp ../terminal/zig-out/bin/tars-wl-test "$WORKDIR/usr/bin/tars-wl-test"
chmod 0755 "$WORKDIR/usr/bin/tars-wl-test"
# TK-M0: 툴킷의 시험 앱(TK design 결정 12). toolkit/의 build에서 나온다(terminal/prepare.sh 끝이 부른다). tars-wl-test와 같은
# 사슬(libwayland-client · libffi)이고 게이트 판정이 셸에서 부른다(initrd 기준 A).
cp ../toolkit/zig-out/bin/tars-tk-demo "$WORKDIR/usr/bin/tars-tk-demo"
chmod 0755 "$WORKDIR/usr/bin/tars-tk-demo"
# TK-M3: 첫 앱 `tars-files`(TK design 결정 14). 같은 build · 같은 사슬이고 셸에서 부르는 사용자 명령이다(initrd 기준 A — 게이트 판정도 부른다).
cp ../toolkit/zig-out/bin/tars-files "$WORKDIR/usr/bin/tars-files"
chmod 0755 "$WORKDIR/usr/bin/tars-files"

# GL-M3(2026-08-29)에서 terminal이 ReleaseSafe가 됐다. 49,373,565 →
# 10,577,208바이트이고, 이 파일이 만드는 initrd는 16,199,658 →
# 10,988,773바이트다. 모드를 정하는 자리는 terminal/build.zig의
# `guest-optimize` 옵션이고 기본값이 ReleaseSafe다.
cp ../terminal/zig-out/bin/terminal "$WORKDIR/terminal"
chmod 0755 "$WORKDIR/terminal"

# LI-M1. 우리가 빌드한 것(LI-M1 때 다섯, DY-M0에 둘, DY-M2에 하나, WY-M0에 하나 더)은 initrd에 놓인 사본만 --strip-debug한다. 그때 다섯의
# `.debug_*`가 RAM에서 24.8MB, 이 initrd(gzip)에서 6.3MB였다(LI-M0 실측 1).
#
# TF-M4(2026-08-12)부터 strip을 안 했던 것은 "trace가 디버그 정보를 런타임에
# 읽으니 strip하면 고칠 여지가 없다"였다. Zig 0.17에서 둘 다 바뀌었다 — DWARF가
# 없으면 .symtab으로 함수 이름을 찍고(`???:?:?: 0x… in main.App.tick`), 바이너리가
# non-PIE라 그 주소를 zig-out/bin/의 원본에 addr2line으로 넣으면 파일:줄과 inline
# 사슬까지 나온다(LI-M0 실측 3, 명령은 lessons "범용 명령"). 그래서 원본은 두고
# 사본만 뗀다 — build.zig의 strip이 아닌 이유다. --strip-debug라 .symtab(0.3MB)은
# 남는다. sysroot의 도구는 이미 strip돼 있다(실측 2).
#
# 컨테이너가 arm64라 그냥 strip은 x86_64 ELF를 못 읽는다(실측 4).
OWN_BINS=(init usr/bin/tars-install usr/bin/tars-service usr/bin/tars-config usr/bin/tars-fullscreen usr/bin/tars-kms-fill usr/bin/tars-gpu-demo usr/bin/tars-rain-demo usr/bin/tars-wl-test usr/bin/tars-tk-demo usr/bin/tars-files terminal)
if ! command -v x86_64-linux-gnu-strip >/dev/null; then
  echo "make_initrd: x86_64-linux-gnu-strip not found" >&2
  echo "             devcontainer/Dockerfile installs it with the x86-64 binutils" >&2
  exit 1
fi
for bin in "${OWN_BINS[@]}"; do
  x86_64-linux-gnu-strip --strip-debug "$WORKDIR/$bin"
done

mkdir -p "$WORKDIR/vendor/fonts"
cp ../terminal/vendor/fonts/unifont.otf "$WORKDIR/vendor/fonts/unifont.otf"
# TK-M0: 툴킷의 비례폭 글꼴(TK design 결정 6). 원본 그대로이고 앱이 이 절대 경로로 연다. 출처 · sha256은 toolkit/vendor/fonts/README.
cp ../toolkit/vendor/fonts/Pretendard-Regular.otf "$WORKDIR/vendor/fonts/Pretendard-Regular.otf"

# init은 libc를 링크하지 않는 정적 바이너리라 copy_lib_deps가 필요 없다
# (ZM-M1). terminal은 glibc 동적 링크다.
copy_lib_deps "$WORKDIR/terminal"
copy_lib_deps "$WORKDIR/usr/bin/tars-gpu-demo"
copy_lib_deps "$WORKDIR/usr/bin/tars-rain-demo"
copy_lib_deps "$WORKDIR/usr/bin/tars-wl-test"
copy_lib_deps "$WORKDIR/usr/bin/tars-tk-demo"
copy_lib_deps "$WORKDIR/usr/bin/tars-files"

# ── 유저랜드 바이너리 ────────────────────────────────────────────────────
#
# UT-M1 결정 7. 목록은 여기 없다 — guest_tools.sh의 GUEST_TOOLS 배열
# 하나이고, tools/check.sh가 같은 파일을 source해서 initrd 목록을 검사한다.
#
# 예전에는 바이너리 하나마다 cp·chmod·copy_lib_deps 세 줄을 이 자리에 손으로
# 썼다. 여덟 개일 때는 읽혔지만 50개는 못 읽고, 손으로 쓰는 한 `cp`는 했는데
# `copy_lib_deps`를 빼먹는 실수가 언제든 난다 — 그 실패는 빌드 때가 아니라
# 게스트가 그 명령을 처음 칠 때 나타난다(design 위험 3). 루프 하나로
# 두면 빼먹을 자리가 없어진다.
install_tool() {
  local src="$SYSROOT/$1" dest="$WORKDIR/$2"

  # 없는 것을 조용히 건너뛰지 않는다. 게스트가 그 명령을 못 찾는 것은 부팅
  # 20분 뒤에 사람이 발견하는 실패이고, 여기서 죽으면 30초 뒤에 드러난다.
  if [ ! -f "$src" ]; then
    echo "make_initrd: ${1} not found in ${SYSROOT}" >&2
    echo "             add the package that provides it to devcontainer/Dockerfile" >&2
    exit 1
  fi

  mkdir -p "$(dirname "$dest")"
  cp "$src" "$dest"
  chmod 0755 "$dest"
  # copy_lib_deps는 이미 있는 SONAME을 건너뛰므로 배열의 순서는 상관없다.
  copy_lib_deps "$dest"
}

. ./guest_tools.sh

for entry in "${GUEST_TOOLS[@]}"; do
  install_tool "${entry%%:*}" "${entry#*:}"
done

# PM-M0: glibc를 통째로. 위 루프까지의 라이브러리는 "우리가 싣는 바이너리가 NEEDED로 부르는
# 것"뿐이다. Homebrew의 bottle과 portable-ruby는 보통의 glibc 시스템에서 빌드돼 glibc 전체가
# 있다고 가정한다 — PM-M0 넷째 판에서 portable-ruby가 `libdl.so.2: cannot open shared object
# file`로 멈췄다. libdl은 2.34부터 libc.so.6에 합쳐진 빈 stub이라 우리 바이너리는 안 부른다.
# 하나씩 쫓지 않고 libc6가 담는 것 가운데 프로그램이 NEEDED로 부를 수 있는 것을 전부 싣는다.
# libpthread · librt · libutil · libresolv · libm · libc는 이미 다른 도구가 데려왔고(copy_lib_deps가
# 있는 것을 건너뛴다), 새로 드는 것은 libdl · libanl · libBrokenLocale · libnsl · libmvec(1MB, 벡터
# 수학 — -O3 bottle의 libm이 부른다)이다. 디버거 · LD_PRELOAD용(libc_malloc_debug · libthread_db ·
# libmemusage · libpcprofile)은 NEEDED로 불리지 않아 뺀다.
GLIBC_LIBS=(libc.so.6 libm.so.6 libmvec.so.1 libdl.so.2 libpthread.so.0 librt.so.1 libutil.so.1
            libresolv.so.2 libanl.so.1 libnsl.so.1 libBrokenLocale.so.1)
mkdir -p "${WORKDIR}${LIB_DEST}"
for soname in "${GLIBC_LIBS[@]}"; do
  [ -e "${WORKDIR}${LIB_DEST}/${soname}" ] && continue
  if ! src="$(find_in_sysroot "$soname")"; then
    echo "make_initrd: glibc library ${soname} not found in ${SYSROOT}" >&2
    exit 1
  fi
  cp -L "$src" "${WORKDIR}${LIB_DEST}/${soname}"
done

# PM-M1: libstdc++는 Debian과 같은 모양으로 싣는다 — 버전이 붙은 진짜 파일과 SONAME 링크.
# copy_lib_deps는 SONAME 링크를 따라가 내용을 `libstdc++.so.6`이라는 이름으로 복사하는데,
# Homebrew는 그 파일의 realpath 이름에서 버전을 읽는다(os/linux/libstdcxx.rb — 이름에서
# `libstdc++.so.`를 떼고 `6`을 붙인다). 이름이 `libstdc++.so.6`이면 버전이 `6`이 되어 CI 기준
# (LINUX_LIBSTDCXX_CI_VERSION 6.0.33)보다 낮다고 보고, 모든 formula에 gcc를 암묵 의존으로 붙인다 —
# PM-M1 첫 판에서 `brew install hello`가 gcc 16(463MB) · binutils(135MB)를 끌고 와 gcc의 post-install에서
# 실패했다. sysroot의 실체는 6.0.33이라 이름만 맞으면 기준과 같다. 이 하나뿐인 이유: Homebrew가
# 이름으로 버전을 읽는 것은 libstdc++뿐이고 glibc는 `ldd --version`으로 읽는다(사용자 2026-11-03).
#
# 여기서 실체와 링크를 놓으면 뒤의 copy_lib_deps는 `[ ! -e ]`가 링크를 "이미 있음"으로 보고 건너뛴다.
# 앞에서 이미 복사됐어도 같은 결과가 되도록 지우고 다시 놓는다.
STDCXX_SONAME=libstdc++.so.6
STDCXX_REAL="$(readlink -f "$(find_in_sysroot "$STDCXX_SONAME")")"
rm -f "${WORKDIR}${LIB_DEST}/${STDCXX_SONAME}"
cp "$STDCXX_REAL" "${WORKDIR}${LIB_DEST}/"
ln -s "$(basename "$STDCXX_REAL")" "${WORKDIR}${LIB_DEST}/${STDCXX_SONAME}"
copy_lib_deps "$STDCXX_REAL"

# /bin/sh는 언제나 bash다. tars.conf의 shell 설정과 무관하다 —
# #!/bin/sh 스크립트의 동작이 사용자의 셸 취향에 따라 달라지면 안 된다
# (design 결정 6). 셋 중 bash만이 POSIX sh 모드를 갖는다.
#
# 상대 경로로 건다. cpio가 링크의 내용을 그대로 담고 게스트의 루트가
# 곧 이 트리라 절대 경로도 맞지만, 상대로 두면 이 트리를 다른 자리에
# 풀어 봐도 끊어지지 않는다.
#
# PM-M0부터 /bin은 usr/bin을 가리키는 링크다(위 mkdir 옆의 주석). 그래서
# 실체는 usr/bin/sh이고, /bin/sh는 그 링크를 지나 같은 bash에 닿는다.
ln -sf bash "$WORKDIR/usr/bin/sh"

# UT-M3. vi와 vim은 한 실체다(design 결정 4). guest_tools.sh에 줄을 둘
# 적으면 install_tool이 cp를 두 번 해서 3.9MB짜리 사본이 두 벌 생긴다 —
# 같은 파일에 이름이 둘 있는 것을 파일 둘로 만드는 것은 파일 시스템에
# 대한 거짓말이다. 위 /bin/sh가 이미 그 모양을 세워 뒀다.
ln -sf vim "$WORKDIR/usr/bin/vi"

# PM-M0. git의 https 헬퍼도 한 실체에 이름이 둘이다 — Debian git 패키지가
# git-remote-https를 git-remote-http(2.4MB)로의 링크로 담는다. git은 URL의
# 스킴으로 `git-remote-<scheme>`을 exec-path(/usr/lib/git-core)에서 찾으므로
# https:// 저장소(Homebrew install.sh의 git fetch)는 이 링크 이름을 부른다.
ln -sf git-remote-http "$WORKDIR/usr/lib/git-core/git-remote-https"

# UT-M3. Debian git의 기본 페이저는 `less`가 아니라 `pager`다 — alternatives
# 이름이고 postinst가 만드는 링크라 dpkg -x로 푼 sysroot에 없다. 2026-09-11에
# 게스트에서 직접 봤다:
#
#   root@(none) /t/r (main)# git log
#   error: cannot run pager: No such file or directory
#   fatal: unable to execute pager 'pager'
#
# 매달리는 것이 아니라 죽는다. 그래서 게이트는 안 깨지고 사람만 깨진다 —
# `git log`·`git diff`·`git branch -a`가 전부 이 경로다. mawk→awk ·
# fdfind→fd · vim.basic→vim과 같은 종류(결정 4)이고, 다른 것은 이 이름을
# 우리가 고른 것이 아니라 git 바이너리가 컴파일 타임에 박아 뒀다는 점이다.
ln -sf less "$WORKDIR/usr/bin/pager"

# 같은 종류가 하나 더 있다. 게스트에게 직접 물어서 알았다:
#
#   root@(none) ~# git var -l
#   GIT_EDITOR=editor        GIT_SEQUENCE_EDITOR=editor        GIT_PAGER=pager
#
# `git commit`을 -m 없이 치는 것 · `git rebase -i` · `git config --edit`가
# 전부 이 이름을 부른다. vim은 이제 이름이 셋이고 실체는 하나다
# (vim · vi · editor).
ln -sf vim "$WORKDIR/usr/bin/editor"

# CU-M1. vim에 딸린 파일 둘. 위의 링크 셋과 같이 vim에 딸린 것을 여기 모은다.
#
# /etc/vim/vimrc는 시스템 vimrc다. CU-M1이 커서 세 줄(t_SI · t_SR · t_EI — insert는
# bar, replace는 underline, normal은 block)을 두었고(CO-M1이 기동 때의 block 한 줄 t_ti를 더했다), GE-M1이 모던 설정 한 벌
# (nocompatible · 줄 번호 · 상태 줄 · 빠른 Esc 등)을 더했다. 런타임 없이 vim에
# 컴파일된 옵션과 :highlight만 쓴다(GE design 결정 5 · 6). /config가
# 아니라 initrd에 두는 이유는 모든 부팅에서 되게 하려는 것이다 — ISO로 뜬
# 세션에도, 설정 디스크 없이 뜨는 render 체인에도 /config가 없다. vim은
# 사용자 vimrc(/.vimrc — 설정 디스크의 /config/vimrc로 가는 링크, 아래 PE-M2
# 블록)를 이 파일 뒤에 읽으므로 사람이 `set t_SI= t_SR= t_EI=`로 끌 수 있다.
# 다른 후보(seed vimrc · VIMINIT · EXINIT)가 왜 안 되는지는 CU design 결정 7의
# 후보 표에 있다. PE-M2가 까는 seed vimrc는 주석뿐이라 그 판단과 안 부딪친다.
#
# /usr/share/vim/vim91/defaults.vim은 주석뿐인 stub이다. vim.basic은 사용자
# vimrc가 없으면 $VIMRUNTIME/defaults.vim을 읽으려 하고, 게스트에는 런타임이
# 없어서 `E1187: Failed to source defaults.vim`과 `Press ENTER`를 띄운 채 키를
# 기다린다. 시스템 vimrc에 skip_defaults_vim을 두는 것으로는 못 막는다 — 그
# 변수를 보는 코드가 defaults.vim 안에 있다(CU design 실측 6). vim.tiny에는
# 없던 증상이다.
#
# 경로에 vim 판이 박혀 있다. $VIM이 없으면 /usr/share/vim이고 그 아래 vim91이
# $VIMRUNTIME이다. Debian이 vim 9.2로 올리면 vim92가 되어 이 stub이 안 읽힌다
# (CU design 위험 4). 그날은 render 체인 검사 25가 E1187로 빨개진다.
#
# 두 파일은 sysroot가 아니라 저장소(kernel/vim/)에서 온다. 우리가 쓴 파일이라
# 30-tars-ntp와 같은 자리다. 0644인 이유도 같다 — 실행이 아니라 읽히는 파일이다.
# cp · chmod 두 줄 대신 install 한 줄로 쓴 것은 파일 하나를 빼는 것이 줄 하나를
# 지우는 것이 되게 하려는 것이다(CU-M1 plan의 mutation).
mkdir -p "$WORKDIR/etc/vim" "$WORKDIR/usr/share/vim/vim91"
install -m 0644 vim/vimrc "$WORKDIR/etc/vim/vimrc"
install -m 0644 vim/defaults.vim "$WORKDIR/usr/share/vim/vim91/defaults.vim"

# NW-M2 결정 11. Debian의 /usr/bin/nc는 alternatives가 만드는 링크이고 실체가
# nc.traditional이다. alternatives 링크는 패키지의 postinst가 만드는 것이라
# dpkg -x로 푼 sysroot에 없다 — pager·vi·editor와 글자 그대로 같은 자리다.
# 다른 점은 이 이름을 우리가 골랐다는 것이다: 사람이 `nc`라고 친다.
ln -sf nc.traditional "$WORKDIR/usr/bin/nc"

# AU-M0. 소리에 딸린 것 셋. 바이너리 넷은 guest_tools.sh의 층 14에 있다.
#
# arecord는 aplay의 두 번째 이름이다. 바이너리 하나가 argv[0]을 보고 재생과 녹음을
# 가른다 — .deb 안에서도 arecord -> aplay 링크다. vi -> vim과 같은 이유로 링크를
# 건다(guest_tools.sh에 두 줄을 적으면 install_tool이 링크를 따라가 같은 실체를 두
# 벌 복사한다).
ln -sf aplay "$WORKDIR/usr/bin/arecord"

# /usr/share/alsa는 libasound가 컴파일 타임에 박아 둔 설정 트리다. alsa.conf가
# 없으면 aplay -l부터 `Cannot access file /usr/share/alsa/alsa.conf`로 죽는다.
# cards/HDA-Intel.conf · pcm/dmix.conf 등 파일 86개가 182,416바이트라 고르지 않고
# 통째로 넣는다(zoneinfo와 같은 판단). init/ 아래는 alsactl init의 규칙이라 지금은
# 아무도 안 읽지만 같은 트리의 일부다.
mkdir -p "$WORKDIR/usr/share"
cp -R "$SYSROOT/usr/share/alsa" "$WORKDIR/usr/share/"

# AU-M3. alsactl init의 규칙 하나를 더한다 — DSP 뒤의 내장 디지털 마이크를 켠다.
# SOF는 topology의 스위치 컨트롤을 꺼짐(0)으로 올리고(sof/ipc3-topology.c ·
# ipc4-topology.c), alsactl의 범용 규칙(init/default)은 이름이 정확히 "Capture Switch"인
# 것만 켠다. 그대로 두면 arecord가 내장 마이크에서 0만 받는다. Debian은 이 일을
# alsa-ucm-conf의 부팅 순서로 하는데 그 순서가 Speaker · Headphone 스위치도 꺼서
# (HDA/init.conf — 켜는 것은 PipeWire의 몫으로 본다) 우리는 UCM을 안 싣는다
# (init/src/audio.zig의 -U 주석). postinit은 alsactl init이 카드마다 표준 규칙 뒤에
# 읽는 자리라(init/00main) 다른 카드에는 아무 일도 안 한다 — 이름이 없으면 건너뛴다.
# 볼륨은 커널이 0dB로 올리므로(VOL_ZERO_DB) 안 만진다.
mkdir -p "$WORKDIR/usr/share/alsa/init/postinit"
cat > "$WORKDIR/usr/share/alsa/init/postinit/00-tars-dmic.conf" <<'EOF'
# tars(AU-M3): SOF 카드의 내장 디지털 마이크를 켠다. kernel/make_initrd.sh가 쓴다.
CTL{reset}="mixer"
CTL{name}="Dmic0 Capture Switch",CTL{do_search}=="1",CTL{values}="on"
EOF

# speaker-test -t wav가 채널마다 읽는 목소리 파일. 2채널(-c 2)이 읽는 둘만
# 넣는다 — 나머지 일곱(Center · Rear · Side · Noise)은 노트북에 없는 채널이다.
# 둘이 289,118바이트다. 사람이 왼쪽에서 "Front Left"를 듣는 것이 스피커 배선을
# 확인하는 가장 빠른 길이다.
mkdir -p "$WORKDIR/usr/share/sounds/alsa"
cp "$SYSROOT/usr/share/sounds/alsa/Front_Left.wav" \
  "$SYSROOT/usr/share/sounds/alsa/Front_Right.wav" "$WORKDIR/usr/share/sounds/alsa/"

# NW-M2. dhcpcd가 쓰는 자리 둘(M0 실측 7). 리스는 /var/lib/dhcpcd/eth0.lease에
# 쓰고(10.x는 /var/db가 아니다), /run/dhcpcd는 /run만 있으면 자기가 만든다.
# 지금 initrd에는 /var도 /run도 아예 없다 — UT-M0이 /bin·/tmp·/etc 셋을
# 더한 것과 같은 자리다.
mkdir -p "$WORKDIR/var/lib/dhcpcd" "$WORKDIR/run"

# NW-M2 결정 C. dhcpcd는 주소를 받으면 hook을 부르고, 그 hook이
# /etc/resolv.conf를 쓴다. M0의 실측 6이 이것이 없을 때 무슨 일이 생기는지
# 봤다 —
#
#   eth0: executing: /usr/lib/dhcpcd/dhcpcd-run-hooks BOUND
#   script_run: /usr/lib/dhcpcd/dhcpcd-run-hooks: No such file or directory
#
# 주소는 붙는데 이름만 안 풀린다. install_tool이 바이너리 하나만 복사하기
# 때문이고, 증상이 조용해서 원인에서 멀다.
#
# 경로를 바꾸면 안 된다. dhcpcd가 이 자리를 컴파일 타임에 박아 두고 찾는다 —
# zsh 모듈 트리가 sysroot와 같은 경로를 유지해야 하는 것과 같은 이유다.
#
# 넷 중 둘만 넣는다. 30-hostname은 hostname을 부르고(게스트에 없다),
# 50-timesyncd.conf는 systemd가 있을 때의 것이며, 01-test는 이름대로다.
# dhcpcd-run-hooks가 그 디렉터리를 훑어 있는 것만 돌리므로 빼는 데 비용이 없다.
#
# 20-resolv.conf가 이름으로 부르는 것은 sed·rm·cat·tail·head·mkdir·chmod
# 일곱이고 전부 게스트에 있다. resolvconf도 열세 번 나오지만 그것은 있는지
# 물어보고 없으면 직접 쓰는 갈래다.
mkdir -p "$WORKDIR/usr/lib/dhcpcd/dhcpcd-hooks"
cp "$SYSROOT/usr/lib/dhcpcd/dhcpcd-run-hooks" "$WORKDIR/usr/lib/dhcpcd/"
cp "$SYSROOT/usr/lib/dhcpcd/dhcpcd-hooks/20-resolv.conf" \
   "$WORKDIR/usr/lib/dhcpcd/dhcpcd-hooks/"
chmod 0755 "$WORKDIR/usr/lib/dhcpcd/dhcpcd-run-hooks"

# TS-M2. 우리 hook. 위의 20-resolv.conf와 계약이 같다 — dhcpcd-run-hooks가
# 이 디렉터리를 훑어 있는 파일을 전부 source하고, 각 hook은 new_* 변수에서
# 자기 몫을 꺼낸다. 저쪽은 $new_domain_name_servers로 /etc/resolv.conf를,
# 이쪽은 $new_ntp_servers로 /run/tars/chrony.sources/dhcp.sources를 쓴다(DS-M1).
#
# sysroot가 아니라 저장소에서 온다. 우리가 쓴 파일이기 때문이고, 저장소에
# 파일로 두는 이유는 net/check.sh의 호스트 검사가 그것을 sh로 직접 돌려
# 보기 때문이다(TS-M2 결정 M2-B) — heredoc이면 그 검사가 이 스크립트를
# 실행하지 않고는 hook을 얻을 수 없다.
#
# 0644인 것도 위의 것과 같다. 실행이 아니라 source라서 실행 권한이 필요 없다.
cp dhcpcd-hooks/30-tars-ntp "$WORKDIR/usr/lib/dhcpcd/dhcpcd-hooks/"
chmod 0644 "$WORKDIR/usr/lib/dhcpcd/dhcpcd-hooks/30-tars-ntp"

# WL-M2. 무선의 두 조각(WL design 결정 4). hook은 위의 30-tars-ntp와 같은
# 계약이고(source된다, 0644), wrapper는 init이 감독 목록의 path로 exec하는
# 실행 파일이다(0755). wrapper의 자리는 init/src/wifi.zig의 WIFI_PATH와 같은
# 글자여야 한다 — 어긋나면 증상이 `execve … failed (errno 2)` 하나다.
cp dhcpcd-hooks/10-tars-wifi "$WORKDIR/usr/lib/dhcpcd/dhcpcd-hooks/"
chmod 0644 "$WORKDIR/usr/lib/dhcpcd/dhcpcd-hooks/10-tars-wifi"
mkdir -p "$WORKDIR/usr/lib/tars"
cp wifi/tars-wifi "$WORKDIR/usr/lib/tars/tars-wifi"
chmod 0755 "$WORKDIR/usr/lib/tars/tars-wifi"

# BT-M1. 블루투스의 조각 넷(BT design 결정 3 · 4).
#
#   래퍼 둘        init이 감독 목록의 path로 exec하는 실행 파일(0755). 자리는
#                  init/src/bluetooth.zig의 DBUS_PATH · BLUETOOTHD_PATH와 같은 글자여야 한다
#   설정 넷        Debian 패키지의 것을 그대로 — bluetoothd의 /etc/bluetooth/main.conf ·
#                  input.conf, dbus-daemon의 /usr/share/dbus-1/system.conf(messagebus 사용자 ·
#                  소켓 자리), bluetoothd가 org.bluez를 가질 수 있게 하는 정책
#                  system.d/bluetooth.conf. 정책 파일이 없으면 bluetoothd가 "Name request
#                  failed"로 죽는다. 우리가 짓는 글자는 없다
#   링크 하나      /var/lib/bluetooth → /config/bluetooth. bluetoothd가 페어링 키 · 신뢰 ·
#                  어댑터 설정을 쓰는 자리가 컴파일 타임의 /var/lib/bluetooth라, 디스크로
#                  보내는 길이 이 링크다(BT design 결정 6). 디렉터리는 tars-bluetoothd가 만든다
#   사용자 하나    messagebus — 아래 passwd · group 블록에 있다
mkdir -p "$WORKDIR/etc/bluetooth" "$WORKDIR/usr/share/dbus-1/system.d" "$WORKDIR/var/lib" "$WORKDIR/run/dbus"
cp "$SYSROOT/etc/bluetooth/main.conf" "$SYSROOT/etc/bluetooth/input.conf" "$WORKDIR/etc/bluetooth/"
cp "$SYSROOT/usr/share/dbus-1/system.conf" "$WORKDIR/usr/share/dbus-1/system.conf"
cp "$SYSROOT/usr/share/dbus-1/system.d/bluetooth.conf" "$WORKDIR/usr/share/dbus-1/system.d/bluetooth.conf"
ln -s /config/bluetooth "$WORKDIR/var/lib/bluetooth"
cp bluetooth/tars-dbus bluetooth/tars-bluetoothd "$WORKDIR/usr/lib/tars/"
chmod 0755 "$WORKDIR/usr/lib/tars/tars-dbus" "$WORKDIR/usr/lib/tars/tars-bluetoothd"
# 사람이 치는 bluetoothctl은 감싸개다 — 버스가 없으면(bluetooth=off) SIGABRT 대신 켜는 법을 말한다.
# 진짜는 guest_tools.sh가 /usr/libexec/bluetooth/에 둔다(2026-11-05 Air 실기).
cp bluetooth/bluetoothctl "$WORKDIR/usr/bin/bluetoothctl"
chmod 0755 "$WORKDIR/usr/bin/bluetoothctl"

# RB-M0. reboot · poweroff · shutdown. 셸 스크립트 하나가 이름을 보고 PID 1에 SIGINT(재부팅) · SIGTERM(전원
# 끄기)을 보낸다 — 종료 순서 자체는 PID 1의 일이다(RB design 결정 1). 링크는 상대 경로라 어디에 풀어도 맞다.
cp power/shutdown "$WORKDIR/usr/bin/shutdown"
chmod 0755 "$WORKDIR/usr/bin/shutdown"
ln -sf shutdown "$WORKDIR/usr/bin/reboot"
ln -sf shutdown "$WORKDIR/usr/bin/poweroff"
ln -sf shutdown "$WORKDIR/usr/bin/suspend" # LP-M1. bash · zsh의 내장 `suspend`가 먼저 잡히므로 사람은 언제나 `sudo suspend`다.

# TQ-M1. 터미널이 자식의 질의에 답하는지 재는 프로브. 게이트가 이름으로 친다.
#
# sysroot가 아니라 저장소에서 온다 — 우리가 쓴 파일이라 게스트에 넣을 원본이
# 여기밖에 없다. dhcpcd hook과 같은 자리이고, 다른 점은 이것을 게스트가
# 직접 실행한다는 것이다(저쪽은 source된다). 그래서 0755다.
#
# /usr/bin에 두는 이유는 게스트의 PATH가 /usr/local/bin:/usr/bin:/bin이라 거기서만 이름으로
# 닿기 때문이다(NW-M0 실측 3 — /usr/sbin/dhcpcd를 못 찾은 그 자리다).
cp tq-probe.sh "$WORKDIR/usr/bin/tq-probe"
chmod 0755 "$WORKDIR/usr/bin/tq-probe"

# VD-M0. 받아쓰기(VD design 결정 2). 사람이 셸에서 이름으로 치고, VD-M1부터는 터미널이
# 오른쪽 Cmd 두 번에 이것을 띄운다. tq-probe와 같은 이유로 저장소에서 와서 /usr/bin에
# 간다. bash 스크립트라 copy_lib_deps가 따라갈 것이 없다 — 부르는 arecord · curl · jq는
# guest_tools.sh가 이미 싣는다.
cp dictation/tars-dictate "$WORKDIR/usr/bin/tars-dictate"
chmod 0755 "$WORKDIR/usr/bin/tars-dictate"

# FS-M0. 설치 뒤 첫걸음 안내(FS design). tars-help는 tars-dictate와 같은 이유로 저장소에서 와서 /usr/bin에 간다 —
# bash 스크립트라 따라갈 라이브러리가 없고, 부르는 less · cat은 이미 있다(glow는 util 묶음에만). 본문은 저장소의
# docs/help/*.md 일곱 장 그대로다 — check.sh(quick_check가 부르는 검사)는 싣지 않는다.
cp help/tars-help "$WORKDIR/usr/bin/tars-help"
chmod 0755 "$WORKDIR/usr/bin/tars-help"
mkdir -p "$WORKDIR/usr/share/doc/tars"
cp ../docs/help/*.md "$WORKDIR/usr/share/doc/tars/"

# VD-M0. curl이 https에서 믿을 인증 기관 목록. libcurl이 컴파일 타임에 박아 둔 경로가
# /etc/ssl/certs/ca-certificates.crt이고, 그 파일이 없으면 https는 전부
# `curl: (77)`로 죽는다(VD design 실측 1). Debian은 이 묶음을 postinst의
# update-ca-certificates로 짓는다 — dpkg -x로 푼 sysroot에는 인증서가 한 장씩만 있다.
# 같은 일을 여기서 한다. 기본 설정(/etc/ca-certificates.conf)이 mozilla 디렉터리를
# 전부 켜므로 전부 이어 붙이고, 끝에 개행이 없는 파일 뒤에 개행을 넣는 것까지 그
# 스크립트와 같다.
#
# 컨테이너 자신의 /etc/ssl/certs/ca-certificates.crt를 복사하지 않는 이유가 하나 더
# 있다. 그 파일에는 OrbStack이 넣은 개발용 인증 기관 둘(OrbStack Development Root CA ·
# Caddy Local Authority)이 들어 있다(VD design 실측 2) — 게스트가 그것을 믿을 이유가 없다.
mkdir -p "$WORKDIR/etc/ssl/certs"
for crt in "$SYSROOT"/usr/share/ca-certificates/mozilla/*.crt; do
  cat "$crt"
  if [ -n "$(tail -c 1 "$crt")" ]; then echo; fi
done > "$WORKDIR/etc/ssl/certs/ca-certificates.crt"
chmod 0644 "$WORKDIR/etc/ssl/certs/ca-certificates.crt"

# TP-M11 plan 결정 E. 사람이 믿기로 한 인증 기관(`sudo mkcert -install` 등)이 재부팅을 넘는 길.
#   /usr/share/tars/ca-certificates.crt     위 묶음의 원본. /etc의 것은 다시 써지므로 출발점을 따로 둔다
#   /usr/bin/update-ca-certificates         원본 + /usr/local/share/ca-certificates/*.crt로 /etc의 것을 다시 쓴다
#   /usr/local/share/ca-certificates/       빈 디렉터리. mkcert는 이것이 있어야 Debian의 길을 고른다.
#                                           initrd의 /usr가 묶음 overlay의 맨 위라 그대로 보이고, 넣은 파일은
#                                           /usr/local의 쓰기 층(p3)에 남는다
# init은 /usr/local을 연 뒤 그 디렉터리에 .crt가 있을 때만 명령을 한 번 부른다(init/src/trust.zig).
mkdir -p "$WORKDIR/usr/share/tars" "$WORKDIR/usr/local/share/ca-certificates"
cp "$WORKDIR/etc/ssl/certs/ca-certificates.crt" "$WORKDIR/usr/share/tars/ca-certificates.crt"
cp trust/update-ca-certificates "$WORKDIR/usr/bin/update-ca-certificates"
chmod 0755 "$WORKDIR/usr/bin/update-ca-certificates"

# UT-M3 결정 8. git은 전역 설정을 $HOME/.gitconfig에서 읽고 게스트의 HOME은
# /다. 그런데 /는 tmpfs라 재부팅하면 사라진다 — 영속하는 것은 설정
# 디스크를 마운트하는 /config 하나뿐이고 그것은 읽기·쓰기다
# (init/src/main.zig가 MS_RDONLY 없이 마운트한다).
#
# 그래서 링크 하나로 잇는다. GIT_CONFIG_GLOBAL 환경변수를 쓰는 쪽은
# "그 변수를 어디서 넣을까"(PID 1인지 terminal인지)를 또 정해야 하고,
# 그것은 결정 1이 PATH에 대해 이미 치른 비용을 한 번 더 치르는 일이다.
# 새 코드 경로가 없다.
#
# 상대 경로인 이유는 /bin/sh와 같다 — 이 트리를 다른 자리에 풀어도 안
# 끊어진다.
#
# 설정 디스크를 못 찾으면? /config는 initrd 안의 빈 디렉터리로 남고
# 링크는 거기를 가리킨다. git이 쓰면 tmpfs에 쓰이고 재부팅하면 사라진다 —
# 부팅을 막지 않는다는 것이 RM-M2가 라벨을 못 찾았을 때와 같은 모양이다.
ln -sf config/gitconfig "$WORKDIR/.gitconfig"

# SC-M0 결정 1. 위 .gitconfig과 글자 그대로 같은 문제에 같은 답이다 —
# 셸의 rc 파일도 $HOME에서 읽히고 게스트의 HOME은 / 이며 /는 tmpfs다.
# 영속하는 것은 /config 하나뿐이다.
#
# /config 안은 평평하다. fish만 홈에서 한 단 더 깊은 자리를 쓰는데
# ($XDG_CONFIG_HOME/fish/config.fish, 즉 /.config/fish/config.fish),
# 대상 이름을 fish.config로 두어 gitconfig·bashrc·zshrc와 같은 층에
# 세운다 — /config/fish/ 디렉터리를 만들면 그 디렉터리는 fish만 쓴다.
#
# 파일은 여기서 안 만든다. initrd에 넣으면 tmpfs에 생겨서 부팅마다
# 초기화되고, 그러면 링크가 가리키는 자리와 파일이 있는 자리가 갈린다.
# seed는 init이 /config를 마운트한 뒤에 깐다(SC-M1).
#
# 설정 디스크를 못 찾으면? .gitconfig과 같다 — 링크가 initrd 안의 빈
# /config를 가리키고 셸은 rc가 없는 채로 뜬다. 부팅을 안 막는다.
mkdir -p "$WORKDIR/.config/fish"
ln -sf ../../config/fish.config "$WORKDIR/.config/fish/config.fish"
ln -sf config/bashrc "$WORKDIR/.bashrc"
ln -sf config/zshrc "$WORKDIR/.zshrc"

# PE-M2. vim의 사용자 vimrc도 위 .gitconfig · rc 셋과 같은 문제에 같은 답이다 —
# vim은 $HOME/.vimrc를 읽고(vim --version의 `user vimrc file`) 게스트의 HOME은
# / 이며 /는 tmpfs다. 위 CU-M1 블록의 시스템 vimrc(/etc/vim/vimrc)는 initrd에서
# 와서 부팅마다 같고, 사람이 고쳐서 재부팅 뒤에도 남기는 자리는 이 링크가
# 가리키는 /config/vimrc다.
#
# 파일은 여기서 안 만든다. 주석뿐인 seed를 init이 /config를 마운트한 뒤에
# 깐다(init/src/config.zig의 VIMRC_SEED). 설정 디스크를 못 찾으면 링크가
# initrd 안의 빈 /config를 가리켜 댕글링이고, vim은 그것을 "사용자 vimrc
# 없음"으로 보고 지금처럼 stub defaults.vim을 읽는다(PE design 실측 6) —
# render 체인이 그 부팅이다. 부팅을 안 막는 것도 rc와 같다.
ln -sf config/vimrc "$WORKDIR/.vimrc"

# git init이 새 저장소에 복사하는 템플릿(hooks 샘플 13 · info/exclude ·
# description). 26,140바이트이고, 없으면 git init이 매번 경고를 찍는다 —
# `warning: templates not found in /usr/share/git-core/templates`. 저장소는
# 그래도 만들어지지만, 개발용이라고 부르는 기계가 git init마다 경고를 내는
# 것은 고장으로 보인다. btop 테마를 뺀 것과 판단이 다른 이유가 그것이다:
# 저쪽은 안 쓰는 것이고 이쪽은 git init이 매번 쓴다.
mkdir -p "$WORKDIR/usr/share/git-core"
cp -R "$SYSROOT/usr/share/git-core/templates" "$WORKDIR/usr/share/git-core/"

# passwd가 없으면 whoami가 이름 대신 "cannot find name for user ID 0"을
# 내고, git이 커밋 작성자를 유추하려다 실패한다. 한 줄이면 된다.
#
# 셸을 /bin/sh로 적는 것에 뜻이 있다 — 위의 링크와 같은 자리를 가리켜야
# 한다. 이 파일에서는 안 바뀌지만, 부팅 때 init이 root 줄의 셸 자리를
# tars.conf의 셸로 다시 쓴다(SV 결정 9) — ssh 세션의 셸이 그 자리에서 온다.
#
# SV-M2: sshd의 privilege separation 사용자와 그 그룹. 없으면 sshd가
# "Privilege separation user sshd does not exist"로 안 뜬다(SV-M0 실측 4).
# /usr/sbin/nologin은 게스트에 없지만 sshd는 그 자리를 실행하지 않는다.
#
# AU-M0: audio 그룹. alsa-lib의 기본 장치(dmix · dsnoop)가 공유 메모리를 그
# 그룹의 것으로 만들려고 이름을 찾는다. 없으면 `aplay x.wav`가 `The field ipc_gid
# must be a valid group (create group audio)`로 죽는다 — -D hw:0으로 장치를 직접
# 고르면 돌아서, 사람은 "가끔만 안 된다"로 겪는다(AU design 결정 3). 29는 Debian의
# 번호다. 우리는 root로 돌므로 구성원을 안 적는다.
#
# BT-M1: messagebus. dbus-daemon의 system.conf가 `<user>messagebus</user>`로 그 사용자로
# 내려앉는다 — 없으면 "Failed to start message bus: Could not get UID and GID for username
# messagebus"다. 101은 sshd(100) 다음 빈 번호이고 Debian은 동적으로 받는 사용자라 정해진
# 번호가 없다.
#
# HP-M1: tty(5). init이 devpts를 gid=5로 붙여서 pty마다 이 그룹이 붙는다 — 이름이 없으면
# `ls -l /dev/pts`가 숫자를 찍는다. 화면 셸이 사용자(uid 1000)로 뜨는 부팅은 init이 이 두
# 파일에 사용자 줄을 더하고 audio 줄에 구성원을 적는다(init/src/login.zig의 applyAccount).
# 그래서 여기는 사용자 없는 모양 그대로다.
cat > "$WORKDIR/etc/passwd" <<'EOF'
root:x:0:0:root:/:/bin/sh
sshd:x:100:65534::/run/sshd:/usr/sbin/nologin
messagebus:x:101:101::/nonexistent:/usr/sbin/nologin
EOF
#
# HP-M2: sudo(27). /etc/sudoers의 `%sudo` 줄이 이 그룹에 root 권한을 준다. 구성원은 audio처럼
# init이 부팅마다 적는다 — 이 줄이 없으면 init의 account.withGroup이 null을 돌려 사용자 줄을
# 안 쓴다(조용히 넘어가지 않는다).
#
# DY-M0: video(44). init이 /dev/dri의 노드를 이 그룹에 연다 — 화면 셸의 프로그램이 terminal이
# 양보한 화면을 잡는다(DY design 결정 7). 구성원은 audio · sudo와 같이 init이 적는다.
cat > "$WORKDIR/etc/group" <<'EOF'
root:x:0:
tty:x:5:
sudo:x:27:
audio:x:29:
video:x:44:
messagebus:x:101:
nogroup:x:65534:
EOF

# HP-M2. sudo(HP-M2 plan 확정 1 · 2 · 4). 본체와 libsudo_util은 guest_tools.sh의 루프가 넣었다.
#
#   sudoers.so       판단을 하는 plugin. 본체가 dlopen하므로 DT_NEEDED에 없다 — 이름으로
#                    넣는다. /etc/sudo.conf가 없으면 sudo는 /usr/libexec/sudo/sudoers.so를
#                    쓴다(libsudo_util의 기본값, HP-M2 Task 0에서 strings로 확인)
#   PAM 모듈 셋       libpam이 /etc/pam.d/sudo를 읽고 /usr/lib/x86_64-linux-gnu/security/에서
#                    dlopen한다(libpam의 컴파일 값). initrd의 /lib는 진짜 디렉터리라 그
#                    경로를 그대로 만든다
#   unix_chkpwd      pam_unix가 비밀번호를 확인하는 도우미(컴파일된 경로 /usr/sbin/unix_chkpwd).
#                    pam_unix 1.7은 real uid가 0이 아니면 — 사용자가 setuid sudo를 부른 경우 —
#                    euid가 0이어도 /etc/shadow를 직접 읽지 않고 이것을 부른다. 없으면 sudo가 맞는
#                    비밀번호에 "Sorry, try again"이다(HP-M2 첫 판, plan 확정 4가 틀렸던 자리).
#                    0755 root면 된다 — 부르는 쪽이 euid 0인 sudo뿐이라 Debian의 2755 root:shadow가
#                    필요 없다(/etc/shadow는 root 600). PATH 밖이지만 사람이 치는 명령이 아니다
#   4755             install_tool의 0755를 덮는다. cp가 setuid를 남기는지에 기대지 않는다.
#                    소유는 cpio를 만드는 컨테이너의 root다
#   /etc/sudoers     0440. sudo는 이 파일이 root 소유가 아니거나 남이 쓸 수 있으면 거절한다
#
# sudoers의 값: secure_path는 게스트 PATH(environ.zig의 PATH_ENTRY)와 같다. lecture는 표시
# 파일이 tmpfs라 부팅마다 다시 뜨므로 끈다. syslog 소켓이 없으므로 !syslog. !fqdn은 hostname이
# 커널 기본값 `(none)`이라 sudo마다 찍히던 `unable to resolve host (none)`을 없앤다(HP-M2 실측). LT-M0부터 init이
# 이름(`tars.conf`의 hostname=, 기본 tars)과 /etc/hosts의 127.0.1.1 줄을 쓰므로 이름이 풀리지만 이 줄은 그대로 둔다(해가 없다).
# timestamp는 15분(기본값, /run/sudo/ts — 재부팅이 지운다)이고 LT-M0부터 timestamp_type=global이다 — 기본(tty)은 화면의
# 패널마다 pty가 달라 패널마다 비밀번호를 다시 물었다. 한 번 확인하면 15분 동안 그 사용자의 모든 패널 · ssh 세션이
# 묻지 않는다. tty 단위 격리가 막는 것은 다른 tty에 앉은 다른 사람인데, 한 사람이 쓰는 이 기계에는 없다(LT design
# 결정 5). sudo -k는 모든 tty의 확인을 함께 지운다. pwfeedback은 비밀번호 칸에 글자마다 `*`를
# 찍는다 — tars-config · tars-install의 칸과 같은 모양이다(PW design 결정 9).
#
# /etc/shadow는 root 한 줄로 늘 있다. 사용자 있는 부팅은 init이 같은 첫 줄에 사용자를 더해 덮어쓰고
# (account.shadowFile), 없는 부팅(ISO)은 이것이 그대로다 — 없으면 pam_unix의 account 단계가 root를
# 못 찾아 root의 sudo가 `PAM account management error`로 실패한다(HP-M2 실측).
SUDO_LIBEXEC=/usr/libexec/sudo
PAM_DIR=/usr/lib/x86_64-linux-gnu/security
mkdir -p "${WORKDIR}${SUDO_LIBEXEC}" "${WORKDIR}${PAM_DIR}" "$WORKDIR/etc/pam.d" "$WORKDIR/usr/sbin"
for f in "${SUDO_LIBEXEC}/sudoers.so" "${PAM_DIR}/pam_unix.so" "${PAM_DIR}/pam_permit.so" "${PAM_DIR}/pam_deny.so" /usr/sbin/unix_chkpwd; do
  if [ ! -f "${SYSROOT}${f}" ]; then
    echo "make_initrd: ${f} not in the sysroot (rebuild the devcontainer)" >&2
    exit 1
  fi
  cp -L "${SYSROOT}${f}" "${WORKDIR}${f}"
  chmod 0644 "${WORKDIR}${f}"
  copy_lib_deps "${WORKDIR}${f}"
done
chmod 0755 "$WORKDIR/usr/sbin/unix_chkpwd"
chmod 4755 "$WORKDIR/usr/bin/sudo"

cat > "$WORKDIR/etc/sudoers" <<'EOF'
# TARS sudoers (HP-M2). Baked into the image; edits do not survive a reboot.
Defaults secure_path="/usr/local/bin:/usr/bin:/bin"
Defaults lecture=never
Defaults !syslog
Defaults !fqdn
Defaults pwfeedback
Defaults timestamp_type=global
root  ALL=(ALL:ALL) ALL
%sudo ALL=(ALL:ALL) ALL
EOF
chmod 0440 "$WORKDIR/etc/sudoers"

printf 'root:*:::::::\n' > "$WORKDIR/etc/shadow"
chmod 0600 "$WORKDIR/etc/shadow"

cat > "$WORKDIR/etc/pam.d/sudo" <<'EOF'
auth     required pam_unix.so
account  required pam_unix.so
session  required pam_permit.so
password required pam_deny.so
EOF
# 모르는 서비스 이름은 열리지 않는다.
cat > "$WORKDIR/etc/pam.d/other" <<'EOF'
auth     required pam_deny.so
account  required pam_deny.so
session  required pam_deny.so
password required pam_deny.so
EOF

# LB-M2. 이름 풀이(LB design 결정 5). 셋이 한 묶음이다.
#
#   /etc/hosts          localhost 한 이름. NSS를 안 거치는 resolver(정적 Go
#                       등)도 이 파일은 읽는다
#   /etc/nsswitch.conf  hosts만 적는다. 파일 → *.localhost → DNS 순서다.
#                       안 적은 데이터베이스(passwd 등)는 glibc가 files로 본다
#   libnss_myhostname   *.localhost를 127.0.0.1로 답하는 모듈
#
# 이 셋이 없을 때 localhost는 net=dhcp에서만, SLIRP 너머 호스트 DNS가 답해
# 줄 때만 풀렸다(LB-M0 실측 4). 파일은 passwd 옆이라 같은 heredoc이다.
cat > "$WORKDIR/etc/hosts" <<'EOF'
127.0.0.1 localhost
EOF
cat > "$WORKDIR/etc/nsswitch.conf" <<'EOF'
hosts: files myhostname dns
EOF

# glibc가 nsswitch.conf의 이름을 보고 실행 중에 dlopen하는 모듈이라 어느
# 바이너리의 DT_NEEDED에도 없다 — 이름으로 복사한다. 그 모듈의 의존은
# copy_lib_deps로 따라간다(zsh 모듈과 같은 이유다: 빠진 것이 부팅 뒤 dlopen
# 때가 아니라 여기서 드러나게). 지금 NEEDED는 libcap.so.2 · libc뿐이고 둘 다
# 이미 있다(LB-M0 실측 6).
if ! NSS_MYHOSTNAME="$(find_in_sysroot libnss_myhostname.so.2)"; then
  echo "make_initrd: libnss_myhostname.so.2 not in the sysroot (rebuild the devcontainer)" >&2
  exit 1
fi
cp "$NSS_MYHOSTNAME" "${WORKDIR}${LIB_DEST}/"
copy_lib_deps "${WORKDIR}${LIB_DEST}/libnss_myhostname.so.2"

# FW-M1. 방화벽 규칙 둘(FW design 결정 3 · 5). init의 firewall.zig가 tars.conf에
# firewall=on이 있을 때만 앞의 것을 nft -f로 올리고, 실패하면 뒤의 것을 올린다.
#
#   firewall.nft       기본 규칙 + /config/nftables.d/*.nft. 사람이 여는 포트가
#                      chain 안으로 include된다 — 파일 한 줄이 규칙 한 줄이다
#   firewall-base.nft  include가 없는 같은 규칙. 사람의 파일이 틀려서 앞의 것이
#                      실패했을 때 닫힌 채로 끝나게 한다. nft -f는 원자적이라
#                      실패하면 아무것도 안 바뀌고(FW-M0 실측 8), 부팅 첫 회에는
#                      "앞의 규칙"이 없으므로 이 파일이 없으면 열린 채다
#
# 표는 inet이 아니라 ip다. NF_TABLES_INET이 IPV6를 요구하고 우리 커널에는
# IPv6가 없다(design 확인 6 · 위험 6). include glob이 아무것도 못 찾아도 nft는
# 에러로 보지 않는다(실측 4) — /config가 안 붙은 부팅도 같은 파일을 올린다.
#
# 첫 두 줄(CE-M2)은 "우리 표만 비운다"다 — 있든 없든 만든 뒤 지우고 다시 짓는다(nft -f 하나가 통째로 원자적이다).
# 전에는 `flush ruleset`이었는데, 그것은 dockerd가 올린 표(ip docker-bridges)까지 지워 떠 있는 컨테이너의 망을 끊는다
# (reload로 firewall=on이 될 때 — 부팅 때는 방화벽이 먼저라 드러나지 않는다). 사람이 손수 올린 다른 표도 이제 남는다.
#
# forward 체인(CE-M2, 커밋 뒤의 보안 검토가 짚었다): docker 서비스가 ip_forward=1을 쓰면 이 기계는 NIC 사이로 패킷을 넘기는
# 라우터가 된다 — input만 닫아서는 `firewall=on`이 "들어오는 것은 닫혀 있다"가 아니게 된다. 그래서 넘기는 것도 닫고 셋만 받는다:
# 이미 맺어진 연결, Docker가 `-p`로 낸 포트(prerouting에서 DNAT된 것 — 사람이 `-p 0.0.0.0:…`이라 적은 것만 밖에서 닿는다),
# 컨테이너 bridge(docker0 · compose의 br-*)에서 나가는 것. nftables에서 한 base chain의 drop은 다른 표의 accept가 못 되돌리므로
# 컨테이너 쪽은 여기서 받아야 한다(Docker 문서 "firewall-nftables"). forward가 꺼진 기계(Docker 없음)에서는 이 체인에 올 것이 없다.
# `firewall=off`인 기계는 이 체인도 없다 — 그 기계에서 Docker를 켜면 넘기는 것도 열려 있다(안내에 적는다).
#
# 파일 안의 주석은 ASCII다. nft의 파서가 주석 안의 UTF-8을 어떻게 다루는지 잰
# 적이 없고, 이 파일이 안 읽히면 갈래 2 · 3으로 떨어진다.
mkdir -p "$WORKDIR/etc/tars"
cat > "$WORKDIR/etc/tars/firewall.nft" <<'EOF'
# TARS inbound firewall (FW design decision 3). Loaded by init when tars.conf
# says firewall=on. Do not edit this file; open ports in /config/nftables.d/.
table ip tars
delete table ip tars
table ip tars {
	chain input {
		type filter hook input priority filter; policy drop;
		iif "lo" accept
		ct state established,related accept
		ct state invalid drop
		include "/config/nftables.d/*.nft"
	}
	chain forward {
		type filter hook forward priority filter; policy drop;
		ct state established,related accept
		ct status dnat accept
		iifname "docker0" accept
		iifname "br-*" accept
	}
}
EOF
cat > "$WORKDIR/etc/tars/firewall-base.nft" <<'EOF'
# TARS inbound firewall without /config/nftables.d (FW design decision 5).
# init loads this only when firewall.nft failed, so the machine stays closed.
table ip tars
delete table ip tars
table ip tars {
	chain input {
		type filter hook input priority filter; policy drop;
		iif "lo" accept
		ct state established,related accept
		ct state invalid drop
	}
	chain forward {
		type filter hook forward priority filter; policy drop;
		ct state established,related accept
		ct status dnat accept
		iifname "docker0" accept
		iifname "br-*" accept
	}
}
EOF

# SV-M2. sshd의 자리 셋과 템플릿(SV design 결정 6).
#   /run/sshd                        privsep 디렉터리. 비어 있어야 한다(SV-M0 실측 4)
#   /etc/ssh/sshd_config             키는 /config/ssh에, 비밀번호는 없다
#   /etc/ssh/sshd_config.d/          init이 부팅 때 tars-env.conf를 쓴다(SV 결정 9)
#   /etc/tars/services/sshd          사람이 /config/services.d에 링크로 켠다
mkdir -p "$WORKDIR/run/sshd" "$WORKDIR/etc/ssh/sshd_config.d" "$WORKDIR/etc/tars/services"
chmod 755 "$WORKDIR/run/sshd"
cat > "$WORKDIR/etc/ssh/sshd_config" <<'EOF'
# TARS sshd (SV design decision 6). Do not edit; this file comes from the initrd.
# init writes sshd_config.d/tars-env.conf at boot so sessions get the console's env.
Include /etc/ssh/sshd_config.d/*.conf
HostKey /config/ssh/ssh_host_ed25519_key
AuthorizedKeysFile /config/ssh/authorized_keys
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
UsePAM no
EOF
cat > "$WORKDIR/etc/tars/services/sshd" <<'EOF'
#!/bin/sh
# TARS sshd service (SV design decision 6). Turn it on with
#   ln -s /etc/tars/services/sshd /config/services.d/sshd
# and put your public key in /config/ssh/authorized_keys. With firewall=on, also
# open port 22 in /config/nftables.d/ (for example: tcp dport 22 accept).
key=/config/ssh/ssh_host_ed25519_key
if [ ! -e "$key" ]; then
  mkdir -p /config/ssh && chmod 700 /config/ssh || exit 1
  ssh-keygen -q -t ed25519 -N '' -C 'tars host key' -f "$key" || exit 1
  echo "sshd: generated a host key in /config/ssh"
fi
echo "sshd: host key $(ssh-keygen -l -f "$key.pub")"
exec /usr/bin/sshd -D -e -f /etc/ssh/sshd_config
EOF
chmod 755 "$WORKDIR/etc/tars/services/sshd"

# /usr/share/fish/*는 fish 패키지가 아니라 fish-common(arch: all)이 준다.
mkdir -p "$WORKDIR/usr/share/fish"
cp -R "$SYSROOT/usr/share/fish/functions" "$WORKDIR/usr/share/fish/"
cp "$SYSROOT/usr/share/fish/config.fish" "$WORKDIR/usr/share/fish/"
cp "$SYSROOT/usr/share/fish/__fish_build_paths.fish" "$WORKDIR/usr/share/fish/"

# TS-M3 결정 8·10. 시간대 규칙 전체. tars.conf의 timezone=Asia/Seoul 같은
# 이름을 init이 TZ 환경변수로 넘기면 glibc가 이 트리에서 그 파일을 읽는다 —
# 로케일과 정확히 같은 종류의 항목이고, 없으면 date가 조용히 UTC를 찍는다.
#
# 통째로 넣는다. 도시 몇을 우리가 고르면 새 도시마다 다시 빌드해야 하고,
# 전체가 압축 171KB라 고를 이유가 없다(TS 확인 8 — dhcpcd 바이너리 하나의
# 절반이 안 된다). TZif 파일은 대부분이 0이라 잘 눌린다.
#
# cp -r은 링크를 링크로 복사한다. 이 트리의 링크 51개가 그대로 링크로
# 남아야 크기가 확인 8의 값이다. 그중 localtime -> /etc/localtime은 게스트에
# 대상이 없는 링크가 되는데, 아무도 그 이름을 안 연다 — glibc가 TZ 없이 보는
# /etc/localtime은 이 링크가 아니라 그 대상이고, 그것이 없으면 UTC다.
#
# sysroot에서 온다(결정 10). 컨테이너 자신의 /usr/share/zoneinfo와 바이트까지
# 같지만 게스트 파일의 출처를 하나로 유지한다.
mkdir -p "$WORKDIR/usr/share"
cp -R "$SYSROOT/usr/share/zoneinfo" "$WORKDIR/usr/share/"

# HI-M1: UTF-8 로케일. terminal이 LANG=C.UTF-8을 넘기므로 그 데이터가
# 게스트에 있어야 그 말이 참이 된다 — terminfo와 정확히 같은 종류의 항목이다.
#
# 없으면 셸의 `setlocale`이 실패하고 `mbrtowc`가 바이트를 하나씩 돌려준다.
# 그러면 fish가 우리가 보낸 한글 세 바이트를 한 글자가 아니라 세 글자로
# 들고, 바이트마다 폭을 세어(0x80~0x9F는 0칸, 0xA0 이상은 1칸) 커서를 두 칸짜리
# 글자의 가운데에 세운다. 증상은 "한글이 안 쳐진다"가 아니라 "앞 글자가
# 지워진다"이고, 그래서 원인에서 멀다.
#
# 404KB이고 그중 368KB가 LC_CTYPE이다. 카테고리 하나만 넣지 않는 이유는
# `setlocale(LC_ALL, ...)`이 카테고리마다 파일을 찾기 때문이다.
mkdir -p "$WORKDIR/usr/lib/locale"
cp -R "$SYSROOT/usr/lib/locale/C.utf8" "$WORKDIR/usr/lib/locale/"

# PM-M0: 이 기계의 이름표. os-release(5)는 프로그램이 "어느 배포판인가"를 묻는 표준 자리이고,
# Homebrew의 os.sh가 `source /etc/os-release`로 PRETTY_NAME을 읽어 `brew config`의 OS 줄과
# user agent에 쓴다. 없으면 brew를 칠 때마다 `/etc/os-release: No such file or directory`가 두 번
# 찍히고 uname -r(커널 버전)로 대신한다(PM-M0 셋째 판). ID_LIKE=debian은 안 적는다 — 유저랜드의
# .deb를 푼 것은 맞지만 apt도 dpkg 데이터베이스도 없어서, 그 말을 믿고 apt를 부르는 스크립트에게
# 거짓말이 된다. 버전은 init과 같은 자리(../VERSION, init/build.zig)에서 읽는다.
TARS_VERSION="$(tr -d ' \t\r\n' < ../VERSION)"
cat > "$WORKDIR/etc/os-release" <<EOF
NAME="TARS"
ID=tars
VERSION_ID=${TARS_VERSION}
PRETTY_NAME="TARS ${TARS_VERSION}"
EOF
chmod 0644 "$WORKDIR/etc/os-release"

# PM-M1: 시스템 rc 셋 — Homebrew가 설치돼 있으면 셸이 뜰 때 PATH에 넣는다(PM design 결정 5).
# install.sh의 "Next steps"는 사용자 rc에 shellenv를 넣으라고 하지만, 시스템 rc가 먼저 하면
# 사용자는 아무것도 안 고쳐도 새 패널부터 brew가 PATH에 있고, 이미 설치된 홈에도 갱신만으로 닿는다.
#
# 자리는 세 셸이 컴파일 때 정해 둔 것이다(sysroot에서 확인) — bash는 /etc/bash.bashrc(Debian
# 패치, 대화형 셸이 ~/.bashrc보다 먼저), zsh는 /etc/zsh/zshrc, fish는 sysconfdir의 conf.d.
# fish의 /usr/share/fish/vendor_conf.d가 아닌 이유: 그 자리는 패키지(fzf 등)의 것이고 이것은
# 배포판이 시스템으로서 두는 줄이라 bash · zsh와 같은 /etc 층에 둔다. shell_config=off면
# 셸이 이 파일까지 건너뛴다 — 사용자가 고른 것이라 그대로다.
#
# 셸 이름을 인자로 준다. 안 주면 shellenv가 `ps -p $PPID`로 짐작하고 그다음 $SHELL을 본다.
# 사용자가 안내대로 자기 rc에도 같은 줄을 넣으면 두 번 eval되는데, shellenv는 PATH가 이미
# prefix/bin:prefix/sbin으로 시작하면 아무것도 안 낸다(shellenv.sh 머리) — 둘째는 빈 출력이다.
# uid는 안 본다. root도 부은 도구를 쓸 수 있고, root의 `brew install`은 brew 스스로 거절한다.
#
# `[ -x ] && eval` 한 줄이 아니라 if인 이유: brew가 없을 때(모든 다른 체인) && 꼴은 rc의 마지막
# 상태를 1로 남겨 첫 프롬프트가 실패 표시를 그릴 수 있다. 이 파일은 아무것도 찍지 않는다 —
# seed rc의 규칙(config.zig rcSeed)과 같은 이유로, 화면 좌표로 판정하는 체인이 있다.
#
# TP-M4(plan 결정 E): bash · zsh는 맨 앞에서 /etc/tars/rc.d/*.sh를 읽는다. 개발 도구 층의 묶음이 홈에 까는 길(npm prefix ·
# GEM_HOME · cargo · go의 bin)을 거기 둔다 — 그 도구를 실은 묶음이 자기 환경도 싣는다. fish는 /etc/fish/conf.d/를 이름 순으로
# 읽으므로 묶음이 10-<묶음>.fish를 직접 둔다(homebrew.fish보다 앞). 묶음이 없으면 디렉터리가 없고 아무 일도 없다.
#
# MI-M1: 같은 파일 셋에 mise 줄을 더한다(MI design 결정 3, 사용자 2026-11-03). 사용자가 공식
# mise.run으로 깐 ~/.local/bin/mise가 있으면 `mise activate <셸>`을 부른다 — activate는 mise의
# 디렉터리(~/.local/bin)도 PATH에 넣으므로 이 한 줄이 mise와 node를 함께 세운다. brew 다음에
# 두는 이유: 둘 다 있으면 mise가 PATH의 앞을 잡아, 프로젝트가 고른 버전이 brew가 부은 같은
# 이름보다 먼저 불린다. 경로가 사용자마다 달라 $HOME은 셸이 펼친다(brew의 고정 prefix와 다른
# 점). fish는 conf.d의 새 파일 mise.fish이고, conf.d는 이름 순이라 homebrew.fish 다음이다.
#
# TP-M12: 같은 파일 셋 끝에 ~/.local/bin(XDG의 사용자 실행 파일 자리)을 PATH 맨 앞에 더한다 — 있을 때만, 이미 있으면
# 그대로. 공식 설치기가 실행 파일을 거기 두는 도구(claude · codex · pipx · uv)가 화면 셸에서 이름으로 서게 한다.
# mise가 있으면 activate가 이미 넣었으므로 아무 일도 없다. 없는 디렉터리는 안 넣는다 — root의 셸과 다른 체인의
# PATH는 그대로다(Debian ~/.profile의 같은 줄도 있을 때만 넣는다). 디렉터리를 처음 만든 셸은 새 셸부터 본다.
# fish는 conf.d의 user-bin.fish이고 이름 순이라 mise.fish 다음이다.
BREW_BIN=/home/linuxbrew/.linuxbrew/bin/brew
mkdir -p "$WORKDIR/etc/zsh" "$WORKDIR/etc/fish/conf.d"
cat > "$WORKDIR/etc/bash.bashrc" <<EOF
# TARS 시스템 rc(kernel/make_initrd.sh가 짓는다, 부팅마다 initrd에서 온다). Homebrew · mise가 있으면 PATH에 넣는다.
# 개발 도구 층의 묶음이 둔 조각(/etc/tars/rc.d/*.sh)을 먼저 읽는다 — 그래서 PATH의 앞은 mise → brew → 조각 순이다.
for f in /etc/tars/rc.d/*.sh; do
  if [ -r "\$f" ]; then . "\$f"; fi
done
if [ -x ${BREW_BIN} ]; then
  eval "\$(${BREW_BIN} shellenv bash)"
fi
if [ -x "\$HOME/.local/bin/mise" ]; then
  eval "\$("\$HOME/.local/bin/mise" activate bash)"
fi
if [ -d "\$HOME/.local/bin" ]; then
  case ":\$PATH:" in *":\$HOME/.local/bin:"*) ;; *) PATH="\$HOME/.local/bin:\$PATH" ;; esac
fi
EOF
cat > "$WORKDIR/etc/zsh/zshrc" <<EOF
# TARS 시스템 rc(kernel/make_initrd.sh가 짓는다, 부팅마다 initrd에서 온다). Homebrew · mise가 있으면 PATH에 넣는다.
# 묶음의 조각을 먼저 읽는다(bash와 같은 파일). (N)은 맞는 파일이 없을 때 zsh가 오류 없이 빈 목록을 주게 한다.
for f in /etc/tars/rc.d/*.sh(N); do
  . "\$f"
done
if [ -x ${BREW_BIN} ]; then
  eval "\$(${BREW_BIN} shellenv zsh)"
fi
if [ -x "\$HOME/.local/bin/mise" ]; then
  eval "\$("\$HOME/.local/bin/mise" activate zsh)"
fi
if [ -d "\$HOME/.local/bin" ]; then
  case ":\$PATH:" in *":\$HOME/.local/bin:"*) ;; *) PATH="\$HOME/.local/bin:\$PATH" ;; esac
fi
EOF
cat > "$WORKDIR/etc/fish/conf.d/homebrew.fish" <<EOF
# TARS 시스템 rc(kernel/make_initrd.sh가 짓는다, 부팅마다 initrd에서 온다). Homebrew가 있으면 PATH에 넣는다.
if test -x ${BREW_BIN}
    ${BREW_BIN} shellenv fish | source
end
EOF
cat > "$WORKDIR/etc/fish/conf.d/mise.fish" <<'EOF'
# TARS 시스템 rc(kernel/make_initrd.sh가 짓는다, 부팅마다 initrd에서 온다). mise가 있으면 켠다.
if test -x "$HOME/.local/bin/mise"
    "$HOME/.local/bin/mise" activate fish | source
end
EOF
cat > "$WORKDIR/etc/fish/conf.d/user-bin.fish" <<'EOF'
# TARS 시스템 rc(kernel/make_initrd.sh가 짓는다, 부팅마다 initrd에서 온다). ~/.local/bin이 있으면 PATH 맨 앞에 넣는다(TP-M12).
if test -d "$HOME/.local/bin"; and not contains -- "$HOME/.local/bin" $PATH
    set -gx PATH "$HOME/.local/bin" $PATH
end
EOF
chmod 0644 "$WORKDIR/etc/bash.bashrc" "$WORKDIR/etc/zsh/zshrc" "$WORKDIR/etc/fish/conf.d/homebrew.fish" \
  "$WORKDIR/etc/fish/conf.d/mise.fish" "$WORKDIR/etc/fish/conf.d/user-bin.fish"

# IP-M1: terminal이 PTY 셸의 TERM을 바꾸므로(design doc 결정 7) 그 terminfo가
# 게스트에 있어야 한다. 없으면 부팅은 계속되고 셸이 능력을 덜 쓸 뿐이다 —
# 조용한 실패라서 input/check.sh가 initrd 목록을 직접 확인한다.
#
# TR-M2에서 xterm-256color가 늘었다. TR-M0이 TERM을 xterm에서
# xterm-256color로 바꿨는데(TR design 결정 8) 이 줄은 따라오지 않아서, 게스트가
# 광고하는 이름의 terminfo가 실제로는 없는 상태로 두 milestone을 건너왔다.
# input/check.sh의 검사가 `*terminfo/x/xterm*` 글로브라 xterm 하나만으로도
# 통과했다 — 조용한 실패를 막으려고 만든 검사가 조용히 실패한 자리다.
#
# 옛 이름 xterm도 남긴다. 손으로 띄운 셸이 그 이름을 쓸 수 있고, 두 파일을
# 합쳐도 8KB다.
#
# 디렉터리를 통째로 복사하지 않는 이유는 그대로다. ncurses-base의
# /usr/share/terminfo에는 수백 개가 들어 있고 우리가 광고하는 이름은 하나다.
# 시리얼 콘솔 셸이 쓰는 `linux`는 넣지 않는다 — 그쪽은 terminfo 없이도 지금까지
# 잘 돌아왔고, 넣는 순간 "무엇이 왜 필요한가"가 흐려진다.
mkdir -p "$WORKDIR/usr/share/terminfo/x"
cp "$SYSROOT/usr/share/terminfo/x/xterm" "$WORKDIR/usr/share/terminfo/x/xterm"
cp "$SYSROOT/usr/share/terminfo/x/xterm-256color" \
  "$WORKDIR/usr/share/terminfo/x/xterm-256color"

# SV-M2 결정 8. ssh로 붙는 사람의 터미널이 보내는 이름들. 없으면 less가
# "terminal is not fully functional"을 찍고 RETURN을 기다린다(SV-M0 실측 7).
# ncurses-term 통째(1,802개 · 12MB)가 아니라 흔한 것만 고른다.
#
# xterm-ghostty · xterm-kitty는 Debian의 ncurses-term에 없다 — ghostty · kitty라는
# 이름으로만 있다. infocmp로 풀어 첫 줄에 이름을 더하고 tic으로 다시 굽는다
# (SV 실측 14). tic은 컨테이너(arm64)의 것이지만 terminfo는 형식이 정해진
# 바이트라 게스트에서 그대로 읽힌다.
TI_SRC="$SYSROOT/usr/share/terminfo"
for pair in ghostty:xterm-ghostty kitty:xterm-kitty; do
  base="${pair%%:*}" alias="${pair#*:}"
  infocmp -x -A "$TI_SRC" "$base" | sed "s/^${base}|/${alias}|${base}|/" > "$WORKDIR/ti.src"
  tic -x -o "$WORKDIR/usr/share/terminfo" "$WORKDIR/ti.src"
done
rm -f "$WORKDIR/ti.src"
for t in a/alacritty w/wezterm f/foot t/tmux-256color s/screen-256color; do
  mkdir -p "$WORKDIR/usr/share/terminfo/${t%%/*}"
  cp "$TI_SRC/$t" "$WORKDIR/usr/share/terminfo/$t"
done

# zsh는 바이너리 하나가 아니다. zle(줄 편집), complete, parameter 같은
# "내장처럼 보이는" 기능 대부분이 실행 중에 dlopen되는 .so 모듈이고, 그것을
# 찾을 자리(module_path)는 zsh 안에 컴파일 타임에 박혀 있다. 그래서 이 트리만은
# initrd 안에서도 sysroot와 같은 경로를 유지해야 한다 — 다른 라이브러리처럼
# /lib/x86_64-linux-gnu로 모으면 zsh가 영영 못 찾는다.
mkdir -p "$WORKDIR/usr/lib/x86_64-linux-gnu"
cp -R "$SYSROOT/usr/lib/x86_64-linux-gnu/zsh" "$WORKDIR/usr/lib/x86_64-linux-gnu/"

# 38개 중 둘만 sysroot에 없는 라이브러리를 요구한다(2026-08-14 실측):
# zsh/curses는 libncursesw.so.6, zsh/db/gdbm은 libgdbm.so.6. 둘 다 zmodload로
# 이름을 대고 부를 때만 열리는 선택적 모듈이라 우리 셸은 부를 일이 없다.
# 라이브러리 두 개를 게스트에 들이는 대신 모듈을 뺀다 — 남겨두면 아래
# copy_lib_deps가 그 SONAME을 찍고 즉시 죽는다(그게 정상 동작이다).
rm -f  "$WORKDIR/usr/lib/x86_64-linux-gnu/zsh/"*/zsh/curses.so
rm -rf "$WORKDIR/usr/lib/x86_64-linux-gnu/zsh/"*/zsh/db

# 모듈도 각자 동적 의존을 갖는다. 바이너리에만 copy_lib_deps를 돌리면 빠진
# 라이브러리가 부팅 후 dlopen 시점에야 드러나고, 그 실패는 로그에서
# 알아보기 어렵다. 여기서 돌려야 make_initrd.sh가 SONAME을 찍고 즉시 죽는다.
while IFS= read -r mod; do
  copy_lib_deps "$mod"
done < <(find "$WORKDIR/usr/lib/x86_64-linux-gnu/zsh" -name '*.so')

# DR-M1. 게이트에서만 켜는 render verify 모드의 표식. terminal이 부팅에 이 파일이 열리는지
# 보고(main.zig의 `openVerify`), 있으면 프레임마다 같은 프레임을 그림자 버퍼에 한 번 더 그려
# 실제 fb와 비교한 줄(`terminal: verify> …`)을 찍는다. 변수는 루트 check.sh가 prebuild 앞에서
# export하고 Makefile의 check 타깃이 체인 앞에 둔다. `make iso` · probe/run.sh에는 없다 —
# 배포 ISO와 측정은 이 파일이 없어 꺼진 채다. 파일 하나인 이유는 체인 스물둘이 저마다
# -append를 가져 cmdline으로는 스물두 군데이고, initrd를 묶는 자리는 여기 하나이기 때문이다.
if [ -n "${TARS_RENDER_VERIFY:-}" ]; then
  : > "$WORKDIR/etc/tars/render-verify"
  echo "render verify marker on (TARS_RENDER_VERIFY)"
fi

# /usr/share/zsh(zsh-common)는 넣지 않는다. fish가 fish-common을 필요로
# 했던 것과 같은 구조이긴 한데 크기가 다르다 — 17MB이고 대부분이 완성
# 함수(Completion)다. zsh는 이 트리가 없어도 조용히 시작한다: 여기 있는 것은
# 전부 fpath에서 autoload되는 함수이고, ~/.zshrc가 없는 우리 게스트에서는
# compinit도 promptinit도 불리지 않는다. 필요해지면 아래 한 줄을 살린다
# (패키지는 이미 sysroot에 구워져 있으므로 네트워크 없이 켤 수 있다).
#
#   cp -r "$SYSROOT/usr/share/zsh" "$WORKDIR/usr/share/"

# gzip으로 압축해 둔다. 커널은 initramfs의 magic을 보고 알아서 푼다
# (CONFIG_RD_GZIP=y). 파일명은 initrd.cpio 그대로 유지한다 — limine.conf와
# 두 check 스크립트가 이 이름을 참조하기 때문이다. 압축이 필요한 이유는 BF
# 체인인데, limine이 BIOS INT13h로 ISO에서 읽는 경로가 에뮬레이션에서
# 극단적으로 느려 53MB(TF-M2 시절 측정)에서는 부팅조차 못 했다. 그 뒤 init이
# Rust에서 Zig 디버그 빌드(11.6MB)로 바뀌고 CP-M2가 셸 셋을 담으면서 지금은
# 73.0MB → gzip 16.8MB다(2026-08-23 폰트를 unifont로 바꾼 뒤 실측. Hanme일
# 때는 67.6MB → 15.5MB였고, 늘어난 1.2MB가 폰트 몫이다). 갱신할 때는 cpio가
# 찍는 blocks 수(×512B)와 `ls -l initrd.cpio`를 함께 본다.
# GL-M1: -9가 아니라 -6이다. 이 줄이 make_initrd.sh 9초의 거의 전부였고
# (cpio로 묶는 것은 154ms다), -9는 -6보다 224,663바이트(1.3%) 작아지자고
# 6.7초를 더 쓴다(16,835,576 대 17,060,239, 8,729ms 대 2,020ms). 루트 게이트는
# 그 6.7초를 24회 치른다.
#
# 크기를 늘려도 되는 근거는 실측이다 — ZM-M1에서 initrd가 11.8MB에서 14MB로
# 19% 늘었는데 BF 부팅 시간이 34/33/33초로 변하지 않았다
# (docs/decisions/project_gate_chain_composition.md). 1.3%는 그 영향권 밖이다.
# 53MB에서 부팅조차 못 했던 것은 선형적인 느려짐이 아니라 다른 종류의 벽이었다.
(cd "$WORKDIR" && find . | cpio -o -H newc) | gzip -6 > "$OUT"

# WL-M1. 무선 firmware를 뒤에 이어 붙인다. 커널은 이어 붙인 cpio를 차례로
# 풀어 한 트리로 합친다(WL design 실측 9). 따로 두는 이유는 압축이다 — 38MB를
# 체인마다 다시 gzip하면 게이트 한 판에 1분 가까이 든다(GL-M1이 -9를 -6으로
# 내린 것과 같은 계산). vendor_firmware.sh가 목록이 바뀔 때만 다시 만든다.
#
# ⚠ `gzip -dc initrd.cpio | cpio -it`는 첫 archive의 끝 표시에서 멈춘다 —
# firmware는 그 목록에 안 나온다. tools/check.sh가 꼬리를 따로 대조한다.
cat src/firmware/firmware.cpio.gz >> "$OUT"

# GP-M1. 예전에는 위 두 줄이 initrd.cpio를 제자리에서 자르고 다시 썼다. 그러면 그 파일을
# 읽던 쪽(QEMU의 -initrd · 체인의 `gzip -dc | cpio -it` · make_iso.sh의 cp)이 중간부터
# 새 내용이나 빈 파일을 읽는다. 체인이 동시에 돌면 실제로 겹친다. rename은 경로가
# 가리키는 inode만 바꾸므로 이미 연 쪽은 옛 파일을 끝까지 온전히 읽는다(tools 검사 1d).
# mktemp가 0600으로 만들므로 예전 `>`와 같은 0644로 맞춘다.
chmod 644 "$OUT"
mv -f "$OUT" "$INITRD_OUT"
