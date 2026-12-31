# HANDOFF: 0.3.2 후보(도구 패치 열아홉 · cyber 0.5.17 · neovim 0.13 · 커널 6.18.71 · 코딩 글꼴 Monoplex) — 실기 점검 끝, 다음은 0.3.2 여부

## 2026-12-31 — 실기 점검 · LTS 기록 정리 · CA-M2 코딩 글꼴

- 사용자 실기(Intel 10th): 부팅 · 설치 정상. "winc · 브라우저의 끝이 Ctrl+Q"는 PC 키보드라서였다 — PC에서 Cmd는 `Alt`(desk 안내 첫 줄), Linux 앱(호환 창)은
  Cmd를 Ctrl로 받으므로 실제 `Ctrl+Q`도 앱 자신의 끝이 된다(WY 결정 45 · 54). 고칠 것 없음.
- 커널: 6.18.71이 6.18 longterm의 최신. 다음 LTS는 7.3(2026-12-22 지정, EOL 2028-10) — 7.4라던 옛 짐작을 문서에서 지웠다(`12a1398`, 사용자 요청).
  이동은 carryover KU 절(KU-M4, 0.3.2 뒤, 시점은 사용자).
- CA-M2(사용자 "add coding font for code editors like winc … monoplex NF3.4" → "둘 다, 기본은 Nerd"): browser 묶음에 Monoplex Nerd · Wide Nerd, hook `font`,
  `52-tars-monoplex.conf`로 monospace 첫 자리. browser 체인 단독 PASS 두 판(판정 14 · 판정 12 · 13의 maps), `make quick` PASS. plan
  `docs/plans/2026-12-31-tars-cpui-apps-ca-m2.md`. 루트 게이트는 0.3.2의 게이트가 겸한다(묶음 열다섯 다시 굽기).
- `out/`의 ISO 둘(tars-gpu · tars-full)은 글꼴 이전 소스다.

## 2026-12-28 — snapshot 시각 · 거두기 이미지 고정, GPU 데모 ISO

- 사용자: "디스크 공간을 비우자. 캐시는 다 지워도 돼" → `devlayer/cache` · `devlayer/build` · `kernel/src` · `kernel/build` · zig 캐시 · `out/`의
  체인 ISO를 지웠다(`check.sh`가 지우지 말라는 `terminal/ghostty-src` · `vendor` · `zig-pkg`는 남김). Docker build cache 15.6 GB는 지우지 않는다(사용자).
- 사용자: "gpu demo iso 빌드 … 설치하고 PC가 켜지면 자동으로 rain demo" → 자동 실행은 이미 gpu 묶음에 있다(`rc.d/gpu.sh` · `90-gpu-demo.fish`, 얹힌
  묶음이 base · gpu 둘뿐일 때, display 판정 12a). 캐시가 없어 거두기가 두 번 멈췄고(TU-M3 plan "뒤에 붙인 것 2"), 사용자 "snapshot 시각과 harvest
  이미지 고정 수정해줘" → `10c3586`. 개발 이미지 새 태그 `9a20ece8826f`(패키지 333개 판 그대로) — push하면 CI가 굽고 올린다.
- `out/tars-gpu.iso` 476,923,904 B, sha256 `d4a5b95c…5baba2d`, `TARS 0.3.1+10c3586`. smoke PASS.
  `out/`의 ISO는 USB에 쓴 뒤 남은 것이라 덮어써도 된다(사용자).
- 사용자 "full iso도 다시 구워줘" → server 거두기가 redis 서명으로 멈췄다. redis의 옛 APT 키가 12월 CI 침해로 폐기됐다 — 새 키(`7D18B311…6C45B649`,
  redis.io APT 안내의 지문과 대조)로 갈았다(`f8fdee7`, TU-M3 plan "뒤에 붙인 것 3"). `out/tars-full.iso` 2,505,420,800 B, sha256 `8a3d5316…510013d`,
  `TARS 0.3.1+f8fdee7`, smoke PASS.
- neovim 0.13.0(`84944e1`, 사용자 "upgrade nvim 0.13") — devtools 체인 단독 PASS.
- 0.3.2: 사용자가 실기용 ISO로 점검한 뒤 알려 준다.

## 2026-12-27 — TU-M3 · KU-M3 · cyber 0.5.17

- 사용자: "upgrade cyber lang version like before" → "any other updates for next patch release build" → "go ahead with the small patch
  bumps, include kernel. whole rebuild is ok".
- cyber 0.5.13 → 0.5.17(GitHub digest `a3e4b190…2dd461b`, 받은 파일과 일치). tarball 모양 그대로(실행 파일 둘 · `NEEDED` 다섯 ·
  `RUNPATH $ORIGIN` · `GLIBC_2.28` · `%ymm` · `%zmm` · `shlx` · `mulx` 0). 깨지는 변경(리터럴 `P{x=1}` · `http://` import · 빌림 검사 등)은
  체인의 `h.cy`와 닿지 않는다.
- TU-M3 도구 패치 열아홉 — plan `docs/plans/2026-12-27-tars-tool-upgrade-tu-m3.md`. KU-M3 커널 6.18.71 — plan `…-ku-m3.md`.
- 루트 게이트 34/37(51분 5초, `out/gate-logs/20261227-081509`) — 빨간 셋은 간헐(carryover 두 줄: AU-M3 underrun 두 번째, initrd inode 번호),
  셋의 단독 재실행 PASS. 커널 경고 0.
- neovim 0.13.0(사용자 "upgrade nvim 0.13") — 깨지는 변경이 닿지 않고 tarball · ELF 모양 그대로. devtools 체인 단독 PASS(28분 29초).
- 올리지 않은 것(노트를 보고 하나씩): bun 1.5 · uv 0.14 · wasmtime 52 · ttt 2.0 · winc 0.3.1030 · plinth 0.1.2. 태그로 판을
  모르는 python · ruby · ffmpeg · ctags는 따로 본다. freedoom의 `0.1.0`은 `into` 규칙(tars-doom의 판)이라 맞고, 실제 판 v0.13.0이 최신이다.
- push `69c8409..fa74974`, CI run 52091040342 초록(host · container, 10분 32초).
- 게이트가 `out/`을 지워 `tars-full.iso` · `tars-gpu.iso`가 없어졌다 — commit 뒤 다시 구웠다(`make iso-full`,
  `make iso-full DEV_LAYERS="base gpu" FULL_ISO=out/tars-gpu.iso`).


## 2026-12-27 — RN-M0

- `rain/`에 GLES 3.0 렌더러와 20초 영화. design `docs/specs/2026-12-27-tars-rain-demo-design.md`, plan `docs/plans/2026-12-27-tars-rain-demo-rn-m0.md`.
- `make quick` PASS, display 체인 단독 PASS(판정 11 · 15b). 루트 게이트는 안 돌렸다 — `out/`을 지워 실기용 ISO가 사라진다.
- 영상은 `out/tars-rain-demo.mp4`(1080p60, 저장소 밖 취급). 전체 판은 늘 `out/tars-full.iso` 하나다(`make iso-full`, 사용자 2026-12-27) — RN-M1까지 든 것으로 새로 구웠다.
- GPU 데모 판의 자동 실행을 이 데모로 바꿨다(`devlayer/files/gpu/`, display 판정 12a). ISO는 `out/tars-gpu.iso`
  (`make iso-full DEV_LAYERS="base gpu" FULL_ISO=out/tars-gpu.iso` — `make iso`는 `out/tars.iso`를 덮는다). 설치한 뒤의 부팅에서 뜬다.
- RN-M1(같은 날): 빛 · 재질의 디테일과 비용 줄이기. plan `docs/plans/2026-12-27-tars-rain-demo-rn-m1.md`. 새 영상은 `out/tars-rain-demo-m1.mp4`, 앞 판과 나란히 `out/tars-rain-demo-compare.mp4`.
  실기용은 `out/tars-gpu.iso`다.
- 실기에서 볼 것은 carryover "RN-M0이 남긴 것". UHD 630의 초당 장수와 시작 시간은 셈일 뿐이다.


## 2026-12-18 — CA(CPUI Apps) 끝

- 사용자가 CPUI(`github.com/DEEIX-AI/cpui`)를 조사시켰고, QEMU에서 `hello` 예제 · Winc · Plinth가 우리 Wayland 서버에 수정 없이 떴다(design 확인 1~6).
- 정책(사용자): browser 묶음이 GUI 앱 묶음을 겸한다, editor는 TUI로 남는다, 소스 빌드보다 `.deb` — `docs/decisions/project_gui_apps_in_browser.md`.
- 선 것: hook `devlayer/hooks/deb.sh`, manifest의 `winc` 0.3.798 · `plinth` 0.0.10(browser 묶음, +22 MiB), browser 체인 판정 12 · 13, `tars-help desk` 한 문단,
  측정 120. design `docs/specs/2026-12-18-tars-cpui-apps-design.md`, plan `docs/plans/2026-12-18-tars-cpui-apps-ca-m1.md`.
- 게이트: browser 단독 PASS(499초), 루트 36/37(45분 13초, `out/gate-logs/20261218-132259`) — WL-M3 검사 15의 기존 경합, 단독 재실행 PASS(carryover "CA-M1이 남긴 것").
- 0.3.2에 싣는지는 사용자가 정한다 — browser 묶음은 web 판 ISO에만 들어간다. 소개 페이지는 `gh-pages` `76aa4c4`로 갱신했다.
- WL-M3 검사 15의 경합을 고쳤다(2026-12-18, `grep` 한 번 → `wait_for_log` 30초). wifi 체인 단독 PASS(280초). 다음 루트 게이트에서 함께 본다.

## 지금 멈춘 자리 (2026-12-11 — 먼저 읽는다)

### 목표

- 다음 실기 Intel Core i5-10600 + UHD Graphics 630 데스크톱(Comet Lake-S, x86-64-v3 · AVX2 · BMI2, AVX-512 없음)에서 TARS를 확인한다.
- 그 전에 커널(6.18.67)과 ghostty(vt-1.1.0)를 올렸다. 릴리스 0.3.2는 사용자가 "실기 결과 보고 할게요" — 둘을 함께 싣는다.

### 브랜치 · git

`main` = `origin/main` = `9797b2e`(`Ghostty VT upgrade GU-M1: vt-1.1.0`), 작업 트리 깨끗. 오늘의 커밋 셋:
`c5d8ce1` KU-M2(CI run 48683545797 초록) → `5695e40` handoff · 라즈베리파이 carryover → `9797b2e` GU-M1(CI run 48725821121 초록,
8분). CI는 커널을 빌드하지 않는다 — 커널은 로컬 루트 게이트가 본다.

### 끝난 것

- [x] devtools 체인을 `-cpu Skylake-Client`로(2026-12-10, 저장소 변경 없음) — PASS, 체인 870초. x86-64-v3 갈래가 처음 돌았다:
      `B2: as tars, janet ran (77ms)`, duckdb 왕복 통과. 돌린 법: `make check CHAIN=devtools IN_CONTAINER='docker run --rm --sysctl
      net.ipv4.ip_local_reserved_ports=45455-45599 -e TP_CPU=Skylake-Client -v "$(CURDIR)":/workspace -w /workspace tars-devcontainer bash -c'`
      (`make check`은 `TP_CPU`를 컨테이너에 넘기지 않는다).
- [x] KU-M2 커널 6.18.60 → 6.18.67 — plan `docs/plans/2026-12-11-tars-kernel-upgrade-ku-m2.md`. `.config` diff는 머리 줄 · KEXEC 메뉴 이동 ·
      파생 `ARCH_HAS_EXECMEM_ROX` · 지워진 INIC162X. firmware 이름 표 · DRM clip 경로 그대로. 한 벌 144,026,924 B(+33,519).
      루트 게이트 37/37 첫 판 40분 49초, 커널 경고 0.
- [x] 라즈베리파이 검토 — 착수 안 함(사용자 "아직 먼 이야기"). 결론과 숫자는 `docs/guides/carryover.md` 맨 위 절.
- [x] GU-M1 ghostty vt-1.0.1 → vt-1.1.0 — plan `docs/plans/2026-12-11-tars-ghostty-vt-gu-m1.md`. `terminal/vendor_libghostty_vt.sh` 세 줄
      (`58deb5f`, sha256 `586c5b87…`), 우리 코드 변경 0. terminal 테스트 97/97, 게스트 `terminal` 17,629,952 B, 루트 게이트 37/37 첫 판
      40분 2초(`out/gate-logs/20261211-050558`). 걱정한 둘(트리플 클릭 `len=19` · clear 뒤 scrollback)은 판정이 그대로였다.
- [x] 로컬 full: `out/tars-full.iso` 2,474,676,224 B, 커널 6.18.67 + vt-1.1.0, sha256 `011cfe0c…bb32e63`, 화면 글자 `TARS 0.3.1`(VERSION 그대로).
      이것을 실기에 쓴다. 앞선 판 둘(`tars-full-6.18.60.iso` · `tars-full-6.18.67-vt101.iso`)은
      `/private/tmp/claude-501/s/796459765782/scratchpad/`(재부팅에 사라질 수 있다).
- [x] 그 뒤(2026-12-15): cyber 0.5.10 → 0.5.11(사용자 "cyber lang bumped 0.5.11"). manifest 세 줄, sha256 = GitHub digest `16014af1…b559b27`.
      tarball은 같은 `cyber` · `cyber-lsp` 둘, `NEEDED` 다섯 · `RUNPATH $ORIGIN` 같음, `%ymm` · `%zmm` · `shlx` · `mulx` 0
      (`x86_64-linux-gnu-objdump`). 릴리스가 빌림 검사의 깨지는 변경을 많이 적었지만 체인의 `h.cy`는 그대로 돈다. `make quick` PASS,
      devtools 체인 PASS(빌드 뒤 766초, cyber 394ms). `out/tars-full.iso`는 2026-12-27에 새로 구웠다(이 절 위의 크기와 sha256은 앞선 판의 것).
- [x] 그 뒤(2026-12-19): cyber 0.5.11 → 0.5.12(사용자 "cyber lang bumped 0.5.12"). manifest 세 줄, sha256 = GitHub digest `b19f8526…49fec5e`
      (받은 파일과 일치). tarball 모양 0.5.11과 같음(실행 파일 둘 · `NEEDED` 다섯 · `RUNPATH $ORIGIN` ·
      `%ymm` · `%zmm` · `shlx` · `mulx` 0). 바이트코드가 MIR을 거치게 된 판이고 깨지는 변경(임시 값 필드 대입 · 좁은 정수 switch 범위)은
      `h.cy`와 닿지 않는다. `make quick` PASS, devtools 체인 PASS(빌드 뒤 810초, cyber 451ms — 릴리스가 적은 시작 +9%는 0.8ms라 이 차이는 QEMU 흔들림).
- [x] 그 뒤(2026-12-22): cyber 0.5.12 → 0.5.13(사용자 "cyber lang bumped 0.5.13"). manifest 세 줄, sha256 = GitHub digest `31cbc040…6d9e1120`
      (받은 파일과 일치). tarball 모양 0.5.12와 같음(실행 파일 둘 · `NEEDED` 다섯 · `RUNPATH $ORIGIN` · `GLIBC_2.28` ·
      `%ymm` · `%zmm` · `shlx` · `mulx` 0). 깨지는 변경(bool `!=` 메서드 · 크기 없는 타입의 값 자리 · 복사 캡처의 필드 대입 등)은
      `h.cy`와 닿지 않는다. `make quick` PASS, devtools 체인 PASS(빌드 뒤 753초, cyber 457ms).

### 막혔던 것 · 하지 말 것

- 컨테이너(arm64)에서 `olddefconfig`를 `ARCH` 없이 돌리면 arm64 config가 나온다 — `ARCH=x86_64 CROSS_COMPILE=x86_64-linux-gnu-`.
- 컨테이너에는 `rg`가 없다(grep을 쓴다). 호스트의 `rg -o -h`의 `-h`는 help다 — `--no-filename`. 호스트 `du`는 `dua` 별칭이다.
- `out/`은 `make clean` · 루트 게이트가 통째로 지운다. 0.3.1의 full · release 묶음이 그렇게 사라졌다. 남길 ISO는 게이트 전에 옮긴다.
- ghostty annotated 태그는 `gh api …/git/ref/tags/<t>`가 태그 객체를 준다 — `…/git/tags/<객체>`로 한 번 더 풀어 커밋 SHA를 얻는다.
  GitHub compare API는 파일이 많으면 뒤쪽 줄 수를 0으로 준다 — 줄 수는 tarball을 풀어 `diff`로 센다.
- 커널 판과 i915 DMC firmware를 한데 묶지 않는다 — DMC는 firmware 목록의 일이고 실기 경고를 본 뒤 정한다.

### 남은 것

- [ ] i5-10600 실기에서 `out/tars-full.iso`를 띄운다(사용자). 볼 것:
      `dmesg | rg -i 'dmc|i915|framebuffer size'` — DMC `i915/kbl_dmc_ver1_04.bin`이 initrd에 없어 경고 예상(데스크톱이라 영향 작음),
      `framebuffer size`가 보이면 6.18.67 simpledrm의 새 검사(KU-M2 plan 확정 6). 유선 NIC가 Intel(e1000e)인지 Realtek(r8169,
      firmware 없음)인지, 소리(HDA 경로 예상), `janet -v` · `duckdb --version`. 결과는 `docs/guides/measurements.md`에 다음 번호로.
- [ ] DMC 경고가 실제로 나오면 `kernel/guest_firmware.sh`에 i915 DMC를 더할지 carryover에 올린다.
- [ ] 0.3.2(커널 6.18.67 + vt-1.1.0) — 실기 결과 뒤 사용자 결정. 내면 `docs/decisions/project_release.md`의 일곱 단계와 소개 페이지.
- [ ] 관측: GU-M1 게이트의 devtools 부팅 1에 `GFP_ATOMIC` page allocation failure 한 번(nvme 경로, 통과) — carryover KU 절. 다시 나오면
      6.18.60 · 6.18.67의 `drivers/nvme/host/pci.c`를 대조한다.
- [ ] 다음 longterm 7.3으로 옮긴다(carryover KU 절, 0.3.2 뒤).
- [x] PostgreSQL 19 — 19.1까지 18에 머문다(2026-12-11 사용자 결정, carryover TU-M2 절).

### 핵심 파일

- `kernel/build.sh:6-13` — `KERNEL_VERSION` · `KERNEL_SHA256`. `:61` `MAKE_ARGS`(olddefconfig에도 같은 인자).
- `kernel/guest_firmware.sh:50-60` — firmware 목록을 커널 판에 대조한 기록. i915 DMC를 더한다면 이 배열.
- `terminal/vendor_libghostty_vt.sh:6-14` — ghostty 판(`GHOSTTY_SHA` · `GHOSTTY_SHA256`). 경계는 `terminal/src/vt.zig`.
- `devtools/check.sh:91` — `TP_CPU` 기본 SandyBridge. v3 갈래는 `:357-360`(janet) · `:569-574`(duckdb).
- `docs/decisions/project_kernel_upgrade.md` · `project_zig_upgrade.md` — 커널 · ghostty 판올림 때 읽을 자리.

### 다음 세션은

사용자가 실기 결과를 가져오면 measurements에 적고, DMC 경고 여부로 carryover를 정한 뒤 0.3.2를 물어본다. PostgreSQL 19는
19.1까지 보류한다.

## 그 전 (2026-12-09 TU-M2 · 0.3.1)

- TU-M2를 닫았다(design `docs/specs/2026-11-14-tars-tool-upgrade-design.md` 결정 9~12, plan `docs/plans/2026-12-09-tars-tool-upgrade-tu-m2.md`).
  사용자: "continue"(아래 TU-M1의 다음 일 1) → 작업 중 "AVX2를 지원하지 않더라도 빌드 이미지에 추가해주세요. 타겟 시스템 관계 없이 최신 버전 탑재를 허용합니다."
- 이미지 · initrd · 묶음이 `20261209T000000Z` 한 시각이다. Dockerfile의 `TARS_SNAPSHOT` · InRelease 셋 ↔ `devlayer/snapshot`(`make quick` 9단계).
  시각을 옮기는 차례: 두 곳 → `./devcontainer/image.sh build` → `make initrd` → `make dev-layers`(lessons snapshot 절).
- 이미지 `5e2ccd33c5b1`: 사용자 "push" → main `a14fb98`의 CI(run 48234522237)가 굽고(약 2분) ghcr에 올렸다, host · container 초록.
  로컬에서 구운 것과 CI의 것이 패키지 333개 판 · amd64 sysroot의 libc · libkrb5 · libssl · libzstd 해시까지 같다 — 시각 고정이 선다.
- janet 1.43.1 · duckdb 2.0.1을 실었다. SandyBridge(에어 2011)에서는 서지 않는다 — janet은 로더가 ISA note로 거절, duckdb는 `mulx` SIGILL.
  devtools 체인은 그 둘을 SandyBridge의 답으로 받는다(measurements 119, carryover TU-M2 절).
