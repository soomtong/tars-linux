# TARS CPUI Apps — Design

접두사: CA

Date: 2026-12-18
Status: 끝(2026-12-18). CA-M0(재기 — 이 문서의 확인 절) · CA-M1(hook `deb` · manifest 두 줄 · browser 체인 판정 12 · 13, plan
`docs/plans/2026-12-18-tars-cpui-apps-ca-m1.md`). 루트 게이트 36/37(WL-M3의 경합 — 단독 재실행 PASS, carryover). 남은 것은 carryover의 "CA-M1이 남긴 것".
CA-M2(2026-12-31, 코딩 글꼴 Monoplex — 결정 8~11, plan `docs/plans/2026-12-31-tars-cpui-apps-ca-m2.md`) 끝 — browser 체인 판정 14와 판정 12 · 13의
maps 줄, 단독 PASS. 루트 게이트는 0.3.2의 게이트가 겸한다.
결정은 사용자(2026-12-18): "qemu에서 정상으로 동작한다면 tars-browser 번들에 winc 에디터를 탑재해도 괜찮겠다" · "winc와 함께 plinth도 설치하자" ·
"브라우저를 쓰는 사람이 GUI 앱도 쓴다 이 정책입니다. 기존 에디터 그룹은 TUI 기반으로 남겨두겠습니다" · "소스 빌드보다 deb 설치가 좋습니다".

## 배경

사용자가 CPUI(`github.com/DEEIX-AI/cpui`, Apache-2.0 — CPU로만 그리는 Rust immediate-mode GUI 프레임워크)를 조사하자고 했다. CPUI는 GPU 없이
`wl_shm` 버퍼로 그리고 Wayland · xkbcommon · fontconfig를 dlopen하므로, 우리 Wayland 서버(`terminal/src/wl/server.zig` — `wl_shm` · `xdg_wm_base` ·
`zwp_text_input_manager_v3` · `zxdg_decoration_manager_v1` · `wl_data_device_manager`)에 그대로 붙을 것으로 보였다. 같은 조직의 앱 둘 —
코드 편집기 Winc와 Markdown 편집기 Plinth — 를 browser 묶음에 싣는 것이 이 문서의 일이다.

## 확인(CA-M0, 2026-12-18 — 세션 scratchpad `exp/`, HEAD `6673bbb`, 개발 컨테이너의 QEMU TCG `-m 2048`, browser 체인의 부팅 모양)

표기: 실측은 명령 · 로그로 본 것, 추정은 그렇게 적는다.

1. CPUI `hello` 예제(커밋 `94b8bce`, 0.4.0 직후)를 호스트에서 `cargo zigbuild --release --target x86_64-unknown-linux-gnu.2.28`로 1분 40초에 빌드했다(8.3 MB).
   NEEDED는 `libc` · `libm` · `libpthread` · `libdl`, 최대 `GLIBC_2.28`. 홈 디스크에 얹어 화면 셸에서 띄우자 `wl> title id=1 app_id=hello title=Hello CPUI` →
   `configure w=616 h=752` → `commit buf=616x752 scale=1`. 첫 blit만 통째(616 × 752)이고 그 뒤는 바뀐 사각형(102 × 42 · 506 × 80 등)만 옮겨졌다.
   Tab 세 번에 `ti enable`, 신세벌 `m f s`의 `preedit=ㅎ → 하 → 한` → `commit=한`, Enter가 `submitted()`. RSS 19,708 kB. Cmd+Q → `close` → `gone`(kill 없음),
   stderr 0줄 — dbus session bus가 없어도 AccessKit이 조용하다.
2. Winc 0.3.798(`github.com/DEEIX-AI/Winc`, GPL-3.0-or-later — 0.2.0 전은 Apache-2.0): 공식 `Winc-0.3.798-linux-x64.deb`(11,422,796 B, sha256
   `c6a6d2e6e1fac682a907f16e91a567707456ed7965d967c2a866a4c3eeb5fb76` — 릴리스의 `SHA256SUMS`와 같다). maintainer 스크립트가 없다(control에 `control` 하나).
   `usr/bin/winc`(31 MB) · `usr/bin/winc-pty`(656 KB), 나머지는 `.desktop` · 아이콘 · nemo · kio · mime · `usr/share/doc/winc/{LICENSE,NOTICE}`.
   NEEDED는 `libc` · `libm` · `libpthread` · `libdl` · `libgcc_s.so.1`(winc), `libutil.so.1`(winc-pty), 최대 `GLIBC_2.28` — 다 initrd의 `/lib/x86_64-linux-gnu`에 있다.
   `Depends` 가운데 browser 묶음에 없는 것은 `libxkbcommon-x11-0`(X11 길 — 우리는 Wayland)뿐이고, Recommends `poppler-utils`(PDF 미리보기)도 없다.
