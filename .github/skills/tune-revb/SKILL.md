---
name: tune-revb
description: "FTTI 예산 초과(Test Fail) 시 병목 분해 및 SampleRev.B 파라미터 튜닝안 도출."
---

# FTTI 예산 초과 시 SampleRev.B 파라미터 튜닝

`08_Outputs/egas_reva_mw/tests/EGAS_RevA_FTTI_Tests.mldatx` 실행 결과에서 실패한 테스트 케이스의 신호 로그(고장 주입 시각, 디바운스 완료 시각, Safe State 천이 시각, 물리 토크 감쇠 시각)를 분석해 줘.
1. FDTI, FRTI, 플랜트 시정수(`P_THR_Tau_s`, `P_ENG_Tau_s`), 버스 지연(`transportDelay`) 중 어디서 병목이 발생했는지 분해해 표로 보여 줘.
2. `SampleRev.A` 파라미터(`K_SUD_ConfirmTime_s`, `l2MonitorTask` 주기 등) 중 어떤 값을 조정하면 `sg01Ftti (1.0 s)` 예산을 만족할지 `SampleRev.B` 변경안을 제안해 줘.
