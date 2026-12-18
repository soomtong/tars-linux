# 서브프로젝트를 넘어 유효한 실측 — 다시 조사하지 말 것

`docs/guides/lessons.md`(허브)에서 2026-10-26에 떼어 냈다(LS-M0). 규칙 — 줄 번호를 적지 않는다, 낡은 항목은 고치거나
지운다, 서브프로젝트 하나에만 해당하는 것은 그 design에 — 은 허브의 것을 따른다.
번호는 옮기기 전과 같다. 다른 문서의 `lessons N` · `lessons 실측 N`은 이 파일의 N번이다.


1. `Action`이나 `Keys`나 `Copy`를 건드리면 `zig build`도 함께 돌린다.
Zig가 참조되지 않는 함수를 분석하지 않아서, `readKeys`가 쓰는 `State.scrolls`
필드가 통째로 사라진 것을 `zig build test`가 두 번 놓쳤다. `input_test`는
`handleKey`만 부른다. CS-M0은 그 셋을 하나도 안 건드렸지만 `zig build && zig
build test`를 매번 함께 돌렸고, Task 4(`main.zig`만 고침)에서 그것이 유일한
안전장치였다.

2. 키의 의미를 바꾸는 것은 enum을 넓히는 것과 다른 축이다. `Copy`에
variant를 더하는 것 자체는 `input_test`를 안 깨뜨리는데, 키의 뜻이 바뀌면
그것을 보던 검사가 깨진다. 두 축을 따로 센다.

3. 그 축을 막는 것은 "모드 밖 대조군" 검사다. `input_test`의 검사 14가
`w`·`b`, 검사 21이 `/`·`?`, 검사 22가 `n`을 모드 밖에서 보아 여전히 바이트로
나가는 것을 확인한다.

4. `sendkey`를 0.05초 간격으로 80번 보내도 하나도 안 떨어진다.

5. `sendkey meta_l-shift-c`가 세 키 조합을 게스트까지 옮긴다.

6. `sendkey`의 키 이름은 전부 소문자다. `sendkey F`는 없는 이름이라 QEMU가
조용히 버린다. 대문자를 치려면 `shift-f`처럼 앞에 붙인다. 공백은 `space`가
아니라 `spc`다 — SD-M0이 `space`로 한 회차를 버렸고, 증상은 에러가 아니라
글자가 붙어서 나오는 것이다(`echo sdscreen…`이 `echosdscreen…`이 됐다).
`:`도 `colon`이 아니라 `shift-semicolon`이다(PD).

7. copy 커서는 셸 커서 자리에서 시작하고, 셸 커서가 화면 밖이면 `{0, 0}`이다
(`copyEnter`). 뷰포트가 바닥이면 셸 커서가 맨 아랫줄이라
`row=46`(화면은 47줄)이 된다. "언제나 맨 아랫줄"이라고 적어 두었던 것이
2026-08-30에 틀린 것으로 드러났다 — 검색으로 뷰포트를 올려 둔 채 모드를
나갔다 들어오면 `row=0`이고, 그 자리가 하필 직전 매치라서 `/`가 그것을
건너뛴다. 검사 15의 102줄이 여기서 나왔다.

8. `copyMove`의 좌우는 줄을 넘나들지 않고 x를 0과 `cols-1`에서 멈춘다.

9. 게이트에서 col을 세려면 대상 줄을 새로 만든다. 화면에 이미 있는 줄들은
프롬프트가 섞여 있어 셀 수 없다.

10. 게이트에서 검색 이동을 볼 때는 `scroll> offset`을 더해 절대 행으로 센다.
`copy> row=`은 뷰포트 안의 행인데 `copyPlace`가 매치를 뷰포트 맨 위로
올리므로 검색에서는 늘 0이다.

11. 스크롤백 한도는 값 둘을 함께 줘야 걸린다. `bytes = null`을 함께 준다.

12. "바닥에 있다"는 `offset == total - len`이다.

13. `RenderState`에서 격자 크기를 읽으면 조용히 no-op이 된다. 새 화면으로
검사를 쓸 때는 `cells()`를 한 번 부르고 시작한다. CS-M0의 `findSpans`도 격자를
`pages`에서 읽는다.

14. 가지치기는 tracked pin을 무효로 만들지 않는다 — 살아 있는 이웃 페이지의
왼쪽 위로 옮긴다. 그래서 증상은 "조용히 엉뚱한 자리를 복사한다"이고,
`selection == null`로는 감지할 수 없다.

15. "빌드가 최신인가"를 mtime으로 판정하려는 시도는 두 번 다 실패했다.
처방은 둘 다 내용을 보는 것이다 — 입력의 sha256을 산출물 옆에 적는다.

16. 게이트 시간의 8할은 빌드였다. 부팅은 2%가 안 됐다(GL 전의 값이다 —
`type_keys`의 `sleep 0.3` 11%는 GL-M2가 없앴다). 단계별 실측값은 `project_gate_latency`의 첫 절에 있다.

17. `gzip -9`는 값을 못 하는 압축 레벨이다. initrd는 `-6`으로 만든다.

18. `terminal`도 `init`도 `ReleaseSafe`다(GL-M3). glibc fortify가 `@cImport`를 깨뜨리는
것은 맞지만 `@cDefine("_FORTIFY_SOURCE", "0")`으로 끄면 되고, 끌 자리는 한
곳이 아니라 glibc 헤더를 읽는 블록 전부다(`drm.zig` · `main.zig` · `pty.zig`).
자세한 것은 `project_zig_c_uapi_rule`에 있다.

19. 프레임버퍼 쓰기는 픽셀 수에 정비례한다 (RC-M0). 91,520픽셀과
1,024,000픽셀이 8.11 대 8.27 ns/px다. 4MB 버퍼를 통째로 훑어도 366KB만
훑을 때와 픽셀당 비용이 같으므로, "큰 영역을 한 번에 쓰는 편이 유리하다"는
가정을 세우지 않는다. 그리고 한 프레임은 `fill` 18.0 · `glyph` 1.5 ·
`bg` 0.9 · `present` 0.8밀리초로 합쳐 21.3밀리초다(TCG 위의 값).
덧붙임(RS-M1, 2026-10-11) — 이 결론은 `volatile` 4바이트씩 쓰는 안에서만 참이었다. 행마다
`@memset`으로 바꾸자 그리기가 79% 줄었다 — 비싼 것은 픽셀 수가 아니라 쓰는 방식이었다
(`project_render_speed`). 지금 값은 96~98.

20. 디버그 allocator가 해제한 메모리를 `0xAA`로 채운다. 라이브러리가 준 값에
`0xAA`가 보이면 그것은 "초기화 안 됨"이 아니라 "이미 해제됨"이다. CS-M0이
이것으로 `matches()`의 수명을 찾아냈다.

21. 게스트 셸에 명령을 넣으려면 `-serial stdio`에 FIFO를 물린다 (CC-M0).
QEMU monitor의 `sendkey`는 PS/2 키보드로 가므로 시리얼 콘솔의 fish에는 닿지
않는다. FIFO는 `exec 4<>`(읽기·쓰기 겸용)로 열어야 안 막히고, `-monitor
none`을 함께 줘야 QEMU가 stdio를 두 번 쓰려다 죽지 않는다. 게스트 셸이
fish라 `(...)`가 command substitution이다 — 글로브를 괄호로 감싸면 첫 경로가
명령으로 실행된다.

22. 대화형 셸은 자기에게 온 SIGTERM을 무시한다 (SD-M0 실측 2). 보낸 뒤에도
살아서 다음 명령을 실행한다. 그래서 "나갈 때 무엇을 하나"를 SIGTERM으로 재면
아무 일도 안 나는 것을 재게 된다. 죽이면서 정리 동작을 보려면 SIGHUP을 쓰거나
그 셸의 PTY 주인을 죽인다 — PTY가 닫히면 커널이 안쪽 셸에게 SIGHUP을 보낸다.
이것이 TARS에서 화면 셸과 콘솔 셸의 운명을 가른다(`terminal`이 PTY 주인이고
콘솔 셸은 닫히지 않는 `/dev/console`을 잡는다).

23. 컨테이너에 zsh도 fish도 없다 (bash 5.2.37만 있다). 대화형 셸을 재려면
`apt-get install -y zsh fish`로 넣고(zsh 5.9 · fish 4.0.2, 게스트와 같은 Debian
trixie 스냅샷) PTY를 줘야 한다 — `script -qfc "zsh -i"`에 fifo를 물리고
`exec 4<>`로 연다. `zsh -c`로는 대화형 셸의 성질을 아예 못 잰다.

24. 히스토리를 증분으로 쓰는 zsh에서는 `grep` 명령줄이 실행 전에 파일에
써진다 (SD-M0 실측 11). 그래서 판정 패턴에 앵커를 붙인다 —
`grep -c '^echo target$'`가 1이고, 앵커를 빼면 자기 명령줄까지 세어 2가 된다.
음성 검사에서는 그 차이가 0과 1이라 검사가 조용히 죽는다.

25. `sendkey`가 `$(`와 `)`를 게스트까지 옮긴다 (SD-M2 실측 17).
`shift-4`($) · `shift-9`(`(`) · `shift-0`(`)`)이고, 게이트가 명령 치환을 칠 수
있다는 뜻이다. 판정 글자를 우리가 만들 때 쓴다.

26. `wait_for_screen`은 마지막 프레임이 아니라 로그 전체를 본다
(`gate_lib.sh`). 그래서 `0`이나 `1` 같은 한 글자는 판정 글자가 못 된다 —
앞선 어느 프레임에 걸릴 여지가 있다. SD-M2의 처방은 숫자를
`echo neg$(grep -cx …)`로 감싸 `neg0`을 만드는 것이고, 실패했을 때 화면에
`neg1`이 남는 것이 덤으로 진단이 된다.

27. 게스트에 `/dev/fd`가 있다 (BH-M2가 세웠다). devtmpfs는 그 링크를 안
만들고 우리는 udev를 안 쓰므로 원래 없었고, bash의 process
substitution(`< <(…)`)이 게스트에서만 실패했다. `main.zig`의 `linkDevFd()`가
`/proc`과 `/dev`가 붙은 뒤 만든다. 이 링크를 지우면 seed의 fzf 훅이 부팅할
때마다 한 줄을 찍는다 — `config/check.sh`의 1차 부팅이 그 로그를 본다.

그 링크를 지운 사본으로 재 보면(BB 실측 13) `power` 체인의 화면에도 그 줄이
찍히는데 그 체인은 통과한다. 그 체인의 대기가 `screen>.*bash-`(프롬프트)라
앞줄에 무엇이 있어도 만족되기 때문이다. 그래서 "게이트가 밟는다"와 "게이트가
판정한다"를 같은 것으로 읽으면 안 된다.

28. `script -qfc "<셸> -i"`는 `sh -c` 래퍼를 하나 끼운다 (BH 실측 10).
그래서 자식 pid로 찾은 것에 시그널을 보내면 셸이 아니라 래퍼가 받고, 래퍼가
죽으면 `script`도 끝나 PTY가 닫히므로 결과가 전부 "SIGHUP을 받았다"로
수렴한다. SD 실측 7의 "bash는 SIGHUP에서 안 쓴다"가 이것 때문에 틀렸다.
처방은 `exec`를 넣는 것(`script -qfc "exec bash -i"`)과
`/proc/<pid>/cmdline`을 함께 찍는 것이다.

