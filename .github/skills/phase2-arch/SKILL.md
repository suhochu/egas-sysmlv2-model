---
name: phase2-arch
description: "Phase 2: System Composer 계층 아키텍처(EGAS_RevA_Arch.slx), 10개 커넥터 및 Allocation(EGAS_RevA_Alloc.mldatx) 생성."
---

# Phase 2: System Composer 아키텍처 및 SW-to-HW Allocation 구축

아래 6개 SysML v2 파일을 읽고 `08_Outputs/egas_reva_mw/scripts/build_02_arch.m`과 `build_02_alloc.m` 설계안을 먼저 제안(Propose)해 줘:
- `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml` (Section 1, 1.3, 1.4, 1.5, 1.6)
- `03_Logical/02_1_EgasArch_Lwb_Logical.sysml`
- `03_Logical/03_EgasArch_Lwb_L2Monitor.sysml`
- `04_Techincal/01_egasarch_Tv_hardware.sysml`
- `04_Techincal/02_egasArch_Tv_Tasks.sysml`
- `04_Techincal/03_egasArch_Tv_Deployment.sysml`

구현 요구사항:
1. `08_Outputs/egas_reva_mw/arch/EGAS_RevA_Arch.slx` (`build_02_arch.m`):
   - `EGAS_RevA_Dict.sldd`와 `EGAS_Safety_Profile.xml` 연결.
   - Solver: Fixed-step `ode3`, `fundamentalSampleTimeSec = 0.001`, `startTimeSec = 0.0`, `stopTimeSec = 3.0`, `enableMultiTasking = true`.
   - 루트(`EGAS_RevA_System`) 하위 계층 구축:
     * `EGAS_Logical_SW_Arch` (`LogicalSystem`) → `EGAS_ECU_SW` (`ECU`): `LC01_L1InputDiagnostics`, `LC02_L1Control`, `LC03_L2Monitor_SUD`(`SUD_L2_1`~`SUD_L2_6`), `LC04_L2Reaction`, `LC05_L2OutputStage`, `LC06_L3Monitor`.
     * `EGAS_HW_Platform` (`HardwarePlatform`): `HW_PedalSensor`, `HW_MCU`, `HW_L3_ASIC`, `HW_PowerStage`, `HW_ThrottleActuator`, `Plant_EngineTorque`.
   - 10개 바인딩 커넥터(`Conn_PVS_ADC`, `Conn_TPS_ADC`, `Conn_ENG_ADC`, `Conn_Vehicle_CAN`, `Conn_SPI_QnA`, `Conn_MCU_to_PwrStage`, `Conn_L2_ICO_Hardwired`, `Conn_L3_ShutOff_Hardwired`, `Conn_PwrStage_to_Throttle`, `Conn_PwrStage_to_FuelInj`) 연결 및 `Conn_SPI_QnA`에 `10 ms ↔ 40 ms` `deterministicDataTransfer` 멀티레이트 속성 명시.

2. `08_Outputs/egas_reva_mw/arch/EGAS_RevA_Alloc.mldatx` (`build_02_alloc.m`):
   - `LC01~LC04` → `HW_MCU` (`MCU_10ms_L1` Prio 2 / WCET 2 ms, `MCU_10ms_L2` Prio 3 / WCET 2 ms, `MCU_10ms_L2React` Prio 4 / WCET 1 ms)
   - `LC05` → `HW_PowerStage` (1 ms discrete)
   - `LC06` → `HW_L3_ASIC` (`L3_ASIC_40ms`, 40 ms, Prio 1, WCET 1 ms)

승인 후 `check_matlab_code` → `run_matlab_file`로 실행하고, 컴포넌트 수·포트 수·미연결(dangling) 포트 수(0건 확인) 및 Allocation 커버리지(6/6 = 100%)를 표로 보고해 줘.
