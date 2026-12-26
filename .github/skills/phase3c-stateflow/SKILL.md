---
name: phase3c-stateflow
description: "Phase 3-C: 나머지 4개 Stateflow(LC01, SUD_L2_4, SUD_L2_5, LC06) 구현 및 멀티레이트 통합 검증."
---

# Phase 3-C: 나머지 4개 Stateflow 차트 구현 및 전체 통합

`03_Logical/04_EgasArch_LwB_Logical_Behavior.sysml`과 `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml` 기준으로 남은 4개 Stateflow 차트를 `08_Outputs/egas_reva_mw/scripts/build_03c_remaining_sf.m`으로 제안(Propose)하고 실행해 줘:

1. `SW_LC01_PvsDiag.slx` (`SM_LC01_PvsDiagnostics`, 10 ms, self-healing):
   - 상태: `pvsHealthy` → `pvsDeviationPending` → `pvsFaultConfirmed`.
   - 가드: `abs(pvs1 - pvs2) > K_PVS_DevLimit_pct`가 `after(K_PVS_ConfirmTime_s, sec)` 지속.
2. `SW_SUD_L2_4_ExtGuard.slx` (`SM_SUD04_ExternalRequestGuard`, 10 ms, self-healing):
   - 상태: `externalMonitoringNominal` → `externalFaultLatched`.
   - 가드: `e2eCrcInvalid || aliveCounterFrozen`가 `after(K_EXT_ReqTimeout_s, sec)` 지속.
3. `SW_SUD_L2_5_ThrottleDiag.slx` (`SM_SUD05_ThrottleActuatorDiag`, 10 ms, powerCycleOnly):
   - 상태: `throttleHealthy` → `tpsOrTrackingPending` → `icoFaultConfirmed`.
   - 가드: `(abs(tps1 - tps2) > K_TPS_DevLimit_pct) || (abs(cmdAngle - actualAngle) > K_THR_TrackErrLimit_pct)`가 `after(K_TPS_ConfirmTime_s, sec)` 지속.
4. `HW_LC06_L3Monitor.slx` (`SM_LC06_L3Monitor`, 40 ms discrete, powerCycleOnly):
   - 상태: `monitoringNominal` → `faultCounting` → `shutOffLatched`.
   - 가드: Prio 1 `wrongAnswerCount >= K_L3_WrongAnsMax_cnt`, Prio 2 `qnaAnswerReceived == false`가 `after(T_L3_QnaCycle_s, sec)` 지속.
   - `Conn_SPI_QnA`의 10 ms ↔ 40 ms Rate Transition에서 샘플 타임 충돌이 없는지 확인.

전체 12개 Behavior가 연결된 `EGAS_RevA_Arch`에서 `Update Diagram` 에러 0건과 정상 주행 3.0초 시뮬레이션 결과를 보고해 줘.
