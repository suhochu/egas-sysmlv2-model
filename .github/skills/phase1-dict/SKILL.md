---
name: phase1-dict
description: "Phase 1: SysML v2 모델에서 EGAS_RevA_Dict.sldd(파라미터/Bus/Enum)와 EGAS_Safety_Profile.xml 생성."
---

# Phase 1: Data Dictionary, Interface, Safety Profile 구축

아래 4개 SysML v2 파일을 읽고 `08_Outputs/egas_reva_mw/scripts/build_01_dict_and_profile.m` 설계안을 먼저 제안(Propose)해 줘:
- `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml` (Section 1.1, 1.1b, 1.2)
- `07_Revisions/02_EgasArch_SampleRevA.sysml`
- `00_Common/EgasArch_Common_Signals.sysml`
- `00_Common/EgasArch_Common_Catalog.sysml`

포함해야 할 산출물:
1. `08_Outputs/egas_reva_mw/data/EGAS_RevA_Dict.sldd`:
   - Calibration 파라미터 (Tunable, `Simulink.Parameter`):
     `K_SUD_ConfirmTime_s` (0.1, double, s), `K_PVS_DevLimit_pct` (5.0, double, %),
     `K_PVS_ConfirmTime_s` (0.05, double, s), `K_TPS_DevLimit_pct` (5.0, double, %),
     `K_THR_TrackErrLimit_pct` (7.0, double, %), `K_TPS_ConfirmTime_s` (0.05, double, s),
     `K_EXT_ReqTimeout_s` (0.1, double, s), `K_L3_WrongAnsMax_cnt` (3, int32).
   - Fixed Safety & Config 파라미터 (Non-tunable):
     `K_L3_QuestionCount_cnt` (12, int32), `T_L3_QnaCycle_s` (0.04, double, s),
     `K_LimpHomeTorqueLimit_Nm` (50, double, N*m), `sg01Ftti` (1.0, double, s),
     `p1Fdti` (0.5, double, s), `p1Frti` (0.3, double, s),
     `l3Fdti` (0.24, double, s), `l3Frti` (0.3, double, s).
   - Plant Contract 파라미터:
     `P_ENG_MaxTorque_Nm` (250, N*m), `P_ENG_IdleTorque_Nm` (15, N*m),
     `P_THR_LimpHomeAngle_pct` (8.0, %), `P_THR_Tau_s` (0.03, s),
     `P_ENG_Tau_s` (0.08, s), `P_VEH_NominalSpeed_mps` (16.7, m/s).
   - Enumerations: `EgasSafeState` (`NormalOperation=0`, `TorqueLimited=1`, `FuelCutOff=2`, `FullCutOff=3`).
   - Data Interfaces / `Simulink.Bus`: `EgasArch_Common_Signals.sysml`의 주요 신호 구조체 등록.

2. `08_Outputs/egas_reva_mw/data/EGAS_Safety_Profile.xml`:
   - `EGAS_Profile` 프로파일 및 10개 스테레오타입(`LogicalSystem`, `ECU`, `Level1`, `Level2`, `PowerOutputStage`, `Level3ASIC`, `HardwarePlatform`, `SensorHW`, `MCU`, `ActuatorHW`) 정의.
   - 공통 속성: `ASIL`, `SampleTimeSec`, `WCETSec`, `TaskGroupName`.

승인 후 `check_matlab_code` → `run_matlab_file`로 실행하고, 저장된 모든 엔트리와 스테레오타입 목록을 표로 검증 보고해 줘.
