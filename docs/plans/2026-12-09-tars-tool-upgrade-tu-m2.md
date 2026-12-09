# TU-M2 — 이미지의 apt를 snapshot에 묶기 · 시각 20261209 · AVX2 판 허용

design: `docs/specs/2026-11-14-tars-tool-upgrade-design.md`의 TU-M2 절(결정 9~12). lead가 직접 한다.

## Task 1 — Dockerfile

- 머리의 "이미지 세대" 주석을 snapshot 설명으로 바꾼다(GI design 결정 4를 이 design 결정 9가 대신한다).
- `FROM debian:trixie-20261123-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0`.
- 첫 RUN 앞에 RUN 하나: 시각 · InRelease 셋을 글자로 두고 sources를 snapshot으로 바꾸고 `apt-get update` → 대조 → `apt-get -y upgrade`.
  값은 `devlayer/snapshot`과 같은 꼴의 줄(`sha256  archive  suite`)로 적어 9단계가 그대로 비교하게 한다.

## Task 2 — 시각 · manifest · 체인

- `devlayer/snapshot`: `20261209T000000Z`와 InRelease 셋(design 확인 1).
- manifest: zstd `1.5.7+dfsg-1+deb13u1`, chromium `156.0.8078.129-1~deb13u1`, janet 1.43.1, duckdb 2.0.1(자산 이름 · 주석).
- `devtools/check.sh`의 janet 판 글자. chromium · duckdb · zstd의 판을 기다리는 글자도 찾는다(-F 꼴과 escape 꼴).
- `quick_check.sh` 9단계(결정 12).

## Task 3 — 굽기 · 게이트 · commit

- `./devcontainer/image.sh build`(snapshot.debian.org에서 받으므로 수십 분일 수 있다) → `make dev-layers` → CPU 셈(janet · duckdb) → 루트 게이트.
- commit. push는 사용자에게 묻는다 — main push면 CI가 새 태그를 굽고 ghcr에 올린다.

## 결과

1. 이미지 `5e2ccd33c5b1`을 로컬에서 구웠다(10분 54초). InRelease 셋 `OK`, slim의 다섯이 upgrade로 올랐고 본 설치 246. `TARS_SNAPSHOT`이 이미지 안에 남는다.
2. 첫 `make dev-layers`가 base에서 `differs from initrd` 넷(libcrypto · libkrb5 · libssl · libzstd) — `kernel/initrd.cpio`가 옛 이미지로 만든 것이었다.
   dev-layers는 initrd를 다시 만들지 않는다. `make initrd`(3분 26초) 뒤 `differs=0`. 이어 `base and docs disagree on 5 paths`(openssl · zstd) —
   옛 시각의 `devlayer/build/*.paths`. 지우고 다시 돌아 묶음 열다섯 모두 `differs=0`(17분 21초). lessons의 snapshot 절에 차례를 적었다.
3. CPU 셈(컨테이너 `x86_64-linux-gnu-objdump`): janet 1.43.1 `%ymm` 412 · `shlx` 144 · `cpuid` 0, duckdb 2.0.1 `%ymm` 216,317 · `shlx` 5,021 · `cpuid` 18.
4. 루트 게이트 36/37(`out/gate-logs/20261209-004949`, 29분 35초). devtools 체인(`-cpu SandyBridge`)에서 janet이 `CPU ISA level is lower than required` —
   ELF의 ISA note(x86-64-v3)를 glibc 로더가 거절했다(measurements 119). 체인이 그 거절을 SandyBridge의 답으로 받게 고쳤다.
5. devtools 다시: duckdb가 `--version`부터 BMI2 `mulx`(0x1e9316b)에서 `trap invalid opcode` — note가 없어도 TCG가 막는 명령이 있다(measurements 119).
   duckdb를 이름 검사에서 떼어(60 → 59) 따로 돌리고 132면 왕복을 건너뛴다. 셋째 devtools PASS(빌드 뒤 705초).
6. 그래서 에어 2011에서 janet 1.43.1 · duckdb 2.0.1은 서지 않는다 — 사용자 결정(design 결정 11)대로 싣고 carryover에 남겼다.
7. `make quick`: 9단계(snapshot) PASS, 어긋난 복사본으로 `failed=snapshot`을 확인했다. shellcheck는 TU-M1 그대로 빨갛다(carryover).
8. push 전이다 — main에 올리면 CI가 새 태그를 snapshot에서 굽고 ghcr에 올린다.
