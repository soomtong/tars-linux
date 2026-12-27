# RN-M0 — tars-rain-demo: 렌더러 · 20초 영화 · initrd와 게이트

Date: 2026-12-27
Design: `docs/specs/2026-12-27-tars-rain-demo-design.md`
Status: 구현 끝(2026-12-27). `make quick` PASS, display 체인 단독 PASS(14분 23초). 루트 게이트는 안 돌렸다 — `out/`의 실기용 ISO를 지운다. 실기 확인 전. lead 직접.

## 할 일

1. `rain/` — `build.zig`(게스트 바이너리 · `test` · `host`), `src/`(domain · effect), `src/shaders/`.
2. 묶기 — `terminal/prepare.sh`가 짓고 `kernel/make_initrd.sh`가 `/usr/bin`에 넣는다(strip 목록 · 라이브러리 검사 포함). `Makefile` · `check.sh`의 clean, `.gitignore`.
3. 검사 — `quick_check.sh`에 fmt · ast-check · `zig build test install`, `display/check.sh` 판정 11 · 15b.
4. 문서 — `docs/help/desk.md`, initrd 기준 표, completed, carryover.

## 영상만 뽑는 법(개발 기계)

`zig build host`가 이 기계용 `zig-out/bin/rain-host`를 만든다. macOS에서는 ANGLE의 libEGL을 `TARS_RAIN_EGL`로 준다(Electron 앱 안에 있다).

    rain-host --video - --size 1920x1080 | ffmpeg -i - -c:v libx264 -crf 14 -pix_fmt yuv420p rain.mp4
    rain-host --still 10.4 a.ppm

Linux에서는 `libEGL.so.1`을 스스로 찾는다. GPU가 없으면 `--allow-software`.

## 결과

1. 글자가 읽히는 때: 1080p 영상을 0.1초마다 macOS Vision으로 읽으면 9.9~10.8초에만 VACANCY 일곱 글자가 다 읽힌다. 그 밖의 20초에는 낱말이 안 나온다.
2. 처음 판은 가는 날 뒤와 녹는 동안에도 사람 눈에 읽혀 1초가 약 2.5초였다. 날이 남기는 막(`residue` 0.80)과 다시 덮이는 빠르기(`soaking`)로 고쳤다.
3. UHD 630의 셈(design 표)이 처음 45ms였다. 노이즈 표 · 외적으로 재는 날 · `textureLod` · bokeh 표본 16으로 약 25ms가 됐다. 그림의 차이는 안 보인다.
4. 첫 장면으로 값을 잴 때 빛이 비어 있으면 바닥 반사 갈래를 안 타 싸게 나온다. 빛 한 겹을 쌓고 잰다.
5. 차 안의 알갱이는 빛이 지나온 유리의 자리를 흔든 방향으로 평균 낸 탓이었다(약 5mm의 잡음). 가운데 방향으로만 구한다.
6. Linux arm64 컨테이너의 Mesa 25.0.7에서: llvmpipe로 `--still`이 Mac과 같은 그림, SDL3 offscreen으로 재생 · 빛을 쌓는 중의 SIGTERM · 거절(1) · 사용법이 섰다.
   iris(drm-shim 0x9bc5)가 셰이더를 다 받는다.
7. 바이너리는 strip 뒤 741,800 B. NEEDED는 `libc` · `libdl`.
8. 사용자의 둘째 요청(같은 날): 시계 "AM 02:00" · 간판에 초점이 맞을 때 흐림 · 되풀이 · 현재 시각. 두 바퀴 영상에서 둘째 바퀴도 29.9~30.8초에 읽힌다.
   SDL3 offscreen에서 38초를 되풀이하다 SIGTERM에 끝났고(0), `TZ=KST-9`와 `TZ=UTC`의 시계가 아홉 시간 달랐다.
