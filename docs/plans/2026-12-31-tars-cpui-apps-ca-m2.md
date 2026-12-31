# CA-M2 — 코딩 글꼴 Monoplex Nerd를 browser 묶음에 · monospace의 첫 자리

Date: 2026-12-31
Design: `docs/specs/2026-12-18-tars-cpui-apps-design.md`(결정 8~11, 위험 6, milestone 표 CA-M2)
Status: 끝(2026-12-31). 할 일 1~4. browser 체인 단독 PASS 두 판(첫 판은 maps를 관찰로 찍고, 둘째 판은 판정으로 — 둘 다 첫 시도에 초록),
`make quick` PASS. 루트 게이트는 0.3.2의 게이트가 겸한다(carryover "CA-M2가 남긴 것"). lead 직접. 사용자 요청(2026-12-31): "add coding font for code editors like winc. my favorite is
https://github.com/soomtong/monoplex/releases/tag/NF3.4". 판은 사용자가 고름: "둘 다, 기본은 Nerd".

## 확인(plan을 쓰기 전에 본 것)

- 릴리스 NF3.4(2025-11-08)의 자산은 zip 둘이다. `MonoplexNerd.zip`(sha256 `a25c0ddd…3aac90`)과 `MonoplexWideNerd.zip`(`3ecfc4a9…2679`) — 받은 바이트의
  sha256이 GitHub의 digest와 같다. 각 zip에 TTF 둘(Regular · Bold, 약 10 MB씩, 디렉터리 없음). name 테이블의 패밀리는 `Monoplex Nerd` · `Monoplex Wide Nerd`,
  `post.isFixedPitch`는 0이다(한글이 두 칸이라 — 판정은 fontconfig의 고름으로 본다).
- 라이선스: 저장소 `LICENSE.md` — 글꼴은 SIL OFL 1.1(Reserved Font Name "Monoplex" · "Monoplex KR"), 생성 스크립트는 MIT. OFL은 글꼴과 함께 저작권 고지와
  라이선스 글을 싣게 한다. zip에는 그 글이 없다. 태그 `NF3.4`(`74663af`)의 `LICENSE.md`는 main의 것과 같다(sha256 `051f4f9d…0c76`, 121줄).
- 저장소 README: NF3.4가 이 저장소의 마지막 패치이고 다음은 `soomtong/PlemolKR`에서 이어진다.
- winc 0.3.798의 실행 파일(캐시의 .deb를 풀어 `strings`): `cpui-render-0.4.0/src/text/fontconfig.rs` · `libfontconfig.so.1` dlopen, generic `monospace` ·
  `ui-monospace`, 없을 때의 경로 `/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf`. 설정 키 `editor.font` · `terminal.font` · `ui.font` · `markdown.font`,
  설정 파일 `winc-settings.json`.
- browser 묶음(`devlayer/build/browser.paths`): fontconfig 도구(`fc-match` · `fc-list` …)와 Debian의 `etc/fonts/conf.d/` 링크(30-metric-aliases … 60-latin ·
  65-nonlatin · 69-unifont)가 있다. 글꼴은 Noto CJK 넷과 DejaVu. fontconfig 캐시(`var/cache/fontconfig`)는 싣지 않는다 — 처음 부르는 앱이 훑는다.
- `build.sh`의 upstream 길: `into`가 없는 줄은 `/usr/local/bin`에 링크한 것이 0개면 멈춘다(strip이 틀린 것을 잡는 검사). 글꼴에는 실행 파일이 없다.
- 개발 컨테이너에는 `fc-match`가 없고 묶음의 것은 x86_64라 arm64 컨테이너에서 못 돈다 — 고름의 순서는 게스트 판정이 처음 본다.

## 누가 무엇을 하나

lead 직접(hook 하나 · build.sh 한 줄 · manifest 두 줄 · files 둘 · 체인 판정 하나 · 문서). 매 편집 뒤 `git diff --stat`, 지우는 편집은 `git diff | rg '^-'`.

## 착수 전에 확정한 것