3. Winc를 `winc-pty`와 같은 디렉터리에 두고 `winc ~/note.txt &`: `app_id=winc title=Winc`, 616 × 752, 첫 commit까지 5.1초(TCG, 타이핑 포함). 파일이 열린 채로 뜬다
   (시작 페이지 없음). 끝으로 가 새 줄 · `Hi TARS ` · 한글 `한`(preedit · commit 줄 1과 같음) · Ctrl+S → 상태 줄 `Saved note.txt`, 셸 `cat`에 `Hi TARS 한`.
   RSS 34.8 MB(뜬 직후) · 37.9 MB(편집 뒤). Cmd+Q → `close` → `gone`, 남은 프로세스 0, stderr 0줄. 셸은 띄우자마자 `fish: Job 1 … has ended`를 찍는다 —
   Winc는 셸의 job에서 떨어져 계속 돈다(추정: 단일 인스턴스를 위한 detach). 탭 줄과 창 단추는 Winc가 그린다.
4. Plinth 0.0.10(`github.com/DEEIX-AI/plinth`): 공식 `Plinth-0.0.10-linux-x64.deb`(7,928,860 B, sha256
   `cf24b5b6cfe8da8aa33d3d536100642714df30edb718e76b3b4b0dc20779dc7a`, `SHA256SUMS`와 같다). maintainer 스크립트 없음. `usr/bin/plinth`(22 MB) 하나, NEEDED는
   `libgcc_s.so.1` · `libm` · `libc`, 최대 `GLIBC_2.39`(`Depends: libc6 (>= 2.39)`). TARS의 glibc는 2.41(manifest의 `libc6-dev`가 initrd와 같은 판이어야 한다).
   `plinth ~/note.md &`: `app_id=plinth title=note.md`, 5.4초, `# Title`이 제목 글꼴로 그려진다(WYSIWYG). 같은 편집 · 한글 · 저장이 셸 `cat`에 나오고 RSS 33.8 MB,
   Cmd+Q의 끝도 Winc와 같다. 셸 화면 덤프에서 `# Title`과 `first line` 사이의 빈 줄이 안 보였다 — (고침, CA-M1) 덤프가 빈 줄을 접은 것이다. 저장한 파일의
   sha256은 `# Title\n\nfirst line\n\nca12 한`과 같았다 — Plinth는 빈 줄을 지키고 새 문단 앞에 빈 줄을 하나 둔다.
5. Plinth의 출처: `NOTICE`는 "Winc(0.2.0 전)를 바탕으로 한 독립 파생작", 저작자 Loosand와 Plinth contributors, Apache-2.0. 공개 소스는 v0.0.8(`73b186d`)에서 멈췄고
   README가 "v0.1.0부터 비공개 저장소"라 적는다. 태그 `v0.0.10`은 소스가 아니라 `release-stub` 커밋(2026-12-14)을 가리킨다 — 우리가 싣는 판은 소스 없는 바이너리다.
   deb 안의 `LICENSE`는 Apache-2.0 전문이다.
6. 업데이트: 둘 다 소스의 `updates.rs` 머리 주석이 같다(Plinth는 v0.0.8 소스) — AppImage · Windows 설치본만 스스로 바꾸고, deb · rpm은 새 판을 찾으면 알리기만
   한다(`Delivery::Download`). 읽기 전용 `/usr`와 부딪히지 않는다. 확인은 하루 한 번 appcast를 curl · wget으로 — 망이 없으면 조용하다(위 stderr 0줄).

재지 못한 것: Winc의 내장 터미널(`winc-pty`) · Git · LSP · SSH 원격, Plinth의 미리보기(LaTeX · Mermaid · PDF), 마우스 조작, `display_scale=2`, 창 둘, 클립보드,
게이트 부하 아래의 시간, 실기.

## 결정

1. 정책: browser 묶음은 "GUI 앱 묶음"을 겸한다 — 브라우저를 쓰는 사람이 GUI 앱도 쓴다. editor 묶음(mitos · neovim · ttt)은 TUI로 남긴다. 새 GUI 앱은 먼저 browser
   묶음을 자리로 본다(`docs/decisions/project_gui_apps_in_browser.md`).
2. 싣는 것은 Winc 0.3.798과 Plinth 0.0.10, 둘 다 공식 `.deb`를 그대로 푼다(소스 빌드 안 함). Plinth는 0.0.10이 안정판의 최신이다 — beta 채널(`0.1.0-beta.*`)은 쓰지 않는다.
3. 출처는 manifest의 `[[tool]]` 둘, `kind = "upstream"`(url · sha256)에 새 hook `deb`. hook은 `.deb`의 `usr/bin/*`를 도구 디렉터리 `bin/`에 나란히 두고(deb와 같은
   배치 — `winc`가 곁의 `winc-pty`를 찾는다는 가정을 안 깬다), `usr/share/doc/<패키지>/`를 `share/doc/`로 옮긴다. `.desktop` · 아이콘 · 파일 관리자 메뉴 · mime은
   싣지 않는다(TARS에 그것을 읽는 것이 없다). maintainer 스크립트가 있는 `.deb`는 멈춘다 — 푸는 것만으로 설치가 끝나는 것만 받는다.