- 루트 게이트 36/37(`out/gate-logs/20261209-004949`) → devtools 체인 두 번 더 → PASS.
- 그 뒤: 사용자 "fix shell check" — shellcheck 0.12의 경고 열둘을 고치고 기준 판을 0.12.0으로(carryover). `make quick` PASS, CI 초록.
- 그 뒤: 사용자 "it's good time to release Patch version" — 0.3.1을 냈다(기억 `project_release`의 0.3.1 절). `Release 0.3.1`(`ec98763`)에서 루트 게이트
  37/37 첫 판 → tag → ISO 다섯 · smoke 여섯(full 포함) → `gh release create --latest` → 소개 페이지(gh-pages `d467570`).
  로컬 full: `out/tars-full.iso`(= `out/tars-0.3.1-full-x86_64.iso`, 2,474,637,312 B) — 사용자가 맥북 에어 2011에 `dd`로 쓸 수 있다.
  ISO · 노트는 `out/release-0.3.1/`(`out/`은 `make clean` · 게이트가 지운다).
- 다음에 할 수 있는 것:
  1. 맥북 에어 2011 실기에서 0.3.1 full을 띄워 볼 것 — janet · duckdb가 안 서는 것은 예상이다(carryover TU-M2 절).
  2. PostgreSQL 19로 갈지(사용자 결정).

## 그 전 (2026-12-09 TU-M1)

- TU-M1을 닫았다(design `docs/specs/2026-11-14-tars-tool-upgrade-design.md`의 TU-M1 절 결정 5~8, plan `docs/plans/2026-12-09-tars-tool-upgrade-tu-m1.md`).
  사용자: mitos 최신판을 묻고 → "cyber도" → "업데이트할 다른 것들이 있는지 검토해 보자" → "추천대로 진행해".
  mitos 0.3.0(`--health` 꼴이 바뀌어 체인의 ms 검사를 고쳤다) · cyber 0.5.10 외 57줄, `devlayer/snapshot` = `20261122T100000Z`.
- 루트 게이트 36/37(`out/gate-logs/20261208-171458`) → devtools 체인만 네 번 더 돌려 PASS. 빨간 것은 모두 lead의 실수(ruby url · npm · java `-E` · mysql
  서버 판)였다 — lessons "판올림 때 기다리는 글자를 찾는 법".
- 이 Mac의 `tars-devcontainer`는 이제 ghcr의 `da09643798a9`(2026-11-22 구움, glibc deb13u5)다. snapshot 시각은 이 이미지에 묶였다(결정 8).
- 새 버전은 아직 안 냈다. 기본 판 셈 2,011,633,664 B(2GiB까지 약 129.6MiB).
- 다음에 할 수 있는 것:
  1. 컨테이너 이미지의 apt를 snapshot에 묶고 다시 굽기 — 밀린 보안 판(chromium .129 · zstd · krb5 · openssl)이 이것에 걸려 있다(carryover TU-M1 절).
  2. `make quick`의 shellcheck 0.12 경고 열(carryover) — 지금 quick은 편집과 상관없이 빨갛다.
  3. 버전을 낼지(0.3.1 등 — `project_release` 절차). 낼 때 소개 페이지(`gh-pages` `data.js`)에 TU-M1.
  4. PostgreSQL 19로 갈지(사용자 결정).

## 그 전 (2026-11-22)

- 0.3.0을 냈다(기억 `project_release`의 0.3.0 절): `main`의 PT-M0 위로 rebase → 루트 게이트 36/37(+ bluetooth 단독 초록) → `VERSION` 0.3.0 ·
  tag → 묶음 다시 굽기 → ISO 다섯(기본 · web · nonative · fakesteak · gpu)과 로컬 full → smoke 여섯 → `gh release create --latest`.
  `main`은 `v0.3.0`까지 fast-forward했다(사용자 결정) — 이제 줄은 `main` 하나(기억 `project_branch_lines`).
- 로컬 full 판: `out/tars-full.iso`(= `out/tars-0.3.0-full-x86_64.iso`, 2,461,104,128 B, 묶음 열다섯) — 사용자가 맥북 에어 2011에 `dd`로 쓴다.
  `out/`은 `make clean` · 게이트가 지운다. 다시 필요하면 `git checkout v0.3.0 && make iso-full`.
- 소개 페이지(`gh-pages`)에 0.3.0 · SW · PT · WY · TK · CR을 넣었다.
- 그 뒤(2026-11-23): cyber 0.4.15 → 0.4.18(사용자 "upgrade cyber lang new version"). manifest 세 줄, sha256 = GitHub digest `7006f188…481f`.
  tarball은 같은 `cyber` · `cyber-lsp` 둘, `NEEDED` 다섯 · `RUNPATH $ORIGIN` 같음, `%ymm` · `%zmm` · `shlx` 0(arm64 컨테이너에서는
  `objdump`가 x86을 못 읽어 0이 거짓 — `x86_64-linux-gnu-objdump`를 쓴다). `make quick` PASS, devtools 체인 PASS(빌드 뒤 743초, cyber 378ms).
  0.3.0 ISO에는 안 실렸다 — 다음 판에 실린다.

- 그 뒤: 브랜치 리뷰(`/code-review high`)의 지적 여덟을 RF-M0으로 고쳤다(plan `docs/plans/2026-11-22-tars-review-fixes-rf-m0.md`, 서브에이전트
  `rf-tk` · `rf-wl` — 끝나고 pane 닫음). 커밋 제목 길이 지적은 사용자가 고치지 않기로 했다. 루트 게이트 36/37(browser 판정 3의 첫 페이지 타이밍) →
  browser 체인 단독 초록. carryover의 `unset_fullscreen` 답 없음 줄은 닫았다. 아래 "다음에 할 수 있는 것" 3의 첫 항목도 그것이다.

- 이 세션이 한 것: WY-M7 단계 B 대조 · commit(`f0f3524`) · 게이트 → WY 닫기(`fb1604c`) → CR-M2 조사 · plan(`0c9e93a`, WY design 결정 56~58 · CR design 결정 10 · 11) →
  단계 A 앱 풀스크린 = 자기 workspace(`1965553`) → 단계 B browser 체인의 판정 7~11(`7fc4142`) → CR 닫기. 루트 게이트 셋이 모두 37/37 첫 판
  (`out/gate-logs/20261122-025252` · `20261122-052448` · `20261122-070015`).
- 작업 트리는 clean이고 여기까지 push했다(`origin/app-layer-0-3` — 이 브랜치의 맨 push는 CI를 안 부른다. 기억 `feedback_push_sparingly`).
- 서브에이전트 pane은 다 닫았다(`cr-m2` 조사 · `cr-m2a` 구현, 둘 다 Opus). 지시서 · 보고 · 화면 PNG는 세션 scratchpad
  `/private/tmp/claude-501/-Users-dp-Repository-tars-linux/f6c52fd8-3cff-43a3-a569-502f72310af7/scratchpad/cr2/`(`/private/tmp`라 재부팅하면 없다 — 결정과 값은
  plan `docs/plans/2026-11-22-tars-chromium-cr-m2.md`의 결과 절에 다 있다).
- 측정용 docker 이미지 둘(`cr0-chromium-img` · `cr0-dbg`)은 지웠다.
- 다음에 할 수 있는 것(코드로 남은 milestone은 없다 — 사용자에게 무엇부터 할지 묻는다):
  1. 사람 녹화 넷: A 둠 · B strip과 남의 클라이언트 · C `tars-files` · D 서핑(따라 칠 키는 CR-M2 plan 결과 4). 실기나 QEMU에서 사용자가 찍는다.
  2. 0.3 줄을 `main`에 넣는 방법(merge · rebase)과 그때의 소개 페이지(`gh-pages`의 `data.js` — SW · WY · TK · CR을 아직 안 올렸다) · 버전(0.3.0) · web 판 ISO
     (browser 포함 · lang-native 뺌, 셈 약 1.87 GiB — `project_release` 절차 3).
  3. carryover의 작은 것들: `unset_fullscreen`이 갈 곳이 없을 때의 configure 답, 옮긴 첫 프레임의 옛 버퍼, popup 동안의 통째 프레임, 서버 쪽 장식(포커스 테두리).

## 목표

App Layer(0.3) — strip 워크스페이스 · Wayland 서버 · TARS 툴킷(첫 앱 `tars-files`) · Chromium. 하나의 milestone이 아니라 녹화 넷(A 둠 ·
B strip과 남의 클라이언트 · C 파일 관리자 · D 서핑)으로 끝을 재는 비전이다. 사용자(2026-11-18): "커다란 비전으로 목표를 잡고
진행해보자. 주요 결정은 너의 의견에 따를 테니까." 요구사항 `docs/specs/2026-11-18-tars-app-layer-requirements.md`(결정 열셋), 순서
`docs/plans/2026-11-18-tars-app-layer-roadmap.md`(SW → WY → TK → CR). 1단 SW(strip)가 끝났다. 2단 WY(Wayland 서버): design `docs/specs/2026-11-19-tars-wayland-server-design.md`(결정 1~17), plan `docs/plans/2026-11-19-tars-wayland-server-wy-m0.md`(단계 A · B · C).

## 현재 브랜치

`app-layer-0-3` — App Layer(0.3)의 브랜치. `v0.2.3` 뒤의 `main`에서 갈라졌고 origin에 있다. SW · WY · TK · CR은 전부 여기서 한다.
`main` — 0.2.x 줄. 0.2.3 다음의 작업은 언제든 `main`으로 돌아와 잇는다(사용자 2026-11-18, 기억 `project_branch_lines`).
`gh-pages`(worktree `../tars-linux-pages`) — `0186f3e` 그대로. 0.2.3은 프리릴리스라 `releases`에 안 넣었다.

## 서브에이전트는 Herdr로 (이 브랜치)

사용자(2026-11-18): `app-layer-0-3`에서는 서브에이전트를 Herdr로 운용한다. 세션을 시작하면 `herdr --skill`을 읽는다(문법의 기준).
`test "${HERDR_ENV:-}" = 1`이어야 한다. 순서: `herdr pane split --current --direction right --cwd "$PWD" --no-focus`(응답의
`.result.pane.pane_id`) → `herdr agent start <이름> --kind claude --pane <id>` → `herdr agent prompt <이름> "<일>" --wait --timeout <ms>` →
`herdr agent read <이름> --source recent-unwrapped`. 내가 만들지 않은 pane은 닫지 않는다. 서브에이전트는 commit하지 않고, lead가 diff를
실제 파일과 대조한다. 기억 `feedback_herdr_subagents`.

## 완료된 작업 (2026-11-19~20, WY-M0 단계 C · WY-M1 착수 — 이 세션)

- [x] CR-M1(plan `docs/plans/2026-11-22-tars-chromium-cr-m1.md`, 서브에이전트 `cr-m1` — 끝나고 pane 닫음): A `3fc9e75` 모든 debian 줄을 `snapshot.debian.org`의 한 시각
      (`devlayer/snapshot` — `20261119T120000Z`)에서 거둠 · systemd 넷 skip · 묶음 `browser`(294 MiB) · pgdg 의존 넷 고정, B `25e81b4` `tars-browser` · 체인
      `browser/check.sh`(37번째, monitor 45510) · 보안 고침(그 시각의 InRelease sha256 셋을 파일에 적어 깔기 전에 대조 — http + 만료 끔은 freeze를 못 막는다) ·
      `measurements.md` 115 · `lessons.md` · `dead-ends.md` · 도움말. 루트 게이트 36/37(`out/gate-logs/20261121-210749` — 빨간 것은 BT-M2의 `btvirt` 간헐 크래시 여덟 번째,
      그 체인만 다시 돌린 판 초록). 계기가 된 사실: 2026-11-21 Debian point release로 live 미러의 판 고정 둘이 사라져 캐시 없는 기계의 `make dev-layers`가 깨져 있었다

- [x] CR design(`docs/specs/2026-11-22-tars-chromium-design.md`, 결정 1~9) · CR-M0(재기만, 저장소 변화 0, 서브에이전트 `cr-m0` — 끝나고 pane 닫음): Debian trixie
      `chromium` 156을 그대로 sandbox 켠 채 `tars`로 우리 compositor에 띄웠다(HTTPS · 한글 preedit · 호환 모드 · 클립보드 · `display_scale=2`가 이미 된다).
      치명적 벽 하나: `wl_subcompositor`가 없어 주소창에 글자를 치면 bubble에서 죽는다. 조사 · 임시 스크립트 · 화면 PNG 열여덟은 세션 scratchpad `cr0/`
      (다음 세션에는 없을 수 있다 — 사실은 design의 확인 절에 다 옮겼다). docker에 측정용 이미지 둘이 남아 있다(`cr0-chromium-img` · `cr0-dbg` — CR이 끝나면
      `docker rmi`, `cr0-dbg`는 minidump를 푸는 `chromium-dbgsym`이 들어 있어 WY-M7 검증에 쓸 수 있다)

- [x] TK-M6(plan `docs/plans/2026-11-21-tars-ui-toolkit-tk-m6.md`, design 결정 17, 서브에이전트 `tk-m6` — 끝나고 pane 닫음) — TK 서브프로젝트 끝: A `5339440` 순수 모듈
      `toolkit/src/menu.zig` · kit의 `perform` · `validate`(단축키의 정의가 메뉴 모델 하나 — `files/menus.zig`) · 창 층 판 2 · `tars-files`의 바 File · Edit · View · Go ·
      판정 26~29, B `11346d5` 미리보기(`cg/image.zig` — stb_image PNG + JPEG, 상한 셋 · `files/preview.zig` · 텍스트 · 아이콘 · `Space`) · 판정 30~34 ·
      `measurements.md` 114. 루트 게이트: A 뒤 36/36(`out/gate-logs/20261121-132443`), B 뒤 첫 판 35/36(install 부팅 7의 타이밍 — `delay_use` 4 → 5 `caa718d`) →
      둘째 판 36/36(`out/gate-logs/20261121-154128`). 마감: design Status · `completed.md` · roadmap · 기억 `project_ui_toolkit` · carryover "TK-M6이 남긴 것"

- [x] TK-M5(plan `docs/plans/2026-11-21-tars-ui-toolkit-tk-m5.md`, design 결정 16 — 결정 11을 닫음, 서브에이전트 `tk-m5` — 끝나고 pane 닫음): A `64e4ee5`
      `tars_menu_v1` 판 2(`get_menu` · 모델 요청 · `activated`) · 서버의 메뉴 객체 · title/app_id 저장 · 순수 모듈 `terminal/src/menubar.zig` · `tars-wl-test --menu`,
      B `0fe7e75` 위 여백 20 px 안의 닫힌 바(앱 이름 + 제목, 셸 포커스면 빔, verify 그림자가 같은 함수) · 판정 31 · 35, C `08fb7fe` 여는 키 `Cmd+Shift+/` · 드롭다운
      (프레임의 마지막 그리기, 열기 · 닫기는 통째) · 연 동안 키 · 조합 확정 · 포인터 · 판정 32~34 · 36 · hidpi 7b2 · `measurements.md` 113 · R-KEY-1 표 · 도움말.
      루트 게이트 36/36 둘 다 첫 판(`out/gate-logs/20261121-101205` · `20261121-115411`). 남은 것: carryover "TK-M5가 남긴 것"

- [x] TK-M4(plan `docs/plans/2026-11-21-tars-ui-toolkit-tk-m4.md`, design 결정 15, 서브에이전트 `tk-m4` — 끝나고 pane 닫음): A `ca95301` 놓기 층 `cg/layout.zig`
      (클러스터 · NFD 자모를 음절로 · 캐럿 x ↔ 색인 · 가운데 생략 · 줄 나누기) · 글자 키 표 `input.charFor`(서버 키맵과 대조) · 판정 19, B `b7feb42` `kit/textfield.zig` ·
      창 층 text-input(`ime.zig`) · 클립보드(`clip.zig`, SIGPIPE 무시) · `tars-files`의 바 · `Cmd+L` · `Cmd+C` · 판정 20~23(22 = 한글 preedit 밑줄 → commit, design의
      끝나는 조건), C `b0ff7d2` 필터 `Cmd+F` · 검색 `Cmd+K`(`files/search.zig`) · 판정 24 · 25 · `measurements.md` 111 · 112 · `docs/help/desk.md`.
      루트 게이트 36/36 둘 다 첫 판(`out/gate-logs/20261121-064938` · `20261121-075907`, toolkit lane 157초). 남은 것: carryover "TK-M4가 남긴 것"

- [x] TK-M3(plan `docs/plans/2026-11-21-tars-ui-toolkit-tk-m3.md`, design 결정 14, 서브에이전트 `tk-m3` — 끝나고 pane 닫음): A `99e8567` `kit/column.zig`(열 풀 32 ·
      `→` `←` Enter · 가로 스크롤) · `kit/split.zig` · List의 `reload` · `restore` · `reset` · 창 층 `Handler.idle`, B `a8397d4` 첫 앱 `tars-files`(`toolkit/src/files/` —
      자연 정렬 · idle 조각 로딩 · 이름으로 따라가는 안정 선택 · 미리보기 자리) · initrd · `docs/help/desk.md` · 판정 15~18 · `measurements.md` 110.
      루트 게이트 36/36 첫 판(`out/gate-logs/20261121-044901`, toolkit lane 111초). 남은 것: carryover "TK-M3가 남긴 것"

- [x] TK-M2(plan `docs/plans/2026-11-21-tars-ui-toolkit-tk-m2.md`, design 결정 13, 서브에이전트 `tk-m2` — 끝나고 pane 닫음): A `f31b239` 입력 이벤트(`input.zig`,
      xkb 없이 evdev 표) · 키 반복(창 층 poll + timerfd, `repeat.zig`) · 포인터 · CA `hitTest` · AppKit 층 `kit/`(View · Root · responder · Tab), B `2619e10` 가상화 리스트
      (`kit/list.zig`) · 스크롤 · 막대 · 데모 `--list N`(리스트 둘) · 판정 10~14 · `measurements.md` 109. 루트 게이트 36/36 첫 판(`out/gate-logs/20261121-023618`).
      남은 것: TCG에서 스크롤 한 프레임이 16 ms를 자주 넘는다(carryover "TK-M2가 남긴 것")

- [x] TK-M1(plan `…-tk-m1.md`, 서브에이전트 `tk-m1` — 끝나고 pane 닫음): A `d3eaa34` 층을 모듈로(window → cg → ca), CG `Painter`(더티 크기 임시 판 clip —
      design 결정 4를 측정으로 닫음), CA 레이어 트리, 버퍼 나이, B `c270732` 애니메이션 · 스택 · 토큰 · 판정 7~9 · `measurements.md` 108. 루트 게이트 36/36
      (`out/gate-logs/20261120-143102` — 첫 판은 입구 검사의 `grep -q` 둘에서 멈춰 lead가 고침)

- [x] TK design(`docs/specs/2026-11-20-tars-ui-toolkit-design.md`, 결정 1~12) · TK-M0(plan `…-tk-m0.md`, 서브에이전트 `tk-m0` — 끝나고 pane 닫음):
      A `2a1c245` `shared/theme.zig` · `shared/glyph.zig`(변화 0 — 루트 게이트 35/35), B `4af0ad8` `toolkit/`(z2d v0.13.2 · 창 층 · em 글자 · Pretendard 원본 ·
      `tars-tk-demo`), C `5c3ec2b` 체인 `toolkit`(36번째). 결정 4 판정: 13 · 14 px 한글이 실제 화면에서 읽힌다, 감마 1.8. 루트 게이트 36/36(`out/gate-logs/20261120-122030`)

- [x] WY-M6(design 결정 44~47, 로드맵 4판 — popup · 장식은 WY-M7, 서브에이전트 `wy-m6` — 끝나고 pane 닫음): A `95562b5` 호환 모드(포커스 클라이언트가
      `tars_menu_v1`을 안 bind했으면 modifiers의 Super → Ctrl, 키 코드 그대로) · `terminal/protocol/tars-menu-v1.xml` 뼈대 · 판정 29, B `10d153c` damage 합집합 ·
      부분 blit · 빈 프레임 안 내보냄 · 판정 30 · `measurements.md` 107. 루트 게이트 35/35 첫 판(`out/gate-logs/20261120-090804`)

- [x] WY-M5(design 결정 38~43, 서브에이전트 `wy-m5` — 끝나고 pane 닫음): A `732d1cf` text-input-v3 1 · 객체 상태 · enter/leave 순서 ·
      `tars-wl-test --text-input`, B `6390798` 켠 창에서만 셸의 한글 층(오토마타 하나 — `input.State`), 먹은 키는 `wl_keyboard`로 안 감, 확정이 키보다 먼저,
      `focusTo`가 포커스를 잃은 창에 조합 확정. wayland 판정 26~28. 루트 게이트 35/35 첫 판(`out/gate-logs/20261120-062542`)

- [x] WY-M4(design 결정 32~37, plan `53b0c4d`, 서브에이전트 `wy-m4` — 끝나고 pane 닫음): A `d07b7ea` `wl_data_device_manager` 2 · 앱 → 셸 즉시 받기
      (파이프 · `addFd` · 2초 · 1 MiB) · `tars-wl-test --copy`, B `ca9f431` 셸 → 앱 offer(키보드 enter 앞) · `receive` 곧바로 쓰기 · SIGPIPE 무시(셸 자식은
      되돌림) · `--paste` · wayland 판정 23~25. 루트 게이트 34/35(`out/gate-logs/20261120-041131`) — BT `btvirt` 간헐 일곱 번째, 단독 초록

