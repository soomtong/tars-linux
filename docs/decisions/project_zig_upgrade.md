---
name: project_zig_upgrade
description: "Zig 0.17 이상만 쓴다 — `**` 배열 반복 대신 @splat(사용자 2026-11-08). Zig 0.16 → 0.17 전환(ZU, 2026-10-03 ~ 10-24)에서 남은 것. ghostty를 따라가며 SHA로 고정한다 · 두 버전에서 다 컴파일되는 고침은 미리 한다 · 컨테이너 컴파일러가 거부하지 않는 문법은 다시 들어온다 · 0.17이 없앤 std 선언과 대체 · std 안에서 waitpid(*i32)와 W.*(u32)가 어긋난다 · zig fmt는 고침과 따로 commit · 지금 판은 0.17.1 + ghostty vt-1.1.0(GU-M1, 2026-12-11)"
metadata:
  node_type: memory
  type: project
---

ZU(2026-10-03 M0 · M1, 2026-10-24 M2)가 세웠다. design은
`docs/specs/2026-10-03-tars-zig-upgrade-design.md`, 깨진 자리의 표는
`docs/plans/2026-10-24-tars-zig-upgrade-zu-m2.md`.

## 전환은 ghostty를 따라가고, 기다리는 동안 미리 할 것만 한다

`terminal`이 ghostty를 Zig 패키지로 잡으므로 컨테이너의 Zig는 ghostty가 요구하는
major · minor와 정확히 같아야 한다(`requireZig`). 그래서 새 Zig가 나와도 ghostty
main의 `minimum_zig_version`이 바뀌는 날이 전환일이고, 태그를 기다리지 않고 전환
커밋 SHA로 고정한다(0.17은 PR #14519, `3d07ef9`, 릴리즈 뒤 19일). 그동안은 두
버전에서 다 컴파일되는 고침(`**` → `@splat`, `@cImport` → translate-c 패키지)만
미리 한다 — 전환일에 남는 일이 기계적 치환 47자리였다.

## 컨테이너 컴파일러가 거부하지 않는 문법은 다시 들어온다

M0가 `**` 25곳을 지웠지만 세 주 뒤 M2가 다섯을 다시 지웠다(WP · AU · BV ·
config_edit). `dupeZ` · `b.build_root` · `indexOfIgnoreCase`도 그 사이에 들어왔다.
호스트 0.17 `ast-check`는 사람이 돌려야 하는 검사라 막지 못했다. 막는 것은
컨테이너 컴파일러의 버전 자체다 — 그래서 전환을 미루면 미룬 만큼 다시 지운다.

2026-11-08 NS-M0에서 Claude가 새 파일(`terminal/src/sprite.zig`)에 `**`를 또 썼다 — 이제 컨테이너가
0.17이라 첫 컴파일에서 막혔다. 사용자 지시(2026-11-08): "우리는 zig 0.17 이상 버전을 사용함. `**`
배열 반복 연산자를 받지 않습니다. @splat 사용할 것." 새 Zig 코드를 쓸 때 옛 판의 관용구(`**`,
아래 표의 이름들)를 처음부터 쓰지 않는다.

## 0.17이 없앤 것과 대체 (우리 코드에서 만난 것만)

| 없어진 것 | 대체 |
|---|---|
| `[_]u8{0} ** n` (배열 반복 연산자 `**`) | `var a: [n]u8 = @splat(0);` — 형을 적는 자리에 길이를 둔다. 컴파일러는 `binary operator '*' has whitespace on one side`라고 말해 원인이 안 보인다 |
| `Allocator.dupeZ(T, s)` | `dupeSentinel(T, s, 0)` — sentinel이 마지막 |
| `std.fmt.bufPrintZ(buf, fmt, args)` | `bufPrintSentinel(buf, fmt, args, 0)` |
| `std.ascii.indexOfIgnoreCase` | `findIgnoreCase` |
| `@typeInfo(T).@"struct".fields` (`f.name` · `f.type`) | `field_names` · `field_types` 두 슬라이스를 함께 돈다. 안 쓰는 capture는 오류 |
| `std.builtin.OptimizeMode`, `.ReleaseSafe` | `std.lang.Optimize`, `.safe`(옛 이름은 decl alias라 리터럴로 못 쓴다) |
| `b.build_root.handle` | `b.root.root_dir.handle` |
| `b.pathFromRoot(p)` | `b.pathResolve(&.{ b.root.toString(b.allocator) catch @panic("OOM"), p })` |
| `@"type"` 필드 이름 | `type` — 0.17이 식별자로 허용하고 `zig fmt`가 바꾼다 |

std 안의 어긋남 하나: `linux.waitpid` · `wait4`가 `*i32`를 받는데 `linux.W.*`는
`u32`를 받는다. 시스템 콜 자리에 `@ptrCast(&status)`를 두고 `var status: u32`와
`W.*` 줄은 안 바꿨다(M2-B).

## ghostty 0.16 → 0.17 사이에 우리에게 보인 API 변화

`effects.write_pty` 콜백의 인자가 `[:0]const u8`에서 `[]const u8`로. kitty
`Placement.Location`에 `relative`(P=/Q= 부모 상대 placement)가 늘어 switch가
전부를 다루지 못했다 — `.virtual, .relative => continue`로 두고 상대 placement를
그리는 것은 비목표다. 1,312 커밋(src/terminal 328) 가운데 컴파일을 깨는 것은 이 둘뿐이었다.

