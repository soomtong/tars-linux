# TARS Tool Upgrade — Design

접두사: TU

Date: 2026-11-14
Status: 닫힘(2026-12-09, TU-M1 — 루트 게이트 36/37 뒤 devtools 체인 PASS). TU-M0은 2026-11-14(plan `docs/plans/2026-11-14-tars-tool-upgrade-tu-m0.md`).

계기: 0.2.2를 낼지 묻는 자리에서(2026-11-14) TP design 결정 3("개발 도구의 판을 올리는 것은 버전을 낼 때 한 번")이 이번 판의 일로
떠올랐다. 사용자: "이번 판올림은 각각의 포함되는 유틸리티 랭귀지 버전을 업그레이드 하는 것으로 의미를 삼으면 되겠다." 이어서 "잠깐
외출해야 되니까 모든 결정을 위임합니다" — 아래 결정은 lead가 내렸다.

관련 문서: TP design(결정 1 출처의 순서, 결정 3 판 올리기) · OD design(같은 날의 odin · rust 1.100.0) · `measurements.md` 103(TCG는
AVX2를 못 잡는다 — 받을 때 `objdump`로 본다) · 기억 `project_release`.

## 확인 (2026-11-14)

1. GitHub 릴리스로 받는 69줄을 각 저장소의 latest와 대조했다(`gh api`). 판이 다른 것은 아래 결정 1의 열여섯과 duckdb · mitos ·
   python-build-standalone · ffmpeg(BtbN)이다.
2. 나머지 upstream: zig 0.17.1 · erlang OTP-29.1.2 · docker 29.9.3 · sqlite 3.54.1은 최신이다. go 1.27.4(go.dev JSON), node 26.13.1
   (26 줄의 최신 — 27은 alpha뿐).
3. debian · vendor-repo 줄은 trixie 컨테이너에 네 저장소를 붙여 `apt-cache policy`의 Candidate와 대조했다 — 다른 것은 postgresql-18
   (`18.6-1.pgdg13+2` → `18.7-1.pgdg13+2`) 하나다.
4. sha256은 GitHub이 자산마다 내는 digest, go.dev의 JSON, nodejs.org의 `SHASUMS256.txt`에서 받았다. 받은 파일과 다시 대조하는 것은
   build.sh다(`fetch_checked`).

## 결정

### 결정 1 — 올리는 것(열여섯 + 패키지 하나)

| 묶음 | 도구 |
|---|---|
| base | cmake 4.4.5 → 4.5.0 |
| lang-native | go 1.27.3 → 1.27.4 (rust 1.100.0 · odin은 OD-M0) |
| lang-script | cyber 0.4.9 → 0.4.10 · luau 0.745 → 0.747 · node 26.13.0 → 26.13.1 (janet은 결정 2) |
| util | ast-grep 0.51.2 · uv 0.13.8 · dua-cli 3.0.3 · hugo 0.170.0 · lazygit 0.66.3 · fzf 0.75.0 · leaf 1.29.3 · fd 10.5.2 · tree-sitter 0.27.2 |
| editor | ttt 1.11.0 → 1.12.1 |
| container | docker buildx 0.38.2 → 0.39.0 |
| server | postgresql-18 18.7, 그리고 `systemd-standalone-sysusers` · `systemd-standalone-tmpfiles`(결정 4) |

cci는 v0.7.2가 최신이라 그대로다(사용자가 cci · cyber를 짚었다).

### 결정 2 — 올리지 않는 것

- duckdb 2.0.0: CLI가 x86-64-v3로 빌드돼 맥북 에어 2011에서 서지 않는다(TP-M8의 결정 그대로).
- mitos 0.1.3 → 0.2.1: 주 편집기이고 폭이 크다. 바뀐 것을 읽고 `runtime/grammars`의 크기를 다시 재는 일(`carryover.md` LD 절)과 함께
  따로 한다.
- python-build-standalone 20261110: 판이 3.15.2 그대로인 다시 빌드다. 판올림의 뜻(판이 바뀌는 것)에 안 든다.
- janet 1.43.0: 결정 3에 걸렸다 — 배포 실행 파일이 AVX2 · BMI2(`shlx` 288)를 `cpuid` 분기 없이 인터프리터 곳곳(`janet_loop_fiber` 등)에서
  쓴다. 1.42.1은 둘 다 0이었다. Sandy Bridge에서 `Illegal instruction`이다. manifest에 한 줄로 남겼다.
- ffmpeg(BtbN): manifest의 규칙대로 월말 빌드에 고정한다 — 지금 것(2026-10-31)이 가장 최근의 월말이다.

### 결정 3 — 받을 때의 CPU 수준

새로 받는 실행 파일 가운데 `%ymm`(AVX/AVX2) · `shlx`(BMI2)를 쓰는 것을 `objdump -d`로 센다(`measurements.md` 103). 옛 판보다 늘었거나
옛 판에 없던 것이 보이면 그 실행 파일이 CPU를 가려 고르는지(런타임 분기) 배포처의 설명으로 본다. 확인이 안 서면 그 도구는 옛 판으로
둔다.

