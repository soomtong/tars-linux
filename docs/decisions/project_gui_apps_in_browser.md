---
name: project_gui_apps_in_browser
description: browser 묶음은 GUI 앱 묶음을 겸한다 — 브라우저를 쓰는 사람이 GUI 앱도 쓴다. editor 묶음은 TUI로 남긴다. 첫 GUI 앱은 CPUI 계열의 Winc · Plinth, 공식 .deb를 그대로 푼다(CA, 2026-12-18 사용자 결정)
metadata:
  type: project
---

사용자 결정(2026-12-18): "브라우저를 쓰는 사람이 GUI 앱도 쓴다 이 정책입니다. 기존 에디터 그룹은 TUI 기반으로 남겨두겠습니다" ·
"소스 빌드보다 deb 설치가 좋습니다" · "winc와 함께 plinth도 설치하자".

Why: browser 묶음에는 Wayland 클라이언트가 dlopen하는 라이브러리(`libwayland-client0` · `libxkbcommon0` · `libfontconfig1` · 글꼴)가 이미 있다. 그 위에 얹는
GUI 앱은 실행 파일만 더하면 된다. editor 묶음(mitos · neovim · ttt)은 그 라이브러리가 없는 TUI 자리로 둔다.

How to apply:
- 새 GUI 앱은 먼저 browser 묶음을 자리로 본다. editor 묶음에 GUI를 넣지 않는다.
- 배포본이 있으면 소스 빌드보다 공식 바이너리(.deb)를 manifest의 upstream 줄 + hook `deb`로 받는다. maintainer 스크립트가 있는 .deb는 받지 않는다.
- browser 묶음은 web 판 ISO에만 들어간다([[project_chromium]]의 배포 결정) — 기본 판을 받은 사람에게 GUI 앱은 없다.
- 코딩 글꼴(CA-M2, 사용자 2026-12-31 — "my favorite is …/monoplex/releases/tag/NF3.4", "둘 다, 기본은 Nerd"): Monoplex Nerd · Monoplex Wide Nerd를
  browser 묶음에 hook `font`로 싣고 fontconfig `monospace`의 첫 자리를 Monoplex Nerd로(`devlayer/files/browser/etc/fonts/conf.d/52-tars-monoplex.conf`).
  GUI 앱의 글꼴은 앱 설정 파일을 깔지 말고 fontconfig에서 정한다 — winc · plinth(cpui-render)와 Chromium이 같은 답을 쓴다. 앱이 그 답을 쓰는지는
  `fc-match`가 아니라 앱의 `/proc/<pid>/maps`로 본다(browser 체인 판정 12 · 13). OFL 글꼴은 라이선스 글을 함께 싣는다(zip에 없으면 files/에).

design `docs/specs/2026-12-18-tars-cpui-apps-design.md`(CA), plan `docs/plans/2026-12-18-tars-cpui-apps-ca-m1.md` · `…-ca-m2.md`.

관련: [[project_chromium]] · [[project_dev_layer]] · [[project_wayland_server]]
