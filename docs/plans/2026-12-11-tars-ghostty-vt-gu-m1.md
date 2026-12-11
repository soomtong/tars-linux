# GU-M1 — ghostty vt-1.1.0

Date: 2026-12-11
Design: `docs/specs/2026-11-12-tars-ghostty-vt-1-0-1-design.md`(GU — 같은 길을 한 판 더)
Status: 끝났다(2026-12-11).

계기: 사용자(2026-12-11): "libghostty-vt 1.1 릴리스 되었다고 합니다 … 업그레이드 필요한지 어떻게 진행해야 될지 확인" → 조사 뒤
"vt-1.1.0으로 진행해 주세요".

## 착수 전에 확정한 것

2026-12-11, HEAD `5695e40`. 사본은 scratchpad(`gv110/`)에서 만들었고 저장소는 건드리지 않았다.

1. 판. upstream 태그 `vt-1.0.2`(`573c4a2`, 11-24) · `vt-1.1.0`(annotated, 객체 `62d5ea8` → 커밋 `58deb5fb92503433c9da25047f9e7932b0ef1a2c`,
   12-10, "libghostty-vt 1.1.0"). GitHub release 항목은 없다(태그만). 1.0.1에서 커밋 346개. `build.zig`의 `lib_version`
   `1.0.1-dev` → `1.1.0-dev`. `build.zig.zon`의 `minimum_zig_version`은 둘 다 `0.17.0` — 컨테이너 · CI의 Zig 0.17.1 그대로.
2. tarball. `https://github.com/ghostty-org/ghostty/archive/58deb5f….tar.gz` 40,413,202 B, 두 번 받아 sha256 같다 —
   `586c5b87bff4e93322cb84e98f4144cd8c2832ced068234d7e032a53b3499cad`. 태그를 얕게 fetch한 `FETCH_HEAD^{commit}`이 `58deb5f`이고 그
   `git archive`와 푼 tarball이 `diff -rq` 0(컨테이너 안에서 비교).
3. 우리 코드. ghostty를 부르는 자리는 `terminal/src/vt.zig`(그리고 `png.zig`의 `sys`)다. 쓰는 심볼 — `Terminal` · `TerminalStream`
   (handler의 `effects.write_pty` · `title_report`) · `Stream` · `Screen` · `Pin` · `Selection` · `RenderState` · `search.Screen` ·
   `highlight.Flattened` · `PageList.List.Node` · `Coordinate` · `color.RGB` · `input.encodeMouse` · `sys.decode_png`. 우리가 닿는 파일의
   `pub` 선언 diff는 더하기뿐이다(`dnd` · `Terminal.modifyOtherKeysReport` · `PtyWriter` · `Cell.isBlank` 등). 바뀐 것은
   `stream.zig`의 `DeviceStatus.C`(`u16` → `extern struct`) 하나이고 C ABI 쪽이라 우리와 상관없다.
4. 컴파일과 테스트. 사본에서 컨테이너 terminal `zig build test --summary all`이 `97/97 steps succeeded`(지금 저장소의 1.0.1도 97/97 —
   GU-M0 뒤 89 → 97은 그 사이 우리 테스트가 는 것). 우리 코드 변경 0.
5. 게스트 바이너리. 사본의 `zig build`가 x86_64 `terminal`을 만든다 — dynamically linked, `NEEDED` 일곱(`libwayland-server` · `libm` ·
   `libc` · `ld-linux-x86-64` · `libpthread` · `librt` · `libutil`) 그대로, 크기 17,544,480 → 17,629,952 B(+85,472).
6. 얻는 것(터미널 코어의 커밋 제목에서). resize · reflow의 크래시와 무한 루프 수정, 큰 bitmap 할당의 범위 밖 읽기, kitty graphics
   저장 한도를 청크 도중에도, IL/DL의 soft wrap, 프롬프트 표시의 행 이동, 캐리지 리턴의 pin 찾기 생략.
7. 동작이 바뀌는 자리 둘.
   - `SelectionGesture`의 줄 선택이 공백까지 통째로(`whitespace = null`). 우리는 `SelectionGesture`를 안 쓰고
     `Screen.selectLine(.{ .pin = … })`를 기본값으로 부른다(`vt.zig`) — 기본값(공백 자르기)은 그대로라 pointer 체인의 트리플 클릭
     판정(`len=19 text=mc-one mc-two:three`)은 안 바뀐다고 본다.
   - `eraseDisplay(.complete)`가 명령이 도는 동안에는 화면을 scrollback으로 밀지 않는다. OSC 133 프롬프트를 본 primary 화면에서만이다.
     render · cursor 체인이 `printf '\033[H\033[2J'`를 친다 — 판정이 scrollback을 세는 자리가 있으면 바뀔 수 있다. 게이트가 본다.