### 결정 4 — server의 systemd는 standalone 둘로

pgdg의 `postgresql-common` 294부터 `systemd | systemd-standalone-sysusers | systemd-sysusers`와 `… -tmpfiles`를 요구한다(293은 안 했다).
고정하지 않은 의존이라 pg 판과 상관없이 다시 거두면 apt가 첫째 선택지 systemd 전체를 고르고, verify가 `libsystemd-core-257.so needs
libsystemd-shared-257.so`로 멈췄다. 둘째 선택지를 server 줄로 이름 지어 준다(각 340 · 455KB, 실행 파일 하나씩 — TARS는 안 부른다).
`postgresql-common`을 293에 고정하는 길은 버렸다 — pgdg에서 옛 판이 사라지면 다시 막힌다.

## 비목표

1. 출처를 바꾸는 것(결정 1의 순서) — 판만 바꾼다.
2. 판올림 외의 0.2.2 일(배포 모양 · release 노트)은 기억 `project_release`와 OD design의 "배포"가 맡는다.

## TU-M1 (2026-12-09)

계기: 사용자가 mitos의 새 판을 물었고(0.3.0), 이어서 "cyber도 올리자", "업데이트할 다른 것들이 있는지 검토해 보자", 검토 뒤 "추천대로
진행해". mitos · cyber만 올린 첫 devtools 체인이 base에서 멈췄다 — `libc6-dev 2.41-12+deb13u4 but the initrd glibc is 2.41-12+deb13u5`.
로컬에 컨테이너 이미지가 없어 ghcr.io에서 받은 `da09643798a9`(CI가 2026-11-22에 구움)의 glibc가 deb13u5다. 11-23의 cyber 체인은 그 전에
구운 로컬 이미지(deb13u4)로 섰다 — 캐시가 가렸다. `carryover.md`의 "판올림은 넷을 함께"를 이번에 한다.

### 확인 (2026-12-09)

1. GitHub 릴리스 줄을 각 저장소와 대조했다(`gh api` — latest 표시가 유지보수 줄을 가리키는 erlang-man · wasmtime은 판 목록으로). GitHub
   밖: go 1.27.4 · zig 0.17.1 · dasht는 최신, rust 1.100.1(channel toml) · node 26.14.0 · sqlite 3.55.0 · docker 29.10.1 · erlang OTP-29.1.3.
2. debian · vendor-repo 65줄은 amd64 trixie-slim에 snapshot `20261208T000000Z`와 vendor 저장소 넷을 붙여 Candidate와 대조했다(harvest와
   같은 sources). glibc는 deb13u5가 trixie의 최신이다(snapshot.debian.org `mr/package/glibc`) — 이미지와 같은 판이 그 시각에 있다.
3. sha256: GitHub 자산의 digest, rust의 `.sha256`, nodejs.org `SHASUMS256.txt`, hex `builds.txt`, sqlite는 받은 파일을 페이지의 SHA3-256과
   대조, docker는 두 번 받아 같은 값(manifest 주석의 방법 그대로).
4. 결정 3(CPU): 묶음을 푼 자리에서 컨테이너의 `x86_64-linux-gnu-objdump`로 센다 — macOS의 LLVM `objdump`는 `shlxq` · `shlxl`로 찍어
   `\bshlx\b`에 안 걸린다(처음 0으로 잘못 셌다). mitos 0.3.0의 `ms`는 `%ymm` 2,367 → 31,732 · `shlx` 5 → 13 · `cpuid` 23 → 25이고
   release workflow에 target-cpu가 없다(rustflags `-crt-static`뿐) — memchr 같은 런타임 분기다. cyber 0.5.10은 셋 다 0. janet 1.43.1은
   `%ymm` 412 중 AVX2 정수 명령(`vextracti128` · `vpermq` · `vpbroadcastd`)이 있고 `cpuid` 0 — 1.43.0과 같다. 나머지 바뀐 실행 파일은
   `devlayer/cache`의 옛 판과 견주어 같거나 몇 개 차이이고, 는 것은 Go(go-task · compose · miller의 `shlx` 6~10 → 145~149 — docker ·
   buildx와 같은 런타임 분기 수)와 ffmpeg(`shlx` 149 → 254, `cpuid` 170 → 178)뿐이다. AVX2 · BMI2가 있고 `cpuid`가 0인 것은 없다.
5. mitos 0.3.0은 `--health`의 꼴이 바뀌었다 — Tree-sitter 절이 `✓ parser loaded` · `✓ Highlight queries found`이고 파이프에는 색이 없다.
   체인은 0.1.3의 초록 `32m`을 셌다. macOS판으로 runtime이 있을 때 7, `ms`만 떼어 놓았을 때 0을 보았다.
6. clojure-tools 1.12.8.1686의 root deps는 `org.clojure/clojure 1.12.8`(전 1.12.6). 1.12.8 pom의 의존(spec.alpha 0.5.238 · core.specs.alpha
   0.4.74)은 그대로라 lock에서 바뀌는 것은 clojure jar · pom 두 줄이다(Central `.sha1`과 대조).