- [x] WY-M3(design 결정 27~31, plan `8a0e5af`, 서브에이전트 `wy-m3` — 끝나고 pane 닫음): A `0b4de50` compositor 6 · `preferred_buffer_scale`
      (판 6+만 — libwayland는 판을 안 막는다) · `set_buffer_scale`(오류 셋) · `wl_output` 물리 mode + scale · surface 크기 fit, B `f2a81c2`
      `drm.present` = `stage` + `flush`, 그 사이 물리 1:1 합성(clip ∩ 사각형) · 화살표 마스크, hidpi 판정 6~8(`ppm_checker`). 루트 게이트
      35/35 첫 판(`out/gate-logs/20261120-014634`). 남은 걱정은 carryover "WY-M2 · WY-M3이 남긴 것"

- [x] WY-M2(design 결정 19~26 `94074a9`, 로드맵 3판 — 배율은 WY-M3으로): A `04c2897` slot union, B `ee8557c` column으로 열기 ·
      configure · 합성 · decoration, C `939ffad` `wl_pointer` · 클릭 포커스 · 커서 숨김 · `tars-gpu-demo --window`(SDL3 → Wayland → llvmpipe,
      TCG 1.5~4.6 fps). 루트 게이트 35/35 첫 판(`out/gate-logs/20261119-190930`). plan 결과 1~6과 남은 걱정 셋

- [x] WY-M1 `28786a0`: 묶음 `doom`(tars-doom 0.1.0 + Freedoom 0.13.0 Phase 1, hook `freedoom`, standalone, 기본 `DEV_LAYERS`, 약 9 MiB),
      체인 `wayland` 부팅 2(판정 10~15 — HEALTH 글자판 색, `sendkey ctrl 300`으로 탄약 50→49, `Cmd+1`·`Cmd+2`, `Cmd+Q`에 둠이 스스로 끝남),
      devtools 묶음 수 14. 루트 게이트 35/35 첫 판(`out/gate-logs/20261119-155133`, lanes 1,552초). plan 결과 1~6

- [x] WY-M0 단계 C `6185c0f`(서브에이전트 `wy-impl`, Herdr pane `w3J:pA`, Opus): R-KEY-1 표를 `input.State.tableChord` 하나로 —
      셸 `chord`와 app `appKey`가 같이 본다. 셸에서 표 밖 Cmd는 삼킨다(`input_test` 단언 여섯). app에는 evdev 코드 + modifiers, `Held`가
      보낸 적 없는 뗌을 거른다. `Cmd+Q` = close + ping + 2초 → SIGKILL(`poll` 시간 제한). 체인 `wayland`(판정 1~9, 38초) · `CHAINS` 35.
      lead가 대조에서 고친 것: `Cmd+T`도 `Cmd+W`처럼 app의 것(요구사항 결정 3, plan 확정 10과 어긋났었다).
- [x] 루트 게이트 첫 판에서 DY 12a 빨강 — SDL3 데모가 셸의 `WAYLAND_DISPLAY`(단계 B)로 우리 서버에 붙었다. design 결정 18:
      `tars-fullscreen`이 exec 전에 `WAYLAND_DISPLAY` · `XDG_RUNTIME_DIR`을 뺀다(하나만 빼면 libwayland가 기본 `wayland-0`을 찾는다).
      둘째 판 34/35 — BT `btvirt` 간헐(carryover 여섯 번째), 체인 단독 초록. 결과는 plan 결과 1~11
- [x] WY-M1 plan `1cd8250`(조사 `wy-impl`: 세션 scratchpad `wy-m1/research.md`). tars-doom 브랜치 `wayland`에 포트 코드
      (`doomgeneric_wayland.c` · `Makefile.wayland` · release workflow · `scripts/build-local.sh`) — commit · push 안 함

## 완료된 작업 (2026-11-18~19, SW — 이 세션)

- [x] WY design 확인 1~8(zig-wayland v0.7.0 · libwayland 93,800 B · 키맵 텍스트 · SDL3의 global과 "software도 EGL") · 결정 1~14 ·
      milestone(로드맵 3판: 둠이 WY-M1로, 뒤 번호가 밀렸다): `6826566`. 결정 15~17(`Workspace`는 kind union, app은 마지막 셸보다
      오래 산다, app 프레임은 verify 안 함): `6043b52`
- [x] WY-M0 단계 A `470cded` · `8147624`: zig-wayland 의존, Dockerfile 층 22(libwayland 셋), `tars-wl-test`, initrd에 실림. terminal 체인 PASS
- [x] SW design 결정 1~12 · milestone, 로드맵 · 요구사항 고침: `cac1858`. M2를 열며 결정 13~18(`bc939d2`), M3를 열며 결정 19~26
- [x] WY-M0 단계 B `22e5d51`: `Workspace`가 `kind` union(결정 15), FU를 workspace마다로(`enterWorkspace`), `terminal/src/wl/server.zig`
      (소켓 `/run/user/<uid>/wayland-0` · global 다섯 · surface · xdg · commit · `renderApp` · frame), `wl_logic.zig`(순수) + 검사,
      vendor 키맵. 체인 `pane` · `fullscreen` · `terminal` · `hangul` PASS, verify 잔상 0. 사용자 요청으로 여기서 멈췄다(Claude Code 업데이트)
- [x] SW-M0 `8620c93`: `layout.Tree` → `layout.Strip`(column 목록, `share`로 고르게). 체인 셋 판정 diff 0, 루트 게이트 34/34
- [x] SW-M1 `ea861b1`: column당 3 한도, `strip>` 줄, pane 체인 16d. 루트 게이트 33/34 — 빨강은 bluetooth의 `btvirt` 간헐(carryover 다섯 번째), 체인만 다시 초록
- [x] SW-M2 `4d491ab`: viewport(column 셋 이상이면 반 폭 둘이 보임) · `reveal` · `3/7` 칸 · pane 체인 16e. 루트 게이트 34/34
- [x] SW-M3 `4ae701a`: `Cmd+R` 폭 preset · 빈 칸의 다음 column 이름 · pane 체인 16f · 9r. 첫 게이트 33/34(render verify 잔상 —
      `separatorRight`로 고침), 둘째 34/34
- [x] SW 닫기 `2d5f0c2`: design Status · completed · 기억 `project_strip_workspace` · MEMORY · 로드맵 · 도움말
- [x] 구현은 전부 Herdr 서브에이전트 `sw-impl`(Opus, pane `w3J:p8`)가 했고 lead가 diff를 대조 · 게이트 · commit

## 완료된 작업 (2026-11-18, 앞 세션)

- [x] 요구사항 초안 둘(strip · Wayland, UI 툴킷 — 저장소 밖) 검토 → 사용자 위임으로 합쳐 다시 씀: `33fd094`
      (`docs/specs/2026-11-18-tars-app-layer-requirements.md` · `docs/plans/2026-11-18-tars-app-layer-roadmap.md` · 기억 `project_app_layer_vision`)
- [x] `tars-doom` — https://github.com/soomtong/tars-doom (`ozkl/doomgeneric`의 공개 fork, GPL-2.0), 로컬 `../tars-doom`(remote `origin` · `upstream`). 포트 코드는 WY-M0
- [x] 0.2.3 프리릴리스: `17b3dfa`(`Release 0.2.3`) 루트 게이트 34/34 → `v0.2.3` → ISO 넷 · smoke → push · `gh release create --prerelease`.
      값은 `project_release`의 0.2.3 절. 로컬 `out/release-0.2.3/`
- [x] 릴리스 절차 6에서 "다시 내려받아 대조"를 뺐다(`8f429eb`, 정식 버전부터 한다)
- [x] SW design doc의 확인 절: `docs/specs/2026-11-18-tars-strip-workspace-design.md`. 트리는 `layout.zig` 안에 갇혀 있고, 게이트 셋
      (pane · pointer · dictation)이 쓰는 모양 셋은 전부 strip의 모양이다. pane 체인에 트리 전용 검사는 없고 `layout_test`는 15개 중 3개만
      모양을 다시 쓴다. 결정거리 넷(가 좌표 단위 · 나 `Cmd+D`의 폭 · 다 M0의 범위 · 라 이웃과 상속)은 사용자가 추천안 그대로 받았다("agree them all")

## 완료된 작업 (2026-11-14~15, LK — 앞 세션)

- [x] LK design(`docs/specs/2026-11-14-tars-link-status-design.md`) — 커널 소스로 확인: AP도 SSID를 낸다(station만 센다),
      bridge에 묶인 실NIC도 `IFLA_LINKINFO`가 있다(`IFLA_INFO_KIND`로 가상을 가른다)
- [x] LK-M0 `ca5ef19`: 순수 층 `terminal/src/link.zig` · `link_test.zig`
- [x] LK-M1 `cd710ff`: `main.zig` 배선(rtnetlink 이벤트 소켓 · dump · nl80211), 칸 그리기 · `status> link` 줄. 루트 게이트 34/34
- [x] Cyber 0.4.11 `12a99af`: manifest 세 줄. sha256 = GitHub digest, 모양 · NEEDED · RUNPATH 같음, `%ymm` · `%zmm` 0. devtools PASS(cyber 345 · 355ms)
- [x] LK-M2: 판정 wifi 검사 13~15 · nic 검사 9~11, 연결 판정 유선 `IFF_RUNNING` · 무선 `IF_OPER_UP`, 도움말 두 곳, mutation 하나,
      루트 게이트 34/34(2,076초), 기억 `project_link_status` · completed · design Status

## 시도했으나 실패한 접근

- `make quick | tail -1 && git commit`: 파이프의 종료 코드는 `tail`의 것이라 quick이 실패해도 commit된다(`470cded`, 고침 `8147624`). 종료 코드를 따로 받는다.
- 게이트 출력을 `out/` 안의 파일로 리다이렉트: 게이트가 `out/`을 지워 파일이 사라진다(fd에는 계속 쓴다). scratchpad에 둔다.
- SW-M2 첫 판의 "셋 이상이면 자리의 폭": 짝수 격자에서 scroll이 resize를 불렀다 — 셋 이상은 모든 column이 왼쪽 반 폭(design 결정 13).
- 초안의 전제를 저장소와 대조하지 않고 믿기: 10월 말 초안은 3주 사이에 다섯이 틀렸다(`Cmd+Ctrl+F`는 FU의 키 · DY로 SDL3는 이미 돈다 ·
  글리프는 FreeType이 아니라 stb_truetype · HS의 `display_scale` · 접두사 `WL`은 wifi). 요구사항도 design도 그날의 코드로 쓴다.
- 내가 쓴 요구사항도 확인 절에서 둘이 틀렸다: R-SW-3(폭 물려받기)을 글자 그대로 하면 첫 `Cmd+D`가 화면을 넘긴다, 로드맵의
  SW-M0("column마다 pane 하나")은 pane 체인의 `0 | (1 / 2)` 때문에 "고치지 않고 통과"가 안 된다. 결정 나 · 다가 고친다.
- `out/release-<ver>/`을 게이트 전에 만들기: 게이트를 거치며 없어져 첫 smoke가 로그를 못 열었다. 게이트 뒤에 만든다.
- `git rev-parse --short A B`: 인자 둘이면 "Needed a single revision"으로 죽고 `&&` 뒤가 전부 안 돈다.
- 호스트에 xorriso가 없다 — ISO 안은 `bsdtar -tf <iso>`로 본다.
- LK의 것(앞 세션): SSID는 `GET_SCAN`의 associated BSS까지 봐야 한다, 연결 판정은 유선 `IFF_RUNNING` · 무선 `IF_OPER_UP`, Zig 0.17에는
  배열 반복 `**`이 없다(`@splat`).

## 남은 작업

- [x] tars-doom v0.1.0 release(2026-11-22, 사용자 "로컬에서 빌드 후 업로드 정도면 충분함"): 브랜치 `wayland`를 push하고(`5179493` 포트 + `5ca8edd` workflow를 수동 실행
      전용으로 — 태그가 다시 빌드해 자산을 덮지 않게) 로컬 tarball을 `gh release create v0.1.0`으로 올렸다. 내려받은 파일의 sha256이 manifest의 `0da0b4a7…`과 같다.
      남은 것: `devlayer/manifest.toml`의 tars-doom 주석("임시: release 전")을 사실대로 고친다 — 체인이 도는 동안은 manifest를 건드리지 않는다
- [x] web 판 ISO: 0.3.0으로 처음 냈다 — 1,968,009,216 B(1.83 GiB). 설치 smoke(Chromium이 뜨는지)는 아직이다 — 실기나 QEMU 설치로 본다
- [x] WY-M7(2026-11-22, plan `docs/plans/2026-11-22-tars-wayland-server-wy-m7.md` 결과 1 · 2): A `9b945c7` subsurface · geometry · surface 단위 포인터 · 호환 Cmd 키,
      B `f0f3524` `xdg_popup` · `xdg_positioner`(column 밖 합성 · 서버 쪽 닫기 셋). 루트 게이트 둘 다 37/37 첫 판. WY 서브프로젝트 끝
- [x] CR-M2(2026-11-22, plan `docs/plans/2026-11-22-tars-chromium-cr-m2.md` 결과 1~4): A `1965553` 앱 풀스크린 ↔ 자기 workspace(`Cmd+Ctrl+F`는 maximized, F11은
      fullscreen, 돌아갈 곳은 workspace의 `uid`, 아홉이면 거절) · wayland 판정 45~47, B `7fc4142` browser 판정 7~11(셸 ↔ Chromium 붙여넣기 · 주소창 한글 ·
      `restrict=on` SLIRP의 stub 페이지 · 풀스크린 왕복). 루트 게이트 둘 다 37/37 첫 판. CR 서브프로젝트 끝
- [ ] 녹화 D(사람 녹화 — 서핑. 따라 칠 키는 CR-M2 plan 결과 4)
- [ ] 녹화 C(사람 녹화 — `tars-files`: column에 뜸 · 방향키 · `Cmd+L` 한글 경로 · `Cmd+K` · `Cmd+C` → 셸 `Cmd+V` · 메뉴 바 · 강조 애니메이션. 장면은 toolkit 체인
      판정 15~34가 돈다). 녹화 A(둠)도 아직 안 찍었다
- [ ] 녹화 B(사람 녹화 — strip + SDL3 column + 클립보드 + 한글, 조사 `wy-m5/research.md` 6절 끝에 보일 것)
- [x] 소개 페이지: SW · PT · WY · TK · CR과 0.3.0 release를 넣었다(2026-11-22). 영상은 안 찍었다 — 녹화 A~D가 그 몫
- [ ] 게이트 밖으로 남긴 것: 끄는 선택 중 키로 viewport가 옮기면 누른 pane이 화면 밖일 수 있다(기억 `project_strip_workspace`)
- [ ] 0.2.3은 프리릴리스라 소개 페이지 `releases`에 안 넣었다 — 사용자가 원하면 넣는다
- [x] `main`의 것을 0.3 줄로: rebase(사용자 2026-11-22). `main`의 `4782c9d`(PT-M0 — initrd에 fdisk · cfdisk, 클라우드 세션 · PR)
      위로 이 브랜치 123개를 옮겼다. 충돌은 문서 넷(HANDOFF · completed · initrd-criteria · lessons)뿐, PT의 행 · 절은 끝에 다시 넣었다
- [x] rebase 뒤 루트 게이트(2026-11-22, `out/gate-logs/20261122-093758`, 57분 15초 · lanes 2,253초): 36/37 — tools 검사 29
      (sfdisk → `fdisk -l` → cfdisk) 초록. 빨간 하나는 `bluetooth`의 `btvirt` general protection fault(`carryover.md`의 간헐,
      KH-M1 · CR-M1과 같은 모양), 같은 산출물로 체인만 다시 돌려 PASS(3분 47초)
- [ ] 실기(사용자, 맥북 에어 2011 — 0.3.0 full 판): 링크 칸 · GPU 데모(`project_link_status` · `carryover.md` DY 절), SW의 strip(`Cmd+R` 등), Wayland 앱 셋(`tars-files` · `tars-doom` · `tars-browser`)
- [ ] 이월: janet 1.43.0(AVX2), 위임 결정(CE 4~7, LT 2), memcpy · memset glibc 측정, 클라우드 브랜치 정리, DC-M2 boot 7 여유

## 핵심 파일

- `docs/specs/2026-11-18-tars-strip-workspace-design.md` — SW design. 확인 절 여덟과 "확인이 남긴 결정거리" 가~라. 결정 · milestone은 비어 있다
- `docs/specs/2026-11-18-tars-app-layer-requirements.md` — 결정 열셋 · R-SW · R-KEY · R-WIN · R-WY · TK · CR
- `docs/plans/2026-11-18-tars-app-layer-roadmap.md` — 순서, 서브프로젝트마다 확인 절에 넣을 것
- `terminal/src/layout.zig`(362줄) — 지금 트리. 바깥이 아는 것은 `Rect` · `Hit` · `Dir` · `Side` · `MAX_LEAVES` · `Tree`의 메서드 열 · `clampInto`
- `terminal/src/layout_test.zig` — 검사 15. 그대로 9 · 길만 다시 3(9 · 10 · 11) · 모양 다시 3(4 · 5 · 15)
- `terminal/src/main.zig` — `Workspace` `:1663`, `applyLayout` `:1801`, 분할 · 순환 · 이웃 `:4763-4803`, 닫기 `:5047`, 포인터 `:3457` · `:3528` · `:3554` · `:3590`,
  `renderBackdrop` `:476`, `dumpPane`의 `pane>` 줄 `:1879`
