# TARS Rain Demo — Design

접두사: RN

Date: 2026-12-27
Status: RN-M0 · RN-M1(빛과 재질의 디테일, 비용 줄이기) 구현 끝, 실기(i5-10600 · UHD 630) 확인 전. plan `docs/plans/2026-12-27-tars-rain-demo-rn-m0.md` · `-rn-m1.md`.
결정은 사용자(2026-12-27): 데모용 앱을 하나 더 만든다. 새벽 2시 폭우, 모텔 밖에 세운 차의 운전석, 20초. 네온은 앞유리 너머의 붉은 얼룩으로만
보이고, 와이퍼가 한 번 지나가면 1초 동안 NO VACANCY가 읽히고, 글자가 다시 빗속으로 녹는다. TARS dev의 언어로 GPU 렌더러를 직접 짠다.
대상은 Intel 10세대 내장 그래픽이고, GPU가 없거나 기능이 모자라면 까닭만 말하고 끝나도 된다.

## 무엇을 만드나

`tars-rain-demo` 하나. `tars-gpu-demo`(DY-M2)와 같은 사슬이다 — Zig, x86_64 glibc 동적, initrd의 `/usr/bin`, `libSDL3.so.0`은 gpu 묶음의 것을
dlopen, 화면은 `tars-fullscreen`이 비켜 준다. 엔진 · 그림 파일 · 글꼴 파일은 없다. 장면은 전부 셰이더와 Zig 안의 치수다.

## 결정

1. 언어는 Zig. 저장소의 앱이 다 Zig이고, `tars-gpu-demo`가 SDL3를 dlopen하는 길이 이미 서 있다.
2. API는 OpenGL ES 3.0 + `EXT_color_buffer_float`. gpu 묶음의 Mesa(iris)와 개발용 Mac(ANGLE)이 같은 셰이더를 받는다. compute는 쓰지 않는다.
3. 코드는 domain과 effect로 나눈다(사용자의 코드 원칙 — "Be pragmatic with effects. Be uncompromising with the domain.").
   - domain은 GL도 시계도 모르는 순수한 파일이다: `story`(각본) · `glass` · `wiper` · `motel`(치수) · `water`(물방울) · `dash_clock` · `pacing` · `args` · `gpu`(받아들일 조건).
   - effect는 `gl` · `pass` · `renderer` · `screen_sdl` · `screen_egl` · `main`이다. 실패는 전부 error 값으로 `main.explain`까지 올라와 한 줄이 된다.
   - "날이 간판을 다 닦는다"는 각본의 전제라 `story.zig`의 comptime 검사다. 치수를 바꿔 어기면 컴파일되지 않는다.
4. 치수는 Zig에만 있다. 셰이더의 `GLASS_*` · `SIGN_*` · `BLADE_*`는 `renderer.makePrelude`가 만들어 붙인다.
5. 바깥의 빛은 path tracing으로 한 번 쌓고(40겹) 잡음을 지운다(RN-M1). 장면은 서 있고 바뀌는 것은 네온의 밝기뿐이라, NO · VACANCY · 나머지로 나눠 쌓고 프레임마다
   밝기만 곱해 더한다(빛은 선형이다).
6. 물은 높이장 하나다. CPU가 물방울(고임 · 병합 · 흐름 · 와이퍼)을 셈하고 GPU가 자취 · 물막을 이어, 두께의 기울기로 시선을 Snell 굴절시킨다.
   물방울 안에 뒤집힌 간판이 맺히는 것은 따로 그린 것이 아니라 굴절의 결과다.
7. 글자가 읽히는 시간은 물막의 두께가 정한다(`story.soaking`). 흐림 효과로 가리지 않는다.
8. 느린 GPU에서는 가장 비싼 순간(간판에 초점이 맞은 때)의 값을 재서 60장을 고르고, 안쪽 해상도가 80% 아래로 내려가야 하면 30장으로 바꿔 해상도를 지킨다(`pacing.planFor`).
   그리기가 늦으면 박자를 건너뛸 뿐 영화는 20초다.
