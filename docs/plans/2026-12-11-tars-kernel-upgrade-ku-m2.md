# KU-M2 — 커널 6.18.60 → 6.18.67

Goal: 커널을 같은 longterm 줄기의 최신 패치 6.18.67로 올린다. KU-M1과 같은 길이다 — tarball sha256을 갈고, `.config`를
`olddefconfig`로 옮긴 diff를 읽고, 이미지 크기를 다시 재고, 루트 게이트 37/37로 닫는다. 실기 확인은 사용자 몫이다(i5-10600 · UHD 630
데스크톱이 다음 실기, 2026-12-10).

Architecture: 바뀌는 것은 `kernel/build.sh`의 두 값과 `kernel/.config`의 몇 줄, 그리고 버전을 적은 주석들뿐이다. 코드 경로는 그대로다.
판단의 무게는 KU-M1처럼 "패치 7번이 우리가 기대는 동작을 바꿨는가"를 소스에서 미리 읽는 쪽에 있다(아래 확정 2~7).

---

## 버전을 고른 이유

2026-12-11 kernel.org `releases.json`(12-06 갱신): mainline 7.4-rc6, stable 7.3.8, longterm 6.18.67 · 6.12.121 · 6.6.164 · 6.1.194.

carryover의 "7.4가 longterm으로 지정되면 옮긴다"는 아직 조건이 서지 않았다(7.4가 rc6). 사용자가 6.18.67을 골랐다(2026-12-11) —
그 사이 같은 줄기의 보안 · 버그 수정을 받는다. 7.4 이동은 그대로 carryover에 남는다(아래 "하지 않는 것" 1).

## 착수 전에 확정한 것

2026-12-11, HEAD `b38a7e9`. 소스 비교는 컨테이너 안에서 했다(macOS 파일시스템은 대소문자만 다른 커널 파일을 겹친다).

1. sha256. `cdn.kernel.org/pub/linux/kernel/v6.x/sha256sums.asc`에서 `linux-6.18.67.tar.xz`는
   `5101aecb9198c8153f6915b5f5186333b8e5f01b7f19ae465f39c14dc3a0a54c`. 받은 파일(155,533,868바이트)의 `shasum -a 256`이 같다. 같은
   파일의 6.18.60 값이 `build.sh`에 박힌 값과 같다 — 같은 출처다. `KERNEL_MAJOR="6.x"`는 그대로다.
2. `.config` diff. 함정 하나 — 개발 컨테이너는 arm64라 `ARCH`를 안 주면 `olddefconfig`가 arm64 config를 만든다(머리 줄이
   `Linux/arm64`). `build.sh`의 `MAKE_ARGS`처럼 `ARCH=x86_64 CROSS_COMPILE=x86_64-linux-gnu-`를 준다. 그러면:
   - 커밋된 `kernel/.config`는 6.18.60 소스의 `olddefconfig` 고정점이다(바이트로 같다).
   - 6.18.67 소스에 대고 돌리면 차이는 넷이다.
     - 3줄 머리 `# Linux/x86_64 6.18.67 Kernel Configuration`.
     - `# CONFIG_KEXEC_HANDOVER is not set`가 새 메뉴 "Live Update and Kexec HandOver" 안으로 옮겨 갔다(값은 그대로 꺼짐).
     - `CONFIG_ARCH_HAS_EXECMEM_ROX=y`. prompt 없는 bool이고 `arch/x86/Kconfig`가 `X86_64 && (STRICT_MODULE_RWX ||
       STRICT_KERNEL_RWX)`일 때 select한다 — 사람이 고르는 옵션이 아니다. 모듈 · BPF의 실행 코드를 읽기 전용 실행 캐시에서 받는
       표지다. 우리 커널은 모듈을 거의 쓰지 않는다(`=y` 위주).
     - `# CONFIG_SATA_INIC162X is not set` 줄이 사라졌다. 6.18.67에서 `drivers/ata/sata_inic162x.c`가 지워졌다. 꺼 두었던 것이다.
   KU-M1처럼 `olddefconfig`의 결과를 그대로 커밋한다.
3. 다른 자리의 버전 글자. 지금 상태를 말하는 곳은 `kernel/build.sh` 6줄, `kernel/.config` 3줄, `kernel/guest_firmware.sh` 52~55줄,
   `Makefile` 100줄(help), `terminal/src/drm.zig` 124줄, `init/src/layers.zig` 237줄(loop.h — 두 버전이 바이트로 같다)이다.
   `HANDOFF.md`의 옛 절 · `completed.md` · `project_kernel_upgrade.md`의 숫자 · plan · spec은 그때의 기록이라 고치지 않는다.
4. iwlwifi. `drivers/net/wireless/intel/iwlwifi`의 `*_UCODE_API_MAX` 스물네 줄을 정렬해서 비교하면 같다. iwlwifi 파일 17개가 바뀌었지만
   요청하는 번호가 그대로이므로 목록을 다시 고르지 않는다.