## Task 1 — ghostty vt-1.1.0 (lead가 직접)

- `terminal/vendor_libghostty_vt.sh`: 주석 `# 태그 vt-1.1.0(libghostty-vt 1.1.0, GU-M1). …`, `GHOSTTY_SHA`, `GHOSTTY_SHA256`(확정 2).
  세 줄 바뀌고 지우는 줄도 세 줄 — `git diff`로 본다.
- `terminal/ghostty-src`를 지우기 전에 `lib_version`이 `1.0.1-dev`인지, `make terminal`로 다시 받은 뒤 `1.1.0-dev`인지 본다. 스크립트의
  `sha256sum -c` OK.

## Task 2 — 검사

1. 컨테이너 terminal `zig build test` 97/97.
2. `make quick`.
3. 게스트 `terminal`의 모양(`file` · `NEEDED` 일곱)과 크기가 확정 5와 같은지.

## Task 3 — 루트 게이트

`make gate`(37체인). KU-M2 회차가 40분 49초였다 — 약 40분. 빨간 체인이 나오면 확정 7의 두 자리부터(render · cursor · pointer).

## Task 4 — 닫기

- 이 plan의 결과 절, design `Status:`.
- `docs/guides/completed.md` 한 행, 기억 `project_zig_upgrade`(판 줄)와 `reference_ghostty_source`(`vt-1.0.1`(`108cacb`) → `vt-1.1.0`
  (`58deb5f`)), `MEMORY.md`의 해당 줄.
- 사용자가 치는 것은 안 바뀐다 — `docs/help/*.md` 그대로. 소개 페이지는 다음 판(0.3.2)을 낼 때.
- `HANDOFF.md`.

## 하지 않는 것

1. 1.1.0이 새로 연 API(drag and drop · modifyOtherKeys 보고 · `PtyWriter`)를 쓰는 일. 판만 올린다.
2. glibc mem 돌리기(기억 `project_ghostty_glibc_mem`) — 그대로 꺼 둔다.

## 결과

2026-12-11. plan과 다른 자리는 없다.

1. Task 1. `vendor_libghostty_vt.sh` +3 −3(주석 · SHA · sha256). `ghostty-src`를 지우고 `make terminal` 2분 6초 — `sha256sum -c` OK,
   `lib_version` `1.0.1-dev` → `1.1.0-dev`.
2. Task 2. 컨테이너 terminal `zig build test` 97/97 단계, 게스트 `terminal` x86-64 dynamically linked · `NEEDED` 일곱 · 17,629,952 B
   (확정 5와 같다), `make quick` PASS.
3. Task 3. 루트 게이트 37/37 첫 판, 40분 2초. 로그 `out/gate-logs/20261211-050558/`, verify 합계 24,806줄.
   - 확정 7의 둘: pointer 체인의 트리플 클릭이 그대로 `clip> len=19 text=mc-one mc-two:three`(Shift 트리플 클릭도). render · cursor
     체인은 판정 글자를 안 바꾸고 통과 — scrollback을 세는 판정이 그 자리에 없었다.
   - `Kernel panic` · `] BUG:` · `Oops` · Zig `panic:` 0. `Call Trace` 하나 — devtools 부팅 1의 설치 복사 중
     `kworker … page allocation failure: order:0, mode:0x820(GFP_ATOMIC)`, 경로 `ext4_writepages → … → nvme_prep_rq → dma_pool_alloc`.
     page cache가 2GiB 게스트의 DMA32를 `min` 아래(free 1,628kB < min 9,516kB)로 밀었을 때다. blk-mq는 자원 부족을 되돌려 다시 보내고
     체인은 통과했다. terminal · ghostty가 없는 경로라 GU-M1과 상관없다. 6.18.67로 돈 게이트 둘 가운데 처음이고 6.18.60 회차에는 기록이
     없다 — carryover KU 절에 관측으로 남겼다.
4. 실기용 full을 6.18.67 + vt-1.1.0으로 다시 지었다(HANDOFF).