29. 시그널을 보낸 세션의 파일은 정리보다 먼저 읽는다 (BH-M0). `kill -KILL`로
PTY 주인을 치우는 것 자체가 SIGHUP을 만들어서, 정리 뒤에 읽으면 모든 케이스가
ptyclose가 된다. 그 오류를 알려 주는 것은 SIGKILL 칸이다 — 핸들러가 없는
시그널이 정리 동작을 할 수는 없으므로, 그 칸에 값이 있으면 측정이 틀린 것이다.

30. 복사해 온 `.zig-cache`는 소스 변경을 가린다 (BH-M1 실측 11).
`cp -r init /tmp/w`로 옮긴 뒤 거기서 소스를 바꿔 가며 `zig build test`를
돌리면 옛 산출물이 다시 실행된다. 에러도 경고도 없고 `PASS` 한 줄이 정상
통과와 글자 그대로 같아서, 되돌림 검증에서는 결론이 정확히 거꾸로 뒤집힌다.
처방은 복사 직후 `rm -rf .zig-cache zig-out` 한 줄이다. 같은 자리에서 소스만
바꾸는 것은 zig가 정상으로 감지하므로 회차마다 지울 필요는 없다.

31. 비대화형 bash는 `PROMPT_COMMAND`를 아예 실행하지 않는다 (BH 실측 5).
`bash -c '<줄>'`로 재면 오타 난 프롬프트 훅도 stdout·stderr가 0바이트다.
대화형 세션을 띄워 화면 바이트를 재야 하고, 오타는 프롬프트가 그려질 때마다
찍힌다. zsh의 `setopt` 오타가 기동할 때 한 번인 것과 다르다.

32. bash의 `history -a`는 직전 명령까지만 쓴다 (BH 실측 4). zsh의
`INC_APPEND_HISTORY`는 명령을 읽자마자 써서 실행 중인 명령이 이미 파일에
있는데(실측 24), bash는 `PROMPT_COMMAND`에서 돌기 때문에 자기 줄이 아직 없다.
게이트에서 파일을 세는 자리의 기대값이 이 한 칸으로 달라진다.

33. 인자 하나인 `z`는 zoxide DB를 안 본다 (BB 실측 6). 그 인자가 현재
디렉터리 아래의 실제 디렉터리면 그냥 `cd`한다 — `/`에서 `z bin`은 `/bin`으로
가고, 게스트에는 `/usr/bin`(도구들)과 `/bin`(`sh` 링크 하나)이 서로 다른
실체로 있다. 판정에 쓸 질의는 인자를 둘로 만든다(`z usr bin` · `z terminfo x`).
증상이 "훅이 안 걸려도 검사가 초록"이라 조용하다.

34. `mkfs.ext2 -d`로 설정 디스크에 파일을 미리 담을 수 있다 (IP-M2가 열었고
`power/make_disk.sh`·`hangul/make_disk.sh`가 쓴다). `tars.conf` 한 줄을 담은
디렉터리를 주면 조사용 부팅이 하나로 끝난다 — `config` 체인처럼 "1차에서
고치고 2차에서 읽는" 두 부팅이 필요 없다. `config` 체인 자신은 여전히 빈
디스크로 시작해야 한다(1차의 seeding 경로가 그 전제다).

그리고 그 두 파일을 읽으면 "어느 체인이 어느 셸로 뜨는가"를 알 수 있다.
`power`가 bash이고 `hangul`이 기본값과 다른 자판을 심는다. BB가 착수 전에
`config` 체인만 보고 "게이트에 bash 부팅이 없다"고 적었다가 끝난 뒤에
정정했다 — 셸이나 설정으로 갈리는 일을 시작할 때는 `*/make_disk.sh`를 전부
먼저 읽는다.

35. `Kconfig`에 프롬프트가 없으면 눌러도 되돌아온다 (`project_kernel_config`).
`ACPI_EC`와 `PNP_DEBUG_MESSAGES`는 둘 다 프롬프트가 있어서 CC-M0이 누른 값이
`olddefconfig`를 견뎠다. 끈 항목에 `depends on`으로 딸린 것은 심볼째 없어져
`.config`에서 줄이 사라진다 — `ACPI_EC_DEBUGFS`가 그랬다.

36. fish는 SIGTERM에 죽는다 (SL 실측 3). "대화형 셸은 SIGTERM을 무시한다"가
셋 다에 해당하지 않는다 — zsh와 bash만 그렇다. SD-M0이 zsh로만 재서 생긴
일반화였고 `project_shutdown_signals`에 정정이 달려 있다. 게스트 기본값이
fish이므로 설정 디스크 없이 뜨는 부팅의 종료는 원래부터 138밀리초였다.

37. `GRACE_SECONDS = 3`은 상한이지 실제 대기가 아니다 (SL 실측 7).
`reapAll()`의 deadline이 `monotonicSeconds() + 3`인데 그 함수가 초 단위로
자르므로, 끝까지 가더라도 실제 대기가 2~3초 사이에서 흔들린다. 관측값이
타이핑 없는 회차 2495~2506, 타이핑 둘 있는 회차 2895~2898이었다. 종료
시각의 소수부가 유일한 변수다.

38. `debugfs -R "cat <파일>" <이미지>`로 설정 디스크를 부팅 없이 읽는다
(SL-M0 측정 6). 컨테이너에 e2fsprogs 1.47.2가 있어서
`/usr/sbin/debugfs`가 선다. `config` 체인처럼 "고치고 다시 부팅해서 읽는"
두 부팅이 필요 없다 — 끈 뒤에 호스트에서 바로 본다. `ls -l /`을 함께
찍어 두면 파일 이름이 틀렸을 때 바로 갈린다.

39. 게스트 셸에 `system_powerdown`으로 종료를 걸면 타이핑이 전혀 필요 없다
(SL-M0). ACPI 전원 버튼이라 셸을 안 거치므로, 셸 셋을 도는 측정에서 셸마다
다른 명령을 찾을 필요가 없다. `power` 체인이 `kill -TERM 1`을 타이핑하는
것과 갈리는 자리이고, 그 체인이 그렇게 하는 이유는 시그널 경로 자체를
판정하기 때문이다.

40. 도구의 무게는 `Installed-Size`가 아니라 `readelf -d`로 잰다 (NW 착수
조사). 패키지 의존과 바이너리 의존이 크게 다르다. `dhcpcd-base`는
`libssl3t64`(설치 8.1MB)를 요구하지만 `dhcpcd` 바이너리는 `libcrypto.so.3`와
`libc.so.6`만 부른다 — `libssl`은 `dlopen`으로 열리는 udev 플러그인 몫이라
`copy_lib_deps`가 안 따라온다. `iproute2`도 패키지가 3.7MB에 의존 열둘인데
`ip` 하나는 여섯만 부르고 그중 셋이 게스트에 이미 있다. 반대로 `curl`은
`libcurl.so.4`가 LDAP·RTMP·brotli까지 `DT_NEEDED`에 적어 두어서 안 쓰는
것이 전부 따라온다. 판정 명령은 위 "범용 명령"에 있다.

41. 컨테이너에 `nc`·`ncat`·`socat`·`python3`·`busybox`가 없다 (NW 착수 조사). KU-M0(2026-11-01)이 Dockerfile에 `netcat-openbsd`(`nc`) ·
`iproute2`(`ss`) · `mtools`를 넣었다 — 없던 것은 Dockerfile이 안 넣었기 때문이었다. 체인들은 여전히 아래의 perl · `/dev/tcp`를 쓴다(바꿀 까닭이 없다).
`ncat` · `socat` · `python3` · `busybox`는 여전히 없다.
bash의 `/dev/tcp`는 거는 것만 되고 듣지는 못한다. 들어야 하면 perl이다 — 45번,
그리고 FW-M0의 `echo.pl`이 `IO::Socket::INET`으로 TCP와 UDP를 함께 들었다. 게스트에서 컨테이너로 연결을 받아야 하면 QEMU의
`guestfwd`를 쓴다 —
`-netdev user,id=n0,guestfwd=tcp:10.0.2.100:8080-cmd:cat <파일>`이면 게스트가
그 주소에 붙을 때 QEMU가 명령을 실행해 출력을 흘려 넣는다. 듣는 프로세스가
없으므로 체인이 관리할 상태가 안 늘고 QEMU가 사라지면 함께 사라진다.

42. Debian의 alternatives 링크는 `dpkg -x`로 푼 sysroot에 없다. postinst가
만드는 것이기 때문이다. `nc`(실체 `nc.traditional`)가 그렇고, UT-M3이
`pager`에서 같은 것을 겪었으며 `vi`·`editor`도 같은 자리다. `install_tool`은
없는 파일에서 죽으므로 목록에는 실체 이름을 적고, 사람이 치는 이름은
`make_initrd.sh`에 `ln -sf`로 따로 세운다.

43. 게스트 glibc는 2.41이고 `nss_files`·`nss_dns`가 `libc.so.6` 안에 있다
(NW 착수 조사. `_nss_dns_gethostbyname2_r` 심볼을 직접 확인했다). glibc
2.34부터의 변화라 `libnss_*.so.2`를 따로 안 넣어도 된다. 만약 그 이전
버전이었다면 그 파일들은 `DT_NEEDED`에 안 나와서 `copy_lib_deps`가 절대 못
잡았을 것이다 — `make_initrd.sh`가 zsh 모듈에 대해 손으로 처리하고 있는
것과 같은 종류의 구멍이다.

44. 게스트의 벽시계는 부팅 시점에 이미 호스트 시각이다 (TS-M0 실측 4).
`CONFIG_RTC_CLASS`가 꺼져 있어 `/dev/rtc0`가 없는데도 그렇다 —
`CONFIG_RTC_MC146818_LIB=y`로 x86 timekeeping이 CMOS를 직접 읽고 QEMU가 그
CMOS를 호스트 시각으로 채우기 때문이다. 게스트가 `2026-09-14T23:19:47Z`를
찍은 순간 호스트가 `23:21:51Z`였고 그 차이가 하네스가 돈 시간 전부였다.
그래서 시각과 관련된 게이트 판정은 "안 맞는 것이 맞아졌다"로 세울 수 없다 —
현실과 뚜렷이 다른 값을 우리가 만들어 넣어야 갈린다.

45. 나가는 UDP는 SLIRP을 아무 설정 없이 지난다 (TS-M0 실측 2). `hostfwd`도
`guestfwd`도 필요 없다. 게스트가 `10.0.2.2`로 보내면 컨테이너의
`127.0.0.1`에서 받고(SLIRP가 호스트를 loopback으로 NAT), 컨테이너 자신의
IP로 보내면 그 IP에서 받는다(호스트 스택을 통해 돌아온다). 길이도 내용도
안 가린다. 컨테이너에 UDP 리스너가 필요하면 perl이 있다 — 41번이 센 다섯은
전부 없지만 `perl`과 `IO::Socket::INET`은 있고, 컨테이너가 `uid=0`이라
1024 미만 포트도 바로 묶인다.

