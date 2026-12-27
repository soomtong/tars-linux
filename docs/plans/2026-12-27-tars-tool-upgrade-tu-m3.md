# TU-M3 — 도구 패치 열아홉

Goal: 메이저 · 0.x 마이너가 오르지 않는 판만 올린다. 사용자 "go ahead with the small patch bumps, include kernel. whole rebuild is
ok"(2026-12-27). 같은 회차에 커널 6.18.71(KU-M3)과 cyber 0.5.17을 올리고 루트 게이트 한 번으로 본다.

## 고른 것과 고르지 않은 것

2026-12-27, manifest의 GitHub 출처 줄을 `gh release view`로, go · node · rust · zig를 각자의 목록(go.dev JSON, nodejs.org
`index.json`, `channel-rust-stable.toml`, ziglang `index.json`)으로 대조했다.

| 묶음 | 도구 |
| --- | --- |
| base | cmake 4.5.1 → 4.5.2 |
| lang-native | go 1.27.4 → 1.27.5 · rust · rust-src 1.100.1 → 1.101.0 |
| lang-script | node 26.14.0 → 26.15.1 · luau 0.749 → 0.751 (cyber 0.5.13 → 0.5.17은 따로 commit) |
| lang-jvm | clojure 1.12.8.1686 → 1.12.8.1691(+ clojure-m2의 version) |
| util | ast-grep 0.51.4 · fastfetch 2.73.1 · leaf 1.29.4 · starship 1.28.1 · tree-sitter 0.27.3 · fzf 0.77.0 · dua-cli 3.2.0 · hugo 0.173.1 · miller 6.25.0 · lazygit 0.69.0 · cci 0.9.2 · glc 0.21.2 |

고르지 않은 것(노트를 읽고 하나씩 정한다): neovim 0.13.0 · bun 1.5.0 · uv 0.14.0 · wasmtime 52 · ttt 2.0 · winc 0.3.1030 · plinth 0.1.2.
태그로 판을 알 수 없어 보지 못한 것: python(build-standalone 날짜 태그) · ruby · ffmpeg · ctags(nightly). erlang-man은 GitHub의
Latest가 OTP 28 유지 판이라 새 판이 아니다. freedoom의 manifest `0.1.0`은 어긋난 것이 아니다 — `into = "tars-doom"`
줄의 version은 들어갈 자리의 판이고(`build.sh`의 `${into}-${version}`), 실제 판은 url의 v0.13.0으로 upstream Latest와 같다.
대조할 때 `into` 줄은 url의 판을 본다.

## 확인

1. sha256. 열아홉 모두 받은 파일의 sha256이 upstream이 내놓은 값과 같다 — GitHub asset digest, go.dev JSON의 `sha256`, node
   `SHASUMS256.txt`, rust `.sha256`과 channel의 `xz_hash`(둘 다). rust의 dist 날짜는 커밋 날짜(12-22)가 아니라 channel의
   `date = "2026-12-24"`다.
2. `exe =`의 경로가 새 아카이브에 다 있다. clojure의 `bin/clojure` · `bin/clj`는 hook이 놓는 자리다 — 아카이브 파일 목록이 판 글자를
   빼면 1686과 같고, `deps.edn` · `tools.edn`이 바이트로 같아 root deps(`org.clojure/clojure 1.12.8`)가 그대로다. 그래서
   `devlayer/maven/clojure-m2.lock`과 그 sha256은 그대로이고 `clojure-m2`의 version만 맞춘다(manifest 주석: 판이 같아야 그
   자리에 놓인다).
3. ISA(결정 11, 막지 않고 센다). ISA note에 v2 · v3가 붙은 것은 없다(fastfetch · luau는 `x86-64-baseline`). `%ymm` · `mulx`는 Go
   런타임의 분기(go · hugo · lazygit 셋이 `3523 / 496 / 0 / 205`로 같다)와 같은 꼴이고, glc · leaf · dua는 옛 판과 수가 같다.
4. 판 글자가 박힌 자리. `devtools/check.sh`의 go · node · cci · glc 판정 여덟 줄, `docs/help/devtools.md`의 rust 문서 경로
   (`/usr/local/lib/rust-1.101.0/…`, 새 tarball에도 `rust-docs/share/doc/rust/html/std/index.html`이 있다).
5. 판 글자가 박힌 디렉터리 — 4의 검색은 파일 내용만 봐서 놓쳤고 게이트 1회차의 `dev-layers`가 잡았다: `devlayer/files/lang-script/usr/
   local/lib/node-26.14.0 has no tool at … (manifest version changed? rename the directory)`. npm 내장 `npmrc` 하나라 `git mv`로
   `node-26.15.1`로 옮겼다. 판을 올릴 때는 `fd -t d . devlayer/files`로 디렉터리 이름도 본다.

## Task

1. manifest 스무 블록의 version · url · sha256(clojure-m2는 version만), 위 4의 자리. `make quick`.
2. 루트 게이트(KU-M3와 함께).
3. 닫기: design의 Milestone 줄, `HANDOFF.md`.

## 결과

2026-12-27. 루트 게이트 34/37(KU-M3 결과 2 — 빨간 셋은 이 변경과 닿지 않는다), 셋의 단독 재실행 PASS. devtools 단독 회차의 판정 줄:
rustc 4,870ms · cargo 1,556ms, `go run` 115,872ms(첫 빌드가 캐시를 채운다 — 게이트 회차는 86,756ms) · `go build` 2,058ms, luau 404ms,
cyber 0.5.17 499ms, node 1,357ms · npm 2,084ms, clojure가 시드한 `~/.m2`로 망 없이 38,938ms, cci · glc · mlr · ast-grep이 돈다.
janet · duckdb는 결정 11의 SandyBridge 답 그대로다.

## 뒤에 붙인 것 — neovim 0.13.0

같은 날 사용자 "check the neovim 0.13 release notes" → "upgrade nvim 0.13". `runtime/doc/news.txt`의 BREAKING 중 우리에게 닿는 것은
없다. 덧붙이는 설정(`init.lua`)이 없고, 체인이 쓰는 `vim.treesitter.start` · `get_parser():parse()` · `vim.fn.setline` · `vim.cmd.write`는
그대로이며, 없어진 `nvim -ll` · `ctx*()` · `BufModifiedSet`이나 바뀐 `-es` · `gQ`는 저장소 어디에도 없다. 손에 닿는 변화(`Q`가 multicursor,
Ex mode는 `1q:`, `.` 반복, 디렉터리 버퍼, ruler가 오른쪽 아래 칸까지 씀)는 설정 없이 그대로 싣는다.

- sha256 `c5729f72…a805a0`이 GitHub digest와 받은 파일 양쪽에서 같다. tarball 모양(`bin/nvim` · man1 · 번들 파서)이 그대로이고 `diff.so`가
  하나 늘었다. ELF는 옛 판과 같다 — `NEEDED` 넷, `GLIBC_2.34`, ISA note `x86-64-baseline`, `%ymm` · `shlx` · `mulx` 0.
- 판 글자: manifest 세 줄과 `devtools/check.sh`의 B3 판정(`NVIM v0.13.0`). 덧붙임 디렉터리는 없다(`fd -t d . devlayer/files`).
- `make quick` PASS, devtools 체인 단독 PASS(빌드 뒤 1089s) — `tp-m7-nvts=translation_unit` · `nvsaved=1` · `nvman` · `tp-b3-nvim=NVIM v0.13.0`,
  nvim 871ms.
