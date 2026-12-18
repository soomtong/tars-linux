# CA-M1 — hook `deb` · Winc와 Plinth를 browser 묶음에 · browser 체인의 판정

Date: 2026-12-18
Design: `docs/specs/2026-12-18-tars-cpui-apps-design.md`(확인 1~6, 결정 1~7, milestone 표 CA-M1)
Status: 끝(2026-12-18). 할 일 1~7. browser 체인 단독 PASS 첫 판(499초 — 기대 바이트의 추정이 첫 판에 맞았다), 루트 게이트 36/37(45분 13초,
`out/gate-logs/20261218-132259` — WL-M3 검사 15의 경합, 단독 재실행 PASS, carryover). lead 직접.

## 확인(CA-M0 — design 확인 절의 요약과, plan을 쓰며 저장소에서 더 본 것)

- 두 `.deb`는 maintainer 스크립트가 없고, 실행 파일의 NEEDED가 다 initrd에 있다(design 확인 2 · 4). 게스트에서 창 · 한글 · 저장 · 끝이 섰다(확인 3 · 4).
- `devlayer/build.sh`의 upstream 길: `fetch_checked`가 `devlayer/cache/<sha256>`에 받고, `hook=`이 있으면 `devlayer/hooks/<hook>.sh <받은 파일> <묶음 뿌리> <도구 디렉터리>`를
  부른다. 도구 디렉터리는 `usr/local/lib/<이름>-<판>`, `exe=`가 있으면 그것만 `/usr/local/bin/`에 링크하고 없으면 `bin/`의 실행 파일 전부. 링크 이름이 이미 있으면 멈춘다.
  hook 선례는 여덟(`docker-static.sh`가 가장 가깝다 — 목록이 아는 것과 다르면 멈춘다).
- 굽기 해시(`build.sh` "굽기" 절)에 `devlayer/hooks/*.sh`가 들어 있다 — hook 파일을 더하면 모든 묶음이 다시 구워진다(거두기는 그대로).
- `verify.sh`의 NEEDED 검사는 묶음과 initrd의 두 뿌리에서 soname을 찾는다 — `libgcc_s.so.1` · `libutil.so.1`이 initrd에 있으니 `needed-ignore.tsv` 줄은 필요 없을 것이다(추정 — 할 일 2가 본다).
- 개발 컨테이너(Debian trixie)에 `dpkg-deb`가 있다.
- browser 체인(`browser/check.sh`)의 장면 순서는 1 · 6 · 2 · 3 · 3a · 3b · 7 · 8 · 9 · 10 · 11 · 4 · 5이고 5가 Chromium을 Cmd+Q로 끝낸다. 홈 디스크의 체인 파일은
  `cr/` 아래(`mkfs.ext4 -d`라 소유자는 컨테이너의 root다 — 사용자 cruser가 쓰려면 모드를 열어야 한다. CA-M0은 디렉터리 0777 · 파일 0666으로 썼다).

## 누가 무엇을 하나

lead 직접(작은 변경 — hook 하나 · manifest 두 줄 · 체인 판정 둘 · 문서). 매 편집 뒤 `git diff --stat`, 지우는 편집은 `git diff | rg '^-'`로 본다.

## 착수 전에 확정한 것

1. hook `devlayer/hooks/deb.sh <deb> <뿌리> <도구 디렉터리>`(bash, `set -euo pipefail`):
   - `dpkg-deb --ctrl-tarfile`의 목록이 `./` · `./control` · `./md5sums` 밖의 것(`preinst` · `postinst` · `prerm` · `postrm` · `triggers` · `config` …)을 가지면 그 이름을 찍고 멈춘다.
   - `dpkg-deb -x`로 임시 디렉터리에 풀고 `usr/bin/`의 파일을 `<도구 디렉터리>/bin/`에 `cp -a`. `usr/share/doc/`의 디렉터리가 정확히 하나여야 하고 그것을 `share/doc/`로.
   - 그 밖의 것은 싣지 않고 한 줄로 알린다(`left out: usr/share/applications usr/share/icons …` — 최상위 둘째 단까지).
   - 패키지 이름이나 실행 파일 목록을 hook에 박지 않는다 — 두 도구가 같은 hook을 쓴다. 무엇을 링크할지는 manifest의 `exe=`가 정한다.
2. manifest(`devlayer/manifest.toml`, browser 절 끝)에 두 줄:
   - `name = "winc"` · `bundle = "browser"` · `version = "0.3.798"` · `kind = "upstream"` · url `https://github.com/DEEIX-AI/Winc/releases/download/v0.3.798/Winc-0.3.798-linux-x64.deb` ·
     sha256 `c6a6d2e6e1fac682a907f16e91a567707456ed7965d967c2a866a4c3eeb5fb76` · `hook = "deb"` · `exe = ["bin/winc"]`.
     주석: GPL-3.0-or-later, 그 판의 소스는 태그 `v0.3.798`(`github.com/DEEIX-AI/Winc`).
   - `name = "plinth"` · `version = "0.0.10"` · url `https://github.com/DEEIX-AI/plinth/releases/download/v0.0.10/Plinth-0.0.10-linux-x64.deb` ·
     sha256 `cf24b5b6cfe8da8aa33d3d536100642714df30edb718e76b3b4b0dc20779dc7a` · `hook = "deb"` · `exe = ["bin/plinth"]`.
     주석: Apache-2.0 바이너리, 소스는 v0.0.8까지만 공개(design 확인 5 · 위험 1), `GLIBC_2.39`.
   - 절 머리 주석에 design 결정 1(browser 묶음 = GUI 앱 묶음)을 한 줄 더한다.
