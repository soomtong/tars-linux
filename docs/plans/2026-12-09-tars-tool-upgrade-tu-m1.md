# TU-M1 — 도구 판올림과 snapshot · glibc 맞추기

Date: 2026-12-09
Design: `docs/specs/2026-11-14-tars-tool-upgrade-design.md`의 "TU-M1"
Status: 끝났다(2026-12-09).

## 착수 전에 확정한 것

design TU-M1의 확인 1~8과 결정 5~7. 작업 트리에는 mitos 0.3.0 · cyber 0.5.10의 manifest 일곱 줄과 `devtools/check.sh`의 ms 검사(확인 5)가
먼저 들어 있다 — 그 체인이 base에서 멈췄다(design 계기). lead 직접.

## Task 1 — manifest와 그 짝

1. `devlayer/snapshot`: `20261208T000000Z`와 InRelease 셋.
2. `devlayer/manifest.toml`: 결정 5의 줄마다 version · url · sha256(debian · vendor-repo는 version). jdk · ruby · rust · ffmpeg · ctags ·
   sqlite는 url의 판 글자가 단순히 바뀌지 않는다 — 조회한 자산 이름 그대로.
3. `devlayer/maven/clojure-m2.lock`: clojure 1.12.8 jar · pom 두 줄. manifest의 `clojure-m2` 줄(version · lock의 sha256).
4. 판이 박힌 files 디렉터리 `git mv`: `node-26.13.1` → `node-26.14.0`, `ruby-4.0.9` → `ruby-4.0.10`(`lib/ruby/4.0.0`은 ABI 판이라 그대로).
5. 체인이 기다리는 글자: `devtools/check.sh`의 odin · ruby · node · bun · php · jdk · kotlin · clojure · cci · glc · rg · mysql · nginx ·
   redis · compose · buildx · nvim. 도움말 `docs/help/devtools.md`의 `rust-1.100.0` 경로.
6. 검사: `git diff`로 지운 줄을 읽는다. `rg`로 옛 판 글자가 남은 자리(주석 제외)를 다시 찾는다. `make quick`은 shellcheck 0.12의 새 경고로
   이미 멈춘다(편집 전에도 같다 — Task 3).

## Task 2 — 묶음과 체인

1. `make dev-layers` — snapshot이 바뀌어 debian 묶음은 모두 다시 거둔다. 요약 줄의 크기를 적는다.
2. 결정 3: 바뀐 실행 파일의 `%ymm` · `shlx` · `cpuid`를 옛 판과 견준다(묶음을 푼 자리, x86 objdump).
3. `make gate` — snapshot · glibc가 모든 debian 묶음과 browser(chromium)에 닿으므로 체인 하나가 아니라 루트 게이트. 판을 기다리는 글자가
   어긋나면 Task 1에서 고친다.

## Task 3 — 남기는 것

1. shellcheck 0.12.0의 SC2336 · SC2337(`kernel/make_initrd.sh` · `docs/help/check.sh` · `probe/run.sh`)은 이 milestone 밖 — `carryover.md`.
2. 컨테이너 이미지의 apt가 live 미러라 같은 태그도 구운 날에 따라 glibc가 다르다(design 결정 7) — `carryover.md`와 `dead-ends.md`.
3. `carryover.md`의 mitos 줄(0.2.1)을 닫고, `HANDOFF.md` · 기억 한 파일.

## 결과

1. 첫 시각 `20261208T000000Z`: glibc 검사는 지났지만 verify가 base에서 `differs from initrd` 넷(libcrypto · libssl · libkrb5 · libzstd)으로
   멈췄다 — design 결정 8. 이미지의 판이 그대로인 `20261122T100000Z`로 당기고(11-23은 krb5 deb13u2, 11-25는 zstd deb13u1), zstd · chromium을
   옛 판으로 둔 채 다시 대조해 libpq5 밖은 Candidate와 같았다.
2. 둘째 굽기가 base와 docs의 `disagree on 7 paths`로 멈췄다 — 옛 시각으로 구운 다른 묶음의 `devlayer/build/*.paths`(빌드 산출물)와 견준 것.
   `.paths` 열다섯을 지웠다(HANDOFF 2026-11-12에도 같은 일).
3. 셋째가 util에서 `exe=sqlite3_analyzer is not an executable` — sqlite 3.55.0의 tools zip은 `sqlite3` · `sqldiff` · `sqlite3_rsync` 셋이다.
   manifest의 exe와 체인의 이름 목록에서 뺐다(61 → 60).
4. 묶음 열다섯이 섰다. 결정 3(design 확인 4): AVX2 · BMI2가 있고 `cpuid`가 0인 실행 파일은 없다.
5. 루트 게이트 36/37(1,784초, `out/gate-logs/20261208-171458`) — devtools가 ruby에서 `4.0.9`. 원인은 lead의 url: rv-ruby는 새 태그에 옛 판을 모두
   다시 싣는다 — 태그만 바꾸고 파일 이름 `ruby-4.0.9`를 남긴 url이 그대로 있었고 digest 조회도 맞았다. 파일 이름을 고쳐 sha256 `ad8cd4a5…`.
6. devtools 체인을 네 번 더 돌렸다 — 기다리는 글자 셋을 lead가 놓쳤다: npm(node 26.14.0에 든 11.21.3), java의 `grep -aqE` 줄(`25\.0\.5\+8` —
   글자 그대로 찾는 검색에 안 걸린다), mysql(`SELECT VERSION()`은 9.7.4 — `9.7.4.1`은 패키지 판). 도구는 셋 다 옳게 돌았다. 다섯째 판 PASS:
   ruby 1,347 · cyber 0.5.10 376 · ms 0.3.0 200(C parser와 쿼리 여섯, 문법 304) · kotlin 2.5.0 55,285 · clojure 1.12.8 27,928ms.
7. 크기: editor 47 → 53MiB(mitos). 체인 ISO 2,161,981,440 B(묶음 열넷, 2,013,741,056 B). 기본 판(묶음 전부 − server − browser)은 셈으로
   2,011,633,664 B — 0.3.0보다 +8.3MiB, 2GiB까지 약 129.6MiB.
8. `make quick`은 편집 전에도 shellcheck 0.12.0의 SC2336 · SC2337로 멈춘다 — carryover.
