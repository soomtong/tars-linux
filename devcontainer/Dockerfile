# 이 파일의 sha256 앞 12자가 ghcr.io 태그다(devcontainer/image.sh). apt는 live 미러가 아니라 snapshot.debian.org의 한 시각에서
# 받는다(TU design 결정 9 — GI design 결정 4의 "세대 날짜"를 대신한다). 그 시각과 InRelease 셋은 아래 TARS_SNAPSHOT 줄과
# devlayer/snapshot 두 곳에 같게 적고(make quick 9단계가 대조한다), 옮기면 해시가 바뀌어 main의 다음 CI가 다시 굽고 올린다.
#
# 호스트(Apple Silicon)와 같은 arm64로 돈다. 예전에는
# `--platform=linux/amd64`가 붙어 있어서 컴파일러와 QEMU 바이너리 자체가
# Rosetta 에뮬레이션을 통과했고, 그 안에서 다시 x86_64 게스트를 TCG로
# 돌렸다(에뮬레이터의 에뮬레이션). 게스트용 x86_64 산출물은 이제 전부
# 크로스 컴파일이거나 amd64 패키지에서 조달한다 — ZM-M3.
# 날짜가 박힌 slim을 digest로 박는다. 날짜는 아래 시각보다 앞이어야 한다 — upgrade는 판을 올릴 뿐 내리지 못한다.
FROM debian:trixie-20261123-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0

# 저장소를 한 시각으로 바꾼다(devlayer/harvest.sh와 같은 일). slim의 live 목록은 지운다 — 남으면 두 시각이 섞인다. 서명은 slim의
# debian-archive-keyring이 검증하고, security · updates의 Release는 약 1주로 만료되므로 check-valid-until=no. 받은 InRelease 셋을
# 아래 세 줄(devlayer/snapshot과 같은 꼴)과 대조한 뒤 slim에 깔린 것을 그 시각의 판으로 올린다. 뒤의 apt-get update는 모두 이 목록이다.
# 시각은 둥근 값이 아니라 저장소에 실제로 있는 스냅숏의 시각(여기서는 debian의 14:43:13Z)으로 적는다. snapshot은 들여오기가 늦어, 아직 안
# 들어온 구간의 둥근 시각은 나중에 들어온 스냅숏으로 다시 풀린다 — 20261209T000000Z가 security 14:08Z에서 23:26Z로 옮겨 갔다(2026-12-27).
ENV TARS_SNAPSHOT=20261208T144313Z
RUN rm -f /etc/apt/sources.list.d/debian.sources /etc/apt/sources.list \
    && echo 'Acquire::Retries "5";' >/etc/apt/apt.conf.d/80-tars-retries \
    && for s in debian/trixie debian/trixie-updates debian-security/trixie-security; do \
         echo "deb [check-valid-until=no] http://snapshot.debian.org/archive/${s%%/*}/${TARS_SNAPSHOT}/ ${s#*/} main"; \
       done >/etc/apt/sources.list.d/tars-snapshot.list \
    && apt-get update \
    && printf '%s\n' \
         "bfacad4ca61899ce20d4a0d439f29339f66541561b67506364efb88e27dee870  debian  trixie" \
         "dcc75aa9fb0e48097463b7613327314bef63fca52990a37021e821eaecd36b73  debian  trixie-updates" \
         "3a52f54f4ae41feb311c6a76d6df869c0c485d70b099cefd185925e6973b08a2  debian-security  trixie-security" \
       | while read -r sum archive suite; do \
           echo "${sum}  /var/lib/apt/lists/snapshot.debian.org_archive_${archive}_${TARS_SNAPSHOT}_dists_${suite}_InRelease"; \
         done | sha256sum -c - \
    && DEBIAN_FRONTEND=noninteractive apt-get -y upgrade