9. CPU로 그리는 드라이버(llvmpipe 등)는 거절한다. `--allow-software`는 검사용이다.
10. 화면에서는 끝내라고 할 때까지 되풀이한다(사용자, 2026-12-27). 끝과 처음이 다 검은 화면이고 유리의 물은 이어지므로 바퀴마다 물방울이 다르다.
    `--video`는 한 번이고 `--seconds N`이 길이를 정한다.
11. 시계는 "AM 02:00" 꼴이다. 화면에서는 이 기계의 현지 시각(셸의 `TZ`), 파일에서는 늘 AM 02:00이라 같은 영상이 나온다. 간판에 초점이 맞는 동안
    숫자가 흐려진다(사용자) — 시계는 앞유리와 거의 같은 거리다. 흐림의 크기는 바깥의 것보다 작게 골랐다(`clock_blur`).
12. GPU 데모 판(base · gpu)의 첫 패널이 스스로 띄우는 것은 이 데모다(사용자, 2026-12-27 — DY design 결정 12의 `tars-gpu-demo`를 바꾼다). 실패하면 까닭 한 줄을 셸에 보인다.

## UHD 630에서의 값(추정 — 실기로 재지 않았다)

Mesa 25.0.7의 iris를 drm-shim(`intel_noop_drm_shim`, PCI id 0x9bc5)으로 띄워 실제 Gen9 컴파일 결과를 읽었다(`INTEL_DEBUG=fs`). 셰이더가 다 받아들여지고
spill이 없다는 것까지가 실측이고, 아래 시간은 셈이다.

| pass | 픽셀(1080p) | 처음 명령/픽셀 | 지금 |
|---|---|---|---|
| scene | 2.4M | 1408 | 820 |
| height | 2.6M | 1072 | 399 |
| composite | 2.1M | 1092 | 약 880(날 · 시계 갈래 포함) |
| film | 0.66M | 834 | 413 |
| bokeh | 2.1M | 349 | 200 |

EU 24 · 1.2GHz의 연산 한도(초당 약 2,300억 채널)로 나누면 처음은 약 45ms, 지금은 약 25ms가 하한이다. 텍스처 읽기와 메모리가 더 들므로
1080p 30장이 목표이고 안쪽 해상도가 조금 내려갈 수 있다. 시작할 때 빛을 쌓는 데 10초 안팎 검은 화면일 것으로 본다(Mac M1 Max의 0.5~0.8초에 연산 능력의
비를 곱한 셈). 가장 크게 준 것은 노이즈의 난수를 픽셀마다 셈하지 않고 256 × 256 표에서 읽게 한 것이다 — Gen9의 32비트 정수 곱셈이 비싸다.

위 표와 셈은 RN-M0의 것이다. RN-M1은 맑은 순간을 약 9%, 빗속 장면을 약 37% 줄였다(M1 Max 4K 실측, plan RN-M1). UHD 630에서도 같은 비율일지는 모른다.

## 검사

- `zig build test`(`make quick`이 부른다): 각본(한 번 닦고 약 1초 읽히고 녹는다) · 날이 간판을 닦는가 · 물의 양 · 받아들일 조건 · 박자.
- display 체인: 판정 11(묶음이 없으면 까닭과 1), 판정 15b(QEMU에서 KMSDRM · GLES 3 문맥을 열고 llvmpipe를 보아 거절하고 화면을 돌려준다).
- 그림은 체인이 보지 않는다. TCG의 llvmpipe로는 빛을 쌓는 데만 너무 오래 걸린다. `--video` · `--still`로 뽑아 사람이 본다.

## 남은 위험

- 실기의 실제 초당 장수와 시작 시간. 볼 것은 carryover의 "RN-M0이 남긴 것".
