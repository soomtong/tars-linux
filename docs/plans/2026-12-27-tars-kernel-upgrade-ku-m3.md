# KU-M3 — 커널 6.18.67 → 6.18.71

Goal: 같은 longterm 줄기의 최신 패치 6.18.71로 올린다. KU-M2와 같은 길이다 — tarball sha256, `olddefconfig` diff, 이름 표 대조,
루트 게이트로 닫는다. 사용자 "go ahead with the small patch bumps, include kernel. whole rebuild is ok"(2026-12-27) — 같은 회차에
도구 패치 열아홉(TU-M3)과 cyber 0.5.17을 함께 올리고 루트 게이트 한 번으로 본다.

## 착수 전에 확정한 것

2026-12-27, HEAD `a8e0ca2`. 소스 비교는 컨테이너의 파일시스템에서 했다(macOS는 대소문자만 다른 커널 파일을 겹친다).

1. sha256. `cdn.kernel.org/pub/linux/kernel/v6.x/sha256sums.asc`의 `linux-6.18.71.tar.xz`는
   `d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536`, 받은 파일과 같다. 같은 목록의 6.18.67 값이 `build.sh`의
   값과 같다 — 같은 출처다.
2. `.config`. 커밋된 파일이 6.18.67의 `olddefconfig` 고정점이다(바이트로 같다). 6.18.71에 대고 돌리면(`ARCH=x86_64
   CROSS_COMPILE=x86_64-linux-gnu-`) 차이는 3줄 머리의 버전 글자 하나다 — 새 옵션도 사라진 옵션도 없다.
3. iwlwifi `*_UCODE_API_MAX` 스물네 줄이 같다. `drivers` · `sound`의 `MODULE_FIRMWARE` 2,341개가 같다. `btintel.h` · `btmtk.[ch]` ·
   `btusb.c`는 바이트로 같고, `btrtl.c`(drop_fw 경로의 `-ENOMEM` 반환 · `rc` → `ret`)와 `btintel.c`(features 읽기 실패 문구의
   자리)는 오류 경로만 바뀌었다. firmware 목록을 다시 고르지 않는다.
4. 화면 경로. `virtgpu_plane.c` · `drm_damage_helper.c` · `drm_format_helper.c` · `sysfb/simpledrm.c`와 `uapi/linux/loop.h`가 바이트로
   같다. KU-M2 확정 6의 simpledrm 크기 검사는 그대로다.
5. 바뀐 파일 1,565개(`drivers/gpu` 184 · `drivers/net` 158 · `drivers/usb` 76). i5-10600 실기에 닿는 자리는 `r8169_main.c` ·
   `igc_main.c` 각 1, i915 14(display 7 · gem 2 · gt 2 · perf · pmu · pxp, DMC 0), `ahci.c` · `libata-core.c`, iwlwifi 9(regulatory ·
   ACPI). 게이트는 QEMU라 실칩 드라이버를 못 본다 — 실기와 old 엔트리(6.18.67)의 몫이다.
6. 버전 글자의 자리는 KU-M2 확정 3과 같다: `kernel/build.sh` · `kernel/.config` · `kernel/guest_firmware.sh` · `Makefile` help ·
   `terminal/src/drm.zig` · `init/src/layers.zig`.

## Task

1. 위 여섯 자리(lead가 직접). `.config`는 손으로 치지 않고 컨테이너의 `olddefconfig` 결과를 복사한다. `make quick`.
2. `make gate`(TU-M3 · cyber와 함께). 판정 바깥: 로그 전체의 `Linux version` 글자, `] WARNING:` · `] BUG:` · `Oops` ·
   `Kernel panic` · `Call Trace`의 수.
3. 통과하면 `kernel/src/linux-6.18.67`을 지운다. ISO 둘을 다시 굽는다(`make iso-full`, GPU 판).
4. 닫기: design `Status:` · Milestone 줄, `completed.md`, `project_kernel_upgrade.md` · `MEMORY.md`, `HANDOFF.md`.

## 하지 않는 것

1. 7.x 이동 — carryover KU 절 그대로.
2. config 다듬기.

## 결과

2026-12-27.

1. Task 1. 여섯 파일 +8 −8, 지운 여덟 줄은 버전 글자와 그 글자가 든 주석이다. `make quick` PASS.
2. 게이트 1회차는 체인 전에 `dev-layers`에서 멈췄다 — node의 덧붙임 디렉터리 이름(TU-M3 확인 5). 이름을 고친 2회차가
   34/37, 51분 5초(prebuild 589초). 로그 `out/gate-logs/20261227-081509/`.
   - 로그 전체에 `Linux version 6.18.71`이 97번이고 다른 버전은 없다. `] BUG:` · `Oops` · `Kernel panic` · `Call Trace` ·
     `framebuffer size`는 0이다. `] WARNING:` 넷은 devtools 체인 안의 dockerd(`No swap limit support` · `No cpuset support`) — KU-M2와 같다.
   - 빨간 셋은 이 변경과 닿지 않는다. AU-M3는 carryover의 `speaker-test` underrun(`Write error: -32,Broken pipe`, 같은 lane 17)이 두 번째로
     난 것이다. TP-M1 · CR-M1(같은 lane 0)은 `kernel/initrd.cpio was rebuilt during the run (inode 243527 -> 309063)`인데, 호스트의
     `initrd.cpio` mtime 17:25:01이 `prebuild.out`의 mtime과 같다 — prebuild 뒤에 아무도 쓰지 않았고 컨테이너가 본 inode 번호만
     바뀌었다(Docker Desktop의 bind mount). 두 체인은 그 줄 전까지 판정을 다 통과했다. carryover에 둘 다 적었다.
   - 셋의 단독 재실행: audio 199초 · browser 424초 · devtools 1,264초(빌드 뒤 825초) 모두 PASS.
3. 크기. `bzImage` 12,223,488 → 12,235,776(+12,288). `initrd.cpio` 132,148,593(12-11 뒤의 다른 변경도 들었다). 한 벌 144,384,369.
4. `kernel/src/linux-6.18.67`(1.6G)을 지웠다.
