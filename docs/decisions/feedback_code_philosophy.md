---
name: feedback_code_philosophy
description: 코드 원칙 — 부수 효과 · 의존 · 실패를 드러내고 순수한 domain과 나눈다, domain의 말과 불변식을 코드에 적는다, 패턴의 기계적 도입은 하지 않는다(2026-12-27 사용자)
metadata:
  type: feedback
---

사용자(2026-12-27): "Effect-system flavor, DDD dogma" · "Be pragmatic with effects. Be uncompromising with the domain." 기존 구조를 먼저 이해하고, 동작을 지키며
작게 고치고, 언어의 관용구를 따르고, 불필요한 wrapper와 과설계를 피한다.

Why: 무엇이 바깥에 기대고 무엇이 규칙인지가 코드에 보여야 이해하며 갈 수 있다([[user_learning_goal]]).

How to apply:
- 새 코드는 처음부터 이 모양으로 쓴다. 첫 예는 `rain/`(RN-M0) — 순수한 domain 파일, 실패는 error 값으로 `main.explain`까지, 불변식은 comptime 검사.
- 이미 있는 TARS 코드를 한꺼번에 고치지 않는다. 필요하면 별도 서브프로젝트로 사용자에게 묻는다.