3. 체인 판정은 browser 체인의 5(Chromium이 끝남) 뒤, render verify 앞에 둔다. 번호는 12(Winc) · 13(Plinth). 체인 파일은 홈 디스크의 `cr/ca/`(디렉터리 0777)에
   `note.txt`(`first line\n`) · `note.md`(`# Title\n\nfirst line\n`, 파일 0666).
   - 12: 화면 셸에서 `winc /home/cr/ca/note.txt &`(PATH의 `/usr/local/bin/winc` — 링크가 서는 것도 본다) → `wl> title id=N app_id=winc` · `wl> commit id=N buf=616x752`
     (상한 60초). 끝으로(`ctrl-end`) · Enter · `ca12 ` · `Shift+Space` · `m f s` → `wl> ime to=N commit=(none) preedit=한` → `Shift+Space` → `commit=한` → `ctrl-s`.
     셸로(`Cmd+[`) 돌아와 파일의 sha256이 기대 바이트의 sha256과 같다 — 기대 바이트(끝 줄바꿈이 붙는지)는 구현이 `od -c`로 먼저 재서 체인에 박는다.
     `Cmd+]` · `Cmd+Q` → `wl> close id=N` · `gone`, `kill` 줄 없음, 남은 `winc` 프로세스 0(`pgrep -c -x winc`). 사람용 PNG 하나(저장 뒤 열).
   - 13: 같은 장면을 `plinth /home/cr/ca/note.md &`로(`app_id=plinth`). 기대 바이트를 잴 때 빈 줄 문제(design 확인 4 끝)를 가린다 — Plinth가 빈 줄을 지운다면
     그것을 판정의 기대 값으로 받고 design 확인 4를 고친다.
   - 시간(첫 commit까지 초)과 RSS(`/proc/<pid>/status`의 `VmRSS`)는 판정이 아니라 줄로 찍는다.
4. 안내: `docs/help/desk.md`의 `tars-browser` 문단 뒤에 한 문단 — `winc [파일] &`(코드 편집기) · `plinth [파일.md] &`(Markdown) · 사용자 화면 셸에서, browser 묶음,
   `Cmd+Q`로 끝, 저장은 `Ctrl+S`. 망이 없을 때 업데이트 확인이 조용히 실패하는 것은 쓰지 않는다(사용자가 할 일이 없다).
5. 판정이 묶음의 판에 기대는 자리(app_id · 버퍼 크기)는 체인 머리 주석에 그 판을 적는다 — 판을 올릴 때 먼저 볼 자리.

## 할 일

1. `devlayer/hooks/deb.sh`를 쓰고 `chmod +x`. shellcheck(`make quick`이 hooks를 보는지 확인하고, 안 보면 직접 돌린다).
2. manifest 두 줄 → `make dev-layers`(모든 묶음 다시 굽기 — 시간을 잰다). 볼 것: `build> browser: winc: left out …` · `plinth: left out …` 줄, `verify> browser:`의
   `unresolved=0`, 묶음 크기의 변화(전 `zstd15=294MiB`), `/usr/local/bin/{winc,plinth}` 링크, `share/doc` 둘.
3. 체인 판정 12 · 13을 `browser/check.sh`에(확정 3). 머리 주석의 사슬 · 도는 순서 · PASS 줄에 둘을 더한다. 루트 `check.sh`의 CR 주석(546행 근처)에 한 줄.
4. `make check CHAIN=browser`(약 5분 — 컨테이너 안 QEMU TCG). 처음엔 기대 바이트를 재는 판(`od -c`를 찍고 실패)으로 한 번, 박은 뒤 PASS를 본다.
5. `make quick` PASS.
6. 루트 게이트(`make gate`, 약 40분). 모든 묶음이 다시 구워지므로 다른 체인도 새 묶음으로 돈다.
7. 문서: `docs/help/desk.md`(확정 4), `docs/guides/key-files.md`(hook `deb` 한 줄 · browser 체인 줄에 12 · 13), 측정값은 `docs/guides/measurements.md`에 다음 번호로.

## 끝낼 때

- design의 `Status:` 줄, `docs/guides/completed.md` 표 끝 한 행.
- 소개 페이지(`gh-pages`의 `data.js` — 기준일 · 타임라인 · 기능 목록, 순서는 `site/README.md`).
- `docs/decisions/project_gui_apps_in_browser.md`(design 결정 1)와 `MEMORY.md` 한 줄 — 이 plan의 커밋과 함께 먼저 만든다.
- `HANDOFF.md`.
- 버전에 싣는 것은 0.3.2를 낼 때 사용자가 정한다(HANDOFF의 0.3.2 항목 — 커널 6.18.67 · vt-1.1.0과 함께). browser 묶음은 web 판 ISO에만 들어간다.