46. bash의 `read`는 datagram을 잘라 먹는다 (TS-M0 실측 3). `-N` 없는 `read`는
한 바이트씩 `read()`를 부르는데, datagram 소켓에서는 한 번의 `read()`가
datagram을 통째로 소비하고 요구한 길이 너머를 버린다. 그래서 10바이트 응답이
`got=[t] rc=142`(128+SIGALRM)로 보이고, 그 모양이 "답이 안 왔다"와 거의
구별되지 않는다. `read -r -t 3 -N 10 x <&3`이나 `head -c 10 <&3`을 쓰면
전문이 온다. TCP에서는 `-N` 없이도 맞으므로 IN이 쓴 방법을 UDP에 그대로
옮기면 안 된다.

47. 시계를 몇 년 뛰어도 게스트가 그대로 돈다 (TS-M0 실측 6). 2026년에서
2031년으로 뛴 뒤에도 셸 · dhcpcd · `eth0`의 주소 · 파일 쓰기가 전부 정상이고,
커널도 init도 한 줄을 안 찍는다. dhcpcd의 `valid_lft`가 남아 있는 것이
특히 중요하다 — 리스 만료를 벽시계로 쟀다면 즉시 만료됐을 것이다. 파일
mtime은 새 시각을 따라간다.



48. 판정의 재료를 판정 대상과 같은 파일로 두지 않는다 (LB 실측 17). 기대값을
그 기대값이 지켜야 할 파일에서 읽으면, 그 파일이 틀려도 검사가 초록이다. 체인이
"무엇을 기대하나"를 체인 자신의 변수로 갖는다(`firewall/check.sh`의 포트 변수들).

49. 컨테이너에 `sfdisk`가 없다(`perl` · `mke2fs` · `debugfs`는 있다). 파티션 표가
필요한 하네스는 MBR을 `perl`로 쓰거나(DC-M0) 게스트의 `sfdisk`를 부른다(DC-M2).

50. QEMU는 `-cdrom` 없이도 빈 CD 장치를 붙인다(DI-M0 실측 9). 그래서 게스트에
`/dev/sr0` 노드가 늘 있다 — 노드가 있는 것으로 매체를 판정하면 틀린다.
`mkfs.vfat`이 찍는 iconv 경고 세 줄은 gconv가 없어 내장 CP850 표를 쓴다는 것이고
결과는 같다.

51. raw 시리얼 로그의 줄 끝은 `\r\n`이다. 정규식에 `$`를 쓰려면 실제 CR 바이트를
넣는다(`install/check.sh`의 `CR` 상수).

52. 코드를 바꾸는 mutation은 체인이 부팅 전에 돌리는 `zig build test`가 먼저 잡을 수
있다. 게이트의 판정을 보려면 그 검사의 기대값도 함께 바꾼다. 그리고 돌리기 전에
`git diff`로 편집이 실제로 들어갔는지 본다 — `sd -F`가 Zig의 `\\`를 못 맞춘 판이
있었고(TD), 여러 줄 문자열을 조용히 못 맞춘 판도 있었다(FW-M2). 빗나가도 에러가
없다.

53. 게이트는 이스케이프 바이트를 타이핑으로 만들 수 없다 — fish → bash → `printf`를
거치며 죽는다(TQ-M1). 그런 질의는 initrd 안의 스크립트(`tq-probe`)가 보낸다. 그리고
터미널의 답은 tty가 되울려(ECHOCTL) 화면에 `^[[4;1R`처럼 나오므로, 판정 글자를 행
첫머리에 기대면 안 된다.

54. `nic` 체인 출력의 `usbnet: failed control transaction` 세 줄과
`netdev n1 has no peer`는 게스트가 아니라 QEMU의 stderr이고 해가 없다(WN 실측 18).
드라이버가 커널에 있으면 장치가 없어도 `e1000e: Intel(R) PRO/1000 …` 배너가
찍힌다 — "장치가 붙었다"는 인터페이스 이름으로 센다.

55. 첫 부팅에 `init`은 설정 디스크 후보를 한 번 훑는다. 설치된 디스크로 떴을 때만
파티션을 보고 최대 5초 기다린다(DC). ISO로 뜬 세션은 설정 없이 기본값으로 돈다
(`among 14 candidates`)는 것이 의도다. 디스크 전체가 `tars-` ext2인 스틱을 꽂아
두면 p2보다 그 스틱이 먼저 붙는다.

56. 게스트의 `/bin`에는 `sh`(bash) 하나만 산다. `#!/bin/bash` 스크립트는 execve가
`ENOENT`로 실패하고 셸은 127을 낸다 — 게스트에 심는 스크립트는 전부 `#!/bin/sh`로 쓴다
(SV-M1 실측 9). `init`의 execve 실패 줄은 SV-M2부터 errno를 찍는다. 설정 디스크의
`services.d/` 스크립트도 같다 — `#!/bin/bash`이면 `init`이 `execve … failed (errno 2)`를 세 번 찍고
포기한다(AU-M1).

57. ext2의 `getdents64`는 만든 순서를 돌려준다(SV-M1 실측 11). `debugfs`로 디스크를
심는 체인에서 "순서가 맞다"를 판정하려면 역순으로 써야 정렬이 빠진 것이 드러난다.

58. Debian의 `ncurses-term`에는 `ghostty` · `kitty`는 있어도 두 터미널이 실제로 보내는
`xterm-ghostty` · `xterm-kitty`가 없다. `infocmp -x -A <dir> ghostty`의 첫 줄에 이름을
더해 `tic -x -o`로 굽는다. 컨테이너(arm64)의 `tic`으로 구운 것이 게스트에서 그대로
읽힌다(SV 실측 14).

59. `sd -F`는 치환 문자열의 `\n`을 줄바꿈이 아니라 글자 두 개로 넣는다(DS-M1). 그리고
`sd` 1.0은 줄 단위라 패턴의 `\n`도 못 맞춘다(TC). 여러 줄로 바꾸는 편집은 python이나
perl이나 Edit로 한다.

60. `zig build test`가 `file contents changed during update`로 멈추면 편집 직후의 파일을
빌드가 읽은 것이다(DS-M1). 코드와 무관하고 다시 돌리면 된다.

61. 감독 목록에 넣은 데몬이 갈라지면 감독자는 "1초 만에 exit 0"을 세 번 보고 포기하는데,
갈라진 손자가 일을 계속해서 "일이 됐다"만 보는 검사는 전부 초록이다(DS-M2 mutation —
dhcpcd에서 `-B`를 빼도 net 검사 1~28이 초록이었다). 판정은 "쥔 pid가 곧 그 데몬인가"로
한다.

62. 커널은 initrd 자리에 이어 붙인 cpio 여럿을 차례로 풀어 한 트리로 합친다 — gzip한 것끼리
이어 붙여도 된다(WL-M0 실측 9). 그런데 `gzip -dc initrd.cpio | cpio -it`는 첫 archive의 끝
표시에서 멈춰서 뒤의 것이 목록에 안 나온다. 무선 firmware가 initrd 꼬리에 따로 붙어 있고,
`tools` 검사 1b가 꼬리를 바이트로 대조하는 이유가 이것이다. 게스트에 측정용 파일을 넣을 때도
initrd를 다시 굽지 않고 cpio 하나를 이어 붙이면 된다.

63. iwlwifi는 firmware 이름을 실행 중에 짓는다 — 칩의 MAC · stepping · RF로 접두사를 만들고
커널의 최대 API 번호부터 아래로 요청하며, `c99` 다음은 `101`이다(WL-M0 실측 3). 그래서
`modules.builtin.modinfo`의 `firmware=` 줄을 그대로 쓰면 안 되고, linux-firmware의 "가장 새
파일"(`c101`~`c107`)은 커널 6.18이 절대 요청하지 않는다. 커널이나 linux-firmware를 올리면
`kernel/guest_firmware.sh`의 iwlwifi 줄을 다시 고른다. tarball의 iwlwifi 파일은
`intel/iwlwifi/`에 있고 드라이버는 `/lib/firmware/` 맨 위를 찾는다 — 둘을 잇는 `WHENCE`의
`Link:`는 tarball에 링크로 들어 있지 않다. `regulatory.db`는 linux-firmware가 아니라
wireless-regdb에 있다.

64. x86 커널의 내장 cmdline(`CONFIG_CMDLINE`)은 부트로더 cmdline 앞에 붙고, 같은 param이 두 번
오면 뒤의 것이 이긴다(WL-M0 실측 2). 모듈이 꺼진 커널에서 게이트 전용 드라이버(hwsim)를
제품에 넣고 기본값만 끄는 길이 이것이다. hwsim은 라디오가 0이어도 `hwsim0`(type 803,
radiotap)을 만든다 — `phy80211`이 없고 dhcpcd가 안 건드린다.

65. Debian의 wpa_supplicant 2.10에는 이름 패턴으로 인터페이스를 고르는 `-M`이 없다(WL-M0 실측
5). 대신 `-g`(전역 소켓)와 `interface_add`가 있다. 이미 있는 인터페이스를 다시 넣으면 `FAIL`이고
연결은 그대로다. 명령줄 `-i`로 받은 인터페이스가 초기화 중에 사라지면 wpa_supplicant 전체가
status 255로 죽고, 다 잡은 뒤에 사라지면 같은 pid로 산다(WL 실측 13). wpa_supplicant는
`p2p-dev-wlan0`을 스스로 만든다(해는 없다).

66. dhcpcd는 새 인터페이스마다 hook을 `reason=PREINIT`으로 부르고 무선이면 `ifwireless=1`을
준다. 순서는 `PREINIT` → `NOCARRIER` → `CARRIER` → `BOUND`, 떠날 때 `DEPARTED`다(WL-M0 실측 7).
무선 인터페이스는 연결 전에는 carrier가 없고, 연결되면 dhcpcd가 아무 도움 없이 lease를 받는다.

67. hwsim 라디오를 `iw phy phyN set netns name X`로 다른 netns에 옮기면 게스트 안에 "다른 기계"가
생긴다 — root ns의 wpa_supplicant · dhcpcd가 그 인터페이스를 못 보고, 두 ns 사이의 패킷은
로컬 지름길이 아니라 hwsim의 공중을 지난다. `ip netns exec X iw phy phyN set netns 1`로 되돌리면
root ns에는 새 인터페이스가 생긴 것과 같다 — 부팅 뒤 꽂는 장치를 흉내 내는 방법이다(WL-M3).

68. 콘솔 줄에는 앞에 셸 프롬프트의 escape가, 끝에 tty의 `\r`이 붙을 수 있다. 게스트가
`/dev/console`에 찍은 줄을 판정할 때 `^` · `$` 앵커를 쓰지 않는다. 목록의 끝을 봐야 하면 찍는
쪽이 `[wlan0]`처럼 괄호로 감싼다(WL-M3).

69. 이 기계의 호스트 셸은 zsh이고 도구 환경이 몇 개를 바꿔 둔다. `$r:lib`의 `:l`은 소문자
수식어, `$s[= ]`는 배열 첨자로 읽힌다 — 셸 변수 뒤에 글자가 오면 `${r}`로 감싼다. `du`는
`dua`의 alias라 `/usr/bin/du`로 부른다(WL-M0).

70. 커널의 `scripts/config`는 심볼 이름을 대문자로 바꾼다. `MT76x0U`처럼 소문자가 섞인
심볼은 `--keep-case` 없이 켜면 없는 이름(`MT76X0U`)이 적히고 `olddefconfig`가 조용히 버린다.
켠 뒤에는 해소된 `build/.config`에 `=y`로 남았는지 반드시 센다(2026-09-28 USB 동글 측정).
AU-M0이 `ACP6x`로 같은 자리에 걸렸다 — `-k` 없이는 `ACP6X`가 적히고 조용히 사라진다.