## zig fmt는 고침과 따로 commit한다

0.17 `zig fmt`는 438줄 · 30파일을 바꾸고 그중 84줄이 `@intFromEnum` → `@backingInt`
자동 치환이다. 고침 commit과 섞이면 diff를 못 읽는다. 이 저장소에 fmt 게이트는
없었고(M0 실측 2) ZU는 만들지 않았다 — GH-M0(2026-10-30)부터 `quick_check.sh`가
`fmt --check` · `ast-check`를 호스트(`make quick`)와 CI에서 본다([[project_github_actions]]).

## 다음에 올릴 때 고칠 자리

Dockerfile의 `ENV ZIG_VERSION`이 정본이고 `quick_check.sh` · `checks.yml`이 그 줄을 읽는다.
해시는 버전마다 다르므로 `checks.yml`의 `ZIG_SHA256`(x86_64-linux tarball, ziglang.org
`index.json`의 `shasum`)과 Dockerfile의 `ARG ZIG_SHA256`(같은 파일의 aarch64-linux 행, VS-M0)을
함께 고친다. 어긋나면 host job 또는 `docker build`가 `sha256sum -c`에서 빨개진다 —
우리 코드가 아닌 빨강이다. Dockerfile이 바뀌면 `main`의 다음 CI가 새 해시 태그로 이미지를
구워 ghcr.io에 올린다(GI-M0). 로컬은 자동으로 따라가지 않는다 — `docker rmi tars-devcontainer
&& make container`로 그 이미지를 받는다.

## 0.17.1 · ghostty vt-1.0.0 (GV-M0, 2026-11-10)

이때 판은 컨테이너 · CI Zig 0.17.1, ghostty 태그 `vt-1.0.0`(`0fa3d57`, libghostty-vt 1.0.0)이다. patch 판 Zig는
우리 코드를 깨지 않았다. ghostty 381커밋 가운데 깨진 것은 `vt.zig`의 `@fieldParentPtr("term", …)` 하나 — `Terminal`의
정렬이 커져 "increases pointer alignment"가 났고 `@alignCast`로 감쌌다(ghostty도 같은 꼴). 태그가 있어도 SHA로 받는다.
같이 본 것: 0.17 `zig fmt`의 열 맞춤은 주석 사이에 홀로 선 배열 원소를 앞줄 격자에 맞춰 이상하게 들여쓴다 — 손으로
맞추면 fmt가 다시 밀어내므로, 그런 배열은 주석을 위로 모으고 원소를 격자 줄에 넣는다(CO-M1이 그렇게 CI를 빨갛게 했다).
호스트 0.17.1로 사본을 빌드해 깨진 자리를 미리 다 찾는 방법(아래 절)이 이번에도 그대로 통했다.

## ghostty vt-1.0.1 (GU-M0, 2026-11-12)

그때 판은 ghostty 태그 `vt-1.0.1`(`108cacb`)이었다. Zig는 그대로 0.17.1. 우리 코드는 한 줄도 안 바뀌었다 — `GHOSTTY_SHA` · `GHOSTTY_SHA256`
두 줄과 주석. 1.0.1이 더한 glibc mem 함수 돌리기는 Zig 모듈로는 안 온다 — [[project_ghostty_glibc_mem]].

## ghostty vt-1.1.0 (GU-M1, 2026-12-11)

지금 판은 ghostty 태그 `vt-1.1.0`(annotated, 커밋 `58deb5f`)이다. Zig는 그대로 0.17.1(`minimum_zig_version` 0.17.0 그대로). 우리 코드는
또 한 줄도 안 바뀌었다 — 경계 `terminal/src/vt.zig`가 쓰는 `pub` 선언은 더하기뿐이었다. 새로 안 것: annotated 태그는
`git/ref/tags/<t>`가 태그 객체를 주므로 `git/tags/<객체>`로 한 번 더 풀어야 커밋 SHA가 나온다. GitHub compare API는 파일이 많으면
뒤쪽 파일의 줄 수를 0으로 준다 — 줄 수는 tarball을 풀어 `diff`로 센다. 저장소를 건드리기 전에 scratchpad 사본(`terminal` + `shared`,
`ghostty-src`만 새 판)으로 `zig build test`와 게스트 `zig build`를 돌려 보면 판단이 끝난다.

## 호스트 0.17로 미리 잴 수 있는 것과 없는 것

macOS 호스트의 0.17로 `terminal` · `init` 사본의 게스트 빌드(`x86_64-linux`)를
돌리면 컴파일러가 거부하는 것은 전부 보인다 — 컨테이너 이미지를 굽기 전에 고침
표가 완성됐다. 못 보는 것은 `linux/input.h`를 번역하는 프로그램(macOS에 헤더가
없다)과 Linux 시스템 콜을 직접 부르는 검사의 실행(`logline_test`는 `linux.read`가
쓰레기를 돌려줘 ABRT, init 검사는 멈춘다 — 0.17 문제가 아니다). 사본은 `/tmp`에
두고 저장소는 건드리지 않는다.