4. `/usr/local/bin`에 링크하는 것은 `winc` · `plinth` 둘이다(`exe=`). `winc-pty`는 사용자가 부르는 명령이 아니다.
5. 라이선스: Winc는 GPL-3.0이다 — `share/doc/`에 `LICENSE` · `NOTICE`를 싣고, 그 판의 소스 자리(태그 `v0.3.798`)를 manifest 주석과 묶음 안에 남긴다.
   Plinth는 Apache-2.0 바이너리이고 그 판의 소스는 공개되지 않았다(확인 5) — 재배포는 되지만 "고쳐 다시 빌드"는 못 한다는 것을 위험으로 적는다. 판을 올릴 때마다
   deb 안의 `LICENSE`를 다시 본다.
6. 게이트는 새 체인을 만들지 않고 browser 체인 뒤에 판정을 덧붙인다 — 같은 부팅 · 같은 묶음이고, 확인 3 · 4의 장면이 그대로 판정이 된다(창 · 한글 · 저장한 파일의
   바이트 · Cmd+Q 뒤 남은 프로세스 0).
7. 판 올리기는 TARS 버전을 낼 때 한 단계로 한다(manifest 결정 3과 같다). 두 앱은 주 단위로 판이 나오니 매번 따라가지 않는다.
8. (CA-M2, 사용자 2026-12-31 — "add coding font for code editors like winc. my favorite is …/monoplex/releases/tag/NF3.4") 코딩 글꼴은 Monoplex Nerd NF3.4
   (IBM Plex Mono + IBM Plex Sans KR + Nerd Fonts, OFL 1.1)를 browser 묶음에 싣는다. 판은 둘 다 — Monoplex Nerd(영문 : 한글 1 : 2)와 Monoplex Wide Nerd(3 : 5),
   각각 Regular · Bold(사용자가 고름: "둘 다, 기본은 Nerd").
9. 출처는 manifest의 `[[tool]]` 둘(`monoplex`, `monoplex-wide`는 `into = "monoplex"`), 릴리스 zip을 새 hook `font`가 푼다 — TTF를 `/usr/local/lib/monoplex-3.4/share/fonts/`에
   두고 파일마다 `/usr/local/share/fonts/`에 링크한다(fontconfig의 기본 자리). `build.sh`는 hook 줄의 "링크 0개"를 허락한다(글꼴에는 실행 파일이 없다).
10. 기본 고정폭: fontconfig의 `monospace` 첫 자리를 Monoplex Nerd로 — `devlayer/files/browser/etc/fonts/conf.d/52-tars-monoplex.conf`. winc는 설정 없이 fontconfig의
    `monospace`를 고르므로(확인한 것: 실행 파일의 `cpui-render` fontconfig 길과 `editor.font` 키) 설정 파일을 깔지 않는다. Wide는 winc 설정의 `editor.font`로 고른다.
11. 라이선스 글: zip에 없어 `devlayer/files/browser/usr/local/lib/monoplex-3.4/share/doc/LICENSE.md`(저장소 태그 `NF3.4` = `74663af`의 것)를 싣는다.

## Milestone

| milestone | 서는 것 | 끝나는 조건 |
|---|---|---|
| CA-M0 | 재기만 한다(끝) | 이 문서의 확인 절 |
| CA-M1 | hook `deb` · manifest 두 줄(browser 묶음) · browser 체인의 판정 · 안내(`tars-help desk`) | browser 체인에서 두 앱의 창 · 한글 · 저장 바이트 · 끝 |
| CA-M2 | hook `font` · manifest 두 줄 · fontconfig 조각 · 라이선스 글 · browser 체인 판정 14 · 안내 | 게스트의 `fc-match monospace`가 Monoplex Nerd, `fc-list`에 넷 |

## 위험

1. Plinth는 소스 없는 바이너리다(확인 5). 보안 문제나 TARS에서만 나는 버그를 우리가 고칠 길이 없다 — 그때는 판을 올리거나 뺀다.
2. 둘 다 0.x이고 판이 매일 나온다(Winc는 0.3.539 → 0.3.798이 나흘). 판을 올릴 때 바뀌는 것을 체인이 처음 본다.
3. Plinth의 `GLIBC_2.39` — initrd의 glibc를 2.39 아래로 내리는 일은 없겠지만, 그때 먼저 깨지는 것이 Plinth다. verify는 soname만 보고 기호 판은 안 본다.
4. 새 hook 파일이 `devlayer/build.sh`의 굽기 해시에 들어가 모든 묶음을 한 번 다시 굽는다(거두기는 아님).
5. browser 묶음은 기본 판 ISO 밖(web 판)이다 — 기본 판을 받은 사람에게 두 앱은 없다(CR-M1 plan 확정 5와 같다).
6. (CA-M2) Monoplex 저장소는 NF3.4를 마지막으로 패치를 멈췄다(다음은 `soomtong/PlemolKR`). 글꼴의 문제는 판을 바꿔서만 고친다. 글꼴 넷이 묶음을 약 41 MB(압축 전) 키운다.