7. pgdg가 PostgreSQL 19를 냈다 — `libpq5`의 Candidate가 19.0이다. postgresql-18 `+5`는 `libpq5 (>= 17~~)`, client-18은 `(>= 18.7)`.
8. ffmpeg(BtbN) 11월 말 빌드(`autobuild-2026-11-30-12-45`)에는 9.0 줄이 없다 — 8.1과 9.1뿐이다.

### 결정 5 — TU-M1에서 올리는 것

| 묶음 | 줄 |
|---|---|
| base | cmake 4.5.1 · shellcheck 0.12.0 · ctags 2026.12.07 · libc6-dev deb13u5 · patch 2.8-2+deb13u1 · rsync +deb13u2 |
| editor | mitos 0.3.0 · neovim 0.12.7 · ttt 1.14.0 |
| lang-script | cyber 0.5.10 · bun 1.4.5 · luau 0.749 · node 26.14.0 · ruby 4.0.10 · php8.4-cli 8.4.28 |
| lang-native | rust · rust-src 1.100.1 · odin dev-2026-12 |
| lang-jvm | jdk 25.0.5.1+2 · kotlin 2.5.0 · clojure 1.12.8.1686(+ clojure-m2 lock) |
| lang-beam | erlang · erlang-man OTP-29.1.3 |
| util | ast-grep 0.51.3 · bat 0.27.0 · cci 0.8.1 · dua-cli 3.1.1 · dust 1.2.8 · fastfetch 2.72.0 · glc 0.20.0 · glow 3.1.0 · go-task 3.55.0 · hugo 0.171.2 · lazygit 0.67.0 · miller 6.24.0 · ripgrep 16.0.0 · starship 1.28.0 · uv 0.13.13 · wasmtime 51.0.1 · sqlite 3.55.0 |
| media | ffmpeg 9.1-7(11월 말 빌드 — 확인 8, 9.0 줄이 없어 9.1로) |
| container | docker 29.10.1 · compose 5.8.1 · buildx 0.39.1 |
| server | postgresql-18 · client-18 `18.7-1.pgdg13+5` · postgresql-common · client-common 297 · mysql 셋 9.7.4.1 · nginx 1.30.8 · redis 둘 8.12.2 |

`devlayer/snapshot`은 `20261122T100000Z`와 그 InRelease 셋 — 결정 8. 그래서 zstd(+deb13u1, 11-25) · chromium(.108 · .129)은 이번에 못 오른다. 판이 박힌 files 디렉터리(node · ruby)와 체인의 기다리는 글자를 함께 고친다.

### 결정 6 — TU-M1에서 올리지 않는 것

- PostgreSQL 19와 `libpq5` 19.0: 메이저 판은 데이터 디렉터리가 바뀐다 — 판올림이 아니다. `libpq5`는 18 줄의 `18.7-1.pgdg13+2`로 둔다(확인 7).
- janet 1.43.1 · duckdb 2.0.1: 결정 3(확인 4)과 TU-M0의 결정 2 그대로. duckdb 2.0.1은 같은 이름의 자산도 없다.
- python-build-standalone 20261201: 3.15.2 그대로인 다시 빌드.

### 결정 7 — 컨테이너 이미지는 건드리지 않는다

Dockerfile을 고치면 새 태그를 CI가 그날의 live 미러로 굽는다 — glibc가 또 움직일 수 있다. 이번에는 `da09643798a9`(deb13u5)에 manifest를
맞춘다. 이미지의 apt를 snapshot에 묶는 것은 따로(`carryover.md`).

### 결정 8 — snapshot 시각은 이미지를 구운 때에 맞춘다

처음 고른 `20261208T000000Z`는 glibc는 맞았지만 `make dev-layers`가 base에서 `differs from initrd` 넷(libcrypto · libssl · libkrb5 ·
libzstd)으로 멈췄다 — initrd는 이미지의 라이브러리를 싣고, 12-08에는 그 셋에 보안 판이 더 와 있었다. 맞출 것은 glibc 한 줄이 아니라
이미지가 apt를 돈 때의 상태다. 이미지 `da09643798a9`는 libc6 deb13u5 · libssl3t64 3.5.9-1~deb13u1 · libkrb5-3 1.21.3-5+deb13u1 ·
libzstd1 1.5.7+dfsg-1이고(2026-11-22 11:15 UTC), 그 넷이 그대로인 시각을 Candidate로 찾았다 — 11-22 10시는 맞고 11-23은 krb5가
deb13u2다. 그 시각에서 manifest의 debian 줄은 libpq5(결정 6)를 빼고 모두 Candidate와 같다.

## Milestone

- TU-M0 — 결정 1~4. plan `docs/plans/2026-11-14-tars-tool-upgrade-tu-m0.md`.
- TU-M1 — 결정 5~8. plan `docs/plans/2026-12-09-tars-tool-upgrade-tu-m1.md`.