71. 게스트의 기본 셸 fish는 작은따옴표 안에서도 `\\`를 `\` 하나로 접는다. `printf`에 백슬래시를
넘기려면 8진수 `\134`로 쓴다 — `\033`처럼 printf만 해석한다. 그리고 fish는 따옴표 문자열 전체에
구문 강조 색(`F0C674`)을 입혀서, 긴 `printf` 명령 줄 하나가 `style>` 덤프의 16셀 상한을 넘긴다.
상한을 보는 음성 검사가 있는 체인에 긴 명령을 치면 그 검사의 범위를 명령 앞으로 좁힌다
(TG-M2 · `render/check.sh`의 `IMG_LOG_START`).

72. vendor된 ghostty의 `src/terminal/c/*.zig`(C API)는 Zig 쪽에서 직접 못 쓰는 계산의 정답지다.
C 래퍼 타입을 받거나 안쪽 함수가 `pub`이 아니라 부를 수는 없지만, ghostty 앱 렌더러보다 작고
라이브러리가 스스로 검사하는 모양이다. kitty placement의 viewport 좌표는
`placement_render_info`를 옮겨 적었다(TG-M1).

73. dhcpcd는 `eth0: leased 10.0.2.15 for … seconds`를 찍은 다음에 주소를 인터페이스에 붙이고,
경로를 만들며 `eth0: adding route to 10.0.2.0/24`와 `eth0: adding default route via 10.0.2.2`를
찍는다(PE design 실측 8 — `dhcp_bind`가 로그를 먼저 찍고 `ipv4_applyaddr`를 뒤에 부른다). 그래서
`leased` 줄을 본 순간의 게스트는 아직 10.0.2.15가 아닐 수 있다. 그 사이에 hostfwd로 붙으면 SLIRP은
호스트 쪽 연결을 받아 주지만 게스트가 SYN을 버려서, `ssh-keyscan`은 빈 값을 내고 ssh는
`Connection timed out during banner exchange`로 죽는다. hostfwd로 게스트에 붙는 체인은
`eth0: adding default route via 10\.0\.2\.2` 줄까지 기다린다 — `service/check.sh`의 `boot_ssh`가
그 모양이다(PE-M0, 2026-10-04). 2026-09-28과 2026-10-04의 service 실패 둘을 처음에는 "검사가
`Server listening`만 기다리고 바로 keyscan을 친다"로 진단했는데, 그 진단이 틀렸다. `boot_ssh`는
2026-09-27(`c89157d`)부터 `leased`를 기다리고 있었고, 두 실패 다 그 기다림 뒤에 났다. 같은
모양(임대를 기다린 뒤 hostfwd)이 `firewall/check.sh`에도 있지만, 그쪽은 붙기 전에 게스트에 타이핑을
먼저 해서 그 시간 차가 지나가고 실패가 관측된 적이 없어 그대로 두었다(PE 비목표 6). SLIRP이 버려진
SYN을 언제 다시 보내는지는 재지 않았다. PE-M0 뒤에 같은 증상이 다시 나면 이 판단이 틀린 것이다 —
그 회차의 시리얼 로그에서 `adding default route` 줄과 ssh 사이에 sshd가 무엇을 찍었는지부터 본다
(PE 위험 1).

74. `vim -e`(Ex 모드)는 `TERM=xterm-256color`에서도 terminfo의 smcup(`ESC[?1049h`)을 보내 대체 화면에
들어가 거기에 찍고, 나가면서(`ESC[?1049l`) 출력이 화면에서 사라진다. 게이트가 vim의 Ex 출력
(`+scriptnames` · `+'set ts?'`)을 `screen>`으로 보려면 `vim -T dumb -e …`다 — 게스트에 `dumb` terminfo가
없어도 vim은 내장 항목으로 조용히 넘어가고 맨 아래 행부터 찍는다(PE-M2 plan 확정 1, 2026-10-04). 이것을
design 단계에서 놓친 이유는 측정에 쓴 pyte가 1049를 구현하지 않아 출력이 남아 보였기 때문이다 — pyte로
잰 화면은 대체 화면에 대해 믿지 않는다. 덤으로 둘. 게스트의 `HOME=/`에서는 `scriptnames`가 `~/.vimrc`가
아니라 `  2: /.vimrc`를 찍는다(`HOME`을 빈 디렉터리로 두고 재면 `~`로 축약된다). zsh에서 `?`를 따옴표
없이 치면(`+set\ ts?`) glob으로 펴려다 `zsh: no matches found`로 명령을 안 돌린다 — `+'set ts?'`로 감싼다.
게이트 키 이름은 `+` `shift-equal` · `'` `apostrophe` · `?` `shift-slash`.

75. 게스트의 셸 셋(zsh 5.9 · bash 5.2 · fish 4.0.2)과 vim 9.1은 전부 `ESC[?2004h`(bracketed paste)를
보내고, 셸 셋은 명령을 띄우기 전에 `ESC[?2004l`을 보낸다(PE design 실측 1, 2026-10-04). bash는
`libreadline`을 링크하지 않고 자기 안의 readline을 쓴다 — 그 문자열은 `/usr/bin/bash` 본체에 있다. zsh의
것은 본체가 아니라 ZLE 모듈 `zle.so`에 있다. fish 4.0.2는 프롬프트 내내 켜 두지 않는다 — 인자를 치기
시작하면 끄고 다음 키까지 꺼진 채이고, 감싼 두 줄을 받은 직후에도 꺼진다(PE-M1 plan 확정 2). 그리고
fish는 꼬리 `ESC[201~`가 올 때까지 붙인 글자를 하나도 그리지 않고 그동안 오는 키(Enter · ctrl-c 포함)를
전부 삼킨다(PE-M1 plan 확정 1). ghostty vt의 모드 2004는 화면별이 아니라 `Terminal.modes` 하나이고
RIS가 끈다(`vt_test` 95 · 96).

76. 핫플러그는 netlink uevent로 받는다 — 커널 config가 필요 없고 노드는 uevent가 올 때 이미 있다.
PD-M0이 `CONFIG_INOTIFY_USER`를 켰다가 `install` 부팅 7의 창이 닫혀 루트 게이트가 두 번 빨갰는데,
늦어진 0.8초의 진짜 원인은 그 옵션의 일이 아니라 코드 배치였다 — gzip `inflate_fast`가 커널 이미지
안에서 페이지 경계를 넘게 밀리면 QEMU TCG가 그 번역 블록을 직접 잇지 못해 initramfs 풀기가 2.6초에서
3.8초가 된다(`X86_INTEL_LPSS` 하나로 재현, 드라이버 초기화는 전부 5ms 아래). 실기와 무관한 게이트의
비용이고 어느 커널 변경이든 다시 움직인다. 커널을 바꾸면 System.map의 `inflate_fast` 주소 끝 세
자리와 `install` 부팅 7의 `init waited`를 본다(PD).

77. ioctl 매크로(`EVIOCGBIT` · `EVIOCGPROP` · `EVIOCGNAME` · `EVIOCGABS`)는 translate-c 패키지가
inline fn으로 넘긴다. HD 조사 6("매크로를 손으로 푼다")은 `@cImport` 시절의 사실이다(PD).

78. QEMU HMP `mouse_move dx dy [dz]` · `mouse_button N`은 `-display none`에서도 usb-mouse로 가고,
`device_add usb-mouse,id=X` · `device_del X`가 핫플러그다. 127을 넘는 이동은 보고 셋으로 쪼개지고
합이 보존되며, 휠 한 눈금에 `REL_WHEEL_HI_RES` ±120이 함께 온다. pc 머신은 PS/2 마우스를 늘 갖고
있어 `MOUSE_PS2`를 켜면 모든 pc 체인에 `ImExPS/2 Generic Explorer Mouse`가 생긴다 — `i8042.noaux`로
끈다(PD).

79. 부팅 때 `-device usb-audio`를 꽂아 둔 QEMU는 열 판 중 넷이 안 떴다(열거 누락 하나 · 시리얼 없이
선 셋). `device_add`로 부팅 뒤에 꽂은 판은 스무 번 남짓 다 0.2초 안에 열거됐다 — 게이트의 USB 장치는
부팅 뒤에 꽂는다(AU).

80. 게스트에 `od` · `xxd` · `hexdump` · `timeout` · `dd`가 없다 — 바이트는 `head -c N … | cat -v`,
파일 머리 고치기는 `printf` + `tail -c +45`(PD · VD).

81. QEMU 오디오를 게이트가 값까지 보는 수법 — `-audiodev alsa,…`에 48kHz · 2채널 · s16을 박고
`HOME="$WORK"`로 컨테이너 libasound가 `$WORK/.asoundrc`의 `file` 플러그인 둘(스피커는 `file`,
마이크는 `infile`, `slave.pcm "null"`)을 읽게 한다. `wav` 백엔드는 녹음 쪽이 없고(`Could not create a
backend for voice 'adc'`), 기본 속도 44100으로 두면 QEMU가 리샘플해 값이 바뀐다. 그리고 게이트의
오디오 시간은 게스트 시계와 다르다 — `max_seconds=30` 녹음이 게스트 시계로 23초에 끝났다. 판정은
시간이 아니라 바이트 수로(AU · VD).

82. `alsactl init`의 exit 99는 성공이다(규칙 표에 없는 카드를 범용 규칙으로 켰다). `restore`는 파일이
없으면 init을 하고도 exit 2. `-f`로 기본 경로가 아닌 파일을 주면 잠금 파일을 안 만든다. daemon 모드는
SIGTERM에 저장 없이 끝나고 SIGUSR2가 저장한다(AU).

83. `snd_pci_acp6x` · `snd_pci_ps`는 PCI 표가 `modules.builtin.modinfo`의 alias로 안 나온다 — 그
드라이버가 켜졌는지는 심볼로 본다(AU).

84. alsa-lib의 `plug`가 스테레오를 모노로 접을 때 왼쪽 채널만 가져간다 — 녹음 판정에 두 채널이 같은
값이기를 기대하지 않는다(VD).

85. 게스트의 `curl`은 `libssl`을 링크하지만 인증 기관 목록이 initrd에 없으면 https가 전부 `curl: (77)
error setting certificate file`이다. `make_initrd.sh`가 sysroot의 ca-certificates(mozilla 150장)를
`/etc/ssl/certs/ca-certificates.crt`로 이어 붙인다. 컨테이너 자신의 묶음은 OrbStack의 개발용 인증
기관 둘이 섞여 있어 안 쓴다. 게이트는 `openssl s_server`(자기 서명)에 대고 "목록을 읽었다"를 exit
60(77이 아니라)으로 본다(VD).

86. `arecord -d N`을 SIGINT로 멈추면 WAV 머리를 거의 못 고친다(스물네 판 중 스물하나가 `pcm_read …
Interrupted system call`로 머리를 그대로 둔다). 샘플은 멀쩡하다 — `tars-dictate`가 머리 44바이트를
실제 길이로 다시 쓴다(VD).

87. 게스트의 `jq`는 1.7이라 `trim`이 없다(`sub`로 strip을 정의한다). Oniguruma 정규식이라 `\p{L}` ·
`\p{N}`은 안다 — 한글이 글자여야 하는 판정은 bash + `jq`가 Zig보다 맞았다(Zig std에 유니코드 범주
표가 없다)(VD).

88. 시그널은 pid가 아니라 프로세스 그룹에 보낸다. 자식을 `setpgid`로 제 그룹에 두지 않으면
`kill(-pid)`가 `ESRCH`이고 아무도 안 죽는다 — `tars-dictate`의 `arecord`가 상한까지 녹음했고(VD-M1
mutation 2), terminal은 setsid를 안 해서 제 그룹이 없어 CT-M1부터 있던 SIGKILL 시한이 서비스에만
서고 terminal에는 안 서 있었다(TC-M3 plan 확정 2). 콘솔 셸의 tty는 `console`이 아니라 `ttyS0`이다 —
`TIOCSCTTY`가 그 밑의 장치를 주고 `pgrep -t console`은 빈다(TC).

89. 비밀번호 프롬프트의 판정은 `ECHO`가 아니라 `ICANON && !ECHO`다 — 셸의 줄 편집기와 vim은 둘을
함께 끄므로 `ECHO`만 보면 모든 프롬프트가 비밀번호다. master에 `tcgetattr`를 하면 slave의 termios를
준다(VD).

90. QEMU `sendkey meta_r`가 게스트의 `KEY_RIGHTMETA`다. hold를 안 적으면 누른 시간 7 ~ 23ms · 두
누름 사이 20ms로 사람 손과 다르다 — `sendkey meta_r 80` 둘이 누른 시간 80ms · 사이 160ms다.
`type_keys`로는 못 친다(수정키 하나는 로그가 없어 키마다 0.3초를 기다린다)(VD).

91. fzf picker를 닫은 직후의 키는 샌다 — 그 뒤에 화면을 바꾸는 명령(`reload terminal`)을 치지
않는다. config 1차의 TC-M3 검사가 Ctrl+R 검사 앞에 있는 이유다. 그리고 반쪽 패널(pane 체인 부팅
B)에서 긴 줄은 접힌다 — 판정 패턴을 한 줄 안에 두거나 `joined_screen_dump`로 본다(TC).

92. 게스트 코드(terminal · init)에 `std.debug.print`를 쓰지 않는다 — 컨테이너 Zig의 그것은(0.16에서 잰 것, 0.17도 같은 규칙)
64바이트 버퍼로 stderr를 잠그고 비워 한 줄이 write 여럿이고, 두 프로세스가 같은 콘솔에 쓰면 호출
사이가 끼어들 틈이다(TC-M3 게이트를 하룻밤에 두 번 빨갛게 했다). `logline.zig`가 한 줄을 write
하나로 보내고(2048 = 커널 tty chunk), 루트 `check.sh`가 회차마다 끼어든 줄 A · B와 잘린 줄 C를 센다.
끼어듦은 드물어(한 판 42회차에 2 ~ 8) 되돌린 치환을 런타임이 잡는 것은 운이고, 진입 검사(게스트
파일의 `std.debug.print` 0곳)가 결정적으로 지킨다(AL).

93. 게스트 패닉 trace는 Zig 0.17 · ReleaseSafe에서 파일:줄까지 나오고, `--strip-debug` 판은 `.symtab`으로 함수 이름만
(`???:?:?: 0x1190982 in main.App.dumpFrame`) 낸다. 주소는 두 판이 같고 바이너리가 non-PIE라 호스트의 `zig-out` 원본에
`x86_64-linux-gnu-addr2line -f -i -C -e …`로 그대로 풀린다 — `-i`가 게스트 trace에 없는 inline 사슬까지 낸다. libc 프레임은 어느
판이든 `???`다(Debian `.so`는 strip돼 있다). panic은 SIGABRT(signal 6)이고 init이 1초 뒤 다시 띄운다(LI-M0 실측 3).

94. 통째 경로에서 패널의 빈 칸은 패널의 기본 배경이 아니라 `MARGIN_COLOR`다(DR-M2). `cells()`가 `cp == 0 and bg == default_bg`인
셀을 안 내보내고(`vt.zig`) `renderPane`은 내보낸 셀만 칠하므로, `fill(MARGIN_COLOR)`의 색이 남는다. OSC 11로 기본 배경을 바꿔도
빈 칸은 그대로다. 부분 갱신이 행을 지우는 색이 그래서 `MARGIN_COLOR`이고, verify의 정답지도 그 경로다.

95. 커널 6.18.42의 DIRTYFB clip 처리 — virtio-gpu(`virtgpu_plane.c`)는 `drm_atomic_helper_damage_merged`로 clip 전부를 경계 상자
하나로 합쳐 그 사각형만 `transfer_to_host_2d` · `resource_flush`하고, simpledrm(`sysfb/drm_sysfb_modeset.c`)은
`drm_atomic_for_each_plane_damage`로 clip마다 `drm_fb_blit`를 한다. 둘 다 `drm_atomic_helper_dirtyfb`가 clip을 plane의
`fb_damage_clips` blob으로 바꾼다. ioctl 상한은 `DRM_MODE_FB_DIRTY_MAX_CLIPS` 256. QEMU TCG에서 clip 셋을 넘기는 DIRTYFB는 clip
없는 것보다 약 0.1ms 더 든다(0.21 → 0.32ms, DR-M2 프로브) — 옮기는 픽셀이 줄어 얻는 것은 QEMU에서 안 보인다.

96. 부분 갱신 뒤 키 하나의 그리기(DR-M2 프로브, 부팅 3회 중앙값): frame 2.45 → 1.36ms. 남은 구간은 cells 0.63(46%) · 행 하나 다시
칠하기 0.14 · 행 비교 0.03 · overlay(상태 줄 띠 1280 × 28 지우기 + 글자) 0.20 · present 0.32. `seq 1 200000`은 1135 → 1105ms로
잡음 안 — 스크롤 프레임은 모든 행이 dirty다. verify(픽셀 + 화면 흉내, 4MB 비교 둘) 한 번은 게이트 TCG에서 약 12ms(M1의 하나일 때
6~7ms).

97. 행 dirty 비트 뒤 키 하나의 그리기(DR-M3 프로브, 부팅 3회 중앙값): frame 1.36 → 0.92ms(M0 2.45에서 −62%), cells 0.63 → 0.12ms.
`cells()` 0.63의 속은 라이브러리 `update` 0.04(6%) · `findSpans` 0.001 · 우리 변환 루프 0.64(94%)였다 — 빌드 입력 ghostty의
`RenderState.update`는 이미 증분이고(page 행 dirty를 스스로 소비), 우리가 안 끄던 것은 렌더러용 `RenderState.dirty` · `Row.dirty`다.
남은 0.12는 `update` + 행 하나의 변환 + 지난 목록 46행의 `memcpy`(약 110KB). OSC 10 · 11(기본 전경 · 배경)은 라이브러리가 어떤 dirty
플래그도 안 켠다(`stream_terminal.zig`의 `.dynamic` 갈래, OSC 4만 `dirty.palette`) — 색을 셀에 굽는 우리는 따로 메모해야 한다.
비교 판의 회차별 (a)는 1.84 · 0.58 · 0.92로 흔들렸다(한 회차 `n=4`) — 열두 프레임의 중앙값을 읽는다.

98. 상태 줄 띠를 바뀐 프레임에만 그린 뒤 키 하나의 그리기(SB-M0 프로브, 부팅 3회 중앙값): frame 0.92 → 0.42ms(DR-M0 2.45에서 −83%).
`overlay` 0.22 → 0.001(띠 판정은 `eql` 셋뿐), `present` 0.36 → 0.27 — 띠 clip(1280 × 28)이 빠져 virtio-gpu가 받는 경계 상자가
작아졌다(QEMU의 DIRTYFB가 clip 크기에 둔하다고 본 DR-M2의 결론은 "띠가 늘 있는" 판의 것이었다). 남은 구간은 present 0.27 ·
pane 0.16(행 비교 0.03 + 행 칠하기 0.135) · cells 0.07. `seq 1 200000`은 1,216ms로 잡음 안(회차 1,121~1,245). 비교 판의 세 회차
(0.37 · 0.39 · 0.50)가 M3(0.58 · 0.92 · 1.84)보다 고르다. 게이트의 1280 × 800에서 띠는 `rows` 47 · `grid_bottom` 772 · 28픽셀 행 =
143KB, 1080p에서는 `rows` 65 · 20픽셀 행 = 153KB — simpledrm은 clip마다 VRAM으로 복사하므로 실기에서 키 하나마다 그만큼이 안 간다
(실측은 사용자).

99. QEMU `sendkey KEY N`은 키보드 큐를 2N ms 쥔다 — 누른 뒤 N ms를 기다려 떼고, 뗀 뒤에도 같은 N ms의 delay를 큐에 남긴다
(90의 "사이 160ms"가 그 꼬리다). 큐가 비어 있지 않을 때 보낸 `sendkey`는 그 뒤에 줄을 서므로 늦게 간다. 마우스(`mouse_button` ·
`mouse_move`)는 큐를 안 거쳐 곧바로 간다. 그래서 `sendkey shift 3000` 1.3초 뒤에 보낸 둘째 `sendkey shift 3000`은 게스트에 4.7초
늦게 닿았고(첫 Shift의 뗌 +3초 꼬리 뒤), 그 뒤의 Shift 클릭이 전부 3초 단위의 사슬로 밀렸다 — 누름이 Shift보다 먼저 닿는다.
`pointer` 체인은 `hold_shift`가 앞 `sendkey`에서 6.1초를 기다린다. 측정은 게스트 `CLOCK_MONOTONIC`과 호스트 `date +%s.%3N`을
SE 검사 39의 `sendkey` → 누름(호스트 309ms · 게스트 318ms)으로 맞춰 셌다(ER-M0).

100. QEMU HMP `sendkey`는 화면에 안 묶인 키보드 가운데 마지막에 꽂은 것으로 간다. `device_add usb-kbd`가 꽂히는 순간 PS/2를
제치고, `device_del`하면 앞의 것으로 돌아간다. PS/2가 있는 pc 기계에 usb-kbd를 꽂은 체인은 그 뒤의 `sendkey`가 USB 키보드에서
온다. usb-kbd 키 하나는 `MSC_SCAN` · `EV_KEY` · `SYN` 셋씩 누름 · 뗌, 144바이트다(KH-M0).

101. QMP `input-send-event`의 `device`는 키보드가 아니라 화면 장치다. 키보드를 그 화면에 묶어야 간다 —
`-device virtio-gpu-pci,id=gpu` + `device_add usb-kbd,…,display=gpu`(usb-kbd에 `head` 속성은 없다). `device` 없는 QMP와 HMP
`sendkey`는 안 묶인 키보드로만 간다. `-parallel none` 없이 `device`를 주면 QEMU 10.0.13이 abort로 죽는다
(`qemu-fixed-text-console.device` not found — 기본 parallel `vc`의 텍스트 콘솔). 키보드 둘에 따로 보내는 모양은 하나는 묶고
하나는 안 묶는 것이다(KH-M0).

102. 입력 장치가 해제될 때 커널이 눌린 키마다 뗌(value 0)을 흉내 내 보낸다(`input_disconnect_device`의
`input_dev_release_keys`). evdev는 죽은 표시(`evdev_mark_dead`) 전까지 그 뗌을 읽게 하고 그 사이에 `cdev_device_del`이 있어,
깨어난 reader는 보통 읽는다 — Shift를 쥔 채 `device_del usb-kbd`해도 수정키가 안 남았다. 표시 뒤의 read는 버퍼가 있어도
`ENODEV`, poll은 `POLLHUP|POLLERR`(+`POLLIN`)이다. 그 틈을 결정적으로 놓치게 하려면 reader를 SIGSTOP한 채 장치를 뺀다(KH-M2).

103. QEMU 10.0의 TCG는 CPU 모델이 CPUID에 알리지 않은 명령을 모두 막지는 않는다(TP-M3). `-cpu qemu64`(x86-64 첫 세대)에서는 SSSE3
`palignr`가 `Illegal instruction`이었다(rv-ruby). 그런데 `-cpu SandyBridge`(AVX는 있고 AVX2는 없다)에서는 AVX2 · BMI2가 수천 개 든
bun 일반 빌드가 그대로 돌았다. 그래서 체인으로는 "이 실행 파일이 AVX2를 요구한다"를 잡을 수 없다 — 받을 때 배포처의 설명이나
`objdump`의 `%ymm` · `shlx`로 본다. 게스트에서 크래시 주소만 있을 때는 PIE가 페이지 단위로 적재되므로 RIP의 끝 세 자리로
`objdump -d`의 후보를 추린다(`require_internal`의 `palignr` 하나로 좁혀졌다).

104. Odin(`dev-2026-11a`, linux-amd64)은 clang 없이 base의 gcc로 링크된다 — 링크 드라이버를 `ODIN_CLANG_PATH`로 바꾼다.
`ODIN_CLANG_PATH=gcc odin run .`과 `-debug` 빌드가 amd64 `debian:trixie-slim`(gcc만)에서 섰다(`core:fmt` · `core:strings`까지,
`vendor`의 C 라이브러리 링크는 안 봤다). 넘기는 clang 전용 플래그 `-Wno-unused-command-line-argument`는 gcc가 말없이 무시한다.
clang이 없고 변수도 없으면 `Could not spawn subprocess`. `odin`은 LLVM을 품은 `statically linked`(not stripped, 142MB → strip
118MB)다. tarball 76MB, 풀면 250MiB(`odin` 136 · `vendor` 86 · `core` 35), squashfs zstd15로 약 65MiB(실행 파일 하나만은 43MiB).
TP-M2 plan 확인 4의 "odin은 링크에 clang을 부른다 — LLVM을 빼면 odin도 빠진다"는 이 변수로 풀리지만, 같은 날 사용자가 다시 싣기로 했다
(OD-M0 — 런처가 이 변수를 채운다).

105. 개발 도구 층에서 거의 안 쓰면서 자리를 차지하는 것(2026-11-14, 묶음 열셋 합 1,830MiB, 디렉터리별 squashfs zstd15 — 따로
압축한 값이라 ±1MiB). 사용자는 전부 남기기로 했다. 잃는 것이 없는 쪽: ffmpeg `bin/ffplay` 9.1MiB(링크하지 않아 PATH에 없다) ·
cmake `doc`(HTML) 9.2 · erlang `lib/wx-2.7` 5.8(GUI) · ffmpeg `doc` 2.0. 잃는 것이 있는 쪽: rust-docs `share/doc/rust` 58.1(풀면
917MiB, 오프라인 문서) · JDK `lib/src.zip` 약 45~50(이미 zip, 소스로 정의 이동) · ruby `lib/libruby-static.a` 22.4(rv-ruby에
`libruby.so`가 없어 네이티브 확장 gem이 이것을 쓰는지 안 봤다) · mitos `runtime/grammars` 19.6(풀면 255MiB) · zig
`lib/libc/include`의 windows · bsd · darwin 헤더 약 12(어림, 크로스 컴파일) · erlang `megaco` · `snmp` 7.1. 뺄 이득이 없는 것:
go `test` 0.7 · rust `rustlib/src` 8.0(rust-analyzer). base의 `libc6-dbg` 8.3은 valgrind가 ld.so의 `strlen` 리다이렉트에 쓰는 것으로
보인다(넣은 까닭의 기록은 없다). 묶음 단위가 이 목록 전부보다 크다 — container 98.4 · server 141.8 · lang-beam 85.0 · lang-jvm 226.5.

106. 판올림 때 같은 이름의 배포 실행 파일이 CPU 수준을 말없이 올린다(TU-M0). janet 1.43.0 linux-x64는 AVX2 · BMI2(`%ymm` 836, `shlx` 288)를
`cpuid` 분기 없이 인터프리터 곳곳에서 쓴다 — 1.42.1은 둘 다 0. 그래서 판을 올릴 때마다 새 실행 파일과 옛 판의 `objdump -d`를 나란히 센다
(개발 컨테이너의 `x86_64-linux-gnu-objdump`, 큰 ELF 셋의 합). Go로 지은 도구는 런타임의 AVX 분기 코드 때문에 숫자가 0이 아니지만 옛 판과
같으면 문제가 없다. 같은 날 pgdg의 `postgresql-common` 294+는 `systemd | systemd-standalone-sysusers`를 요구해, 이름으로 standalone을 주지
않으면 apt가 systemd 전체를 거둔다(TU design 결정 4).

107. 서버 쪽 damage 부분 blit(WY-M6, TCG · `TARS_RENDER_VERIFY=1`, `tars-wl-test --follow-size --damage`, 32 × 32 상자). `wl> blit`의 `us`는
옮기기 하나만 잰 값이다. 배율 1(wayland 체인, 616 × 752 column, bs 1): 통째 616 × 752 1,024 · 1,230 µs, 부분 32 × 32 23~31 µs(여덟 번) —
약 40배. 배율 2(hidpi 화면 2880 × 1800, 696 × 848 column, bs 2 — 그림자에는 솎아 옮긴다): 통째 8,648 µs, 부분 32 × 32 37~41 µs. 그 프레임의
물리 합성 픽셀(`wl> frame part px=`)은 4,096(32 × 32 × 4)이고 통째면 2,360,832(696 × 848 × 4)다. 한 commit에 `damage_buffer` 하나와
`damage` 하나를 섞어도, frame을 안 기다린 commit 둘이 한 프레임에 모여도 서버는 둘을 덮는 사각형 하나(`w=96 h=32`)를 옮긴다. 프레임 전체의
`frame part us=`(배율 1 15.7~17.1 ms, 배율 2 14.4~15.6 ms)는 render verify의 그림자 비교가 대부분이라 옮기기의 이득을 가린다 — 이득은
`blit`의 `us`로 본다.

108. 툴킷 쪽 부분 그리기(TK-M1, TCG · ReleaseSafe, `tars-tk-demo --anim-ms 3000 --easing linear`, 1240 × 752 column, bs 1, `TARS_RENDER_VERIFY=1`,
toolkit 체인 세 판). `tk> draw`의 `us`는 앱의 그리기 하나(레이어 트리 걷기 + z2d + 글자, 임시 판 지우기 · 복사 포함)이고 `wl> blit`의 `us`는
서버의 옮기기 하나다. 통째: 첫 그림 616 × 752 69~95 ms(글리프 굽기 포함), `Cmd+R` 뒤 1240 × 752 10.5~11.5 ms, 애니메이션 첫 프레임(새 둘째
버퍼라 버퍼 나이로 통째) 11.4~20.3 ms — 서버 통째 blit 616 × 752 1.6~2.3 ms. 불투명도 애니메이션 한 프레임(64 × 32 면, 나이 2): draw 중앙
52~56 µs(최소 39, 최대 377, 한 판 162~163프레임) · 같은 프레임들의 서버 부분 blit 중앙 27~33 µs(최소 23, 최대 189 — 서버가 창마다 처음
16줄만 찍는다). 3초 linear 애니메이션은 163~165프레임(3,005~3,010 ms) — 프레임당 18.2~18.4 ms로 서버의 그리기 하한 16 ms에 붙는다.
같은 트리의 네이티브(aarch64 컨테이너, ReleaseSafe, 호스트 검사에 잠깐 붙인 재기): 통째 616 × 752 356 µs · 1240 × 752 503 µs, 64 × 32 부분
3 µs — 게스트/네이티브 비 약 20배(통째 1240 21배, 부분 18배). clip은 더티 크기 임시 판(TK design 결정 4) — 같은 컨테이너의 합성 벤치(616 × 752,
둥근 사각형 레이어 10 · 100개)에서 32 × 32 부분 9~14 µs · 200 × 40 23~40 µs로 행 띠 view(31~74 · 32~88 µs)보다 2~5배 빠르고 damage가 사각형
그대로다. 통째 그리기의 3분의 1~2분의 1은 바탕 칠하기(616 × 752 memset 143 µs)다.

109. 툴킷 리스트(TK-M2, TCG · ReleaseSafe, `tars-tk-demo --list 100000` — 616 × 752 column에 list1 416 · list2 200, 행 24, 13 px 레이블, bs 1).
`↓` 한 번(스크롤 없음)은 강조 레이어가 120 ms ease-out으로 옮겨 가며 프레임마다 지나간 띠만 다시 그린다: draw 중앙 0.71~0.72 ms(최소 0.23, 최대 3.8 ms,
toolkit 체인 세 판 78~91프레임) · 서버 부분 blit `w=416 h=24~39` 38~103 µs. 스크롤 한 프레임(리스트 통째 416 × 752, 나이 2 — 판 전체가 아니라 임시 판
clip 길)은 게스트에서 고르지 않다: toolkit 체인 세 판(End · Home · 휠) 4.7~14.1 ms(중앙 5.9~6.2), 따로 돌린 재기(`PgUp` 여섯 번, render verify 켬 · 끔 두 판)
7.4~27.7 ms(중앙 17.5 · 20.2 ms) · 서버 통째 blit 416 × 752 0.9~3.9 ms. 1240 폭(list1 1040 × 752)은 17.9~32.1 ms(중앙 26.1 · 26.6 ms) ·
blit 1.8~3.6 ms — 16 ms 하한 안에 늘 들지는 않는다(R-KIT-4는 TCG에서 아직 닿지 않았다). render verify를 꺼도 같다 — 서버의 검사 때문이 아니다.
같은 그림의 네이티브(aarch64 컨테이너, ReleaseSafe, 200회 중앙값): 616 통째 337~370 µs(바탕만 151~162), 1240 통째 518 µs, `↓` 부분 616 × 48
32~34 µs(clip 밖 행을 안 거르면 123~131 µs), 리스트 416 × 752 임시 판 clip 길 바탕 둘(루트 + 컨테이너) 454 µs · 바탕 하나 348 µs — 게스트/네이티브
비가 스크롤 프레임에서 10~60배로 TK-M1의 약 20배보다 넓다. 10만 · 1,000만 행에서 선택 이동 · End는 200 ns 안팎이고 그린 행은 늘 32(호스트 검사가
행 수 100 · 10만 · 1,000만의 같은 조작열이 같은 표임을 지킨다). 키 반복(`sendkey down 1000`, 지연 250 ms · 초당 30): 클라이언트 반복 21~22번(타이머가
제때면 23 — 늦게 깬 타이머는 몰아서 내지 않는다), 첫 반복과 마지막 반복 사이 그림 39~41(강조 애니메이션의 프레임 포함 — 그림이 반복을 따라간다). 데모 VmRSS 10,072~10,172 kB(616 폭만) ·
15,748 kB(1240 폭까지 — 버퍼 둘 + 임시 판이 폭에 비례), TK-M1 데모 10 MB와 같은 크기다(행 수와 무관).

110. `tars-files`(TK-M3, TCG · ReleaseSafe, 616 × 752 column, 분할 뷰 column view 415 | 미리보기 200, 열 200 + 구분선 1, 행 24, 13 px). 디렉터리 로딩은 메인
루프의 조각 읽기(getdents64 32 KiB 한 번 = 창 층 `Handler.idle` 한 번)이고 조각마다 걸러 정렬해 정렬된 목록에 병합한다. 게스트 tmpfs 1만 항목(이름 `1`..`10000`,
toolkit 체인 판정 18): 8조각, getdents 합 12.4 ms(한 번 약 1.5 ms) · 병합 합 30.6 ms, 끝 253 ms 중 처음 항목이 보인 그림 214 ms(`paint_us` — 조각 사이에 그림이
끼어든다), 첫 조각 184 ms(앱 시작에서 — 연결 · configure를 포함한다; 열린 뒤 `→`로 여는 작은 디렉터리는 첫 조각 0.5~5 ms). 10만 항목(측정 전용 스크립트, 저장소
밖): 96조각, getdents 합 76 ms · 병합 합 1,200 ms · 끝 1.67 초, 처음 보인 그림 196 ms, 로딩 동안 그림 31(그리기를 굶기지 않는다 — idle은 poll 시간 제한만 0으로
하고 키 · 그림이 먼저 돈다), 로딩 중 `↓` 다섯 번은 다 받아 선택이 이름을 따라 내려갔다(뒤 조각이 위에 끼어 색인이 1 → 89767). 병합이 O(n) × 조각 수라 큰 디렉터리의
시간 대부분이다 — 네이티브(aarch64 컨테이너, ReleaseSafe, 호스트 검사 덩어리 14)는 같은 10만 항목 818개씩 123조각 병합 97 ms 대 한 번 정렬 31 ms(Debug 769 · 228 ms),
개발 컨테이너 C 벤치(조사 `tk-m3`)는 tmpfs 10만 getdents 9.1~9.6 ms · 자연 정렬 14.2~14.5 ms. 게스트 `touch (seq 1 N)`(fish, 프로세스 하나): 1만 0.24 초 · 10만 1.98 초.
그림: 첫 통째 616 × 752 42.9 ms(글꼴 첫 굽기 포함) · 6.8 ms, `→`로 열을 연 프레임 1.9~15.1 ms(중앙 2.3, 100번) · 가로 스크롤이 생긴 프레임 1.6~2.9 ms(중앙
1.8, 100번 — 행이 몇 개뿐이라 TK-M2 리스트 통째 5.9 ms보다 싸다), `Cmd+R` 1240 폭 통째 11.2 ms. 미리보기의 이름이 선택마다 바뀌어 더티는 늘 창 전체다(나이 2).
VmRSS: `/tmp/tkf` 10,120 kB, `→ → ← ← ↓ ↑` 100바퀴(열 500번 바뀜 · 로딩 201) 뒤 10,224 kB(+104 kB — 열 풀이 레이어를 다시 쓴다), 1만 항목 10,676 kB,
10만 항목 11,544 kB(최고 15,072 kB — 1240 폭 버퍼). initrd: `tars-files` 사본(--strip-debug) 1,175,808 B · gzip 약 505 KB.

111. `tars-files`의 경로 바 · 텍스트 필드(TK-M4 단계 B, TCG · ReleaseSafe, 616 × 752 column, 13 px, toolkit 체인 판정 20~23 두 판). 필드 레이어(창 x 64 · y 4,
536 × 24)의 편집 한 번은 더티가 필드 사각형뿐이다: 글자 · preedit 하나의 draw 중앙 1.06~1.08 ms(최소 0.83, 최대 1.9~2.3 ms, 한 판 17그림), 서버 부분 blit
`w=536 h=24` 30~39 µs(가끔 105). 바를 여는 프레임은 분할 뷰가 32 내려가 통째 — 첫 번째 17.3 ms(이름표 · 필드 글자 첫 굽기), 그다음 5.8 · 2.9 ms, 닫는 프레임
1.8~4.0 ms, 그 다음 프레임은 버퍼 나이로 따라잡기(`damage=64,4,536,24`). IME: `wl> ime` 줄 하나마다 앱의 `tk> ime … match=1` 하나와 그림 하나(시각은 줄에 없다 —
같은 프레임인지는 재지 못했다). 클립보드: 앱의 `send`(서버가 `set_selection` 자리에서 청함) 10바이트 쓰기 225 · 266 µs, 동기 붙여넣기(`receive` → flush → 읽기 끝 EOF까지)
12바이트 1.21 · 1.23 ms. 호스트 검사(차가운 캐시) 78초 · 컨테이너 `memory.peak` 1.84 GB. 체인 toolkit 299 · 289초(단계 A 287 · 267초 — 판정 20~23으로 약 +15초).
VmRSS(경로 바를 쓴 판) 10,320 kB.

112. `tars-files`의 필터 · 검색(TK-M4 단계 C). 게스트(TCG · ReleaseSafe, 디스크 없는 부팅, 측정 전용 스크립트 — 저장소 밖): `tars-files /`에서 `Cmd+K`의 걷기는
`/proc` · `/sys` · `/dev` · `/run`을 뺀 initrd 트리 1,633항목을 74 ms(getdents 조각 = idle 한 조각)에 다 걷는다. 점수 매기기(1,633항목): 첫 글자 `l` 11.6 ms(후보 전부를
처음부터), 앞을 잇는 `li` · `lib` 2.2 · 1.9 ms, `libs` 9.0 ms, 0건이 된 뒤 0.01~0.07 ms. 결과 리스트가 열 자리를 덮어 글자마다 그 판 통째(600 × 748)를 다시 그린다 —
10.6~33.2 ms(리스트의 다시 그림이 점수보다 크다). toolkit 체인(`/tmp/tkf`, 9항목): 걷기 16 · 20 ms, `x` 0.47 ms · 앞을 잇는 `xtx` `xtxt` 0.014~0.019 ms.
네이티브(aarch64 컨테이너, 호스트 검사의 Debug 빌드, 20만 가짜 파일 `f<i>-<i·7919 mod 1000>.txt`): 걷기 43 ms, `1`(후보 158,204) 49 ms, 앞을 잇는 `12`(76,673) 75 ms ·
`12t` 28 ms, 잇지 않는 `x9`(전부 다시, 0건) 134 ms. 게스트가 네이티브의 10~60배(measurements 108 · 109)라 20만 항목의 첫 글자는 게스트에서 초 단위로 짐작된다 — 지금은
글자마다 동기로 매긴다(carryover). VmRSS(`/` 검색) 10,572 kB. 체인 toolkit 316 · 295초(판정 24 · 25로 약 +10초), 호스트 검사(차가운 캐시) 78초 · `memory.peak` 1.80 GB.

113. 메뉴 바와 펼친 메뉴(TK-M5 단계 C, TCG · ReleaseSafe, 1280 × 800 배율 1, wayland 체인 판정 31~36, `menu> draw kind= us= frame_us=` 줄 — `us`는 바 · 드롭다운
그리기만, `frame_us`는 그 프레임 전체). 닫힌 바(위 띠 1280 × 20 지우기 + 이름 · 제목 20자 남짓): 72~108 µs, 첫 번 357 µs(글리프를 처음 굽는다). 메뉴를 열고 · 옮기고 ·
닫는 통째 프레임: 22.7~25.2 ms이고 그중 메뉴 그리기 88~355 µs(처음 연 판 1.29 ms — 단축키 글자를 처음 굽는다). 열린 동안 아래 창의 commit 프레임(드롭다운만 다시,
clip은 드롭다운 104 × 40 + 창의 damage): 프레임 15.0~15.9 ms 중 드롭다운 76~153 µs. 강조만 바뀌는 프레임(↓ · 포인터 hover)은 같은 "드롭다운만" 갈래인데 줄의 상한(갈래마다
여덟)이 그 앞의 commit 프레임으로 차서 따로 찍히지 않았다 — 그리는 양은 같다(드롭다운 하나). 통째 프레임의 비용은 화면 전체를 다시 칠하고 옮기는 것이지 메뉴 그리기가
아니다(메뉴는 어느 갈래에서도 프레임의 1 % 안팎). 체인 wayland 552초(단계 B 501 · 504초 — 판정 32~34 · 36으로 약 +50초).
114. `tars-files`의 미리보기(TK-M6 단계 B, TCG · ReleaseSafe, 616 × 752 column 배율 1, toolkit 체인 판정 30~34, `tk> preview … decode_us= us=` 줄 — `us`는 읽기 · 판정 ·
디코드 · 맞춤까지, 그리기는 따로 `tk> draw`). 그림(체인의 시험 그림): PNG 16 × 16(83바이트) 디코드 2.7 ms · 전체 4.0 ms(처음), 다시 0.38 · 0.67 ms, JPEG 32 × 32 baseline
(658바이트) 3.7 · 4.6 ms(처음), 다시 0.50 · 0.71 ms — 처음 판의 몫은 stb의 표 · 코드 페이지를 처음 만지는 것으로 보인다(같은 파일 두 번째가 1/7). 축소는 맞춤 안이라 돌지 않았다
(큰 JPEG의 디코드 · 박스 축소 시간은 게스트에서 아직 — carryover). 텍스트(131바이트, 6줄 중 한글 한 줄 · 4줄로 나뉜 긴 줄 하나): 읽기 · 판정 · 줄 셈 0.67~1.40 ms,
그 글이 처음 보이는 프레임 11.3 ms(글리프를 처음 굽는다), 이후 2~3 ms. 디렉터리 아이콘 2 µs, 이진 판정 0.36 ms. `↓` 한 번의 프레임 더티는 0,0,616,360(열의 강조 행 ∪
미리보기 판의 이름 · 본문 — 단계 A까지는 미리보기 레이어 통째라 창 전체 616 × 752였다) 1.7~2.4 ms. JPEG를 켠 디코더(stb_image PNG + JPEG)로 `tars-files` 6,329,656 →
6,714,152바이트(+375 KiB), `tars-tk-demo` 5,915,232 → 6,109,240(+189 KiB — 시험 그림 배열 포함). 호스트 검사(따뜻한 전역 캐시) 8~9초. 체인 toolkit 388 · 345초(단계 A 326 · 329초
— 판정 30~34로 약 +20~60초, 회차 차이가 크다).
115. Chromium(Debian trixie 156.0.8078.79, 묶음 browser — CR-M1, TCG 한 CPU · `-m 2048`, 1280 × 800 배율 1). 화면 셸에서 `tars-browser file://…`을 친 뒤 첫
`wl> commit id=1 buf=636x772`까지 콜드 22초(부하 없음) · browser 체인 25초(두 판 같음, 체인 상한 60초) · 웜(같은 부팅의 둘째) 6~8초. 프로세스 13개, 게스트 `free -m` used 541 ·
buff/cache 1,174 MiB, QEMU 프로세스 RSS 2.27 GiB(VmHWM 2.36 — 게스트 페이지 캐시까지 찬다. 루트 게이트의 lane 셈 1 GiB의 두 배가 넘어 기본 메모리 2048 이상인 체인을
한 줄에 묶는다). 묶음 browser 파일 2,811 · 풀린 740 MiB · zstd15 294 MiB(base와 같은 것만 지움 — gpu · media와 겹친 것까지 지우면 228, noto Serif CJK를 빼면 188,
글꼴 없이 159), 홈 디스크(base · gpu · media · browser) 836 MiB, `mkfs.ext4 -d` 2초. 거두기는 snapshot.debian.org에서 browser 약 3분, debian 묶음 아홉 전부 1,262초
(base 하나가 약 6분), 캐시 상태의 `make dev-layers` 149 → 156초. 한글 상자(690, 415, 170 × 75): noto-cjk 글자 잉크 2,619 · 색 177가지, 두부(noto 없음) 잉크 2,649 ·
색 23가지 — 잉크 수가 아니라 색 가짓수가 가른다. `--no-first-run`이 없으면 새 프로필의 첫 실행에 Debian `master_preferences`가 먹어 북마크 줄 · 안내 줄로 페이지 원점이
(644, 107) → (644, 197). 렌더러는 화면 셸(같은 uid)에서 `/proc/<pid>/status`(`Seccomp: 2`, `NSpid: 173 14 1`) · `uid_map`(`1000 1000 1`, 브라우저 `0 0 4294967295`) ·
`ns/user` 모두 읽힌다. Chromium의 공유 메모리는 memfd이고 `/dev/shm`을 붙여도 그 안에 아무것도 안 만든다(`/tmp/org.chromium.Chromium.*`은 ProcessSingleton 소켓 자리).
체인 browser 354 · 358초(`make check`, dev-layers 캐시 확인 약 156초 포함).
116. 자식(subsurface) 합성의 비용(WY-M7 단계 A, TCG 한 CPU · ReleaseSafe, 1280 × 800 배율 1, `wl> tree id= kids= x y w h us=` 줄 — 부모 복사 + 자식 섞기). Chromium의
주소창 bubble(454 × 89 ARGB, 반투명 그림자)이 처음 보인 통째 옮기기 616 × 752가 17,459 µs — 부모만의 통째 옮기기(같은 창, 같은 부팅) 1,021 ~ 1,234 µs의 열다섯 배쯤이고,
그 차이가 자식 한 장의 premultiplied over(약 4만 픽셀, 픽셀마다 나눗셈 셋 — 0.4 µs/px)다. bubble이 떠 있는 동안 부모의 캐럿 깜빡임(1 × 17)은 그 자리만 부모를 다시 옮기고
자식을 다시 섞어 26 ~ 34 µs(구멍 없음 — `cr-bubble-2x.png`), 툴바 쪽 부분 495 × 246은 1,040 µs, 자식 안의 줄 하나(410 × 34)는 353 µs. 자식이 매핑 · 해제 · 크기 바뀜이면
통째로 간다(그 프레임만). tars-wl-test의 불투명 64 × 64 자식은 통째 616 × 752에 695 ~ 1,760 µs(wayland 체인). 섞기는 정수 루프 그대로다 — 메뉴 한 장(412 × 735, 단계 B)이면
약 12만 픽셀이라 같은 셈으로 50 ms 안팎이 될 것으로 보았으나 단계 B의 1:1 길(나눗셈 없음 · 알파 FF는 복사)로 117의 숫자가 됐다.
117. popup 합성(WY-M7 단계 B, TCG 한 CPU · ReleaseSafe, 1280 × 800 배율 1, `wl> popup id= pop= paint … us=` — popup 한 장의 섞기, 처음 두 번). Chromium 156의 앱 메뉴
118. Chromium의 망 · 클립보드 · 주소창 한글 · 풀스크린(CR-M2, TCG 한 CPU · `-m 2048`, 1280 × 800 배율 1, Chromium 156). 망: SLIRP `restrict=on`에서도 DHCP가 돌고
(`eth0: offered 10.0.2.15 from 10.0.2.2`, 기다릴 줄 `terminal: link> state eth0 up=1 v4=1`은 셸 프롬프트 전에 선다) 게스트의 `curl http://1.1.1.1/`은 곧바로 종료 코드 7,
guestfwd의 stub만 받는다. net은 첫 화면을 안 바꾼다(명령 → `commit buf=636x772` 체인에서 25 ~ 30초). `10.0.2.100/net.html` Enter → 0.4초 뒤 stub에 `GET /net.html HTTP/1.1`,
1 ~ 2초 뒤 `GET /favicon.ico`, 그 뒤 요청 줄 없는 연결 하나(Chromium의 미리 연결), HTTPS를 먼저 시도한 흔적 없음. 주소창 한글: `Cmd+L` → `ti enable` 1.1초 안, `m f s` →
preedit `ㅎ` · `하` · `한`, 한/영 끄기 → `commit=한` · 곧 `ti disable`, Enter → 1.1초 안 제목. 주소창 글자 상자(20 × 14)는 잉크 71 · 색 37가지(판정 3의 하한 60을 못 쓴다),
preedit 밑줄 13픽셀 → 확정 뒤 0. Chromium이 preedit을 다시 그리기까지 TCG에서 1초가 모자랐다. 클립보드: 복사된 주소는 퍼센트 인코딩(`?q=%ED%95%9C`)이고 http 주소는
scheme이 붙는다(`http://10.0.2.100/net.html`, 26바이트). 셸 → Chromium의 `receive` 뒤 붙인 글은 비동기로 들어간다 — 곧바로 친 Enter는 빈 주소창에서 끝났다(자동 완성
bubble이 매핑된 뒤 친다). 풀스크린: `Cmd+Ctrl+F` → maximized 1280 × 800 버퍼(그림자 없음, 탭 줄 · 주소창이 살아 페이지 원점 (0, 88)), F11 → fullscreen(원점 (0, 0)),
되돌리면 column 원점 (644, 107) 그대로(전에 F11의 10픽셀 잘림은 사라졌다). 옮긴 첫 프레임 12 ~ 19 ms(옛 버퍼를 새 자리 가운데에), 새 크기의 첫 commit까지 145 ~ 318 ms,
되돌리기 38 ~ 71 ms(셸 프레임 통째, 체인 안 한 번은 170 ms) · 292 ~ 1,100 ms. tars-wl-test는 7 ~ 10 ms · 27 ~ 34 ms, 되돌리기 55 ~ 57 ms · 93 ms. 크기가 바뀌어 닫힌
popup(`done why=resize`)을 Chromium은 다시 열지 않는다. 배율 2: 자기 workspace는 논리 640 × 400(`set_min_size(500)`을 넘는다) · 버퍼 1280 × 800 bs 2, 46.7 ms · 310 ms.
체인 browser 단독 389 ~ 441초(`make check`, dev-layers 캐시 확인 포함 — CR-M1 · WY-M7의 414초와 같은 범위: 새 장면이 약 25초, 첫 화면이 net 부팅에서 몇 초 늘었다),
장면 7 · 8 · 9 · 10 · 11이 5 ~ 6 · 6 · 4 ~ 5 · 1 ~ 2 · 4 ~ 5초. 같은 때 루트 게이트(단계 A 뒤)의 browser 76초 · lanes 1,657초.
412 × 684(그림자 포함, 경계에 잘린 것) 1,073 ~ 1,119 µs, 문맥 메뉴 343 × 367 606 ~ 7,231 µs(둘째는 Chromium이 다시 그린 버퍼), 하위 메뉴 396 × 248(셸 column 위) 506 ~ 1,479 µs,
`<select>` 99 × 130 65 ~ 99 µs, 툴팁 234 × 26 98 ~ 185 µs. `blendClip`의 k == bs 길(나눗셈 없이 같은 자리, 알파 FF는 그대로)이 단계 A의 0.4 µs/px을 약 0.004 µs/px로
줄였다 — 반투명은 그림자 띠뿐이다. popup이 보이는 동안 프레임은 통째다(셸 pane 위에 걸치고 밑을 따로 들지 않는다) — browser 체인의 문맥 메뉴가 열린 동안 `wl> frame full`
26 ~ 54 ms(메뉴 없는 통째 첫 프레임은 137 ms). 배율 2(논리 640 × 400)에서 문맥 메뉴 bs 2(366 × 119 버퍼 — 아래 경계에 걸려 resize_y로 71줄) 947 ~ 1,015 µs.

119. 103의 예외 — ELF의 ISA note(TU-M2). janet 1.43.1의 실행 파일은 `readelf -n`에 `x86 ISA needed: x86-64-baseline, x86-64-v2, x86-64-v3`가
있다. glibc 로더가 실행 전에 CPUID와 대조해 `-cpu SandyBridge`에서 `janet: CPU ISA level is lower than required`로 거절한다 — TCG가 AVX2를
실행할 수 있어도 그 앞에서 멈추므로 체인이 잡는다. note가 없는 x86-64-v3 빌드(duckdb 2.0.1)는 로더를 지나지만 `--version`부터 BMI2 `mulx`에서
`trap invalid opcode`였다 — SandyBridge의 TCG가 막는 명령도 있다(103의 bun은 막히는 명령에 안 닿았을 뿐이다). 받을 때
`readelf -n <exe> | grep "ISA needed"`를 함께 보고, 체인에서 실제로 한 번 부른다.

120. CPUI로 그리는 GUI 앱(CA-M0 · CA-M1, TCG 한 CPU · `-m 2048` · 기본 `qemu64`(AVX 없음), 1280 × 800 배율 1, browser 묶음 위, 사용자 cruser 화면 셸).
`.deb` 둘의 실행 파일은 NEEDED가 glibc · `libgcc_s.so.1` · `libutil.so.1`뿐이고 Wayland · xkbcommon · fontconfig는 dlopen이다(`verify> browser: … elf=641 unresolved=0`).
최대 기호 판 Winc 0.3.798 `GLIBC_2.28` · Plinth 0.0.10 `GLIBC_2.39`. ISA note 없음, `mulx` · `shlx` 0, `%ymm` 2,942(winc) · 2,591(plinth)과 `cpuid` 18 —
AVX 길은 실행 중 판별이다(`qemu64`에서 그리고 저장한다). 묶음 browser `zstd15` 294 → 316 MiB(+22, winc 31 MB · winc-pty 0.6 MB · plinth 22 MB 압축 전).
`make dev-layers`(hook 파일이 굽기 해시에 들어 열다섯 묶음을 다시 굽기, 거두기는 캐시) 4분 24초. 셸 명령에서 616 × 752 첫 commit까지 Winc · Plinth 3초(체인,
PATH의 링크) · 5.1 · 5.4초(CA-M0, 긴 경로를 치는 시간 포함). RSS Winc 34.8 MB(뜬 직후) · 35.6 ~ 37.9 MB(편집 뒤), Plinth 33.3 ~ 33.8 MB, CPUI `hello` 예제 19.7 MB.
첫 blit만 통째이고 그 뒤는 바뀐 사각형만(`hello`의 버튼 102 × 42 · 입력 줄 506 × 80, 33 ~ 111 µs). 두 앱 다 셸의 job에서 떨어져 돈다(`fish: Job … has ended`가
곧 찍힌다). 저장 바이트: Winc는 끝 줄바꿈 없이 · Plinth는 새 문단 앞에 빈 줄을 두고 끝 줄바꿈 없이(browser 체인 판정 12 · 13의 `CA_*_BYTES`). 체인 browser 단독
499초(`make check`, 판정 12 · 13 포함). 망 없는 부팅에서 두 앱의 stderr는 0줄 — 업데이트 확인(appcast)과 dbus session bus 없음이 조용하다.