# RM-M0이 ovmf를 더한다. 게이트의 아홉 체인은 전부 QEMU의 기본 BIOS(SeaBIOS)로
# 부팅하는데, 실머신 노트북은 예외 없이 UEFI다. ovmf는 EDK II를 미리 빌드해 둔
# 펌웨어 이미지(/usr/share/OVMF/OVMF_CODE_4M.fd)라서 Architecture: all이다 —
# 컨테이너가 arm64인데도 x86_64 게스트용 펌웨어가 그대로 깔린다. 3.6MB다.
#
# UT-M1이 zstd를 더한다. 어떤 빌드 단계도 이것을 부르지 않는다 — 재는
# 도구다. UT-M0의 크기 스파이크가 압축기 셋 중 zstd 하나를 컨테이너에 없어서
# 못 쟀고(design 실측 15), UT-M2가 27MB를 더하면 그 질문이 다시 살아난다.
# 그때 재려고 이미지를 또 굽지 않으려고 지금 넣는다. 커널은 CONFIG_RD_ZSTD를
# 이미 켜 뒀으므로 카드는 커널 재설정 없이 손에 있다.
#
# SV-M2가 openssh-client를 더한다. service 체인이 게스트의 sshd에 붙는 ssh ·
# ssh-keyscan · ssh-keygen이다 — 게스트에 넣는 것(아래 층 11)과 별개로 컨테이너
# (arm64) 자신이 쓴다.
#
# KU-M0이 셋을 더한다. mtools는 install 체인이 QEMU가 꺼진 사이 디스크 이미지의
# p1(FAT32, 1MiB 자리)에 파일을 직접 넣고 지우는 데 쓴다(`-i img@@1M`) — ESP를
# 채워 갱신의 "자리 부족"을 진짜 FAT로 만들고, 끊긴 회전의 디스크 모양을 만든다.
# 게스트에는 mount가 없어서 그 일은 컨테이너 쪽이다. netcat-openbsd(nc)와
# iproute2(ss)는 그동안 "컨테이너에 없다"(measurements 41)를 perl로 우회해 온
# 소켓 실험 · 포트 점유 확인 도구다. 이미지를 다시 굽는 김에 함께 넣는다.
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        gcc-multilib-x86-64-linux-gnu \
        binutils \
        qemu-system-x86 \
        ovmf \
        git \
        ca-certificates \
        flex \
        bison \
        bc \
        libssl-dev \
        libelf-dev \
        curl \
        cpio \
        rsync \
        file \
        xorriso \
        imagemagick \
        xz-utils \
        unzip \
        e2fsprogs \
        zstd \
        openssh-client \
        mtools \
        netcat-openbsd \
        iproute2 \
    && rm -rf /var/lib/apt/lists/*

# initrd에 들어갈 x86_64 유저랜드. 컨테이너가 arm64라서 컨테이너 자신의
# /usr/bin/fish를 복사할 수 없다 — amd64 .deb를 받아 여기에 풀어두고
# kernel/make_initrd.sh가 이 디렉터리에서만 복사한다. 네트워크는 이미지
# 빌드 때 한 번만 쓴다: 게이트는 clean 재빌드를 6회 하므로 initrd 생성이
# 네트워크에 나가면 안 된다(느리고, 오프라인에서 죽고, 회차마다 패키지
# 버전이 달라질 수 있다).
#
# 목록은 옛 initrd에 실제로 들어 있던 .so 아홉 개에서 역산한 최소 집합이다.
# libpthread/librt/libutil은 fish가 아니라 terminal(Zig 산출물)이 요구하며
# 셋 다 libc6 소속이다. fish 4.0.2는 Rust로 작성돼 libstdc++가 필요 없다.
# fish-common은 architecture: all이라 :amd64를 붙이지 않는다 —
# /usr/share/fish/{functions,config.fish,__fish_build_paths.fish}가 여기 있다.
#
# CP-M2가 셋을 더한다. bash는 libtinfo6만 있으면 되고, zsh는 libtinfo6 +
# libcap2를 요구한다. zsh-common은 fish-common과 같은 구조로 arch: all이라
# :amd64를 붙이지 않는다 — /usr/share/zsh의 함수들이 거기 있다. apt-get
# download는 의존을 따라가지 않으므로 이 목록은 언제나 명시적이다.
#
# IP-M1이 ncurses-base를 더한다. terminal이 PTY 셸의 TERM을 xterm으로
# 바꾸므로(design doc 결정 7) 그 terminfo가 게스트에 있어야 진실이 된다 —
# /usr/share/terminfo/x/xterm이 이 패키지에 들어 있다. fish-common/zsh-common과
# 같이 architecture: all이라 :amd64를 붙이지 않는다.
#
# HI-M1이 libc-bin을 더한다. libc6에는 로케일 데이터가 없다 — Debian은
# 미리 컴파일된 /usr/lib/locale/C.utf8을 libc-bin에 담는다. 그것이 없으면
# 게스트에 UTF-8 로케일이 아예 없고, 셸의 `setlocale`이 실패해서 fish가
# 우리가 보낸 한글 세 바이트를 한 글자가 아니라 바이트 셋으로 읽는다.
# 증상은 "입력이 안 된다"가 아니라 명령줄의 앞 글자가 지워지는 것이다 —
# fish가 바이트마다 폭을 세어(0x80~0x9F는 0칸, 0xA0 이상은 1칸) 커서를
# 두 칸짜리 글자의 가운데에 세우고 거기에 다음 글자를 쓰기 때문이다.
# ncurses-base와 같은 종류의 항목이다: 우리가 게스트에게 한 말을 참으로
# 만들어 주는 데이터.
#
# UT-M1이 층 1(GNU 한 벌)을 더한다 — UT가 이 목록을 처음 넓히는 자리다.
# coreutils는 이미 있었고(UT-M0 전부터), 없던 것은 별도 패키지 여덟이다:
# grep · findutils(find·xargs) · sed · mawk(awk) · diffutils(diff·cmp) ·
# less · procps(ps·top) · util-linux(dmesg 하나 때문에 받는다).
#
# 라이브러리 넷이 따라온다. design 실측 3은 둘이라고 적었는데 그것이
# 불완전했다 — 바이너리의 DT_NEEDED만 보고 .so의 DT_NEEDED를 안 봤다.
#
#   libacl1     sed·cp·mv
#   libattr1    coreutils(cp·mv 계열). 실측 3에 없던 이름이다
#   libproc2-0  ps·top
#   libsystemd0 libproc2가 데려온다. 이것도 실측 3에 없었다
#
# libsystemd는 lzma·zstd·gcrypt를 dlopen으로만 열고 DT_NEEDED에는
# libcap·libm·libc뿐이다(libcap은 zsh가 이미 데려와 있다). 저널 압축을 쓸
# 때만 열리는 경로이고 ps/top은 저널을 안 본다 — 그래서 copy_lib_deps가
# 따라가는 사슬은 4.2MB가 아니라 1.38MB다.
#
# apt-get download가 의존을 안 따라가는 것이 여기서 값을 낸다. 라이브러리
# 넷을 손으로 안 적으면 make_initrd.sh가 그 SONAME을 찍고 즉시 죽는다 —
# 게스트가 부팅한 뒤 그 명령을 처음 칠 때가 아니라 빌드 때 드러난다.
#
# ── UT-M2: 층 2(모던 13개)와 라이브러리 열아홉 ──────────────────────────
#
# 도구 13에 딸려 오는 새 SONAME을 2026-09-11에 컨테이너 안에서 다시 쟀다.
# 바이너리의 DT_NEEDED만 보지 않고 .so의 DT_NEEDED까지 재귀로 봤다 —
# UT-M1이 libsystemd를 놓쳤던 자리이고(design 실측 22), M2는 라이브러리를
# 열아홉 더하므로 같은 누락의 값이 훨씬 비싸다.
#
#   libgit2 사슬 16   eza · bat 둘이 데려온다. design 실측 5는 15라고 적었고
#                     그 표에 libresolv.so.2가 없다 — libkrb5가 데려온다.
#                     libresolv는 libc6이 담고 있어 여기 안 적는다.
#   libncursesw6      htop · ncdu
#   libjq1 · libonig5 jq (libonig는 libjq가 데려온다)
#   libstdc++6        btop 하나뿐이다. btop을 빼는 사람은 이 줄도 뺀다
#
# libcrypto.so.3 하나가 6.5MB로 가장 크다. 네트워크가 없는 기계가 TLS·
# Kerberos·SSH 스택을 지는 것이고, 사용자가 그 대가를 알고 Debian 경로를
# 유지하기로 정했다(design 결정 3).
#
# 버전이 이름에 박힌 패키지가 넷이다(libgit2-1.9 · libssh2-1t64 ·
# libssl3t64 · libmbedtls21/libmbedx509-7/libmbedcrypto16). trixie가 올라가면
# apt가 "없는 패키지"라고 죽는다 — 그때는 `apt-cache search` 한 번으로 새
# 이름을 찾아 여기를 고치면 된다. 조용히 실패하지 않는다.
#
# ── UT-M3: 층 3(git · vim.tiny)과 라이브러리 0 ──────────────────────
#
# 줄 둘이 전부다. 착수 전에 M2와 똑같은 규칙으로(.so의 DT_NEEDED까지
# 재귀) closure를 쟀고 새 SONAME이 하나도 없었다.
#
#   git        libpcre2-8 · libz · libc      셋 다 이미 있다
#              (libz는 eza·bat의 libgit2 사슬이 데려와 있다)
#   vim.tiny   libm · libtinfo · libselinux · libacl   넷 다 이미 있다
#              (libacl은 sed가, libselinux는 fish가 데려왔다)
#   (CU-M1이 vim.basic으로 바꿨다. 아래 CU-M1 블록)
#
# design의 "층 3은 새 라이브러리가 없다"가 M1·M2에서는 두 번 다 틀렸고
# 여기서 처음 맞았다. 그래도 재고 나서 알았다는 것이 이 주석의 요지다 —
# 30초짜리 확인을 건너뛰면 맞는 날과 틀린 날이 구별되지 않는다.
#
# git 패키지의 나머지는 안 쓴다. /usr/lib/git-core의 168 항목 중
# 141이 심볼릭 링크이고 실체는 26이다(design 실측 7은 "하드링크"라고
# 적었는데 trixie에서는 심볼릭 링크다 — 결론은 같다). 실체 26 중 큰 것
# 일곱(약 16MB)이 design 결정 5가 뺀 네트워크 헬퍼이고, init·add·commit·
# log·diff·branch는 전부 git 바이너리 안의 builtin이라 그 트리가 통째로
# 없어도 돈다. .deb는 통째로 풀되 initrd에는 guest_tools.sh가 적은 둘만
# 들어간다 — 푸는 자리(sysroot)와 넣는 자리(initrd)가 다른 것이 이 구조의
# 값이다.
#
# ── NW-M2: 층 5(네트워크 넷)와 라이브러리 스물 ──────────────────────────
#
# 도구 넷을 더한다. 이 목록에서 도구 하나가 라이브러리를 데려오는 비율이
# 가장 극단적으로 갈리는 층이다.
#
#   dhcpcd-base          주소를 받는 것 전부. 새 라이브러리 0개
#   iproute2             ip. 사람이 주소를 눈으로 보는 도구. 새 라이브러리 셋
#   netcat-traditional   nc. 연결이 되는지 묻는 도구. 새 라이브러리 0개
#   curl                 밖으로 나가는 도구. 새 라이브러리 스물
#
# procps는 안 더한다 — 이미 있다(UT-M1이 ps·top 때문에 받았다). 층 5가
# 쓰는 pgrep·kill이 같은 패키지에서 오므로 그 둘이 공짜다.
#
# dhcpcd가 0개인 것이 이 milestone이 착수 전에 배운 것이다. apt는
# dhcpcd-base가 libssl3t64와 libudev1을 요구한다고 말하는데, 바이너리의
# DT_NEEDED에는 libcrypto.so.3과 libc.so.6 둘뿐이고 둘 다 이미 있다.
# libssl·libudev는 dlopen으로 열리는 udev 플러그인 몫이라 copy_lib_deps가
# 따라오지도 않는다. 패키지 의존과 바이너리 의존이 다르다는 것이고,
# 도구를 저울질할 때 보는 것은 apt-cache show의 Installed-Size가 아니라
# readelf -d의 DT_NEEDED다.
#
# curl 하나가 이 블록이 길어진 이유 전부다. 스물 중 열여덟이 TLS와 그
# 아래의 암호 사슬이고(gnutls → nettle·hogweed·gmp·tasn1·p11-kit·ffi ·
# idn2 → unistring · ldap → sasl2 · brotli · nghttp2·nghttp3 · rtmp · psl),
# 푼 것 기준 10,927,904바이트다. 사용자가 그 값을 알고 넣기로 정했다.
#
# ip의 셋은 libbpf·libelf·libmnl이다. libelf1t64는 컨테이너 쪽
# libelf-dev(커널 빌드가 쓴다)와 다른 물건이다 — 이쪽은 amd64 sysroot에
# 풀리는 런타임 라이브러리다. curl도 같은 자리에 이름이 둘이다: 위
# apt-get install의 curl은 컨테이너(arm64)가 zig를 받는 데 쓰는 것이고,
# 아래 curl:amd64는 게스트에 들어갈 x86_64 바이너리다.
#
# 이름에 버전이 박힌 것이 여섯이다(libcurl4t64 · libpsl5t64 ·
# libgnutls30t64 · libnettle8t64 · libhogweed6t64 · libelf1t64). UT-M2의
# 넷과 같은 성질이고, trixie가 올라가면 apt가 "없는 패키지"라고 죽는다.
# 조용히 실패하지 않는다.
#
# ── TS-M3: 층 6(시간대 데이터) ──────────────────────────────────────────
#
# tzdata 하나다. Architecture: all이라 `:amd64`를 안 붙인다 — fish-common ·
# zsh-common · ncurses-base와 같은 줄이다. 바이너리가 아니라 데이터라 새
# 라이브러리가 0개이고, 푼 것이 2.1MB · initrd에서 약 171KB다(TS 확인 8).
#
# 컨테이너 자신의 /usr/share/zoneinfo와 바이트까지 같은 파일들이다. 그래도
# sysroot를 거치게 하는 이유가 TS design 결정 10이다 — 게스트에 들어가는
# 파일의 출처가 하나여야 make_initrd.sh를 읽는 사람이 "이 파일은 어디서
# 왔나"를 한 자리에서 답한다.
#
# trixie는 옛 이름(US/Pacific · Japan 같은 것)을 tzdata-legacy로 갈라
# 두었다. 안 받는다 — 지역/도시 꼴의 이름이 전부 tzdata에 있다.
#
# ── DI-M0: 층 7(디스크를 만드는 도구 셋) ──────────────────────────────
#
# tars-install이 fork+execve로 부르는 셋이다(DI design 결정 3). trixie에서
# sfdisk는 util-linux가 아니라 fdisk 패키지에 있다.
#
#   fdisk        sfdisk. GPT를 쓴다. 라이브러리 여섯을 끈다(design 위험 7)
#   dosfstools   mkfs.vfat. libc뿐
#   e2fsprogs    mke2fs 하나만 싣는다. libext2fs·libe2p·libcom-err(이미 있다)
#
# 아래 라이브러리 일곱은 apt가 저 셋의 Depends·Pre-Depends로 적은 것에서
# 이미 sysroot에 있는 것(libcom-err2 · libncursesw6 · libtinfo6)과 mke2fs가
# 안 부르는 것(libss2 — debugfs의 것이다)을 뺀 것이다. libext2fs2t64 하나가
# libext2fs.so.2와 libe2p.so.2를 둘 다 싣는다 — trixie에 libe2p2라는
# 패키지는 없다. 실제로 initrd에 딸려 오는 수는 copy_lib_deps가 DT_NEEDED로
# 센 만큼이고 그 수는 guest_tools.sh 층 7 주석에 있다.
#
# libblkid1 · libmount1 · libsmartcols1 · libuuid1이 지금까지 없었다는 것이
# DI-M0이 착수 전에 배운 것이다 — util-linux:amd64는 dmesg 하나 때문에
# 통째로 받았고, 그 안의 blkid·lsblk는 바이너리만 풀려 있었지 부를
# 라이브러리가 없어서 게스트에서 돌 수 없는 상태였다.
#
# ── TD-M1: 층 8(시계를 길들이는 것) ──────────────────────────────────────
#
# chrony 하나에 라이브러리 넷이다(TD-M0 실측 1). chronyd가 부르는 것 중
# libgnutls · libnettle · libcap은 curl과 ip가 이미 데려왔고, 새로 드는 것은
#
#   libseccomp2   chronyd. 커널에 CONFIG_SECCOMP가 없어 필터는 안 켜지만
#                 (-F를 안 준다) 동적 링크가 이름을 요구한다
#   libedit2      chronyc. 사람이 drift를 보는 창이다(TD design 결정 9)
#   libbsd0       libedit가 부른다
#   libmd0        libbsd가 부른다
#
# 넷이 푼 것 기준 547,688바이트, initrd에서 gzip으로 약 424KB다(바이너리
# 둘 포함). 패키지에 딸려 오는 ifupdown · NetworkManager · dhclient · ppp용
# hook은 initrd에 안 넣는다 — guest_tools.sh는 바이너리 둘만 적는다.
#
# ── LB-M2: 층 9(이름 풀이) ──────────────────────────────────────────────
#
# libnss-myhostname 하나다(LB design 결정 5). glibc가 /etc/nsswitch.conf의
# `myhostname`을 보고 dlopen하는 NSS 모듈이고, `*.localhost`를 loopback으로
# 답한다(RFC 6761). 174,288바이트 · NEEDED는 libcap.so.2와 libc뿐이라 새
# 라이브러리가 0개다(LB-M0 실측 6). dlopen 대상이라 make_initrd.sh가 이름으로
# 복사한다 — 바이너리의 DT_NEEDED를 따라가는 copy_lib_deps에는 안 잡힌다.
#
# ── FW-M1: 층 10(방화벽) ───────────────────────────────────────────────
#
# nft와 그것이 끌고 오는 넷이다. 재귀 DT_NEEDED 열둘 중 여덟(libc · libedit ·
# libgmp · libmnl · libtinfo · libbsd · libmd · 로더)은 앞 층들에 이미 있어서
# 새것은 다섯, 1,386,600바이트다(FW-M0 실측 2). libxtables는 nft가 옛 iptables
# 확장을 해석하려고 링크할 뿐 우리 규칙은 안 쓰지만, NEEDED라 빼면 nft가 안 뜬다.
#
# ── SV-M2: 층 11(sshd) ───────────────────────────────────────────────
#
# sshd와 ssh-keygen, sshd가 연결마다 exec하는 sshd-session · sshd-auth(10.0부터 셋으로
# 갈렸다). 재귀 DT_NEEDED 스물하나 중 열넷은 앞 층들에 이미 있고(Kerberos 계열은 curl ·
# git이 들여놓았다) 새것은 일곱, 2,124,688바이트다. 그 74%가 libsqlite3이고
# sshd-session → libwtmpdb → sqlite로 온다(SV-M0 실측 1). ncurses-term은 게스트에
# 넣지 않는다 — make_initrd.sh가 거기서 terminfo 다섯을 골라 굽는다(SV 결정 8).
#
# ── WL-M2: 층 12(무선) ────────────────────────────────────────────────
#
# wpasupplicant(wpa_supplicant · wpa_cli · wpa_passphrase)와 iw. 재귀 DT_NEEDED에서
# 새것은 다섯, 합 1.1MB다(WL-M0 실측 4) — libnl-3 · libnl-genl-3 · libnl-route-3 ·
# libpcsclite1 · libdbus-1-3. dbus는 라이브러리만이다. libsystemd0 · libcap2 ·
# libreadline은 앞 층들이 이미 들여놓았다.
#
# hostapd와 busybox는 게이트 전용이다. initrd에 안 들어가고(guest_tools.sh에
# 없다) wifi 체인이 설정 디스크에 싣는다 — 게스트 안에서 AP와 DHCP 서버를
# 세우는 데 쓴다(WL design 결정 7). 둘 다 새 라이브러리가 없다(hostapd는
# wpa_supplicant의 부분집합, busybox는 libc · libresolv).
#
# ── CU-M1: 층 3의 편집기를 vim.basic으로 ──────────────────────────────
#
# vim-tiny를 vim으로 바꿨다. 이유는 커서 모양 하나다. vim-tiny는
# -cursorshape로 빌드돼 있어서 t_SI · t_SR · t_EI를 어떻게 설정해도 한
# 바이트도 안 보낸다(CU design 실측 2). 컴파일 시점의 기능이라 설정으로는
# 못 켠다. vim(바이너리 vim.basic)은 +cursorshape이다.
#
#   vim.tiny    1,761,704바이트   libm · libtinfo · libselinux · libacl · libc
#   vim.basic   3,921,984바이트   위 다섯 + libsodium.so.23 · libgpm.so.2
#
# 새 SONAME은 둘이고(libsodium 375,496 · libgpm 26,552바이트) 둘 다 libc만
# 부른다. 사슬이 더 안 늘어난다. 압축 전 합계로 initrd가 약 2.56MB 커진다.
#
# 패키지 vim의 Depends에 있는 vim-common · vim-runtime은 안 받는다. 위 UT-M1
# 주석대로 apt-get download는 의존을 안 따라가고, 게스트는 바이너리 하나로
# 돈다. 런타임이 없어서 생기는 문제(E1187)와 그것을 막는 stub defaults.vim은
# kernel/make_initrd.sh의 CU-M1 주석이 설명한다.
#
# ── TP-M12: 층 13에 clear · tput · reset(ncurses-bin) ─────────────────
#
# 사용자(2026-11-08): 화면 셸에 clear가 없었다. initrd 기준 C(셸의 일상 기본)다. 셋 다 libtinfo.so.6 ·
# libc.so.6만 부르고 둘 다 이미 initrd에 있다(fish가 데려왔다). /usr/bin/reset은 tset으로 가는
# 링크라 guest_tools.sh가 tset을 reset 이름으로 싣는다 — tset은 argv[0]이 reset이면 reset으로 돈다.
# tic · infocmp · toe · tabs는 sysroot에만 풀린다(terminfo를 만드는 도구 — 일상 기본이 아니다).
#
# ── GE-M0: 층 13(which) ───────────────────────────────────────────────
#
# debianutils는 which를 /usr/bin/which.debianutils라는 1,080바이트짜리 #! /bin/sh
# 스크립트로 담는다. /usr/bin/which는 postinst가 alternatives로 만드는 링크라서
# dpkg -x로 푼 여기에는 없다 — guest_tools.sh가 실체를 /usr/bin/which로 싣는다
# (mawk→awk와 같은 자리). 패키지의 나머지(run-parts · savelog · ischroot ·
# add-shell · remove-shell · update-shells · installkernel)는 sysroot에만 풀리고
# initrd에는 안 들어간다. 라이브러리는 0개다 — 스크립트다.
#
# ── AU-M0: 층 14(소리) ────────────────────────────────────────────────
#
# alsa-utils의 바이너리 넷(aplay · amixer · alsamixer · speaker-test)과 그것이
# 부르는 libasound, 그리고 libasound가 여는 설정 트리다. 넷 다 NEEDED가
# libasound.so.2 · libm · libc뿐이고, alsamixer만 ncurses의 form · menu ·
# panel을 더 부른다 — 셋 다 libncursesw6 안에 이미 있다(AU design 실측 5).
# 그래서 새 라이브러리는 libasound 하나다.
#
#   alsa-utils        바이너리. 나머지(alsactl · alsaloop · alsabat · aseq*
#                     · amidi 등)는 sysroot에만 풀린다
#   libasound2t64     libasound.so.2, 1,178,192바이트
#   libasound2-data   /usr/share/alsa(alsa.conf · cards · pcm). libasound가
#                     컴파일 타임에 박아 둔 경로라 없으면 aplay -l부터 죽는다.
#                     Architecture: all이라 :amd64를 안 붙인다
#
# alsa-utils의 Depends 중 libatopology · libfftw3 · libsamplerate는 안 받는다 —
# alsatplg · alsabat · alsaloop의 것이고 우리는 그 셋을 안 싣는다. kmod도
# 안 받는다(커널에 모듈이 없다).
#
# ── VD-M0: 층 15(TLS가 믿는 인증 기관) ─────────────────────────────────
#
# ca-certificates 하나다. 게스트의 curl은 NW-M2부터 TLS 라이브러리(libssl)를 링크해
# 왔지만 무엇을 믿을지(인증 기관 목록)가 initrd에 없었다 — libcurl이 컴파일 타임에
# 박아 둔 /etc/ssl/certs/ca-certificates.crt가 비어 있어서 https는 전부
# `curl: (77) error setting certificate file`로 죽었다(VD design 실측 1). Voice Dictation이
# Groq API(https)에 닿으려면 이것이 있어야 한다.
#
# Architecture: all이라 :amd64를 안 붙인다. 패키지에는 인증서가 한 장씩
# (/usr/share/ca-certificates/mozilla/*.crt) 들어 있고, 한 파일로 묶는 것은 postinst의
# update-ca-certificates다 — dpkg -x로 푼 여기에는 그 묶음이 없다(lessons 42와 같은 성질).
# 그래서 kernel/make_initrd.sh가 같은 일(전부 이어 붙이기)을 한다. 실행 파일이 아니라
# 데이터라 새 라이브러리는 0개다. 컨테이너 자신의 /etc/ssl/certs를 복사하지 않는 이유는
# tzdata와 같고(TS design 결정 10) 하나가 더 있다 — 그 묶음에는 OrbStack이 넣은 개발용
# 인증 기관 둘이 섞여 있다(VD design 실측 2).
#
# ── BT-M1: 층 16(Bluetooth) ────────────────────────────────────────────────
#
# 사용자가 2026-11-01에 골랐다(BT design). 커널의 BT 스택 위에 설 사용자 공간 — BlueZ와
# D-Bus 시스템 버스. 비용은 BT design 확인 4가 쟀다(project_measuring_tool_cost의 절차).
#
#   bluez                  bluetoothd(1,693,224) · bluetoothctl(584,632) · btmgmt(182,696) ·
#                          /etc/bluetooth/main.conf · input.conf · dbus 정책 bluetooth.conf
#   bluez-test-tools       btvirt(166,384, libc뿐) — 가상 HCI 컨트롤러. 게이트 전용이라
#                          initrd에 없고 bluetooth/check.sh의 설정 디스크가 가져간다(hostapd와 같다)
#   dbus-daemon            /usr/bin/dbus-daemon(248,408). dbus-broker는 systemd 런처가 필요하다
#   dbus-system-bus-common /usr/share/dbus-1/system.conf(arch: all, :amd64 없음)
#   dbus-bin               dbus-send(진단). 나머지 넷(dbus-monitor 등)은 sysroot에만 풀린다
#   라이브러리 여덟        libglib2.0-0t64(1,404,320) · libdw1t64(762,392) · libudev1(280,936) ·
#                          liblzma5(198,832) · libexpat1(186,528) · libapparmor1(84,728) ·
#                          libbz2-1.0(74,688) · libatomic1(30,848) — 합 3,023,272
#
# bluez의 Depends 중 kmod · udev · init-system-helpers · adduser는 안 받는다 — 모듈 없는
# 커널에 udev가 없고(터미널이 uevent를 직접 듣는다), 사용자 추가는 make_initrd.sh의
# passwd 블록이 한다. libsystemd0 · libselinux1 · libelf1t64 · zlib1g · libzstd1 · libpcre2-8-0은
# 위에서 이미 받았다.
#
# ── HP-M1: 층 17(계정) ─────────────────────────────────────────────────────
#
# whois는 mkpasswd 하나 때문에 받는다(HP design 위험 2, plan 확정 2). tars-install이
# `mkpasswd -m yescrypt -s`로 비밀번호를 stdin에서 받아 해시를 만든다 — init과 설치기는
# musl 정적이라 libcrypt를 직접 못 부른다. 의존(libcrypt1 · libidn2-0)은 위에서 이미
# 받았다. whois 바이너리 자체는 sysroot에만 풀리고 initrd에는 안 간다.
#
# ── HP-M2: 층 18(sudo) ─────────────────────────────────────────────────────
#
# sudo는 비밀번호의 첫 쓰임이다(HP design 결정 6, plan 확정 1 — doas는 Homebrew가 부르는
# `sudo -v` · `-l`이 없어 고르지 않았다). libpam-modules는 pam_unix · pam_permit · pam_deny
# 셋 때문에, libpam-modules-bin은 unix_chkpwd 하나 때문에 받는다(plan 확정 4 — pam_unix 1.7은
# real uid가 0이 아니면 euid가 0이어도 이 도우미로 비밀번호를 확인한다. 없으면 sudo가 맞는
# 비밀번호에 "Sorry, try again"이다, HP-M2 실측). 의존(libpam0g · libaudit1 · libselinux1 · libapparmor1 ·
# libssl3t64 · zlib1g · libcrypt1)은 위에서 이미 받았다. initrd에 싣는 것은 그 일부다 —
# make_initrd.sh의 sudo 절이 고른다.
#
# ── PM-M0: 층 19(Homebrew install.sh가 부르는 것) ───────────────────────────
#
# 공식 install.sh와 brew가 TARS에서 막히던 자리다(PM design 확인 2 · 3, 결정 3). tar · gzip은
# bottle과 portable-ruby(.tar.gz)를 푼다 — tar -z가 PATH에서 gzip을 부른다. 나머지 셋은
# git의 https 헬퍼(usr/lib/git-core/git-remote-http, git 패키지에 이미 있다)의 NEEDED
# libcurl-gnutls.so.4와 그 의존이다. 게스트의 curl은 OpenSSL 판(libcurl4t64)이고 Debian git은
# GnuTLS 판을 부른다. gnutls · nettle · hogweed · gmp · p11-kit · tasn1은 librtmp가 이미
# 끌어와 initrd에 있다(PM-M0 plan 착수 전 확인). chgrp · install · mktemp · ldd는 coreutils ·
# libc-bin에 이미 있어 받을 것이 없다 — guest_tools.sh의 목록에만 없었다.
ENV AMD64_SYSROOT=/usr/local/amd64-sysroot

RUN dpkg --add-architecture amd64 \
    && apt-get update \
    && mkdir -p /tmp/debs "$AMD64_SYSROOT" \
    && (cd /tmp/debs && apt-get download \
        fish:amd64 \
        fish-common \
         bash:amd64 \
        zsh:amd64 \
        zsh-common \
        ncurses-base \
        libtinfo6:amd64 \
        ncurses-bin:amd64 \
        libcap2:amd64 \
        coreutils:amd64 \
        debianutils:amd64 \
        grep:amd64 \
        findutils:amd64 \
        sed:amd64 \
        mawk:amd64 \
        diffutils:amd64 \
        less:amd64 \
        procps:amd64 \
        util-linux:amd64 \
        eza:amd64 \
        bat:amd64 \
        fd-find:amd64 \
        ripgrep:amd64 \
        sd:amd64 \
        htop:amd64 \
        btop:amd64 \
        tree:amd64 \
        duf:amd64 \
        ncdu:amd64 \
        jq:amd64 \
        hyperfine:amd64 \
        git:amd64 \
        vim:amd64 \
        zoxide:amd64 \
        fzf:amd64 \
        libgit2-1.9:amd64 \
        libgssapi-krb5-2:amd64 \
        libkrb5-3:amd64 \
        libk5crypto3:amd64 \
        libkrb5support0:amd64 \
        libcom-err2:amd64 \
        libkeyutils1:amd64 \
        libmbedtls21:amd64 \
        libmbedx509-7:amd64 \
        libmbedcrypto16:amd64 \
        libhttp-parser2.9:amd64 \
        libssh2-1t64:amd64 \
        libssl3t64:amd64 \
        libzstd1:amd64 \
        zlib1g:amd64 \
        libncursesw6:amd64 \
        libjq1:amd64 \
        libonig5:amd64 \
        libstdc++6:amd64 \
        libacl1:amd64 \
        libattr1:amd64 \
        libproc2-0:amd64 \
        libsystemd0:amd64 \
        libc6:amd64 \
        libc-bin:amd64 \
        libgcc-s1:amd64 \
        libpcre2-8-0:amd64 \
        libpcre2-32-0:amd64 \
        libselinux1:amd64 \
        libsodium23:amd64 \
        libgpm2:amd64 \
        dhcpcd-base:amd64 \
        iproute2:amd64 \
        netcat-traditional:amd64 \
        curl:amd64 \
        libcurl4t64:amd64 \
        libnghttp2-14:amd64 \
        libnghttp3-9:amd64 \
        libidn2-0:amd64 \
        libunistring5:amd64 \
        librtmp1:amd64 \
        libpsl5t64:amd64 \
        libgnutls30t64:amd64 \
        libp11-kit0:amd64 \
        libnettle8t64:amd64 \
        libhogweed6t64:amd64 \
        libgmp10:amd64 \
        libtasn1-6:amd64 \
        libffi8:amd64 \
        libldap2:amd64 \
        libsasl2-2:amd64 \
        libbrotli1:amd64 \
        libbpf1:amd64 \
        libelf1t64:amd64 \
        libmnl0:amd64 \
        fdisk:amd64 \
        dosfstools:amd64 \
        e2fsprogs:amd64 \
        libfdisk1:amd64 \
        libmount1:amd64 \
        libsmartcols1:amd64 \
        libblkid1:amd64 \
        libuuid1:amd64 \
        libreadline8t64:amd64 \
        libext2fs2t64:amd64 \
        chrony:amd64 \
        libseccomp2:amd64 \
        libedit2:amd64 \
        libbsd0:amd64 \
        libmd0:amd64 \
        libnss-myhostname:amd64 \
        nftables:amd64 \
        libnftables1:amd64 \
        libnftnl11:amd64 \
        libxtables12:amd64 \
        libjansson4:amd64 \
        openssh-server:amd64 \
        openssh-client:amd64 \
        libwtmpdb0:amd64 \
        libsqlite3-0:amd64 \
        libcap-ng0:amd64 \
        libwrap0:amd64 \
        libpam0g:amd64 \
        libaudit1:amd64 \
        libcrypt1:amd64 \
        wpasupplicant:amd64 \
        iw:amd64 \
        libnl-3-200:amd64 \
        libnl-genl-3-200:amd64 \
        libnl-route-3-200:amd64 \
        libpcsclite1:amd64 \
        libdbus-1-3:amd64 \
        alsa-utils:amd64 \
        libasound2t64:amd64 \
        libasound2-data \
        ca-certificates \
        hostapd:amd64 \
        busybox:amd64 \
        ncurses-term \
        tzdata \
        bluez:amd64 \
        bluez-test-tools:amd64 \
        dbus-daemon:amd64 \
        dbus-system-bus-common \
        dbus-bin:amd64 \
        libglib2.0-0t64:amd64 \
        libdw1t64:amd64 \
        libudev1:amd64 \
        liblzma5:amd64 \
        libexpat1:amd64 \
        libapparmor1:amd64 \
        libbz2-1.0:amd64 \
        libatomic1:amd64 \
        whois:amd64 \
        sudo:amd64 \
        libpam-modules:amd64 \
        libpam-modules-bin:amd64 \
        tar:amd64 \
        gzip:amd64 \
        libcurl3t64-gnutls:amd64 \
        libngtcp2-16:amd64 \
        libngtcp2-crypto-gnutls8:amd64) \
    && for deb in /tmp/debs/*.deb; do dpkg -x "$deb" "$AMD64_SYSROOT"; done \
    && rm -rf /tmp/debs /var/lib/apt/lists/*

ENV ZIG_VERSION=0.17.1 \
    PATH=/usr/local/zig:$PATH

# tarball의 sha256(VS-M0). ziglang.org/download/index.json의 aarch64-linux 행 shasum이다 — checks.yml의
# ZIG_SHA256은 같은 파일의 x86_64-linux 행이라 값이 다르다. ZIG_VERSION을 올릴 때 둘 다 고친다(ZU).
# ARG라 이미지의 환경에는 안 남는다.
ARG ZIG_SHA256=a1546d5646eb184437918d6635ca6b762a0e889eac09cef720ee7a1ed3fe7795

RUN curl -sSL -o /tmp/zig.tar.xz \
        "https://ziglang.org/download/${ZIG_VERSION}/zig-aarch64-linux-${ZIG_VERSION}.tar.xz" \
    && echo "${ZIG_SHA256}  /tmp/zig.tar.xz" | sha256sum -c - \
    && mkdir -p /usr/local/zig \
    && tar -xJf /tmp/zig.tar.xz -C /usr/local/zig --strip-components=1 \
    && rm /tmp/zig.tar.xz

# 층 20 · 공식 바이너리(TP, 2026-11-05). initrd에 Debian이 아닌 바이너리가 처음 들어온다 — 사용자가 "커널과 그 바닥은
# 보안 · 안정성 때문에 Debian에 기대되, 개별 유틸리티는 Debian에 기대지 않아도 된다"고 정했고, 그래서 UT design
# 결정 3(조달은 Debian .deb 하나)은 취소됐다. 고르는 기준은 docs/guides/initrd-criteria.md(기준 B — 개발 도구 층 없이 망을 진단).
#
#   lsoff   yutat23/lsoff. 듣는 TCP/UDP 포트 목록. initrd에 ss · netstat · lsof가 없다. Go 정적 바이너리, 7.2MB
#   doge    Dj-Codeman/doge(dog의 이어받은 판). DNS 질의. initrd에 dig · nslookup · host가 없다. musl static-pie, 7.1MB
#
# 둘 다 NEEDED가 없다 — make_initrd.sh의 copy_lib_deps가 따라갈 것이 없다. strip하지 않는다: 받은 바이트가 sha256 그대로
# 들어가야 무엇이 들어갔는지 이 줄로 말할 수 있다(doge는 strip하면 6.4MB, lsoff는 이미 벗겨져 있다). 버전을 올릴 때 URL과
# sha256을 함께 고친다. amd64 sysroot 안의 usr/local/upstream은 Debian 패키지가 쓰지 않는 자리라 dpkg -x와 겹치지 않는다.
ARG LSOFF_URL=https://github.com/yutat23/lsoff/releases/download/v0.1.5/lsoff-linux-amd64
ARG LSOFF_SHA256=f1fc6300703fdd08be355b9fc957ed6867827678abe6ebec9746be612cdb1e14
ARG DOGE_URL=https://github.com/Dj-Codeman/dog_community/releases/download/v0.2.9/doge-v0.2.9-x86_64-unknown-linux-musl.zip
ARG DOGE_SHA256=8ab388cf908c4be31d8f85bfa598d46e8a279103d0fc0ea029edab7712cd8fc1

RUN mkdir -p /tmp/upstream "$AMD64_SYSROOT/usr/local/upstream/bin" \
    && curl -fsSL --retry 4 --retry-all-errors -o /tmp/upstream/lsoff "$LSOFF_URL" \
    && echo "${LSOFF_SHA256}  /tmp/upstream/lsoff" | sha256sum -c - \
    && install -m 0755 /tmp/upstream/lsoff "$AMD64_SYSROOT/usr/local/upstream/bin/lsoff" \
    && curl -fsSL --retry 4 --retry-all-errors -o /tmp/upstream/doge.zip "$DOGE_URL" \
    && echo "${DOGE_SHA256}  /tmp/upstream/doge.zip" | sha256sum -c - \
    && unzip -q /tmp/upstream/doge.zip -d /tmp/upstream/doge \
    && install -m 0755 /tmp/upstream/doge/doge-v0.2.9-x86_64-unknown-linux-musl "$AMD64_SYSROOT/usr/local/upstream/bin/doge" \
    && rm -rf /tmp/upstream

# TP-M0 · 개발 도구 층을 굽는 도구(컨테이너 자신이 쓴다 — 게스트에는 안 들어간다). mksquashfs가 묶음을 굽고
# unsquashfs가 압축별 읽는 시간을 잰다(devlayer/build.sh). squashfs 이미지는 아키텍처를 타지 않아 arm64 판이 x86_64
# 게스트의 묶음을 그대로 굽는다. 앞 층의 캐시를 깨지 않으려고 맨 앞의 apt 줄이 아니라 여기 둔다.
# gpg(TP-M10 plan 덧붙임): devlayer/keys.sh가 vendor-repo 키의 지문 · 만료를 본다. 거두기 컨테이너에는 둘 수 없다 — 설치 전에
# 깐 것은 "설치 전"에 들어가 묶음에서 빠지므로 base의 gnupg가 사라진다.
RUN apt-get update && apt-get install -y --no-install-recommends squashfs-tools gpg \
    && rm -rf /var/lib/apt/lists/*

# 층 21 · ping(LT-M0). iputils-ping 하나다. 고른 근거는 docs/guides/initrd-criteria.md의 기준 B(설치 전 · 묶음 없는 부팅에서
# 망 연결을 본다) — curl은 ICMP를 못 한다. 맨 앞의 큰 apt 줄이 아니라 여기 둔 것은 위 squashfs-tools 줄과 같은 이유다 — 그 층의
# 캐시를 안 깬다.
#
#   ping   156,136바이트. NEEDED는 libcap.so.2 · libidn2.so.0 · libc.so.6이고 셋 다 이미 initrd에 있다(ps · curl이 데려왔다).
#          새 라이브러리는 0개다
#
# Debian은 ping을 setuid가 아니라 file capability(cap_net_raw)로 깐다. dpkg -x도 initrd(cpio)도 xattr을 안 실으므로 그
# capability는 게스트에 없다 — root가 아닌 사용자의 ping은 init이 부팅에 여는 net.ipv4.ping_group_range로 ICMP datagram
# 소켓을 쓴다(init/src/net.zig의 openPingToUsers, LT design 결정 1).
RUN apt-get update \
    && mkdir -p /tmp/debs \
    && (cd /tmp/debs && apt-get download iputils-ping:amd64) \
    && dpkg -x /tmp/debs/iputils-ping_*.deb "$AMD64_SYSROOT" \
    && rm -rf /tmp/debs /var/lib/apt/lists/*

# 층 22 · libwayland(WY-M0). terminal 안의 Wayland 서버(WY design 결정 1 · 2)와 게이트의 테스트 클라이언트
# tars-wl-test(결정 13)가 링크한다. 층 21과 같은 까닭으로 끝에 따로 둔다.
#
#   libwayland-server0  libwayland-server.so.0  93,800바이트 — terminal의 NEEDED(기준 A)
#   libwayland-client0  libwayland-client.so.0  77,192바이트 — tars-wl-test의 NEEDED(기준 A, 게이트가 부른다)
#   libwayland-dev      링크 때 쓰는 무버전 libwayland-{server,client}.so(위 둘을 가리키는 symlink)와 헤더.
#                       initrd에는 안 간다 — terminal/build.zig가 이 sysroot의 lib 디렉터리를 링크 경로로 준다
#
# NEEDED는 둘 다 libffi.so.8 · libc.so.6이고 libffi는 이미 initrd에 있다(위 libffi8, curl · gnutls 사슬) — 새 사슬이
# 아니다(WY design 확인 2). 판은 trixie의 1.23.1-3.
RUN apt-get update \
    && mkdir -p /tmp/debs \
    && (cd /tmp/debs && apt-get download libwayland-server0:amd64 libwayland-client0:amd64 libwayland-dev:amd64) \
    && for deb in /tmp/debs/*.deb; do dpkg -x "$deb" "$AMD64_SYSROOT"; done \
    && rm -rf /tmp/debs /var/lib/apt/lists/*

WORKDIR /workspace

# ghcr.io 패키지를 이 저장소에 연결한다(GI design 확인 6 — 저장소 페이지에 보이고 Actions 토큰이 올릴 수
# 있다). 끝에 두어 이 층만 다시 굽힌다.
LABEL org.opencontainers.image.source=https://github.com/soomtong/tars-linux
