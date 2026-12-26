---
name: phase4b-verify
description: "Phase 4-B: Test Harness, 6개 Fault Injection, 7개 Simulink Test 케이스 생성 및 FTTI 자동 검증 실행."
---

# Phase 4-2: Test Harness, Fault Injection 및 7개 FTTI 검증 실행

`07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml` Section 2, `07_Revisions/02_1_EgasArch_RevA_Campaign.sysml`, `05_VandV/05_2_EgasArch_Verification.sysml`을 기반으로 `08_Outputs/egas_reva_mw/scripts/build_04b_verification.m`을 제안(Propose)하고 실행해 줘:

1. `EGAS_RevA_Arch`에 테스트 하네스 `08_Outputs/egas_reva_mw/tests/EGAS_RevA_FTTI_Harness.slx` 생성 (3.0 s, 정상 주행 페달/CAN 입력 프로파일 포함).
2. 6개 고장 주입(Phase 0 결과에 따라 Simulink Fault Analyzer 또는 Fault Injection Switch 사용, 모두 `t = 1.0 s` 주입):
   - `FLT-01` (`Fault_PVS1_Bias`): `HW_PedalSensor/pvs1Signal`, `+15.0%` bias
   - `FLT-02` (`Fault_L1_TorqueDemandBias`): `LC02_L1Control/torqueDemandOut`, `+60.0 Nm` bias
   - `FLT-03` (`Fault_TPS1_Drift`): `HW_ThrottleActuator/tps1Signal`, `15.0%` gainDrift
   - `FLT-04` (`Fault_Throttle_StuckOpen`): `HW_ThrottleActuator/actualThrottleAngle`, `45.0%` stuckAtValue
   - `FLT-05` (`Fault_ExtCAN_Timeout`): `Conn_Vehicle_CAN/torqueInterventionMsg`, signalLossTimeout
   - `FLT-06` (`Fault_MCU_QnA_Hang`): `HW_MCU/spiQnaAnswerOut`, executionHang
3. `08_Outputs/egas_reva_mw/tests/EGAS_RevA_FTTI_Tests.mldatx` 생성:
   - Suite 1 (`Nominal_Baseline`): `TC_NOM01_NominalDriving` (`NormalOperation` 유지)
   - Suite 2 (`PSM_FTTI_Verification`):
     `TC_PSM01_PVS_Deviation`, `TC_PSM02_TorqueExcess`, `TC_PSM03a_TPS_Drift`,
     `TC_PSM03_ThrottleStuck`, `TC_PSM04_ExternalCanTimeout`, `TC_PSM05_L3_ShutOff`.
   - 각 케이스에 `measuredFdti`, `measuredFrti`, `measuredFtti`, `measuredFttiPhysical` 타이밍 판정과 Safe State 래치 어서션, 그리고 `EGAS_RevA_Requirements.slreqx`의 `verifies` 링크를 연결.
4. `run_matlab_test_file`로 전체 테스트 스위트를 실행하고, 7개 케이스별 `FDTI / FRTI / FTTI / FTTI_Physical` 실측치, 예산 대비 마진, Pass/Fail 결과, RTM 리포트 파일 경로를 표로 정리해 줘.
