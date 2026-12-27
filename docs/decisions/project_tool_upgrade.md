---
name: project_tool_upgrade
description: "도구 판올림(TU-M0 2026-11-14 · TU-M1 · TU-M2 2026-12-09 · TU-M3 2026-12-27 닫힘) — 개발 도구 판을 대조해 올린다 · AVX2 · BMI2는 세어 남기되 막지 않는다(사용자, TU-M2 — janet 1.43.1 · duckdb 2.0.1은 SandyBridge에서 안 선다) · 이미지 · initrd · 묶음이 devlayer/snapshot 한 시각(시각을 옮기면 image build → make initrd → dev-layers) · 기다리는 글자는 -F와 정규식 꼴, 딸린 도구(npm), 서버 판까지 찾는다"
metadata:
  node_type: memory
  type: project
---

TP design 결정 3("개발 도구의 판은 버전을 낼 때 한 번")의 첫 실행. 사용자(2026-11-14): "이번 판올림은 각각의 포함되는 유틸리티
랭귀지 버전을 업그레이드 하는 것으로 의미를 삼으면 되겠다" → 외출하며 "모든 결정을 위임합니다." design
`docs/specs/2026-11-14-tars-tool-upgrade-design.md`, plan `docs/plans/2026-11-14-tars-tool-upgrade-tu-m0.md`.

Why: TCG 체인은 실기에 없는 명령을 못 잡는다(measurements 103). 판올림은 같은 이름의 파일을 바꾸므로 그때 CPU 수준이 말없이 올라간다
(measurements 106).

How to apply: 다음 판올림도 같은 순서 — GitHub 줄은 `gh api …/releases/latest`와 대조(digest가 sha256), debian · vendor-repo 줄은 trixie
컨테이너에 저장소를 붙인 `apt-cache policy`, 그다음 `objdump -d`로 새 · 옛 판의 `%ymm` · `shlx`를 센다. 판이 박힌 `devlayer/files/*/usr/local/lib/<도구>-<판>/`
(gleam · python · ruby · node)은 manifest와 함께 이름을 바꾼다 — build.sh가 멈춰 알려 준다. 체인이 판을 기다리는 줄(go · node · janet · pg · buildx)도.
새 접두사는 `docs/guides/completed.md`와 plan 파일 이름에서 먼저 찾는다 — TR은 Terminal Rendering이 쓰고 있었다.

TU-M1(2026-12-09): 사용자가 mitos를 묻고 "검토해 보자" → "추천대로 진행해". 57줄. 배운 것 — (1) ghcr에서 받은 이미지의 glibc가 manifest보다 새로워
base가 멈췄고, 최신 snapshot은 libssl · krb5 · zstd가 initrd와 달라 또 멈췄다: 시각은 이미지가 apt를 돈 때(`dpkg-query`로 이미지 판 → 후보 시각의
Candidate 대조)로 잡는다. 이미지를 snapshot에 묶는 것은 carryover(그동안 보안 판이 밀린다). (2) 체인이 판 글자로 lead의 실수 넷을 잡았다 —
rv-ruby url의 파일 이름, npm, `-E` 줄, mysql의 서버 판. (3) macOS LLVM objdump는 `shlxq`로 찍어 `shlx`를 못 센다.

TU-M2(2026-12-09): 사용자 "continue" → 이미지의 apt를 snapshot에 묶었다(Dockerfile의 `TARS_SNAPSHOT` · InRelease 셋 ↔ `devlayer/snapshot`, `make quick`
9단계). 작업 중 사용자 "AVX2를 지원하지 않더라도 빌드 이미지에 추가해주세요. 타겟 시스템 관계 없이 최신 버전 탑재를 허용합니다" — design 결정 3을
"세어 남기기만"으로 바꿨다(결정 11). 배운 것 — (1) 이미지를 바꾸면 `make initrd`가 dev-layers보다 먼저다(initrd.cpio가 옛 라이브러리다). (2) ELF의
ISA note(x86-64-v3)는 glibc 로더가 실행 전에 막고(janet), note가 없어도 SandyBridge TCG가 BMI2 `mulx`는 막는다(duckdb) — measurements 103의 예외 119.

TU-M3(2026-12-27): 사용자 "any other updates for next patch release build" → "go ahead with the small patch bumps, include kernel". 패치 열아홉 + cyber
0.5.17, 커널 6.18.71(KU-M3)과 한 게이트. 배운 것 — (1) 위 "How to apply"의 덧붙임 디렉터리(node)를 읽지 않고 시작해 게이트 1회차가 `dev-layers`에서
멈췄다: 판올림 전에 이 문서부터 읽고 `fd -t d . devlayer/files`. (2) rust의 dist 날짜는 `1.101.0 (… 2026-12-22)`의 커밋 날짜가 아니라 channel의
`date =`(2026-12-24). (3) clojure-tools는 root deps(`deps.edn`)가 같으면 `clojure-m2`의 version만 맞추고 lock은 그대로. (4) 체인이 도는 중에
manifest · `check.sh`를 고치면 그 회차는 판이 섞인다 — 멈추고 다시 돌린다. 마이너 판(neovim 0.13.0)은 `news.txt`의
BREAKING을 저장소의 쓰는 자리(체인의 Lua · 플래그)와 대조한 뒤 사용자가 골랐다 — devtools 체인 단독이면 된다.
캐시를 다 지운 뒤(2026-12-28) 거두기가 둘로 멈췄다 — 둥근 snapshot 시각이 늦게 들어온 스냅숏으로 다시 풀렸고, 떠도는 `trixie-slim`이 libc6를
snapshot보다 새로 들고 왔다. 시각은 실제 스냅숏 시각(`20261208T144313Z`)으로, 거두기 이미지는 Dockerfile의 `FROM`으로 묶었다(lessons snapshot 절).
판을 올릴 때 새 시각도 `/archive/<archive>/?year=…`의 목록에 있는 값으로 고른다.

관련: [[project_odin]] (같은 날 rust 1.100.0), [[project_release]].