1. 싣는 것: 글꼴 넷(Nerd · Wide Nerd × Regular · Bold), browser 묶음(design 결정 1 — GUI 앱의 자리). 기본 `monospace`는 Monoplex Nerd.
2. hook `devlayer/hooks/font.sh <zip> <뿌리> <도구 디렉터리>`: zip의 `*.ttf` · `*.otf`만 `<도구 디렉터리>/share/fonts/`에(디렉터리를 버림), 파일마다
   `/usr/local/share/fonts/<파일>` → `../../lib/<도구>-<판>/share/fonts/<파일>` 상대 링크. 글꼴 0개 · 링크 이름 겹침은 멈춘다. 글꼴 이름 · 판은 hook에 박지 않는다.
   `build.sh`의 "링크 0개면 멈춤"은 hook 줄을 뺀다(hook 줄은 strip을 안 쓴다).
3. manifest: `monoplex`(MonoplexNerd.zip)와 `monoplex-wide`(`into = "monoplex"` — 같은 디렉터리 `monoplex-3.4`), 판 `"3.4"`(태그 `NF3.4`). fontconfig 조각
   `devlayer/files/browser/etc/fonts/conf.d/52-tars-monoplex.conf` — `<alias binding="same">`의 `monospace`에 `<prefer>Monoplex Nerd</prefer>`. 번호는 60-latin
   (DejaVu Sans Mono를 앞세운다)보다 앞이어야 한다. 라이선스 글은 `devlayer/files/browser/usr/local/lib/monoplex-3.4/share/doc/LICENSE.md`.
4. 판정: browser 체인 판정 14(13 뒤) — 화면 셸의 `fc-match monospace`가 `MonoplexNerd-Regular.ttf: "Monoplex Nerd"`, `fc-list | grep -c Monoplex`가 4.
   더해 판정 12 · 13의 장면에서 앱의 `/proc/<pid>/maps`에 Monoplex 줄이 몇인지 찍는다(관찰) — 첫 회차에서 판정으로 삼을지 정한다.
5. 안내: `docs/help/desk.md`의 winc 줄에 글꼴 한 문장(기본이 Monoplex Nerd, Wide는 `editor.font`).

## 할 일

1. hook · build.sh · manifest · files(확정 2 · 3).
2. browser 체인 판정 14와 관찰 줄(확정 4). `make check CHAIN=browser DEV_LAYERS="base gpu media browser"`.
3. 결과로 관찰 줄을 판정으로 할지 정한다. 체인 머리 주석 · PASS 줄 · 도는 순서.
4. 안내(확정 5) · design Status · completed.md · decisions · MEMORY · HANDOFF · carryover.

## 끝낼 때

- 루트 게이트는 묶음 전부를 다시 굽는다(hook 파일이 굽기 해시에 든다 — design 위험 4와 같다). 0.3.2를 낼 때의 게이트가 겸할 수 있다.

## 결과

1. 첫 판(`make check CHAIN=browser DEV_LAYERS="base gpu media browser"`, 6분 21초 — 묶음 넷 다시 굽기 포함): PASS. 판정 14
   `(14) MonoplexNerd-Regular.ttf: "Monoplex Nerd", 4 Monoplex faces in fc-list` — 52번 조각이 60-latin의 DejaVu Sans Mono를 이겼다. 관찰 줄은
   winc · plinth 둘 다 maps에 Monoplex 한 줄.
2. 할 일 3의 결정: 관찰을 판정으로 — `grep -c MonoplexNerd-Regular.ttf /proc/<pid>/maps`가 1 이상(판정 12 · 13의 장면 안). `fc-match`는 fontconfig의 답일
   뿐이고, 앱이 그 답을 쓰는지는 앱의 maps만 말한다. 둘째 판: PASS, `(12) winc: … MonoplexNerd-Regular.ttf mapped`, `(13) plinth: … mapped`.
3. 묶음: browser `zstd15` 316 → 336 MiB(+20), 풀린 크기 831 MiB, 파일 2,822. `browser.paths`에 TTF 넷 · 링크 넷(`L:../../lib/monoplex-3.4/share/fonts/…`) ·
   `52-tars-monoplex.conf` · `LICENSE.md`. hook 줄은 `build> browser: monoplex: fonts: MonoplexNerd-Bold.ttf MonoplexNerd-Regular.ttf in …`.
4. 판정 12의 스크린숏(`ca-winc-2x.png`)은 저장 직후라 Winc의 파일 찾기 창이 편집 영역을 덮어 글자 모양은 그림으로 못 봤다 — 글꼴의 증거는 maps다.
5. `make quick` PASS(shellcheck 103 파일 — 새 hook 포함, help check 7장, manifest-gen 시험 넷).