5. 요청하는 firmware 이름. `drivers` · `sound`의 `MODULE_FIRMWARE`를 모아 정렬해 비교하면 같다(KU-M1 때는 넷이 늘었다).
   - Bluetooth(BT-M1 이후 우리 `.config`에 켜져 있다). `btrtl.c` · `btintel.h` · `btmtk.h`는 바이트로 같다 — Realtek 이름 표
     (`ic_id_table`)와 Intel 이름 규칙은 그대로다. `btintel.c`의 변화는 TLV 버전 파싱의 오류 전달과 firmware 버퍼 넘침 검사(헤더 · payload)다.
     `btmtk.c`는 firmware 레이아웃 검증과 `MTK_ISO_THRESHOLD` 264 → 342. `btqca.c`는 WCN3950 처리. 셋 다 이름이 아니라 받은 파일을
     다루는 자리다.
   - `btusb.c`의 장치 표에서 Realtek 셋이 빠졌다 — `0bda:a728`(8761BU, `BROKEN_EXT_SCAN`), `0b05:1bef` · `0b05:1d70`(ASUS 8761CU).
     `0bda`는 Realtek 벤더 전체 매치(`USB_VENDOR_AND_INTERFACE_INFO(0x0bda, 0xe0, 0x01, 0x01)`)가 받으므로 `BTUSB_REALTEK`은
     남고 quirk만 빠진다. ASUS 둘은 표에서 빠지면 일반 btusb로만 붙을 수 있다. 게이트는 `hci_vhci`라 이것을 못 본다 — 그 동글을 가진
     실기가 생기면 본다. `guest_firmware.sh`의 `rtl8761*` 파일은 btrtl이 여전히 요청하므로 그대로 둔다.
   - SOF intel: 6개 파일이 바뀌었지만 firmware · topology 이름을 다루는 줄은 바뀌지 않았다.
6. 화면 경로. `drm.zig`의 MAX_CLIPS 주석이 기대는 `virtio/virtgpu_plane.c` · `drm_damage_helper.c` · `drm_format_helper.c`는 두 버전이
   바이트로 같다. `sysfb/simpledrm.c`는 바뀌었다 — `height × stride`의 넘침 검사(`check_mul_overflow`, 페이지 정렬 뒤 0)와 그 크기가
   framebuffer 메모리 범위(`resource_size(mem)`)보다 크면 `-EINVAL`. 펌웨어가 준 framebuffer가 정상이면 경로는 같고, clip마다 blit하는
   자리는 그대로다. i5-10600 실기의 GOP framebuffer가 이 검사에 걸리면 화면이 안 뜬다 — 실기 첫 부팅에서 dmesg의
   `framebuffer size` 줄을 본다.
7. 바뀐 파일은 트리 전체에서 5,157개(패치 7번의 누적 — 많은 것은 `drivers/net` 372 · `tools/testing` 370 · `drivers/gpu` 324 ·
   `sound/soc` 198). 새 실기(i5-10600)에 닿는 자리는 `e1000e` · `igc` · i915 `intel_dmc.c`가 0개, `realtek` 1개다. 게이트는 virtio ·
   NVMe · USB · HDA · 입력을 QEMU로 보지만 실칩 드라이버는 못 본다 — 실기와 old 엔트리의 몫이다(KU-M0이 만든 슬롯이 이번에는 6.18.60을
   old로 들고 있게 된다).
8. 빌드 스탬프. 버전 글자가 `build.sh`에 있으므로 해시가 바뀌어 증분 빌드도 다시 make한다(KU-M1 확정 8에서 밟은 경로).
9. 옛 소스. `kernel/src/linux-6.18.60`은 게이트가 끝나면 지운다(`.gitignore`의 `kernel/src/`). 6.18.67 소스는 이미 `kernel/src/`에
   풀어 두었다 — `build.sh`는 디렉터리가 있으면 받지 않는다.
10. 지난 로그. 게이트의 `clean()`이 `out/`을 지운다(배운 것 5). 지난 회차와 dmesg를 비교하려면 게이트 전에 남은 로그를 옮겨야 하지만,
    지금 `out/gate-logs`에는 devtools 체인 하나(2026-12-10, `-cpu Skylake-Client`)만 있다. 그것을 scratch로 옮겨 두고 같은 체인끼리
    비교한다.

## Task 1: 버전 · sha256 · config (lead가 직접)

- `kernel/build.sh`: `KERNEL_VERSION="6.18.67"`, `KERNEL_SHA256`을 확정 1의 값으로.
- `kernel/.config`: 확정 2의 결과. 손으로 치지 않고 컨테이너의 `olddefconfig` 결과(`ARCH=x86_64`)를 복사한다.
- `kernel/guest_firmware.sh` 52~55줄: 6.18.67에서 API_MAX · MODULE_FIRMWARE · BT 이름 표를 대조해 그대로 둔 것을 더한다(KU-M2).
- `Makefile` 100줄 help의 버전.
- `terminal/src/drm.zig` 124줄: "6.18.60에서 같은 자리를 확인"에 6.18.67을 더한다(KU-M2). 주석만이다.
- `init/src/layers.zig` 237줄: loop.h의 버전 글자. 주석만이다.
- 확인: `git diff --stat`, 지운 줄과 더한 줄을 `git diff`로 읽는다. `make quick`.

