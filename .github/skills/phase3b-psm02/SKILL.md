---
name: phase3b-psm02
description: "Phase 3-B: PSM-02 Torque Excess 1차 수직 슬라이스, Stateflow 3종 및 연속 플랜트 2종 구현."
---

# Phase 3-B: PSM-02 수직 슬라이스 및 플랜트 동역학 구현

`03_Logical/04_EgasArch_LwB_Logical_Behavior.sysml`, `00_Common/EgasArch_Common_Faults.sysml`, `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml`을 참고해 `PSM-02`(Torque Excess) 폐루프 경로와 연속 플랜트 2종을 구현하는 `08_Outputs/egas_reva_mw/scripts/build_03b_vertical_slice_psm02.m`을 제안(Propose)하고 실행해 줘:

1. 연속 플랜트 2종:
   - `EGAS_Plant_Throttle.slx`: 1차 지연(`P_THR_Tau_s = 0.03 s`). `throttlePowerEnabled == false`일 때 `P_THR_LimpHomeAngle_pct (8.0%)`로 복귀. 출력: `actualThrottleAngle`, `tps1Signal`, `tps2Signal`.
   - `EGAS_Plant_Engine.slx`: 스로틀 각도 → 토크 맵(`P_ENG_IdleTorque_Nm = 15 Nm` ~ `P_ENG_MaxTorque_Nm = 250 Nm`) + 1차 지연(`P_ENG_Tau_s = 0.08 s`). 연료 차단(`fuelInjectorDriveCmd == 0`) 시 토크를 `P_ENG_IdleTorque_Nm` 이하로 감쇠.
2. `SW_LC02_L1Control.slx`, `SW_SUD_L2_1_PermTorque.slx`, `SW_SUD_L2_2_ActTorque.slx`, `SW_SUD_L2_6_Coordinator.slx`:
   - 페달 입력 기반 요구 토크, 허용 토크, 실제 추정 토크 계산 및 안전 상태 조정 로직 구현.
3. Stateflow 3종 (Action Language = MATLAB):
   - `SW_SUD_L2_3_ExcessJudge.slx` (`SM_SUD03_ExcessJudge`, 10 ms, self-healing):
     상태: `normalMonitoring` → `excessPending` → `excessConfirmed`.
     전이 가드: `actualTorque > permissibleTorque`가 `after(K_SUD_ConfirmTime_s, sec)`(0.1 s) 지속 시 확정.
   - `SW_LC04_L2Reaction.slx` (`SM_LC04_L2Reaction`, 10 ms, powerCycleOnly):
     상태: `normalPassThrough` → `stage1TorqueLimited` (`safeStateRequestIn == true`, Prio 2) / `stage2FuelCutOff` (`icoRequestIn == true`, Prio 1).
   - `HW_LC05_OutputStage.slx` (`SM_LC05_L2OutputStage`, 1 ms discrete, powerCycleOnly):
     상태: `activeOutput` → `injectionCutOff` (`l2IcoIn == true`, Prio 2) / `latchedShutOff` (`l3ShutOffIn == true`, Prio 1) → `ignitionOffStopped` (`ignitionT15 == false`).

구현 후 `EGAS_RevA_Arch`를 3.0초 시뮬레이션해 정상 주행 시 `NormalOperation` 유지 여부와, `LC02` 출력에 임시로 +60 Nm 바이어스를 주었을 때 `TorqueLimited` 천이 및 토크 제한 동작을 확인해 줘.