- `pane/check.sh`(검사 2 · 5 · 16 · 6이 모양을 본다) · `pointer/check.sh:866-920` · `:1989-2007` · `dictation/check.sh:786-814` — `0 | 1`의 `rect=78,0 77x47`
- `terminal/src/status.zig`의 `statusText` — `3/7` 칸이 설 자리(`W2` 옆, 꼬리 길이 셈 주의). SW-M2의 일
- `../tars-doom` — `ozkl/doomgeneric`의 fork(https://github.com/soomtong/tars-doom). WY-M0에서 쓴다
- `docs/decisions/project_app_layer_vision.md` · `project_branch_lines.md` · `feedback_herdr_subagents.md` · `project_release.md`(0.2.3 절, 절차 6)

## 다음 에이전트에게

1. `git branch --show-current`가 `app-layer-0-3`, 트리가 clean인지(`1cd8250` 뒤, WY-M1 단계 B가 진행 중이면 그 변경). `herdr --skill`을 다시 읽는다(Claude Code를
   업데이트했으면 판이 바뀌었을 수 있다). `herdr agent list`로 `sw-impl`(`w3J:p8`) · `wy-research`(`w3J:p9`)가 살아 있는지 —
   업데이트로 죽었으면 새로 띄운다. WY 맥락은 `wy-research`가 갖고 있었다(쓰던 scratch는 이전 세션 scratchpad의 `wy-research/`,
   요지는 design 확인 절과 plan 확정 6의 메모에 옮겨 두었다).
2. 단계 C를 맡긴다 — plan `docs/plans/2026-11-19-tars-wayland-server-wy-m0.md`의 확정 10 · 11과 "새 체인 `wayland`". 긴 보고는 파일로 쓰게
   한다(Herdr의 `agent read`가 긴 보고의 앞을 못 담는다).
3. 그리기를 바꾼 단계는 체인 뒤 `grep -rah 'terminal: verify>' out/gate-logs/<체인> | grep -av ' ok us=' | grep -av ' on bytes='`.
4. 게이트 로그는 `out/` 밖에. 종료 코드는 파이프로 가리지 않는다. bluetooth `btvirt` 빨강은 알려진 간헐.
5. 진행 방식은 CLAUDE.md의 "설명 → 실행 → 설명". 사용자 위임(2026-11-18): 주요 결정은 Claude가 정하고 design에 이유를 적는다.
6. 이 브랜치의 이번 세션 commit들(`cac1858`~)은 push하지 않았다.

## 완료된 작업 (2026-11-14, 0.2.2 공개 — 앞 세션)
- [x] OD-M0 odin(`c07e944`) · rust 1.100.0(`0a0363e`) · `make iso-full`(`e0cb758`) — 닫기 `c07b325`
- [x] TU-M0 도구 판올림(`bc48393`) — 닫기 `c1b90ed`
- [x] 0.2.2 절차 1~5: `VERSION`(`16a1072`), 루트 게이트 34/34, tag, ISO 셋 · smoke · 해시(`4aaeb2d`)
- [x] `main` · `v0.2.2` push(사용자 "릴리즈 태그를 붙이도록 할게")
- [x] DY-M3 GPU 데모 판(`c30a838` · `4a82e6e`): gpu 묶음 안의 autorun 조각(얹힌 묶음이 base · gpu 둘뿐일 때만), display 체인 판정 12a,
      `tars-0.2.2-gpu-x86_64.iso`(474,527,744 B) — 설치 smoke에서 첫 패널이 데모를 화면 가득 띄웠다(screendump)
- [x] GitHub release v0.2.2: ISO 넷(기본 · nonative · fakesteak · gpu) + SHA256SUMS, 노트 `out/release-0.2.2/NOTES.md`. 다시 받아 `shasum -c` OK 4/4, 받은 것은 지웠다
- [x] 소개 페이지 `data.js`(절차 7), 기록 `217d923`(project_release · completed · MEMORY), draft release 삭제 `8eaa090`
- [x] 겹친 ISO 사본 정리(약 4.8GB) — 남은 것: `out/release-0.2.2/`(올린 넷) · `out/tars-0.2.2-full-x86_64.iso`(= `out/tars-full.iso` 하드 링크, 2.1GB)

## 완료된 작업 (2026-11-13~14, DY-M2 — 로컬 세션)

- [x] 조사: Debian trixie amd64 컨테이너에 깔아 쟀다 — `libsdl3-0`이 Mesa · LLVM을 통째로 끌어온다(228MiB → zstd15 69MiB). SDL 3.2.10 소스:
      Debian 빌드는 libudev를 dlopen해 `/sys`를 훑는다(힌트 갈래는 컴파일되지 않는다) — 기억 15를 고쳤다. plan `ec302fc`.
- [x] Task 1 `ec26a23`: 묶음 `gpu`(68MiB, 열셋째), devtools 체인 PASS — ISO 2,064,447,488 B. 첫 판은 체인 중에 Task 2를 넣어 멈췄다(lead).
- [x] Task 2 `9c90a92`: `tars-gpu-demo`(init/, glibc 동적, dlopen, SDL 타입은 손으로). `SDL_Quit` 뒤 `exit_group` — `main`에서 돌아가면 Mesa ·
      LLVM 소멸자로 탈출 조합의 2초를 넘겨 SIGKILL을 받았다.
- [x] Task 3 `e5152a1`: display 체인 부팅 3(홈 디스크에 base · gpu), 판정 11~15. QEMU는 `kmsdrm` · `opengles2` · `llvmpipe`, 약 2fps, 키는 힌트 없이.
- [x] Task 4 `6ac4591` · 닫기: `tars-help desk`, plan 결과 · design · 기억 · completed · carryover, 체인 이름 `DY-M2`.
- [x] 루트 게이트: 34/34 첫 판 PASS(약 33분, 잘린 줄 0, `out/gate-logs/20261113-150007`). DY 157초.

## 완료된 작업 (2026-11-13, DY-M1 — 로컬 세션)

- [x] 사용자 결정 둘(추천안): 키보드는 양보 동안만 손님 uid(`input` 그룹 없음), 탈출 `Ctrl+Cmd+Backspace` — design 결정 8a · 8b, 그리고
      결정 11(master 없이 뜬 terminal은 기다린다). `ab89307`.
- [x] Task 1 `c712a42`: `input.watchEscape`. Task 2 · 3 · 4 `72b854f`: 양보 중 키 · 누름을 셸에 안 넣음, SIGTERM → 2초 → SIGKILL,
      `/dev/input/event*`의 주인 넘기기 · 되돌리기, `error.NotMaster` · DIRTYFB 다시 묻기 · 손님 없는 기다림. Task 5 `7ca3cbb`:
      `tars-kms-fill --keys`, 도움말. Task 6 `31b877b`: 체인 `display` 판정 열 · 부팅 둘(3분 58초).
- [x] Task 7 조사: SDL3 evdev에 `EVIOCGRAB` 없음, libudev 없이는 `SDL_EVDEV_DEVICES` 힌트만 — M2의 몫.
- [x] 루트 게이트: 34/34 첫 판 PASS(34분 29초, prebuild 348초 + lanes 1,578초, 잘린 줄 0, `out/gate-logs/20261113-120251`).

## 완료된 작업 (2026-11-13, DY-M0 — 로컬 세션)

- [x] Task 1 `e0d5c0c`: `video`(44) 그룹, init이 `/dev/dri`를 `root:video 660`으로(`init/src/devnode.zig` — `openToAudio`를 일반화),
      셸의 보조 그룹 셋. home 체인이 `video:x:44:hpuser`도 본다.
- [x] Task 2 `79b8611`: terminal의 `/run/tars/display.sock`과 `yield.Machine`(ours · yielded · waiting), `dropMaster` · `setMaster`, 양보 중
      그리기 멈춤. plan 밖의 `drm.open` `O_CLOEXEC` — 화면 셸이 master인 card0 fd를 물려받고 있었다(빨강 판 `d2-1`로 확인).
- [x] Task 3 `d06d91c`: `tars-fullscreen`(connect → yield → ok면 연결을 쥔 채 exec) · `tars-kms-fill`(dumb buffer 한 색). 체인이 잡은
      손님 쪽 경합(send EPIPE여도 답을 읽는다)을 고쳤다.
- [x] Task 4 `7f35d6f`: 체인 `display`(부팅 1회, 판정 일곱, 3분 안팎), `screendump` · `ppm_ink`를 `gate_lib.sh`로. fullscreen · hidpi 다시 PASS.
- [x] 루트 게이트: 34/34 첫 판 PASS(34분 58초, prebuild 356초 + lanes 1,597초, 잘린 줄 0, `out/gate-logs/20261113-103302`).

## 완료된 작업 (2026-11-11~12, LT-M0 · CE-M0~M2 · 0.2.1)

- [x] 조사: 서브에이전트가 바깥 사실(moby 29.9.3 소스 · check-config · runc · bwrap · Codex · Homebrew · 6.18 Kconfig)을, lead가 게스트
      실측을. 핵심 — initramfs 루트에서 `pivot_root`는 EINVAL이고 루트를 자기 bind로 덮으면 된다(정적 프로브로 앞뒤를 봤다).
- [x] LT-M0 `903bd81` · `3c71b5f`: `hostname=`(기본 `tars`, 갈래 now), `ping`과 `ping_group_range`, `DMIID`, Landlock, sudo
      `timestamp_type=global`, `MAX_FILE` 8192. 프롬프트가 두 칸 줄어 체인 열둘의 판정을 고쳤다. 기억 `project_little_things`.
- [x] CE-M0 · M1 `c410002`: init `rebindRoot`(mountEarly 맨 앞)와 cgroup2 mount, 커널 옵션(namespace · cgroup v2 · seccomp · BPF ·
      bridge · NAT · inotify), bzImage 11,486,208 → 12,190,720 B. tools 검사 27 · 28.
- [x] CE-M2 `ec3ea14` · `3be23ba`: 묶음 `container`(Docker 29.9.3 static에서 `ctr` 뺌 · compose · buildx · bwrap · socat, 101MiB),
      서비스 템플릿, 방화벽이 자기 표만 짓고 지운다(`flush ruleset`이 Docker의 표를 지웠다 — 서브에이전트가 찾았다), `firewall=on`의
      forward 체인(커밋 뒤 자동 보안 검토가 짚었다), devtools 체인의 판정, 안내(`tars-help devtools` "컨테이너" 절 · running-tars).
      프로브(망 있음): hello-world · alpine · nginx `-p` · `--memory` · compose · `codex sandbox`. 기억 `project_container_environment`.
- [x] 루트 게이트 32/33(34분 51초, 잘린 줄 0, `out/gate-logs/20261111-162704`) — pm의 프롬프트 판정 한 줄(LT가 놓침), 고친 뒤 단독 PASS.
      그 앞의 두 판은 시작 2분 안에 멈췄다: 하나는 forward 체인을 넣으려고 내가 멈췄고, 하나는 입구 검사가 config 체인의 `grep -q`를 잡았다.
- [x] 0.2.1: `v0.2.1` → `4a26f01`, ISO 셋 · SHA256SUMS, smoke 셋, 받아서 대조 OK, 소개 페이지. 숫자는 기억 `project_release`의 0.2.1 절.

## 완료된 작업 (2026-11-12, LD-M0 — 묶음 사이 중복 · emacs · fakesteak)

- [x] 조사: 열한 묶음을 docker volume에 풀어(macOS 바인드는 대소문자로 부딪힌다) 같은 경로 · 같은 내용 288MiB(전부 base와), 다시 구워 −84.8MiB,
      emacs를 빼면 −60.9MiB 더. design `165b1b8`(plan 함께).
- [x] `d6cd805` 지우기 · init base 먼저 · `make_iso` 막음 · `devlayer/standalone-bundles`, `46b246d` emacs-nox 뺌, `a59f39e` fakesteak 기본 판(자동 실행은
      base가 없을 때만 — util에 같은 줄은 manifest 이름 중복 검사에 막혔다), `7ee5257` · `92394ac` · `a390daa` 체인의 묶음 목록 · 수.
- [x] devtools 체인 PASS(셋째 판 — 앞의 둘은 체인에 박힌 묶음 목록 · 수), 묶음 1,908 → 1,762MiB, `tars-dev.iso` 1,992,007,680 B(2GiB까지 148MiB).
      루트 게이트 33/33 첫 판(36분 13초, 잘린 줄 0, `out/gate-logs/20261112-110630`). 기억 `project_layer_dedup`.

## 완료된 작업 (2026-11-12, GU-M0 — ghostty vt-1.0.1)

- [x] design `3519394` · plan `515d36c` · 구현 `44a986e`: `GHOSTTY_SHA` → `108cacb`(태그 `vt-1.0.1`), `GHOSTTY_SHA256` `2c276d3e…`. 우리 코드 0줄.
      tarball 두 번 같은 해시 · `git archive`와 `diff -rq` 0. `zig build test` 89/89, `make quick` PASS, `terminal` +308KB(15,631,576 B).
- [x] 루트 게이트 33/33 첫 판(35분 33초, 잘린 줄 0, `out/gate-logs/20261112-073112`).
- [x] 검토: 처리량 +4.6~8.6%(aarch64 벤치)지만 화면 시간에서 vt 몫이 작다 — 얻는 것은 resize · scrollback 수정. 첫 답에서 "memset/memcpy
      변경은 무관"이라 했다가 사용자가 물어 확인하니 틀렸다 — 그 glibc 돌리기는 Zig 모듈로 안 오지만 우리 terminal은 대상이다.
      기억 `project_ghostty_glibc_mem`. 닫기: design Status · plan 결과 · completed · `reference_ghostty_source` · `project_zig_upgrade` · MEMORY.

## 완료된 작업 (2026-11-12, cyber 0.4.7)

- [x] `4a26f01`: manifest의 cyber 세 줄(GitHub digest `585aa652…2f2e`)과 주석 · `devtools/check.sh`의 실패 글자. 0.4.7부터 표준 모듈이
      실행 파일 안에 있어 tarball은 `cyber` 하나다(`src/` 없음). `NEEDED` 다섯 · `RUNPATH $ORIGIN` 같음, `%ymm` · `%zmm` 0.
      호환되지 않는 문법 변경(`#[generator]` · `@name` · `fiber`/`suspend`)은 체인의 예제에 안 걸린다.
- [x] `make quick` PASS, devtools 체인 PASS(빌드 뒤 719초, cyber 564ms). 0.2.1 기본 판에 실었다 — 기억 `feedback_release_iteration`의 0.2.1 절.

## 완료된 작업 (2026-11-11, cyber 0.4.6)

- [x] `9a37cf0`: `devlayer/manifest.toml`의 cyber 세 줄(version · url · sha256 = GitHub digest `c1250823…9116`). 받은 tarball을 0.4.4와 대조 —
      배치(`cyber` + `src/` 15) · `NEEDED` 다섯 · `RUNPATH $ORIGIN` 같음, `%ymm` 0(`%xmm` 4만여로 디스어셈블은 됨), `src/`는 `core.cy` 하나만 바뀜.
      체인 판정은 판 글자를 안 봐 `devtools/check.sh`는 그대로.
- [x] `make quick` PASS, devtools 체인 PASS(빌드 뒤 635초, `tp-cy: tp-cyber-42-4` 530ms). 루트 게이트는 안 돌렸다 — 묶음을 쓰는 체인은 devtools 하나.
- 0.4.4 릴리스는 11-10 11:24Z에 다시 올라와 해시가 바뀌었다(`8089e9…` → `8b608d…`) — 그래서 `9a37cf0` 전의 `main`은 캐시 없는 기계에서
  dev layer 받기가 멈췄다. 사용자: 자기 실수라 기억에는 남기지 않는다.

## 완료된 작업 (2026-11-10, SS-M0~M2 — SS 닫힘)

- [x] design `62a2ca8`(사용자 결정 둘), M0 측정 `083f178`: QEMU에서 서버 다섯의 끄기 — 진짜 길은 모두 1.5초 안, postgres의 SIGTERM은 `psql`
      세션이 열리면 안 끝나고(INT는 0.3초) mysqld는 INT를 무시. 첫 판은 프로브 버그로 버렸다(기억 `project_service_stop`의 함정 셋).
- [x] M1 `24485da`: `# tars-stop: SIG SECONDS`(services.zig `findStop` · `parseStop`), `Child.stop_sig` · `stop_grace`, `power.shutdown`의 서비스 먼저,
      `tars-service` 멈춤 기다림 65초, 템플릿 셋, `docs/help/services.md`, devtools 체인(세션 열린 stop 442ms · poweroff 1,335ms · 부팅 3 복구 없음).
- [x] M2 `ad0cb20`: `trust.runWithin`(그룹 · `kill(-pid)`), `trust_test`가 옛 동작에서 빨강을 본 뒤 초록(손자까지 328ms).
- [x] 루트 게이트 33/33 첫 판(33분 41초, 잘린 줄 0, `out/gate-logs/20261110-144913`). 닫기: design Status · plan 결과 셋 · completed ·
      기억 `project_service_stop` · `MEMORY.md` · 소개 페이지.

## 완료된 작업 (2026-11-10, GV-M0 — GV 닫힘)

- [x] 조사(호스트 0.17.1, scratchpad 사본): Zig 0.17.1은 우리 코드를 안 깬다. ghostty `vt-1.0.0`(`0fa3d57`)이 깨는 것은 `vt.zig:191`의
      `@fieldParentPtr` 하나(정렬). CI는 이미 빨갰다 — CO-M1이 `zig fmt` 어긋난 세 파일을 남겼다(0.17.0 CI도 같은 빨강).
- [x] design · plan `d756b79`(사용자 "ok go"). `695be61` fmt(`reload.zig`는 주석을 모아 격자에 넣었다 — 사용자 "can apply zig fmt? any reason?"),
      `c759ba7` Dockerfile · `checks.yml` 해시 둘, `7c853e6` vendor SHA · sha256(두 번 받아 같음, `git archive`와 트리 같음) · `@alignCast`.
- [x] 컨테이너 terminal `zig build test` 89/89 · init 47/47. 루트 게이트 33/33 첫 판(33분 43초, 잘린 줄 0, `out/gate-logs/20261110-130631`).
      닫기: design Status · plan 결과 · completed · 기억 `project_zig_upgrade`의 GV 절 · `MEMORY.md`.

## 완료된 작업 (2026-11-10, CO-M0 · CO-M1 — CO 닫힘 · fakesteak 데모 draft)

- [x] 조사: fakesteak은 `?25l`을 보내는데 렌더러가 안 봤다. "깜빡임"은 한 프레임을 쓰는 도중의 커서 칸이 매 프레임 다른 자리에서 반전된 것(QEMU 5초 70곳).
      사용자가 "스펙 확인" 쪽을 골랐고(design `970ecbf`), 깜빡임은 빼고 모양 변경을 넣었다.
- [x] CO-M0 `7684a0d`: `computeShellCursor`가 `state.cursor.visible`을 본다(조합 중 무시). vt_test 130~133, render 검사 38 · 39(fish가 명령마다
      `?25h`를 보내 `printf …?25l; sleep 5`로 본다). render 단독 2회 PASS, probe 70곳 → 0곳.
- [x] CO-M1 `c3e52ed`: `cursor_shape=` 키(argv 15번 칸, lib-vt `default_cursor_style`), 시스템 vimrc의 `t_ti` 한 줄, 새 체인 `cursor`(CO-M1, monitor 45506).
      놓친 짝 셋을 게이트가 찾았다(argv 리터럴 일곱, 키 수 검사 셋, `cut_log_lines`의 B 예외 정규식) — plan 결과 2 · 1 · 6.
- [x] 루트 게이트: 1판 26/33(잘린 줄 B 여섯 + DC-M2), 2판 31/33(DC-M2 · TP-M1), 3판 33/33(1,926초, `out/gate-logs/20261110-090819`). DC-M2 · TP-M1은
      호스트 부하였다 — 두 initrd를 같은 조건에서 번갈아 재 차이 0, 이 저장소의 예전 세션이 macOS에서 돌린 init `services_test`가 10일 넘게 CPU 하나를
      먹고 있었다(사용자 "sure kill it"으로 PID 98337만 멈췄다). 닫기 `6625cc2`(design Status · completed · 기억 `project_cursor_options` · CU 비목표 셋).
- [x] 데모: `make dev-layers DEV_LAYERS=fakesteak`(stamp 지우고) → `make iso ISO_LAYERS="fakesteak"` 188초 → `tars-demo-fakesteak-20261110-x86_64.iso`
      144,089,088 B, sha256 `90b7c270…1036`. QEMU(`out/co-release/probe.sh`): `TARS 0.2.0+6625cc2`, 설치 → NVMe 부팅 → 전체 화면 비 65프레임 모두
      `drawn=none` → Ctrl+C 뒤 프롬프트에 커서. `gh release create … --draft --prerelease --latest=false`, 새 디렉터리에 받아 `shasum -c` OK.

## 완료된 작업 (2026-11-10, 0.2.0 릴리스)

- [x] 사용자 "soomtong/cci new version. soomtong/cyber lang new version." — cyber 0.4.3 → 0.4.4, cci 0.6.1 → 0.6.2(`0db7fb0`, manifest 표 둘 +
      게이트의 `cci 0.6.2` 판정 둘). sha256 = GitHub digest, tarball 배치 · NEEDED · `%ymm` 수가 앞 판과 같음. devtools 체인 PASS(1,134초).
- [x] 사용자 "remove dev release (pre-release) builds in github" · "remove fakesteak of dev version" — `dev-20261106` · `dev-20261108` ·
      `dev-20261109` · `demo-fakesteak-20261109`의 release를 지웠다. 태그 넷은 남겼다(기억이 가리키는 커밋 기록).
- [x] 사용자 "release 0.2 build. tag it and publish it", "include 2 iso file, barebone, and basic build", "include fakesteak iso file too".
      `3d84d27 Release 0.2.0`에서 루트 게이트 32/32(2,096초) → `v0.2.0` → barebone · fakesteak · 기본 판 ISO 셋, smoke 셋 `TARS 0.2.0`(꼬리표 없음),
      묶음 출처 기록 `v0.2.0`. 크기 · sha256은 기억 `project_release`의 0.2.0 절. fakesteak은 기본 `DEV_LAYERS`에 없어 따로 구웠다(절차 3에 적음).
- [x] 노트의 체크섬 명령은 `shasum -a 256 -c --ignore-missing SHA256SUMS` — 셋 중 하나만 받으면 맨 `-c`가 `FAILED open or read`로 1을 낸다.
      소개 페이지(`app.js`)의 다운로드 명령도 같이 고쳤다.

## 완료된 작업 (2026-11-09, FU-M1 — FU 닫힘)

- [x] plan `6dc3d73`(사용자 "Ok"), 구현 `d3ea489`: `terminal/src/winops.zig`(상태 넷의 `Scanner`, 바이트는 그대로 넘긴다) · `winops_test`(120 판정, 빨강 하나 확인),
      `Pane.winops`, `readPanes`가 요청을 접어 두고 루프 뒤 한 번 `setFullscreen`. 체인 `fullscreen` 부팅 B 판정 7(printf `10;1t` 켜기 · `10 t` · `1;10 t` 무시 ·
      `10;2t` 끄기), `CHAINS`의 이름 `FU-M1`. 체인 단독 2회 PASS(3분 0초 · 3분 2초).
- [x] probe(`out/fu-m1/probe.sh`, 데모 ISO 설치 → NVMe 부팅)가 빨강 둘을 찾았다: Ctrl+C 뒤 끄기 printf가 안 돈다(대화형 셸이 SIGINT로 죽은 job 뒤를
      취소), 160 → 155열 reflow가 비 세 줄을 남긴다. 조각을 `sh -c 'trap : INT; …; printf "\033[10;0t\033[H\033[2J\033[3J"'`로(`dbb6151`). 셋째 판 PASS.
- [x] 사용자: "welldone. clean up them all." — 잔상 지우기 · 루트 게이트 · 닫기(design Status · plan 결과 · completed · 기억 `project_fullscreen` ·
      `MEMORY.md` · desk.md 한 줄 · 소개 페이지). 루트 게이트 32/32(`make gate` 36분 23초 — 개발 도구 묶음 굽기 포함, prebuild 378초 + lanes 1,660초, 잘린 줄 0, `out/gate-logs/20261109-112727`) — 첫 판은 입구 검사의 오탐으로 멈췄다(plan 결과 4, `6884678`).

## 완료된 작업 (2026-11-09, FU-M0)

- [x] 사용자가 정한 것: 감추는 것은 여백 + 상태 줄, 켜는 길은 `Cmd+Ctrl+F`(처음 `Cmd+Shift+F`라 했다가 고쳤다)와 `tars.conf`의 `fullscreen=on|off`,
      납품 묶음은 `CSI 10;1 t`. design "confirmed".
- [x] FU-M0: `terminal/src/geometry.zig`(격자 자리 셈 · 사각형 자르기, geometry_test), 파일 수준 `grid_origin`, `setFullscreen`(모든 워크스페이스
      `applyLayout`, 통째 프레임), `fillRect` 자르기, 격자 버퍼 넷을 전체 화면 크기로, `screen_args` 14번 칸(ARGC 15), init 키 · 로그 · reload 갈래,
      안내(desk.md · config.md), 체인 `fullscreen/check.sh`(FU-M0, monitor 45505). 단독 2회 PASS, 루트 게이트 32/32(33분 18초, 잘린 줄 0).
      plan과 다른 일곱 자리는 plan 결과 절.

## 완료된 작업 (2026-11-09, MF-M0 — MF 닫힘)

- [x] 사용자가 정한 것: 변환기 Zig, 생성 TSV는 산출물(커밋 안 함), 범위는 manifest 하나. design 승인 "confirmed".
- [x] 출처 `devlayer/manifest.toml`(1,199줄, 도구 129), 변환기 `devlayer/manifest-gen.zig`(단위 검사 넷), `make dev-layers` 첫 단계 ·
      `make quick` 단계 8, 옛 `devlayer/manifest.tsv` 지움. 묶음 열한 개가 옮기기 전과 내용이 같다 — sqfs sha256은 출처 기록
      (`git describe --dirty`) 한 줄 때문에 커밋마다 달라서, 그 한 파일을 빼고 풀어 대조했다(plan 결과 1, 기억 `project_manifest_format`).
- [x] 소개 페이지(`gh-pages`의 `data.js`)에는 안 넣었다 — 빌드 내부라(권한 대로, 사용자 "Commit and go next").

## 완료된 작업 (2026-11-09, BB-M0 · BB-M1 — BB 닫힘)

- [x] BB-M0 `b1a13fb`: barebone ISO 143,751,168 B(196초), smoke `0.1.4+3a0fae1`, 배포 절차 3 · 5 · 6이 두 ISO, 안내 한 줄.
- [x] 사용자: "BB 마일스톤 먼저", "gh pages 검증이 필요한 경우 스스로 push 해도 됩니다" — 소개 페이지 `695fca3` push.
- [x] BB-M1 `3151e37`: manifest 한 줄 · 조각 둘(`devlayer/files/fakesteak/etc/`), 묶음 323,584 B, 납품 ISO 144,082,944 B, QEMU probe(`out/bb-m1/probe.sh`)
  — 첫 패널 자동 실행 · Ctrl+C로 셸 · 새 셸에서 다시 안 뜸, 화면 세 장(`out/bb-m1/*.png`).
- [x] 사용자 요청으로 데모 릴리스 `demo-fakesteak-20261109`(프리릴리스, sha256 `370ead60…c070e`, 받아 `shasum -c` OK).
- [x] BB 닫기: design Status · `completed.md` · 기억 `project_minimal_iso` · `MEMORY.md` · 소개 페이지.

## 완료된 작업 (2026-11-09, TP 닫기 · BB design)

- [x] 사용자가 `dev-20261109`를 MacBook Air 2011에 갱신 설치해 확인("대부분 성공 … '완료' 상태로 변경해도 될 수준"). 첫 USB의 Limine PANIC은
  USB 용량 부족으로 ISO가 덜 써진 것(사용자 확인). 기록은 `project_release_0_2` "실기 확인".
- [x] TP 닫기(TP-M12 plan 결정 F): design `Status:` 닫힘, PM design 결정 4 덧붙임, `carryover.md` 패키지 매니저 항목(접두사 TP는 쓰였다),
  `running-tars.md` "안 되는 것"에 USB 라이브 · 작은 USB 한 줄, `project_release.md` 절차 3에 판 올리기, `completed.md` 한 행, 기억 `project_dev_layer`,
  소개 페이지 `data.js`(NS-M0와 TP).
- [x] 사용자 결정으로 BB design(초안 → 확정): barebone ISO `tars-<ver>-barebone-x86_64.iso`(sshd 같은 기본 데몬 포함), 납품 실행 파일은 묶음 하나,
  첫 데모 fakesteak, 게이트는 smoke만, 부팅 때 자동 실행("멋지게 데모~") — 묶음의 셸 조각, init · terminal 코드 0줄. 기억 `project_minimal_iso`.

## 완료된 작업 (2026-11-09, TP-M12 마무리 · 프리릴리스)

- [x] 멈춘 자리의 원인: 거두는 `debian:trixie-slim`의 sources에는 trixie-security가 있다(짐작이 틀렸다). slim에 처음부터 깔린 zlib1g `-1+b1`을
  `apt-get install`이 올리지 않고 의존 폐포 단계가 그 옛 파일을 실었다. harvest.sh가 "설치 전" 앞에 `apt-get upgrade`. 아직 안 구운 묶음의
  낡은 `.paths`와 한 번 더 부딪쳐 그 여섯을 지웠다(빌드 산출물). 열 묶음 `differs=0`.
- [x] probe 한 판(`out/tp-m12/run-20261108-234431`, 컨테이너 시계 UTC): codex · omp · opencode 설치 rc 0, 화면 셸에서 이름으로, clear · tput, codex
  `--sandbox danger-full-access`가 맞는 값, opencode는 fish에만 PATH(안내 한 줄 더함). plan 확인한 것 6 · 7과 "결과" 절.
- [x] 커밋 `d623c89`(clear · tput · reset을 initrd에, harvest upgrade, xxd deb13u2) · `657ad36`(결과 · 안내). 루트 게이트 31/31, 33분 14초
  (lanes 1,508초), 잘린 줄 0, `out/gate-logs/20261108-235823`.
- [x] 프리릴리스 `dev-20261109`(공개 프리릴리스 — draft 아님, Latest는 0.1.4 그대로). 숫자는 `docs/decisions/project_release_0_2.md`.

## 완료된 작업 (2026-11-08, NS-M0 — GitHub 장애를 기다리는 동안)

- [x] design `f6b1eb2`(사용자 "넷으로 좁게 시작하자") · plan `f423011` · 구현 `97147f6`: `terminal/src/sprite.zig`이 E0B0~E0B3을 8x16
  비트맵으로, `font.find()`가 stb보다 먼저 묻는다. font_test 7절, render 검사 36 · 37(체인 끝). red → green 둘 다 봤다.
- [x] 루트 게이트 31/31, prebuild 480초 + lanes 1,668초, 잘린 줄 0, `out/gate-logs/20261108-131057`. 닫기(design Status · completed ·
  기억 `project_nerd_symbols` · carryover).
- [x] 사용자 지시로 기억: Zig 0.17 이상 — `**` 배열 반복 대신 `@splat`(`project_zig_upgrade.md`).

## 완료된 작업 (2026-11-08, TP-M11 — 할 일 3까지 단계마다 보고, 할 일 4부터 사용자 위임 "모든 결정을 너에게 위임한다. 설명만 잘 남겨줘")

- [x] plan 승인(사용자 "it's ok rest of them") + 체인 RAM 2048(사용자 "chain vm ram size can make larger") — `a548919`.
- [x] 할 일 1 `b7a72af`: server 묶음의 `etc/tars/services/{postgres,mysql,redis,nginx,caddy}` + `etc/tars/server/common.sh` · 설정 원본 넷. 컨테이너에서
  동시 시작 · 재부팅 흉내. 바꾼 것: postgres 조각 `/config/postgres.d`, 자체 서명 `/config/ssl/tars-selfsigned/{cert,key}.pem`(동시 시작 경합 →
  디렉터리째 `mv -T`), nginx · caddy 127.0.0.1, redis appendonly.
- [x] 할 일 2 `6d4a9e5`: `tars-service enable|disable`(판정 `init/src/service_link.zig` + `service_link_test`). 보안 검토 지적으로 postgres의 conf 덧붙이기를
  사용자로.
- [x] 할 일 3 `1fc0aff`: `kernel/trust/update-ca-certificates`(initrd), 원본 `/usr/share/tars/ca-certificates.crt`, 빈 `/usr/local/share/ca-certificates`,
  init `trust.zig`의 `refresh()`(`mountLocal` 뒤, `.crt` 있을 때만, 시한 5초) + `trust_test`.
- [x] 할 일 4~6 `148b111`: 체인 devtools 부팅 2 · 3(넷째 판 PASS — 첫 판 · 둘째 판은 체인 판정의 실수, 셋째 판은 `disable`의 진짜 버그: reload가 끈
  칸은 status에서 사라져 pid가 거둬지는 것을 기다리게 고쳤다). 빨강 (a) 컨테이너, (b) · (c) 체인 한 판. 안내 `tars-help devtools` 서버 절 ·
  `services` 장 · `running-tars.md` · design 결정 16.
- [x] 루트 게이트 31/31, prebuild 352초 + lanes 1,483초, 잘린 줄 0, `out/gate-logs/20261108-035525`. 마무리 커밋(plan 결과 · design Status 17판 ·
  기억 `project_server_persistence` · HANDOFF).

## 완료된 작업 (2026-11-08, TP-M11 조사 — 사용자가 셋을 정했다)

- [x] 조사: SV의 서비스 장치(`/config/services.d/<이름>` 실행 파일, root로 띄워 감독, 출력은 콘솔 — 그래서 (c) 로그 stdout은 이미 기본), sshd 선례(템플릿이
  준비 뒤 `exec`, `tars-config ssh on`이 링크), 부팅 순서(묶음 `etc/` 복사가 `services.d` 읽기보다 먼저), reload 결정 11(새 이름은 띄우고 사라진 이름은 멈춘다).
- [x] 설정 덧붙이기 실측(trixie 컨테이너): nginx `include *.conf` · redis `include *.conf` · caddy `import *.caddy`는 빈 · 없는 디렉터리 모두 통과,
  mysql `!includedir`는 없는 디렉터리면 `Fatal error in defaults handling` — 템플릿이 먼저 만든다.
- [x] 사용자 결정(2026-11-08): 서버는 TARS 사용자(uid 1000)로 돈다(서비스 계정 없음), 링크 · 디렉터리 · 첫 초기화는 서비스 템플릿이 한다(init 코드 0줄 —
  앞서 권한 "init의 범용 장치"를 뒤집었다, 기억 `project_server_persistence`의 (a) 문구는 plan이 고친다), 켜고 끄기는 `tars-service enable|disable`.
- [x] push: 사용자가 `gpu`로 `4d213c3`까지 올렸다. CI가 새 개발 컨테이너 이미지(`76bca5f6adc3`, gpg)를 굽는다.

## 완료된 작업 (2026-11-08, TP-M10 — 사용자가 조사 결과로 셋을 정하고, 구현 중 남은 결정을 위임하고 잤다)

- [x] 사용자 결정: mysql은 Oracle의 trixie apt(generic tarball은 `libaio.so.1`로 안 선다), nginx stable 1.30, redis.io 8.10. plan `c77eeb4`.
- [x] 종류 `vendor-repo`를 처음 세웠다: `devlayer/repos.tsv`(apt 한 줄 · 키 sha256 · 지문) · `devlayer/keys/*.asc`, URL 자리 `<저장소>/<패키지>`, harvest가 키 sha256을
  대조한 뒤 `signed-by=`. URI는 http(slim에 ca-certificates가 없다 — 서명이 지킨다).
- [x] 열째 묶음 `server`(166MiB, 패키지 67): postgresql-18 18.6(PGDG) · mysql-community-server-core/client-core/client 9.7.4 · nginx 1.30.6 · redis-server/tools 8.10.3 ·
  caddy 2.11.9(upstream). `devlayer/files/server/`: `/usr/local/bin` 링크 38(`mysqld` · `nginx` — `/usr/sbin`은 PATH 밖, postgres 36), `etc/mysql/conf.d/tars.cnf`,
  `PGHOST=/tmp` rc 조각 둘.
- [x] harvest가 새로 빼는 것: `/etc/postgresql/`(TARS에 없는 클러스터의 설정), ssl-cert가 거두기 컨테이너에서 만든 snakeoil 비밀 키 · 인증서 · 해시 링크와
  `usr/lib/ssl/private`, perl-doc 없는 거두기의 `perldoc` 자리표(base의 진짜와 부딪쳤다).
- [x] 체인 부팅 2에 서버 덩이(다섯을 사용자로 띄우고 응답 · 끄기 · man), 빨강 셋은 chroot · harvest에서. `tars-help devtools`에 "서버" 절(fish라 heredoc 없이,
  nginx는 상대 경로 + `-p`), `running-tars.md` 한 절, `tars-docs` 목록에 PostgreSQL · MySQL · Redis · Nginx. design 16판.
- [x] 루트 게이트 31/31, prebuild 354초 + lanes 1,455초, 잘린 줄 0. ISO 2,034,094,080바이트.
- [x] 덧붙임(사용자 "gpg … 검토하자" · "ssl-cert 같은 툴도" → "둘 다"): 개발 컨테이너에 gpg, `devlayer/keys.sh`(sha256 · 지문 · 만료 — `make quick` 단계 7과
  `make dev-layers` 앞), util에 mkcert 1.4.4(체인 덩이 — `openssl verify` OK). 게이트 31/31, lanes 1,494초. plan 끝의 "덧붙임" 절.

## 완료된 작업 (2026-11-07, FS-M0 닫기 — 다음 세션)

- [x] 루트 게이트 2회차 31/31, prebuild 356초 + lanes 1,454초, 잘린 줄 0, 로그 `out/gate-logs/20261107-135753`. PD-M4도 초록(1회차의 말없는 끝은 간헐, carryover 그대로).
  `tools`(UT-M3)의 `tars-help` 셋과 `install`(DC-M2)의 새 줄이 게이트 안에서 돌았다.
- [x] FS design `Status:` 끝남, plan "결과" 절, `completed.md` 한 행, 기억 `project_first_steps_guide` 끝 표시.
- [x] TP design 열린 질문 1 → "닫은 것"(15판): 사용자 "핵심은 이게 영속성을 가지느냐" — 서버(서비스) milestone이 맡고 (a) 링크 (b) `/config/<서버>.d` include
  (c) 로그 stdout을 채택. 새 기억 `docs/decisions/project_server_persistence.md`(그 plan에서 링크 장치를 범용으로 할지 물을 것).

## 완료된 작업 (2026-11-07, FS-M0 구현 — 사용자 "commit as you wish"로 게이트 2회차 결과 전에 커밋했다)

FS = First Steps. 사용자: "설치를 잘 마치고 나니까 뭘 해야 될지 모르겠어서 당황해." design `docs/specs/2026-11-07-tars-first-steps-design.md`(2판,
커밋 `b276ba9`), plan `docs/plans/2026-11-07-tars-first-steps-fs-m0.md`(커밋 `9f5bf22`, 확인한 것 1~5는 working tree). 사용자 결정: 찾는 길은
`tars-help` 명령 하나(motd · home 파일 없음), 한국어 존댓말(합니다체 — 구현 중 사용자 지시), 범위 넷, 일곱 장 · `glow -p` · 한국 기준 예시.

- [x] `kernel/help/tars-help`(bash, initrd `/usr/bin`) · 본문 `docs/help/{index,network,bluetooth,config,services,devtools,desk}.md`(initrd `/usr/share/doc/tars/`) ·
  `kernel/make_initrd.sh` 복사 · `init/src/install.zig` 새 설치 `done` 다음 줄 `tars-install: after the reboot, type tars-help for the first steps.`
- [x] `docs/help/check.sh`(quick_check 단계 6): 코드 블록의 `tars-config X` · `tars-service X`를 소스 `USAGE`와, `tars-help Y`를 장 파일과 대조. 빨강 봤다.
- [x] 체인: `tools` 검사 23(`tars-help --list` · `network | grep` · `nope` rc 1), `install`이 새 줄. 둘 다 혼자 PASS. `make quick` PASS.
- [x] 장을 쓰며 `running-tars.md`가 낡은 자리를 찾았다(plan 확인한 것 1 — `sudo` 빠짐, `lt` 별칭, 키 수, …). 장은 소스를 따랐다. `running-tars.md` 본문은 안 고쳤다(맨 위에 "기계 안은 tars-help" 세 줄만).
- [x] 사용자가 `/humanize-korean`을 돌렸다(light, 쉼표 8곳) → 이어서 존댓말로 다시 썼다. CLAUDE.md "끝내면 함께 고칠 것"에 `docs/help/` 한 줄.
- [x] 루트 게이트: 1회차 30/31 — `pointer`(PD-M4) 부팅 B 두 손가락 스크롤에서 말없는 끝(carryover 넷째로 적었다, 혼자는 초록). 2회차를 이 세션 끝에
  백그라운드로 돌렸으나 결과를 못 봤다(scratchpad 로그는 세션과 함께 사라진다) — 다음 세션은 `make gate`를 다시 돌린다(약 32분).
- [x] 커밋: FS-M0 구현 한 덩이, TP design 열린 질문 1 · carryover · HANDOFF는 따로.
- [x] 게이트가 초록이면 닫기(위 절, 소개 페이지는 남음): FS design `Status:`, `completed.md` 한 행, 소개 페이지(`gh-pages` `data.js` — `site/README.md`의 순서, 공개라 승인에 함께), 기억 파일 갱신, HANDOFF.
- FS와 별개로 커밋한 것: TP design의 "열린 질문 1"(서버의 데이터 · 설정 · 로그가 재부팅을 넘는 길 — `/etc` · `/var`는 RAM, 권한 방향 (a) 링크 (b) `/config/<서버>.d` include (c) 로그는 stdout),
  사용자 "That's a good idea"로 적어 둔 것. TP-M10 plan 전에 사용자와 닫는다.

## 완료된 작업 (2026-11-07, TP-M9 — 조사를 보고하고 사용자가 정했다, 구현 중 `tars-docs`를 사용자가 더했다)

- [x] 사용자 결정: docset은 Bash 하나만 싣는다(추천 목록은 tgz 약 1,000MiB — ISO의 2GiB 자리에 안 들어간다), 나머지는 망으로. 2GiB 한도 결정은 계속 미룸.
- [x] plan `962d78a`. 새 묶음 `docs`: dasht 2.4.0(GitHub 태그 아카이브, `hook=dasht`, dasht-server는 링크 안 함) · Bash docset(`into=dasht strip=0`) · w3m(debian).
  `DASHT_DOCSETS_DIR`은 기본값(홈) — 디렉터리 하나라 `/usr`로 잡으면 받기가 실패한다. rc 조각 둘(`devlayer/files/docs/etc/…`)이 홈에 Bash 링크를 둔다.
- [x] `tars-docs`(사용자 요청 — "설치한 언어 · 서버 · 도구의 문서를 한 방에"): `devlayer/files/docs/usr/local/bin/tars-docs`. 목록 열일곱, `get [-y] [이름…]`,
  판 고정 URL(Java SE25), tgz를 지운다. 서버 docset은 TP-M10이 목록에 더한다.
- [x] chroot가 잡은 결함: util의 sqlite 3.54는 `-line`이 `name: x`라 dasht-query-line의 파싱이 빈다 → 훅 `devlayer/hooks/dasht.sh`가 `-separator ' = '` 한 줄.
- [x] 체인 부팅 2에 M9 덩이(링크 · 찾기 · w3m -dump · man dasht · fish 조각 · tars-docs 목록과 망 없는 실패). 빨강 둘은 chroot로(plan 확인한 것 5).
- [x] design 14판(결정 19), `running-tars.md`의 "문서 — dasht와 tars-docs" 절. 루트 게이트 31/31, 31분 58초(lanes 1,426초), 잘린 줄 0. ISO 1.86GB, 묶음 아홉 1,637MiB.
- [x] 사용자 요청을 기억으로(`project_first_steps_guide`): 설치 뒤 "뭘 하지"에 답하는 첫걸음 안내 — 새 milestone(사용자 "새로운 마일스톤으로 하자").

## 완료된 작업 (2026-11-07, TP-M8 — 조사 · 구현을 단계마다 보고하며 사용자가 정했다)

- [x] 사용자 결정: 뺀다 — cloudflared · pandoc · pillow · tree · gron · jless · lisette · gdu · hunk(bun 런타임을 품어 util의 25%). vifm은 Debian(AppImage 장치 없음).
  ffmpeg를 더하고 ImageMagick · GraphicsMagick과 새 묶음 `media`로(GM 대 IM을 재 보고 — 둘 다). DuckDB를 더하되 1.5.6(2.0의 CLI는 x86-64-v3, 에어 2011에서 안 선다).
  alias `lt='eza -ls modified'` · `ltt='eza -ls changed'`(`24b8fc4` · 짝인 허용 목록 `8887989`).
- [x] plan `a40c0f7`. util에 upstream 42줄(sqlite는 SHA3 대조 뒤 sha256) + debian wget · libxml2(hurl의 NEEDED — libcurl.so.4는 initrd에), base에 ipcalc · vifm
  (perl에 기댄다 — rlwrap과 같은 이유), media에 ffmpeg 9.0(BtbN 공유 빌드, 월말 태그 고정) · imagemagick · graphicsmagick. `man1=`이 `.1.gz`도 받는다.
- [x] `make dev-layers`가 다섯 판 멈추며 고친 것(plan 확인한 것 2): `needed-ignore.tsv`의 넷째 이유 `exe-loaded`(ffmpeg의 libav*), `harvest-skip.tsv`에 vim 셋,
  harvest.sh의 skip 판정을 `${db:Status-Status}`로(잠재 결함), 편 alternatives의 대상이 skip 패키지면 그 링크도 빼기(`skipalt=`).
- [x] 체인 부팅 2에 60개 `--version` · 일하는 도구 여덟 · ffmpeg → ffprobe · magick · gm · man(`.1` · `.1.gz`), 부팅 3에 rg. 빨강 둘(plan 확인한 것 5).
- [x] 루트 게이트 31/31, 33분 13초(lanes 1,490초), 잘린 줄 0. ISO 1.85GB(2GiB까지 약 293MB), 묶음 여덟 1,632MiB.

## 완료된 작업 (2026-11-07, TP-M7 — 사용자가 조사 중 결정 둘을 정하고 남은 결정을 위임한 뒤 잤다)

- [x] 사용자 결정: "편집기 · 터미널 유틸리티 · 문서"를 셋으로(M7 편집기 → M8 util → M9 문서, 서버 · AI는 M10부터). emacs 자리는 `emacs-nox`,
  Doom Emacs는 사용자가 망이 있을 때 직접 깐다(mg를 물었고, Doom을 검토했다 — 시드는 안 섰다, 아래 "실패한 접근").
- [x] plan `d29f0ad`. 일곱째 묶음 editor(140MiB, 풀면 620MiB): mitos 0.1.3(`exe=ms`, 옆의 `runtime/` 문법 301개) · neovim 0.12.6(`man1=`) ·
  ttt 1.11.0(압축 없는 실행 파일 하나 — build.sh의 새 길, URL이 압축 확장자가 아니면 `bin/<도구>`에 0755, 선택 키는 안 늘렸다) · emacs-nox 30.1(Debian, 패키지 47).
- [x] harvest.sh: emacs-nox의 alternatives가 `/usr/bin/editor`(initrd의 vim)와 `ctags`(base의 universal-ctags)를 덮어 — 그 넷(man 포함)을 싣지 않는다.
  `common-licenses`로의 링크는 본문도 싣는다(emacs의 `etc/COPYING`). base · lang-script를 다시 거뒀고 숫자는 그대로.
- [x] 체인 부팅 2에 ms(health) · nvim(treesitter · 고쳐 쓰기) · emacs(batch, native-comp · treesit · 저장) · ttt(`--exec`) · man, 부팅 3에 nvim. 빨강 둘(plan 확인 4 · 5).
- [x] 루트 게이트 31/31, 30분 11초(lanes 1,356초), 잘린 줄 0. ISO 1.51GB. `EDITOR`는 vim 그대로(맡아 정한 것 — plan).

## 완료된 작업 (2026-11-06, TP-M6 — 같은 세션, 사용자가 "단계별로 진행하면서 점검"을 요청)

- [x] 조사 네 단계(erlang · elixir · gleam · erlang man)를 하나씩 보고하고 plan `d6735bd`. 구현은 다섯 단계(빌드 장치 · 재료 · chroot · 체인 · 게이트)로 나눠 보고.
- [x] 여섯째 묶음 lang-beam(84MiB): erlang OTP-29.1.2(builds.hex.pm ubuntu-24.04, 훅 `otp-install.sh`가 `Install -cross -minimal`) + man(GitHub
  `otp_doc_man`, `erl -man`), elixir 1.20.5(`elixir-otp-29.zip`, 훅 없음), gleam 1.19.2(musl, 훅 `gleam.sh` — `bin/gleam`은 런처).
- [x] gleam 오프라인(사용자 결정): 새 종류 `hex`(`devlayer/hex/gleam-seed.lock` → `seed/packages/<SHA>.tar`)와 시드 `manifest.toml`. 런처가 캐시를 채우고
  `gleam new` 뒤 `manifest.toml`을 넣는다. build.sh가 시드 manifest의 `outer_checksum`과 잠금 파일을 대조한다. 새 선택 키 `man1=`(키 다섯 — 한도).
- [x] 위험 1(BEAM JIT): OrbStack(qemu-user)에서 새 프로젝트의 첫 `mix test`가 Illegal instruction으로 죽었지만 체인(SandyBridge)에서는 세 판 모두 통과 —
  에뮬레이터의 CPUID 탓으로 본다(plan 확인한 것 4 · 6). 실기 확인으로 남긴다.
- [x] 루트 게이트 두 판: 1회차 30/31(BT-M2의 `btvirt` crash 간헐, 세 번째 — `carryover.md`), 2회차 33분 38초 31/31, 잘린 줄 0. ISO 1.36GB.

## 완료된 작업 (2026-11-06, TP-M5 세션)

- [x] TP-M5 plan `9a04566`(조사 뒤 사용자 결정 둘: scala3를 뺀다, cci · glc로 util 묶음을 연다). 구현은 이 HANDOFF와 같은 커밋.
- [x] lang-jvm에 kotlin 2.4.21(jar뿐, 그대로 오프라인) · clojure 1.12.6.1673(훅 `clojure-tools.sh`가 자리표를 바꾸고 `bin/clojure`에 첫 실행 시드 줄).
  새 출처 종류 `maven`(잠금 파일 `devlayer/maven/clojure-m2.lock`의 jar · pom 일곱 → 도구의 `seed/m2/`, 첫 실행이 `~/.m2`로 복사). lang-jvm 127 → 226MiB.
- [x] base에 rlwrap(`clj`가 요구한다 — lang-jvm에 두면 perl · python을 한 번 더 싣는다, plan 확인한 것 1). python3 실행 파일 패키지 넷은 `harvest-skip.tsv`.
- [x] util 묶음(다섯째, 13MiB): cci 0.6.1(Go 정적) · glc 0.19.3(Rust, libstdc++ · libz는 initrd). design의 "뺀 것"에서 되돌렸다.
- [x] 체인은 가르지 않았다 — 512초로 420초를 넘었지만 devtools는 ISO 줄(lane-0, 직렬)에 있어 새 체인도 같은 줄에 붙는다(plan 확인한 것 6).
- [x] 루트 게이트 31/31, 29분 26초(lanes 1,284초), 잘린 줄 0. ISO 1.27GB. `make quick`이 TP-M4의 `lang-native.sh` SC2148을 잡아 고쳤다.
- [x] cyber 0.4.2 → 0.4.3(사용자가 soomtong/cyber에 낸 판, 2026-11-06). 모양 · CPU 수준(`%ymm` 0) 같음, devtools 체인 초록(빌드 뒤 488초). 게이트는 안 돌렸다 — 묶음을 쓰는 체인은 devtools 하나다.

## 완료된 작업 (2026-11-06, TP-M4 — 앞 세션)

- [x] 프리릴리스 `dev-20261106`(`181271e`, 묶음 넷 — 실기 확인용, Latest는 0.1.4 그대로). 0.2.0은 TP 전체 뒤(`docs/decisions/project_release_0_2.md`).
- [x] TP-M4 plan `ea92b03` · `f35a176`, 구현 `657e0a3`. base에 Debian 서른 줄과 upstream 넷(cmake 4.4.5 · ninja 1.13.2 · shellcheck 0.11.0 ·
  ctags 2026.10.08): perl(+ doc) · 빌드 도구 · coreutils 전부(configure가 `expr` 없이 안 돌았다) · 압축 · ssh · rsync · gpg · man(3,669) ·
  gdb · strace · ltrace · valgrind. base 238MiB(풀면 738).
- [x] 쓰기 가능한 `/usr/local`(사용자 결정 — p3에, root만, 전역 설치 통일): init `layers.mountLocal`, npm builtin npmrc · gem
  `operating_system.rb` · python `sitecustomize.py`(Debian의 posix_local 꼴 — `--user` · venv는 그대로). `devlayer/files/<묶음>/`(새 자리),
  시스템 rc의 `/etc/tars/rc.d/*.sh`, fish `10-<묶음>.fish`.
- [x] TP-M1부터의 결함 하나: init의 `/etc` 복사가 링크를 건너뛰어 php 확장 열아홉이 안 켜졌다 — 고쳤다(체인이 `ctype_digit`을 본다).
- [x] 체인 380초 남짓, 루트 게이트 31/31 32분 47초, 잘린 줄 0. 확인한 것 열하나는 plan.

## 완료된 작업 (2026-11-06, TP-M3 세션)

- [x] TP-M3 plan `16a189d`, 구현 `5871158`. `lang-script`(190MiB, 풀면 651MiB): python 3.15.2(python-build-standalone, stripped) ·
  ruby 4.0.9(spinel-coop/rv-ruby — ruby/ruby-builder는 `/opt/hostedtoolcache`에 굳어 옮길 수 없다) · lua 5.4.7(Debian) · luau 0.745(사용자가
  더함, Roblox) · cyber 0.4.2(soomtong/cyber, 사용자가 더함) · node 26.13.0 LTS · bun 1.4.4(baseline — AVX2 없음) · janet 1.42.1 · php 8.4.27
  (Debian trixie-security — 사용자 결정, static-php는 8.5.8에서 멈췄다).
- [x] build.sh 풀기 일원화: 통째로 풀고(zip이면 unzip) `strip=N`(새 키, 기본 1)단 벗기고 옮긴다. `prebuilt`도 받는다. 링크 0개면 멈춘다.
  리팩터링이 기존 셋의 `.paths`를 바꾸지 않았다. harvest: `devlayer/harvest-skip.tsv`(initrd가 가진 패키지 — tzdata, 거두는 이미지 2026e와
  initrd 2026f가 어긋났다), `/etc/systemd/` · `/etc/cron.d/`는 싣지 않는다. verify: RUNPATH 빈 항목 건너뛰기, `/`가 든 NEEDED(`$ORIGIN/…`).
- [x] devtools 체인: 묶음 넷, hello 아홉(+ venv · npm · luau-analyze), 빌드 뒤 305초. 체인 CPU는 `-cpu SandyBridge`(사용자 결정) — qemu64에서
  rv-ruby가 SSSE3 `palignr`로 죽었다. QEMU TCG는 CPUID에 없는 AVX2도 실행해서 "일반 bun이면 빨강"은 체인으로 못 봤다(plan 확인한 것 8).
- [x] 루트 게이트 31/31, 25분 23초, 잘린 줄 0.

## 완료된 작업 (2026-11-06, TP-M2 세션 — 사용자가 남은 결정을 위임하고 잤다)

- [x] TP-M2 plan `c169817`, 구현 `e030523`, HP-M2 견고화 `86b34c5`. 사용자 결정: LLVM 툴체인 · odin · tcc를 뺀다("GCC가 포함되니까 C나 Assembly 계열은
  문제없고, 디버거가 필요하면 직접 LLVM 툴체인을 설치"). base에 g++(81MiB), `lang-native`에 zig 0.17.1 · rust 1.99.1(+ rust-src,
  설치기는 `devlayer/hooks/rust-installer.sh`) · go 1.27.3(402MiB, 풀면 2,018MiB). 매니페스트 파서 `devlayer/manifest.sh`(열이 맞지 않으면
  줄 번호로 멈춘다, 일곱째 열 `exe=` · `hook=` · `into=`), 묶음끼리 같은 경로의 다른 내용 검사(`devlayer/build/<묶음>.paths`).
- [x] devtools 체인이 묶음 셋, 부팅 2에 g++ · zig · rustc · cargo · go run · go build의 hello(망 없이, TCG zig 53초 · go 첫 빌드 94초).
- [x] 루트 게이트 세 판: HP-M2(끼어든 init 줄 — `home/check.sh`를 고쳤다, lessons 덧붙임), PD-M4(말없는 끝 — `carryover.md`), 셋째 31/31
  24분 3초, 잘린 줄 0. 숫자 · 확인한 것 일곱은 plan.

## 완료된 작업 (2026-11-05, TP-M1 세션)

- [x] TP-M1 plan `0b66cb8`, 구현 `36677c3`. 커널에 `BLK_DEV_LOOP` · `OVERLAY_FS` · `MISC_FILESYSTEMS` · `SQUASHFS` ·
  `SQUASHFS_ZSTD`(+80KiB). init `layers.zig`가 `/home`을 붙인 직후 `/home/.tars/layers/*.sqfs`를 loop · squashfs로 열어
  `lowerdir=/usr:<묶음들>`(initrd가 맨 위)로 `/usr`에 읽기 전용 overlay, 묶음의 `etc/`를 `/etc`로. 비교 대상은 설치기가 묶음 옆에
  쓰는 `version`(= 이미지 버전, 매 부팅). 설치기는 매체에 `boot/layers`가 있을 때만 p3를 연다(새 설치 · 갱신, 계획 줄 · 자리 판정).
  `make iso ISO_LAYERS="base lang-jvm"`이 묶음을 싣는다(기본은 안 싣는다). 새 체인 `devtools`(TP-M1, 45504, `-nic none`, 부팅 넷).
- [x] 숫자 · 빨강 셋 · 바꾼 것 넷(`LOOP_CLR_FD` 불필요, 갱신은 옛 묶음을 먼저 지움, 게스트에 `mount` · `free` 없음)은 plan의
  "확인한 것" · "결과". 루트 게이트 31/31, 20분 14초, 잘린 줄 0.

## 완료된 작업 (2026-11-05, TP-M0 세션)

- [x] TP-M0 plan `a98564f`, 구현. `make dev-layers`가 `devlayer/manifest.tsv`대로
  `base.sqfs`(gcc 14.2 · `libc6-dev` · make, 64MiB)와 `lang-jvm.sqfs`(Temurin 25.0.5+8, 126MiB)를 zstd15로 굽는다. 거두기는
  amd64 컨테이너(`devlayer/harvest.sh`), 받기 · 검사 · 굽기는 개발 컨테이너(`devlayer/build.sh` · `verify.sh`). 숫자 · 빨강 셋 ·
  chroot의 `cc` · `make` · `java Hello`는 plan의 "결과", 구현이 드러낸 사실 아홉은 "확인한 것"(merged-usr 아닌 initrd, slim 기준의 틈,
  APFS 대소문자, SIGPIPE).
- [x] Dockerfile 끝에 `squashfs-tools` 층(이미지 태그가 바뀐다 — push 뒤 CI가 다시 굽는다). 기억 `feedback_devcontainer_additions`
  (사용자: 개발 컨테이너에 필요한 것은 언제든 더한다).

## 완료된 작업 (2026-11-05, 앞 세션)

- [x] 검토: 지금 initrd에는 C 빌드에 필요한 것(헤더 · crt · `cc` · `ld` · `make`)이 하나도 없다 — PM design 결정 4의 "`brew install gcc`가
  열 수 있다"는 낙관이었다(TP design 확인 2 · 3).
- [x] TP design 초안 — 디스크(p3)의 squashfs 묶음을 init이 `/usr` 위에 읽기 전용 overlay로 얹는다. 출처는 매니페스트(`upstream` →
  `vendor-repo` → `prebuilt` → `debian`), 소스 빌드 없음, `tars-install <disk>`가 새 설치 · 갱신 때 함께 옮긴다(하위 명령 없음). `98b3c93`.
- [x] 최소 설치 디스크 16GiB + 2MiB(`disk.MIN_DISK_BYTES`, TP 결정 18). 체인 install · home · pm · mise · dualboot의 디스크 크기. `4e5d2f1`.
- [x] initrd 기준 `docs/guides/initrd-criteria.md`(A · B · C, 크기 기준 없음). 그 기준 B로 lsoff · doge를 공식 정적 바이너리(sha256 고정,
  Dockerfile 층 20)로 initrd에 — UT design 결정 3 취소(사용자 확정). tools 체인 검사 10b. `d8a899b`.
- [x] `PATH=/usr/local/bin:/usr/bin:/bin`(TP 결정 20) — environ · config_front · sudoers, 체인 tools · config · pm · net · service. `c6e2831`.
- [x] 기억 `feedback_tool_sourcing`(출처 · 기준 · 용어 · PATH).
- [x] 루트 게이트 셋: 16GiB 17분 58초, +lsoff · doge 18분 04초, +PATH 18분 14초. 모두 30/30, 잘린 줄 0.

## Claude가 맡아 정한 것 (뒤집을 것이 있으면 design의 번호로)

- 출처 종류의 이름과 순서(TP 결정 1), 묶음 나누기(결정 7 — 파일 하나 4GiB 아래), 개발 도구 층은 따로 빌드 · 캐시하고 다른 체인은
  층 없는 ISO로(결정 6, 게이트 시간 보존).
- dasht의 docset 추천 묶음(결정 19) — 사용자가 "추천대로".
- TP-M8: gnu와 musl이 둘 다 있으면 gnu, hugo는 extended(`withdeploy` 아님), ffmpeg는 9.0 gpl, 셸 완성은 비목표(`carryover.md`), 체인 F-1의 목록은 체인에 적는다(매니페스트에서
  계산하지 않는다), 상한은 넷 다 60초, ast-grep의 `sg`는 링크하지 않는다.
- TP-M7(위임): `EDITOR` · `/usr/bin/editor`는 vim 그대로, mitos는 `.deb`가 아니라 tarball, 셸 완성은 싣기만(M8에서 함께 본다), 실행 파일 하나도
  `/usr/local/lib/<도구>-<판>/bin/`에. 체인 상한은 넷 다 60초(잰 값 2초 아래).
- TP-M2(위임): g++를 base에(결정 A), rust 컴포넌트 고르기(rust-docs · rust-analyzer · rust-src는 싣고 llvm-tools · docs-json은 뺀다),
  형식별 훅(묶음별이 아니라), `rust-objcopy`에 libLLVM 상대 링크(예외 대신), go testdata의 예외 이유 `testdata`, 캐시 빠른 길은 안
  넣었다(lang-native 51초 < 60초), hello 상한은 잰 값의 세 배(60초 아래로는 안 내린다), HP-M2의 별표 검사를 init 줄에 견디게.
- `disk_test`는 실제 sfdisk가 쓴 7GiB 맥 GPT 고정 데이터를 그대로 두고 "그 5.8GiB는 이제 거절"로 바꿨다. dualboot의 가짜 맥은 19 · 20GiB.
- pm · mise 체인이 주는 최소 PATH(`/usr/bin:/bin`)는 그대로 — "brew · mise가 보이면 rc가 넣은 것"이라는 판정의 전제다.

## 시도했으나 실패한 접근

TP-M10 · M11(2026-11-08):

- zsh에서 `python3 - <<'PYEOF' … PYEOF` 안에 본문의 heredoc(`<<EOF … EOF`)을 담았다 — 안쪽 `EOF` 줄이 바깥 heredoc을 끝내 명령 전체가 해석 오류로 멈췄다
  (실행된 것은 없었다). 긴 편집은 scratchpad의 `.py` 파일로 쓰고 돌린다.
- macOS의 BSD `sed`로 `\t`가 든 치환 — 탭으로 안 읽혀 아무것도 안 바뀌었고 빨강 시험이 "cached"로 지나갔다. 탭이 든 파일은 python으로 고치고 바뀐 줄을 찍는다.
- `make container`로 Dockerfile 변경을 반영하려 했다 — 로컬 이름 `tars-devcontainer`가 있으면 아무것도 안 한다. `./devcontainer/image.sh build`.
- chroot 시험 스크립트의 `kill %1` · `kill -0 %1`: 거두지 않은 좀비에도 `kill -0`이 성공하고, `%1`이 끝난 작업을 가리켜 다른 백그라운드(caddy)가 남아 `wait`가
  영원히 기다렸다(컨테이너를 손으로 껐다). 체인은 `$!`로 PID를 잡고 `wait $pid`로 거둔다.
- chroot 뿌리 펼치기의 `zcat initrd.cpio | cpio -idmu`가 rc 141 — cpio가 TRAILER 뒤를 안 읽어 zcat이 SIGPIPE를 받는다. 내용은 다 들어간다 —
  `set -e`로 멈추지 말고 `/usr/bin/bash` · `/etc/bash.bashrc`로 확인한다.
- mysql generic tarball(glibc 2.28): trixie의 libaio는 time64 전환으로 `libaio.so.1t64`라 `mysqld`가 안 선다 — Oracle의 trixie apt(`vendor-repo`)로 갔다.


TP-M8(2026-11-07):

- alias를 시드 rc(`init/src/config.zig`)에서만 고치고 "검증 없이" 커밋 — init의 `config_test.zig`가 `ALLOWED_ALIAS_NAMES`로 묶고 있어 게이트의 사전 빌드에서 멈췄다.
  `make quick`은 init의 `zig build test`를 돌리지 않는다(macOS에서 안 끝난다) — 시드 rc를 바꾸면 컨테이너에서 `zig build test`.
- chroot 뿌리를 만들 때 cpio가 없는 이미지 + `|| true` — initrd 없이 섰다(TP-M5의 같은 함정). 풀린 항목 수와 `bash`를 찍는다.
- 판 옵션 시험을 출력 첫 줄로만 — ffmpeg · ffprobe의 `--version`은 판을 찍고 0이 아닌 값으로 끝난다(`-version`이 맞다). 종료 코드를 센다.
- 크기 어림을 `tar | zstd -15`로 — squashfs는 128KiB 블록마다 압축해 util이 약 20% 컸다(192 어림 → 236MiB).

TP-M7(2026-11-07, plan 확인 4):

- Doom Emacs를 빌드 때 시드로: 망 있는 컨테이너의 `doom install`(12분 43초, 289MB)을 다른 홈으로 옮기면 Doom 부팅이 `file-missing`으로 멈추고,
  망 없는 `doom sync`는 y/n을 묻고(`yes |`로 답해도) 끊긴 `straight/build-30.1/…`에서 죽는다. straight.el의 빌드가 홈 경로로의 절대 링크 3,957개다.
- ttt의 TUI를 `timeout 8`로 끝내기: SIGTERM에 안 끝나 컨테이너가 매달렸다 — `--exec … quit`만 쓴다. 시험 스크립트의 `--eval`로 `doom-after-init-hook`을
  걸면 이미 지난 hook이다(한 판을 버렸다) — init 뒤 확인은 `-l <파일>`.

TP-M5(2026-11-06, plan 확인 3 · 4에 자세히):

- scala3의 `scala run`을 오프라인으로: Bloop은 `-r` 동봉 저장소를 안 본다(합쳐도 같은 오류), `COURSIER_REPOSITORIES`는 다른 해석 경로로
  멈춘다, 런처의 옵션 줄에 `--server=false`를 끼우면 모든 명령이 깨진다. 통한 것은 `~/.cache/coursier` 시드뿐 — 그러나 사용자가 scala를 뺐다.
- clojure의 오프라인: 설치 디렉터리 `deps.edn`에 `file://` 저장소, 셋을 `:local/root` jar로 — 둘 다 안 된다(tools.deps가 `central`부터 찾고 망 오류를
  "없음"이 아니라 실패로 다룬다). `~/.m2` 시드만 통한다. Java의 `user.home`은 `$HOME`이 아니라 `/etc/passwd`의 홈이다(root 컨테이너에서 헷갈렸다).
- 조사용 이미지에 `cpio`가 없어 시드 0개를 복사하고 "jar · pom만으로는 안 된다"고 읽을 뻔했다 — 복사된 파일 수를 먼저 찍는다.

TP-M3 · M4(2026-11-06):

- ruby/ruby-builder(design 확인 8의 출처): `--prefix=/opt/hostedtoolcache/…`로 굳은 빌드(`LIBRUBY_RELATIVE=no`, 절대 RUNPATH) — 옮기면 안 선다.
  rv-ruby로 바꿨다.
- static-php-cli의 미리 빌드: 2026-07의 8.5.8에서 멈췄다(sha256도 안 낸다). php는 사용자 결정으로 Debian 8.4.
- python site `pip.conf`의 `prefix=/usr/local`: 사용자의 `pip install --user`가 `Can not combine '--user' and '--prefix'`로 막힌다 → `sitecustomize.py`.
- "일반(AVX2) bun이면 체인이 빨개진다"는 빨강: QEMU TCG는 CPUID에 없는 AVX2를 그냥 실행한다 — 체인으로 CPU 수준을 못 잡는다(measurements 103).
- base에 grep 줄: 개발 컨테이너(initrd)의 `3.11-4+b1`과 거두는 이미지의 `3.11-4`가 달라 결정 4에 걸린다 — 넣지 않았다.
- `man gcc`: Debian은 gcc의 man을 non-free `gcc-doc`으로 뺀다 — 없다. 체인은 `man 1 ssh`.
- Rosetta(amd64 컨테이너) chroot의 gdb · strace · ltrace: ptrace가 없다(`PTRACE_TRACEME: Function not implemented`) — 판정은 체인만.
- 체인 로그를 ANSI가 섞인 채 `rg`로 걸러 "출력이 없다"고 읽은 판이 있었다(실제로는 있었다). 그 판독으로 세운 "`bash -i`가 tty를 가져갔다"는 추정은 틀렸다 —
  로그는 바이트로 읽는다(`python3`로 `133;C` 뒤를 본다).

TP-M0~M2:

- 컨테이너에서 Temurin JDK tarball을 받아 `NEEDED`를 재려 했다 — GitHub 다운로드가 504를 다섯 번 냈다. JDK 쪽 실측은 TP-M0의 몫.
- GitHub release API로 hexyl 자산을 찾을 때 grep 필터가 linux 자산을 걸러 "없다"고 잘못 말했다(실제로는 musl tarball과 `.deb`가 있다).

## 남은 작업

- [x] FS 소개 페이지(`gh-pages` `data.js`, `495cf9e`) — 사용자 승인 뒤 push했다(2026-11-07).
- [x] TP-M11 끝 · push. - [ ] TP-M12(AI — 공식 설치 길 확인, plan 초안 검토 대기).
  사용자는 조사 · 구현을 단계별로 보고받기를 원한다. ISO가 1.86GB다 — 2GiB 한도(아래 사용자 결정 대기)까지 약 288MB. 묶음은 squashfs 하나씩이라 떼어 낼 수 있다(media가 첫 후보).
  체인은 빌드 뒤 약 593초다. dasht처럼 셸 스크립트가 부르는 의존은 verify의 NEEDED가 못 잡는다 — 체인이 본다(TP-M9). 체인을 가를지는 게이트 lane-0(ISO 줄, 직렬)의 합으로 본다(TP-M5 plan 확인한 것 6). 체인의 표시 글자는 명령 줄에 그대로 쓰지 않는다
  (TP-M4 plan 확인한 것 9), `as_tars`는 작은따옴표를 못 담는다(SQL의 `'`는 printf `\x27`). 매니페스트의 선택 키는 다섯 — 한도. `vendor-repo`는 서버 묶음이 처음 세운다.
  CPU 수준: 묶음의 실행 파일은 SandyBridge(에어 2011)에서 돌아야 한다 — 받을 때 AVX2 전용 빌드인지 본다(TCG는 못 잡는다). `%ymm` 수가 아니라 ymm이 든 함수의
  비율을 본다(DuckDB 2.0 — TP-M8 plan 확인 11). 자동 검사는 `carryover.md` 후보.
  Debian 줄이 perl에 기대면 base에 둔다(rlwrap · ipcalc · vifm). 의존이 initrd의 것과 부딪치면 `harvest-skip.tsv`(alternatives는 skipalt가 함께 뺀다).
- [ ] 사용자 결정 대기: 0.2 전에 GitHub release의 파일당 2GiB 한도를 어떻게 넘을지(ISO 2,036,891,648 B — 2GiB까지 약 110MB. AI는 싣지 않기로 해 더 늘 묶음이 없다, 묶음 사이 중복 지우기 약 70MB는 carryover) — 묶음을 따로 올리기 등.
  design 결정 12(ISO가 묶음을 싣는다)와 맞물린다. `docs/decisions/project_release_0_2.md`.
- [ ] 사용자: 실기에서 개발 도구 층 — 프리릴리스 `dev-20261106`(TP-M3까지)이 올라가 있다. 다음 프리릴리스는 TP의 남은 milestone을 모두 마친 뒤에
  만든다(사용자 2026-11-06 — "남은 작업을 모두 마치고 프리릴리즈를 준비할게"). 절차는 `project_release_0_2.md`. 볼 것: 망 없이 언어들의 hello, 특히 `ruby -v` · `bun --version`(에어 2011의
  CPU에서 서는지가 남은 확인), `sudo npm i -g` 등이 `/usr/local/bin`에 서는지, javac 시간(TCG 11초). TP-M5 뒤: `cci --version` · `glc --help`가 에어 2011에서
  서는지(둘 다 x86-64 v1 빌드로 보이지만 `%ymm`이 있다 — TCG는 못 잡는다), 망 없이 `clojure -M -e '(+ 1 2)'` · `clj`(rlwrap의 줄 편집), `kotlinc` 시간. TP-M6 뒤: 새 프로젝트의 첫 `mix test`(JIT — 에어 2011의
  진짜 SandyBridge에서 Illegal instruction이 없는지), `gleam new` → `gleam run`(망 없이), `erl -man lists`. TP-M7 뒤: `ms` · `ttt`가 에어 2011에서 서는지(`%ymm`이 있다 — 실행 중 고르기로 보인다), TP-M9 뒤: `dasht printf Bash`의 w3m 화면이 TARS 터미널에서 맞게 그려지는지, 망이 있을 때 `tars-docs get`(약 700MiB)과 `dasht <말>`, TP-M8 뒤: util의 60개와 ffmpeg가 에어 2011에서 서는지(`rg --version` ·
  `ffmpeg -version` · `duckdb`의 GROUP BY 하나), TUI 도구(lazygit · yazi · gitui · herdr · vifm · lazysql)의 화면이 TARS 터미널에서 맞게 그려지는지, `emacs`의 첫 native-comp(gcc를 부른다)가
  견딜 만한지, 망이 있을 때 `git clone … ~/.config/emacs && ~/.config/emacs/bin/doom install`이 TARS 위에서 되는지(체인은 안 봤다).
- [ ] 사용자: 맥북 실기 — 아래 "사용자가 확인할 것"의 LP 절. 다음 번호는 0.2.0(TP 전체 뒤)이다. 최소 디스크는 16GiB다.
- [ ] 보류: Pro 2013 내장 Wi-Fi(BCM4360) — `carryover.md`의 "맥 실기" 절.

## 다음 에이전트에게

이 저장소의 규칙(CLAUDE.md): 큰 편집은 먼저 설명, 매 편집 뒤 `git diff --stat` · `git diff | rg '^-'`, 명령은 Claude가 실행, 커밋은
사용자 승인 뒤, push는 묻지 않는다(`feedback_push_policy`). init의 `zig build test`와 terminal 빌드는 컨테이너에서. 체인 하나: `docker run
--rm --sysctl net.ipv4.ip_local_reserved_ports=45455-45599 -v "$PWD":/workspace -w /workspace tars-devcontainer ./tools/check.sh`. 루트
게이트는 시작하며 `out/gate-logs/`와 `out/` 아래 로그를 비운다 — `time make gate`의 출력은 scratchpad에 둔다. 게이트가 도는 동안
`*/check.sh`를 작업 트리에서 고치지 않는다(bash가 실행 중에 스크립트를 읽는다). 한 파일에 두 커밋 몫이 섞이면 `git add -p` 대신
작업 파일을 고쳐 `git hash-object -w` → `git update-index --cacheinfo <모드>`로 덩어리만 올린다(모드는 `git ls-files -s`).
용어: "개발 도구 층"(전체), "묶음"(squashfs 하나), `guest_tools.sh`의 "층 N"은 UT 때부터의 목록 번호. 도구를 더할 때는
`initrd-criteria.md`와 `feedback_tool_sourcing`. 새 체인의 monitor · QMP 포트는 45505부터. initrd에는 `mount` · `free` · `base64` · `dd`가 없다(체인은 mount(2)를
부르는 init · 설치기에 기댄다). 묶음이 얹힌 부팅에는 coreutils 전부가 있다(TP-M4) — 묶음 없는 체인에서는 여전히 쓰지 않는다.

TP 묶음 작업 요령(TP-M3 · M4에서 배운 것):
- 새 도구는 받기 전에 배포처의 기계용 목록(GitHub `releases` API의 `digest`, nodejs `index.json` 등)으로 판 · sha256을 정하고, amd64 trixie-slim에서
  한 번 띄워 본다. 옮길 수 있는 빌드인지(절대 prefix · RUNPATH)와 CPU 수준(AVX2 전용인지, `objdump`의 `%ymm`)을 본다.
- 묶음 안 설정 파일은 `devlayer/files/<묶음>/`. 경로에 `<도구>-<판>`이 들어가면 판을 올릴 때 디렉터리 이름도 고친다(build.sh가 이름을 대고 멈춘다).
- harvest의 캐시 열쇠는 매니페스트 줄 + `harvest.sh` · `harvest-skip.tsv`의 해시 한 줄이다 — harvest.sh를 고치면 base를 다시 거둔다(3~4분).
- 체인의 표시 글자는 명령 줄에 그대로 쓰지 않는다(`printf "tp-m4-%s\n" ok` · `sed` 접두 · 실제 출력만 가질 글자로 기다린다). 콘솔이 명령을 되비춰
  `wait_log`가 출력 전에 맞는다(TP-M4 plan 확인한 것 9).
- chroot 시험은 버리는 amd64 컨테이너에서 initrd를 풀고 묶음을 `unsquashfs`로 덮은 뒤 `/dev/null`을 `mknod`해 둔다(perl이 그것으로 넘어졌다).

## 핵심 파일

- `docs/plans/2026-11-08-tars-dev-layer-tp-m11.md` — 다음 일(검토 대기). 결정 A~G, 할 일 1~6.
- `docs/plans/2026-11-08-tars-dev-layer-tp-m10.md` — server 묶음 · `vendor-repo` · 덧붙임(gpg · mkcert)의 확인한 것과 결과.
- `devlayer/repos.tsv` · `devlayer/keys/*.asc` · `devlayer/keys.sh` — vendor-repo 저장소 넷, 키의 sha256 · 지문 · 만료 검사(`make quick` 단계 7, `make dev-layers` 앞).
- `devlayer/files/server/` — `/usr/local/bin` 링크 38, `etc/mysql/conf.d/tars.cnf`, `PGHOST` rc 조각. TP-M11의 템플릿도 여기(`etc/tars/services/`)에 든다.
- `kernel/make_initrd.sh:796-821` — sshd 서비스 템플릿(TP-M11 템플릿의 본보기), `:526-541` — CA 묶음을 굽는 자리(결정 E).
- `init/src/service_cli.zig` — `tars-service`(TP-M11이 enable · disable을 더한다), `init/src/config_front.zig:28-29` — `tars-config ssh on`의 링크.
- `init/src/main.zig:1240-1245` · `:1490` — `/home` → 묶음 → `/usr/local` → `services.discover`의 순서.

- `devlayer/manifest.toml` — 개발 도구 층의 유일한 출처(도구마다 `[[tool]]`, MF-M0). `devlayer/manifest-gen.zig`가 `devlayer/build/manifest.tsv`로 바꾼다.
- `devlayer/build.sh` — 받기(`fetch_checked`) · 풀기(`strip=`, 압축 없는 실행 파일 하나 — TP-M7) · 종류 `maven` · `hex`(잠금 파일 → `seed/`) · `man1=` 링크 · hex 시드와 `seed/manifest.toml` 대조 · `devlayer/files/` 얹기 · verify · 묶음 사이 대조 · 굽기.
  `devlayer/maven/*.lock` — Maven Central의 경로 · sha256. `devlayer/hex/*.lock` — Hex tarball · sha256. 훅 `clojure-tools.sh`(자리표 · 시드 줄) · `otp-install.sh`(`Install -cross`) · `gleam.sh`(런처). `devlayer/harvest.sh` — debian 줄 거두기(man 제외 풀기,
  계정 · sysvinit 자리 빼기, `harvest-skip.tsv`, 남의 이름인 alternatives `editor` · `ctags` 빼기, `common-licenses` 본문 싣기 — TP-M7, skip 패키지로 펴지는 alternatives 빼기 `skipalt` — TP-M8). `devlayer/needed-ignore.tsv` — NEEDED 예외의 이유 넷(GUI · jvm-loaded · exe-loaded · testdata). `devlayer/verify.sh` — 결정 4(겹침) · 5(NEEDED). `devlayer/manifest.sh` — 파서.
- `devlayer/files/lang-script/…` — npmrc · `operating_system.rb` · `sitecustomize.py`. `devlayer/files/lang-native/etc/…` — PATH 조각.
- `init/src/layers.zig` — `mountAll`(`/usr` overlay) · `mountLocal`(`/usr/local` 쓰기 층) · `copyTree`(`/etc` 복사, 링크 포함). 호스트 검사 `layers_test.zig`.
  부르는 자리 `init/src/main.zig`의 `readConfig`(`mountHome` 바로 뒤).
- `kernel/make_initrd.sh` — 시스템 rc 셋(`/etc/bash.bashrc` · `/etc/zsh/zshrc` · fish `conf.d`)과 `/etc/tars/rc.d` 읽기.
- `devtools/check.sh` — 체인(부팅 넷). `TP_CPU=SandyBridge`, 부팅 2의 hello 덩이들, 부팅 3의 `/usr/local` 잔존.
- `devlayer/hooks/dasht.sh`(sqlite 3.54 파싱 한 줄), `devlayer/files/docs/usr/local/bin/tars-docs`(docset 한 번에 받기).
- `docs/specs/2026-11-05-tars-dev-layer-design.md`(14판), plan `docs/plans/2026-11-06-tars-dev-layer-tp-m{2,3,4,5,6}.md` · `2026-11-07-…-tp-m{7,8,9}.md`.

## 지금 상태 (2026-11-07)

- 진행 중인 것은 TP(design 14판, M0~M9 끝). 다음은 첫걸음 안내(새 milestone, design부터), 그 뒤 TP-M10. 마지막으로 닫은 것은 PW · RB · LP. 최신 공개 버전 0.1.4(tag `v0.1.4` = `d93a8aa`).
- 체인은 서른하나다(`check.sh`의 `CHAINS`, 끝이 `LP-M1:./sleep/check.sh` · `TP-M1:./devtools/check.sh`). 마지막 루트 게이트 31/31, 31분 58초(TP-M9 — lanes 1,426초, devtools 713초).
  `make gate`는 먼저 `make dev-layers`(묶음 아홉 — base · docs · editor · lang-beam · lang-jvm · lang-native · lang-script · media · util, 캐시면 약 1분 반 — lang-native의 다시 풀기가 51초)를 부른다 — devtools 체인은 그 위에서 검사만 다시 돈다.
- initrd는 도구 112개(lsoff · doge 포함), 풀면 약 141MB.
- 닫은 서브프로젝트의 경과 · 함정 · 숫자는 `docs/guides/completed.md`의 표와 `docs/decisions/`의 기억 파일이다.
- 테스트 흐름: 실기는 쓰지 않고 테스트마다 `tars-install <disk> --wipe`로 새로 깐다.

## 사용자가 확인할 것 (실기 또는 실제 장치가 있을 때)

- LP · PW · RB — MacBook Air 2011 · Pro 2013. 프리릴리스 `dev-20261106`(또는 그 뒤 판)이나 main의 `make iso`로 USB 갱신한다(0.1.4에는 없다).
  - 첫 부팅이 화면까지 뜨는지 — i915가 simpledrm을 넘겨받는다. 검은 화면이면 i915가 `card0`이 아닌 번호를 받은 것(LP 위험 1):
    Limine 메뉴(3초)에서 아래 화살표로 `(old)`를 골라 갱신 전 이미지로 뜨고 알려 준다.
  - 밝기: Air 내장 키보드의 F1 · F2. 로그 `terminal: backlight> pick=intel_backlight of N` · `backlight> intel_backlight A -> B of MAX`.
    `pick=none`이면 `ls /sys/class/backlight`. 16단계가 손에 맞는지, 가장 낮은 단계가 너무 어두운지.
  - 절전: 뚜껑을 닫았다 연다. 로그 `tars-init: lid closed` · `suspend (deep)` · `resumed after Nms`. 깨어난 화면이 다시 그려지는지(키 하나),
    무선이 다시 붙는지(`tars-config wifi`, brcmsmac — LP 위험 2), USB · 내장 키보드의 첫 키(위험 3), 배터리 칸이 곧 따라오는지(위험 6).
    `suspend (s2idle)`이면 펌웨어가 S3를 안 내놓은 것(위험 4). `sudo suspend`도 한 번.
  - 비밀번호 칸: `tars-config wifi …`의 passphrase와 `sudo`의 칸에 `*`가 찍히는지, Backspace가 하나씩 지우는지.
  - `sudo reboot` · `sudo poweroff`.
  - 소리가 여전히 나는지(i915를 켜도 `gpu_bind=0`이라 그대로여야 한다) — `speaker-test -c 2 -t wav -l 1`.

- MB · HS · DB — 맥 두 대(이번 판의 본론, 게이트는 드라이버 등록까지만 봤다).
  - 준비: macOS에서 Time Machine 백업 → `diskutil list` → `diskutil apfs resizeContainer disk0s2 <크기>`(HFS+면 `diskutil resizeVolume`)로
    빈 공간(0.1.4는 4GiB 넘게, main · 0.1.5부터는 16GiB 넘게) → 0.1.4 ISO를 USB에 `dd`(`docs/guides/running-tars.md`의 macOS 절). 디스크 유틸리티의 "파티션"으로
    MS-DOS(FAT) · ExFAT 파티션을 만들어도 된다(DB-M1). APFS로 만들었다면 `diskutil eraseVolume free free disk0sN`으로 빈 자리로.
  - 전원을 켤 때 Option → "EFI Boot"로 USB가 보이는지(ISO의 EFI 파티션). 안 보이면 그것이 새 사실이다.
  - `tars-install` 목록에 내장 디스크가 `GPT: EFI, macOS (APFS); N GB free`로, 그 밑에 파티션 줄이 보이는지(FAT 파티션을 만들었으면
    `<- tars-install /dev/sda3 installs here`) → `tars-install /dev/sda --beside` 또는 `tars-install /dev/sda3` → 재부팅하며
    Option → TARS-BOOT가 "EFI Boot"로 보이는지(DB 위험 3 — Air 2011은 확인됨, 2026-11-05: `/dev/sda3` 지정 설치 → EFI Boot → TARS
    터미널). Pro 2013은 아직. macOS가 그대로 뜨는지도(Air는 사용자가 준비 중 macOS를 지워 볼 수 없다).
  - Air 2011 실기 결과(2026-11-05, 사용자): 트랙패드 · 속도 좋음, Cmd · Option과 Cmd+Option+화살표 패널 이동 정상, 소리 정상(speaker-test의
    핑크 노이즈 — MB 위험 1은 안 일어났다), 배터리 칸 정상. Bluetooth 어댑터가 `Controller … BlueZ 5.82 [default]`로 잡혔다(보정
    펌웨어 없이 — BT 위험 6은 안 일어났다). 내장 무선이 5GHz 망에 붙어 주소를 받고 `curl`이 바깥까지 간다(BW 위험 1 풀림). BT 장치 페어링은 아직.
    게스트에 `ping`이 없다 — 다음 판의 작은 숙제(`iputils-ping`). 실기가 드러낸 거친 곳 셋(`tars-config help`에서 bluetooth를 못
    찾음, `tars-config bluetooth=on`이 쓰는 법만 찍음, 꺼진 버스에서 `bluetoothctl`이 SIGABRT)은 고쳤다 — help의 "turning things on" 절,
    `missing_set`, `/usr/bin/bluetoothctl` 감싸개(bluetooth 체인 검사 8).
  - Option 화면의 이름(2026-11-05, 사용자 요청): TARS-BOOT와 USB가 "EFI Boot" 대신 "TARS Linux"로 보이게 `EFI/BOOT/.disk_label(_2x)`
    (macOS `bless --label`이 그린 그림, `boot/make_disk_label.sh`)를 ISO의 EFI/BOOT와 El Torito FAT 이미지에 넣고 `disk.BOOT_FILES`로
    복사한다. QEMU는 이 그림을 안 읽어 실기 확인이 남았다.
  - Pro 2013 실기(2026-11-05): Limine 메뉴가 GOP 화면에 보인다(KU의 이월 확인 하나가 풀렸다). Retina 2배가 잘 보이고(HS 결정 3),
    트랙패드 · 키보드 · 배터리 · Bluetooth 정상. 기종은 MacBookPro11,x(코덱 SSID `106b:5e00`, CS4208). 소리가 안 났던 원인은 init의
    오디오 일꾼이 카드 0만 기다린 것 — 카드 0(HDMI 쪽 HDA)이 i915 없이 안 서서 노드 권한 · 믹서가 그대로였다. 아무 카드나 기다리게 고쳤다
    (audio 체인 부팅 C가 `snd_hda_intel.index=1`로 보고, 되돌리면 빨개지는 것도 봤다). 실기 확인은 다음 0.1.4에서.
    내장 Wi-Fi(10,1 BCM4331 · 11,x BCM4360)는 사용자 결정으로 대기 — 조사는 `carryover.md`의 "맥 실기" 절.
  - 트랙패드: 한 손가락 이동 · 탭 · 두 손가락 스크롤, 로그 `pointer> open … kind=touchpad`. 손에 안 맞으면 `touchpad_accel`부터(MB 위험 2).
  - 키보드: `keyboard> open … kind=apple`, Cmd · Option 자리. Fn 조합이 없는 것이 거슬리는지(MB 위험 3).
  - 소리: `speaker-test`. Air4,1이 안 울리면 MB 위험 1(`snd_hda_intel.model=mba42`).
  - 배터리 칸이 뜨는지, 어느 길인지(`ls /sys/class/power_supply`).
  - Retina: 로그 `kms: scale 2 (2880x1800 -> 1440x900)`. 펌웨어가 낮은 모드를 주면 `scale 1`로 나온다(HS 위험 2). 출력이 쏟아질 때 늦지
    않은지, `sudo tars-config set display_scale=1` · `tars-config reload` · `tars-config reload terminal`로 1배와 비교.
  - 외장 USB 마우스 · 키보드를 함께.
- 무선: Air 2011은 내장(`tars-config wifi …`, 로그 `bcma` · `brcmsmac`, 안 되면 BW 위험 1). Pro 2013은 내장이 없다 — 유선 USB 어댑터나
  USB 무선 동글(UW · UB 계열). 내장 Bluetooth는 세 기종 다 `bluetooth=on` · `bluetoothctl`(보정 펌웨어 없이 돈다 — 안 되면 BT 위험 6).

- PS: 노트북 터치패드 + USB 마우스를 함께 쓰며 — 기본값에서 마우스 휠은 앞으로 = 위의 글, 두 손가락은 내용이 손가락을
  따라가는지. `sudo tars-config set mouse_scroll=natural` · `tars-config reload` · `tars-config reload terminal` 뒤 마우스만 뒤집히는지.
  로그 `pointer> open … kind= scroll= accel=`가 장치마다 맞는지 — 터치패드가 `kind=mouse`로 열리면 design 위험 1(`carryover.md`에).
  가속: `touchpad_accel=5` · `mouse_accel=5`로 — 천천히 칸 하나를 고르는 손이 그대로인지(배율 1), 빠르게 밀 때 화면 끝까지 한두 번에
  가는지, 10이 너무 세거나 1이 이미 거슬리는지. 맞지 않으면 값은 `pointer.ACCEL_V_LOW_MPX` · `ACCEL_V_HIGH_MPX` · `ACCEL_GAIN_MAX` ·
  `ACCEL_IDLE_US` 넷이다(design 위험 2). 손가락을 뗐다 다시 댄 첫 이동이 튀지 않는지(위험 3).

- KK: 일반 노트북 내장 키보드 + Apple 키보드(USB 또는 BT)를 함께 꽂고 — 두 키보드에서 Option+← · Cmd+←(PC 키보드는 Alt 자리가
  Cmd)가 각자 맞는지, 로그 `terminal: keyboard> open … kind= bus= vendor=`가 둘에 맞게 찍히는지(BT Magic Keyboard가 bus `0005` ·
  vendor `004c`인지). Mac 배열 서드파티 키보드가 있으면 그 vendor(design 위험 1 — `pc`로 읽히면 `carryover.md`의 KK 절). MacBook 내장
  (2015년 전)은 `kind=apple`이어야 한다.

- DM: 키보드 둘(노트북 내장 + USB/BT)로 — A의 Shift를 쥐고 A로 글자 하나를 친 뒤(커널 반복을 멈춘다, DM 실측 1) B의 Shift를
  눌렀다 떼고 B로 글자 → 대문자가 그대로인지. A의 Shift를 쥔 채 B를 뽑아도 A로 친 글자가 대문자인지. 두 키보드의 왼쪽 Ctrl을
  겹쳐 눌렀을 때 한/영이 안 바뀌는지.

- MI: 화면 셸에서 `curl https://mise.run | sh` → 새 패널에서 `mise use -g node@lts` → 또 새 패널에서 `node --version`. rc를 안
  고쳐도 되는지(시스템 rc), 실기에서 패널을 열 때 늦어진 것이 느껴지는지(TCG는 셸 하나에 약 115ms, 부팅 뒤 첫 패널은 mise를
  디스크에서 처음 읽는다), 프로젝트 디렉터리에 `mise.toml`을 두고 `cd`했을 때 버전이 바뀌는지. 다른 런타임(python · go)은 처음이다.

- PM: 화면 셸에서 공식 안내 그대로 `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"`
  — 게이트는 `NONINTERACTIVE=1`이라 대화형 길(RETURN 누르기 · 비밀번호 묻기)은 처음이다. 실기에서 걸리는 시간(TCG 1GiB는
  140초). 끝의 "Next steps"가 rc에 eval을 넣으라고 하는데, 넣지 않고 새 패널을 열어도 `brew`가 되는지(시스템 rc, 결정 5),
  넣어도 PATH가 두 번 안 붙는지. 그다음 실제로 쓰고 싶은 formula 하나(`chafa` 등) — bottle이 없으면 소스 빌드라 안 된다(결정 4).

- HP: 화면 셸에서 `sudo tars-config set …`이 비밀번호를 한 번 묻고 그 패널에서 15분 동안 다시 안 묻는지, 다른 패널은 따로
  묻는지(timestamp가 tty 단위 — 거슬리면 `carryover.md`). `sudo tars-config passwd` 뒤 새 비밀번호, 사용자로 `tars-config set`을
  쳤을 때의 `try: sudo` 줄이 읽히는지.
- HP: 실제 키보드로 `tars-install`의 질문 셋 — 이름을 틀리게 쳤을 때 다시 묻는 말이 읽히는지, 비밀번호가 화면에 안 찍히는지(확인
  칸이 없어 오타가 그대로 들어간다 — 거슬리면 두 번 묻기). 설치 뒤 화면 셸에서 `id` · `echo $HOME` · `speaker-test`(소리), 명령
  몇 개를 친 뒤 재부팅하고 `history`가 남는지와 `ls ~/.local/share`(HP 실측 11), `bluetooth=on`인 기계에서 사용자의 `bluetoothctl`.

- KH: BT 키보드를 페어링 · 연결한 뒤 곧바로 글자가 쳐지는지(`keyboard> open … name=…`), 노트북 내장 키보드와 함께 쓸 때 한/영 ·
  조합이 이어지는지. `keyboard> open`이 같은 `name=`으로 둘 뜨고 글자가 두 번 나오면 KH 위험 6이다. 부팅 때 키보드가 하나도 없는
  기계(BT만)의 3초는 IK-M0이 걷었다 — 그런 기계에서 화면이 곧바로 뜨는지.
- BT: `tars-config set bluetooth=on` · `tars-config reload` 뒤 `bluetoothctl list`에 내장 어댑터가 뜨는지(안 뜨면 `dmesg | grep -i
  bluetooth` — firmware 이름이 안 보이면 그 이름을 `guest_firmware.sh`에). BLE 마우스를 `scan on` · `pair` · `trust` · `connect`한 뒤
  화살표가 움직이는지 — 게이트가 못 보는 uhid → evdev → terminal의 길이다(BT design 위험 4). 재부팅 뒤 마우스가 스스로 다시 붙는지
  (`/config/bluetooth`의 키). dbus-daemon의 소켓이 실기에서 몇 ms에 생기는지(`tars-bluetoothd: bus ready after Nms`, TCG는 2000).
  initrd가 23MB 커진 만큼 실기 부팅이 느려졌는지(QEMU는 +0.48초).
- RS · DR: 로그에 `kms: present by dirtyfb`가 찍히는지, `cat` · 빌드 로그처럼 출력이 쏟아질 때 화면이 매끄럽게 따라오는지,
  키 입력이 늦게 느껴지지 않는지. DR 뒤로 키 하나는 바뀐 행 몇 줄만 VRAM으로 가므로(simpledrm은 clip마다 복사) 체감이 달라야
  한다 — 달라지지 않았으면 그것이 새 사실이다. SB 뒤로는 상태 줄 띠(1280 × 28 = 143KB, 1080p에서 153KB)도 내용이 바뀐
  프레임에만 간다. TCG에서 키 하나의 그리기는 0.42ms다(SB-M0). 한/영 · CapsLock · 배터리가 바뀔 때 상태 줄이 그 프레임에
  바로 따라오는지도 본다(안 따라오면 `StatusMemo`의 비교가 그 칸을 못 보는 것).
- TC: `tars-config wifi …`와 `tars-config dictation key`의 tty 입력(echo 없이 묻는다), `tars-config set net=dhcp ntp=dhcp`,
  `tars-config reload`, `tars-config reload terminal`. 게이트가 못 보는 것은 tty 질문, `--country`, `firewall deny`,
  `firewall=off`의 말이다.
- AU: `cat /proc/asound/cards` · `aplay -l` · `arecord -l` · `speaker-test`, 헤드폰 잭 · USB 헤드셋. SOF 노트북이면
  `dmesg | grep -i sof`의 `Firmware file:` · `Topology file:`. 조용하면 `amixer -c N` · `snd_intel_dspcfg.dsp_driver=1`.
- BS: 노트북에서 상태 줄 오른쪽 끝에 칸이 뜨는지, 어댑터를 꽂았다 뺄 때 색이 곧바로 바뀌는지, 방전 중 잔량이 60초 안에
  따라오는지. 칸이 안 뜨면 `cat /sys/class/power_supply/*/type`과 로그 `terminal: battery> scan …` 줄(`carryover.md`의 BS 항목).
- MC: 실기 마우스로 더블클릭 · 트리플클릭이 손의 속도에 맞는지(500ms · 8픽셀), 터치패드의 두 번 탭이 더블이 되는지(탭 판정
  180ms 뒤 두 탭 끝의 차). 안 맞으면 값은 `pointer.MULTI_CLICK_US` · `MULTI_CLICK_PX` 둘이다(설정은 MC 비목표 3).
- SE: 끌어 뗀 뒤 반전이 남는 것이 거슬리는지(글자를 쳐도 남는다 — 거슬리면 SE 비목표 1, 키 경로에 `clearLinger` 한 줄), Shift
  클릭이 늘리는 끝이 손의 기대와 맞는지(가까운 끝). 자식이 마우스를 원하는 패널(vim)에서 Shift 끌기 뒤 Shift 클릭도 같다.
- KU: 실기에서 설치된 디스크로 뜰 때 메뉴 3초가 손에 맞는지(길면 `disk.MENU_TIMEOUT`), 갱신한 뒤 메뉴에서 아래 화살표로
  `(old)`를 골라 뜨는지. 실제 펌웨어에서 Limine 메뉴가 GOP 화면에 보이는지도 이때 처음 본다. 커널 6.18.60 자체의 실칩 동작(SOF ·
  무선 · 그래픽)도 처음이다 — 이상하면 old(6.18.42)를 고르는 것이 이 서브프로젝트의 목적이다. 0.1.3 이하로 깐 디스크는 `boot/version`이
  없어 첫 갱신에 old가 안 생긴다(`carryover.md`의 KU 항목).
- ER: Shift 더블 · 트리플클릭이 단어 · 줄로 느는지, Shift 클릭 바로 뒤(500ms · 8픽셀 안) Shift 없이 누른 클릭이 지우기가 아니라
  단어 늘리기가 되는 것이 거슬리는지(거슬리면 ER 비목표 1 — 둘째 누름의 Shift를 본다).
- WP-M3: `Cmd+Option+화살표`(`keyboard=pc`면 `Alt+Win+화살표`)로 패널 사이를 다닐 때 손에 맞는지, 동률의 "맨 위 · 맨
  왼쪽" 규칙이 어색하지 않은지. 어색하면 최근 포커스(tmux식)가 다른 후보였다.
- VD: `/config/groq.key`를 만들고 오른쪽 Cmd 두 번. 첫 연결 지연, `cleanup timed out`이 매번 나면 `cleanup_timeout`을
  늘리거나 끈다, SOF DMIC 앞부분이 0인지(VD design 위험 1).

## 다음 후보 (새 서브프로젝트는 design부터, 방향은 사용자가 고른다)

- KH가 남긴 것(`carryover.md`의 KH 절)은 셋 다 닫혔다 — init 정리는 IK, 장치별 수정키는 DM, 키보드마다 종류는 KK. 남은 KH 항목은
  실기의 근거를 기다리는 자동 반복 · 칸 순서 · 두 노드 키보드다. KK가 남긴 것은 vendor가 배열을 말하지 않는 키보드(`carryover.md`의 KK 절).
- 커널 7.3 longterm 이동(`carryover.md`의 KU 항목).
- BT 비목표에서 실기가 요구하면: Broadcom BT firmware(위험 6), `input.conf`의 `UserspaceHID` · `ClassicBondedOnly`, HID 배터리
  (`HID_BATTERY_STRENGTH`, BS design `scope` 행이 대비해 둔 자리). 오디오(A2DP)는 사용자가 뺐다 — 다시 열려면 코덱 + 오디오 서버.
- 렌더: 부분 갱신은 DR + SB로 닫았다. 남은 축은 GPU 가속뿐이다(키 하나 0.42ms 가운데 present 0.27이 커널 쪽, DR design "안 하는 것").
  진짜 폰트 체계(아이콘 fallback · 폭 규칙 · 아웃라인 폰트)는 이 단계와 함께다(사용자 2026-11-08 — carryover "Nerd Font 기호").
  실기 없이 할 수 있는 작은 것은 큰 kitty 이미지의 그리기 비용 하나(`carryover.md`).
- PS 비목표: 기본 속도(`*_speed`), 장치 이름별 설정, 스크롤 가속. SE 비목표: 키 입력이 남은 선택을 지우기(ghostty식) · 키보드 `y` 뒤에도 남기기.
- CB 범위 `workspace`(`docs/specs/2026-10-05-tars-clipboard-scope-design.md` 비목표 1).
- VD 비목표: 상주 프로세스로 연결 재사용(첫 연결 지연이 크면), 알림음, hold 모드.
- AU 비목표 10: SoundWire 코덱 노트북(`sof_sdw`), side-codec 스피커 앰프(실기가 요구하면).
- 패키지 매니저는 Homebrew로 닫았다(PM). 자체 매니저는 나중에 다시 논의(`carryover.md`의 PM 절). 이미지 뷰어는 Homebrew 위에서(`carryover.md`의 "이미지 뷰어 메모" — 기본 이미지에 뷰어를 넣지 않는다, 사용자 결정 2026-10-03). USB 동글은
  층 A(UW) · 층 B + rtl8xxxu(UB)로 끝났고 남은 것은 실제 동글이 근거를 줄 때.
- IPv6는 후보가 아니다 — IPv4만 지원한다(사용자 결정, 2026-10-31, `docs/decisions/feedback_ipv4_only.md`). 다시 여는 조건은 IPv6 망의 제품 탑재.
- vim 런타임 싣기는 2026-10-27에 착수 전 취소했다(`docs/decisions/user_editor_use.md`). 실측은 `docs/specs/2026-10-27-tars-vim-runtime-design.md`.
- 모션 그래픽 층(Codrops식 효과를 CSS처럼, 2026-11-18 검토만 — 사용자 "향후 계획, 구현은 다음에"): 길 셋과 추천(고유 선언형 층),
  다시 열 때의 첫걸음(실기 crocus 측정 · 기준 예제 고르기)은 `docs/decisions/project_motion_graphics_survey.md`.
- 그보다 작은 것과 간헐은 `docs/guides/carryover.md`. 대부분 실기나 간헐의 다음 근거를 기다린다.

## 이어받는 사람이 볼 것

- Docker는 OrbStack이다(메모리 12GB). 소켓이 없다고 나오면 `orb start`. 호스트 디스크가 가득 차면(ENOSPC) 체인이 `ld.lld`에서
  죽고 OrbStack이 내려간다 — 비운 뒤 `orb start`(MC 중에 한 번).
- 부팅 없이 1분에 보는 검사는 `make quick`(`quick_check.sh`) — shellcheck(note까지) · Zig fmt · ast-check · shared · init 빌드. 호스트
  Zig는 `/opt/homebrew/bin/zig`(0.17). init의 `zig build test`는 macOS에서 안 끝난다 — 컨테이너에서 돌린다(BT-M1에서 다시 겪었다).
  push마다 CI(`checks.yml`)가 같은 것과 컨테이너 안 `zig build test`를 돌리고 README 배지가 그 결과다. 빨강이 `sha256sum` ·
  `curl`이면 우리 코드가 아니다 — `gh run rerun`.
- 새로 받은 저장소는 `make container`가 이미지를 ghcr.io에서 받는다(1.5GB, 없거나 오프라인이면 Dockerfile로 굽는다 — GI-M0).
  첫 빌드가 linux-firmware 662MB를 `kernel/src/firmware/`에 받고 `clean()`이 지우지 않는다. `terminal/prepare.sh`가
  `stb_image.h`도 받는다(`terminal/vendor/`, 커밋 안 함).
- `shared/`는 init과 terminal이 함께 컴파일하는 파일의 자리다. 순수해야 한다(libc · 로그 없음) — init이 libc를 안 링크한다.
  그 파일을 고치면 두 빌드가 다시 돈다(`zig build --summary all`로 보인다).
- initrd는 두 archive다. `gzip -dc initrd.cpio | cpio -it`에 firmware가 안 나온다(measurements 62). 그 파이프라인을 `if` 안에 두면
  pipefail이 gzip의 EPIPE를 거짓 빨강으로 올린다(BT-M2 체인의 첫 판) — 파일에 받고 따로 본다.
- 이 저장소의 셸 작업은 zsh다. `"$n:lib"`처럼 `$var` 뒤에 `:`가 오면 수식어로 읽혀 글자가 깨진다 — `${n}:lib`(BT-M0 실측 2).
- 실칩 무선 · 블루투스는 PCIe도 USB도 아직 한 번도 안 떴다. 실기와 실제 장치가 생기면 그것이 새 사실이다.
- 세션 문서(HANDOFF · MEMORY · `docs/guides` · `docs/decisions`)의 중복을 2026-11-01에 걷어냈다 — 사실 하나는 한 자리에 두고 나머지는
  포인터다. 닫은 서브프로젝트의 경과를 HANDOFF에 다시 쌓지 않는다. 문서 속 줄 번호 · 배열 길이는 낡으니 인용하기 전에 코드에서 다시 본다.