## Task 2: 빌드와 크기

- `make iso`. 로그에 빌드 스탬프가 버전 변경을 보고 make를 부르는지, `warning:` 줄이 없는지.
- 크기: `bzImage` · `initrd.cpio`의 바이트. KU-M1의 한 벌 102,362,098바이트 이후 initrd는 BT firmware 등으로 커졌다 — 지난 값은
  지금 산출물(6.18.60, 2026-12-10의 `make iso-full` 빌드)에서 먼저 잰다. 두 벌이 1GiB ESP에 드는지, 256MiB 디스크의 문턱을 본다.
- 부팅 한 번: 로그에서 `Linux version 6.18.67`.

## Task 3: 루트 게이트

- `make gate`. 0.3.1의 회차가 39분 17초였다 — 약 40분으로 본다.
- 판정 바깥의 확인: 37/37, 로그 전체의 `Linux version` 버전 글자, `] WARNING:` · `] BUG:` · `Oops` · `Kernel panic` · `Call Trace`의 수.
  devtools 체인 로그는 확정 10의 사본과 비교한다.
- 통과하면 확정 9의 옛 소스를 지운다.

## Task 4: 닫기

- design `Status:` 줄과 Milestone 절에 KU-M2 한 줄.
- `docs/guides/completed.md` 표 끝에 한 행.
- `docs/decisions/project_kernel_upgrade.md`에 6.18.67과 배운 것(arm64 컨테이너의 `olddefconfig`) · `MEMORY.md` 줄.
- `HANDOFF.md`.
- 소개 페이지와 버전(0.3.2)을 낼지는 사용자에게 묻는다. 내면 `project_release.md`의 일곱 단계.

## 하지 않는 것

1. 7.x 이동. 7.4가 longterm으로 지정된 뒤 따로 연다(carryover KU 절 그대로).
2. config 다듬기. 새 옵션을 켜거나 끄지 않는다. i915 DMC firmware(`kbl_dmc_ver1_04.bin`)를 initrd에 넣는 일도 여기서 하지 않는다 —
   커널 버전과 상관없는 firmware 목록의 일이고, i5-10600 실기에서 경고를 본 뒤 정한다.
3. btusb에서 빠진 Realtek 장치 ID를 되살리기. upstream stable의 결정이고 우리 실기에 그 동글이 없다.

## 결과

2026-12-11.

1. Task 1. 바뀐 파일 여섯, +16 −10. 지운 열 줄은 버전 글자 넷 · `.config`의 옮겨 간 KEXEC 줄과 사라진 INIC162X 줄 · 주석 둘의 옛 줄이다.
   `make quick` PASS(45초).
2. Task 2. `make iso` 6분 50초, 빌드 스탬프가 버전 변경을 보고 make를 다시 불렀다(`bzImage is ready (#2)`), `warning:` 0줄.
   `sha256sum -c`의 `OK`는 로그에 없다 — 소스를 착수 전에 풀어 두어 `build.sh`가 받기를 건너뛰었다(해시는 확정 1에서 따로 대조).

   | | 6.18.60 | 6.18.67 | 차이 |
   | --- | --- | --- | --- |
   | `bzImage` | 12,190,720 | 12,223,488 | +32,768 |
   | `initrd.cpio` | 131,802,685 | 131,803,436 | +751 |
   | 한 벌 | 143,993,405 | 144,026,924 | +33,519 |

   두 벌 약 288MB는 첫 설치 뒤 1GiB ESP의 빈 자리(968,904,704바이트)에 든다. 256MiB로 깔린 옛 디스크의 문턱(한 벌 약 125MB)은
   이번 이전부터 넘어 있다(KU-M1의 한 벌 102MB 뒤로 BT firmware 등이 더해졌다) — 그런 디스크는 회전 전에 멈추고 `--wipe`로 다시 깐다.
   기본 ISO 148,275,200바이트.
3. 부팅 한 번. host QEMU를 직접 띄우고 PID로 껐다(KU-M1 결과 3의 함정을 피해). `Linux version 6.18.67`, simpledrm 초기화,
   `kms: connector 37 connected, mode 1280x800`.
4. Task 3. 루트 게이트 37/37 첫 판, 40분 49초. 로그 `out/gate-logs/20261210-170906/`(이름은 UTC), verify 합계 25,145줄.
   - 로그 전체에 `Linux version 6.18.67`이 98번이고 다른 버전은 없다.
   - `] BUG:` · `Oops` · `Kernel panic` · `Call Trace` · `framebuffer size`는 0이다. `] WARNING:` 넷은 devtools 체인 안의 dockerd
     (`No swap limit support` · `No cpuset support`, 부팅 2 · 3)이고 커널 줄이 아니다 — 2026-12-10의 devtools 회차(6.18.60)에도 같은
     넷이 있다.
   - 함정 하나 — `rg -o -h`의 `-h`는 ripgrep에서 help다(grep의 "파일 이름 숨김"이 아니다). `--no-filename`을 쓴다.
5. 확정 9대로 `kernel/src/linux-6.18.60`을 지웠다.
