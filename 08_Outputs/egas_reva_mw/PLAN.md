# EGAS v6.0 `SampleRev.A` MathWorks Agentic Toolkit — 마스터 빌드 플랜

> SSoT: `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml` (및 `00_Common/`, `01_Requirements/`~`05_VandV/`)
> 산출물 루트: `08_Outputs/egas_reva_mw/`

## 0. Phase 0 — 환경 점검 및 초기화 (완료)

### 0.1 MATLAB / 툴박스 점검 결과

| 항목 | 값 |
| --- | --- |
| MATLAB 버전 | R2026b Update 3 (26.2.0.3476561) |
| 라이선스 번호 | 533714 |
| OS | Microsoft Windows 11 Pro (Build 26300) |

| 필수 툴박스 | 설치 여부 | 버전 | 비고 |
| --- | --- | --- | --- |
| Simulink | ✅ 설치됨 | 26.2 (R2026b) | |
| System Composer | ✅ 설치됨 | 26.2 (R2026b) | |
| Stateflow | ✅ 설치됨 | 26.2 (R2026b) | |
| Requirements Toolbox | ✅ 설치됨 | 26.2 (R2026b) | |
| Simulink Test | ✅ 설치됨 | 26.2 (R2026b) | |
| Simulink Fault Analyzer | ✅ 설치됨 | 26.2 (R2026b) | Phase 4 Fault Injection을 네이티브 Fault Analyzer로 진행 (Variant 기반 대체 불필요) |

부가 설치 확인됨(필수는 아니나 활용 가능): MATLAB Test, Simulink Check, Simulink Coverage, Simulink Design Verifier, Simulink Variant Manager, Simscape, MATLAB/Simulink Report Generator, MATLAB/Simulink Copilot.

### 0.2 생성된 디렉터리 구조

```
08_Outputs/egas_reva_mw/
├── data/      EGAS_RevA_Dict.sldd, EGAS_Safety_Profile.xml
├── arch/      EGAS_RevA_Arch.slx
├── models/    SW_*.slx, HW_*.slx, EGAS_Plant_*.slx
├── reqs/      EGAS_RevA_Requirements.slreqx, EGAS_RevA_TraceLinks.slmx
├── tests/     EGAS_RevA_FTTI_Harness.slx, EGAS_RevA_FTTI_Tests.mldatx
├── scripts/   build_01_*.m ~ build_04_*.m
├── PLAN.md
└── TASKS.md
```

모든 하위 폴더는 MATLAB Path(`addpath(genpath(...))`)에 등록 완료.

---

## 1. Phase 1 — Data Dictionary & Safety Profile (`build_01_*.m`)

**목표**: `EGAS_RevA_Dict.sldd`에 파라미터/Bus/Enum을 생성하고 `EGAS_Safety_Profile.xml`(System Composer Profile)을 생성.

**SSoT 파라미터 바인딩(`@SlParameterBinding`, `03_EgasArch_RevA_MathWorksBinding.sysml`)**:

| 파라미터명 | 타입 | 단위 | 용도 |
| --- | --- | --- | --- |
| `K_SUD_ConfirmTime_s` | double | s | SUD 확인 시간 |
| `K_PVS_DevLimit_pct` | double | % | PVS 편차 한계 |
| `K_PVS_ConfirmTime_s` | double | s | PVS 확인 시간 |
| `K_TPS_DevLimit_pct` | double | % | TPS 편차 한계 |
| `K_THR_TrackErrLimit_pct` | double | % | 스로틀 추적오차 한계 |
| `K_TPS_ConfirmTime_s` | double | s | TPS 확인 시간 |
| `K_EXT_ReqTimeout_s` | double | s | 외부 요청 타임아웃 |
| `K_L3_WrongAnsMax_cnt` | double | count | L3 Q&A 오답 한계 |
| `K_L3_QuestionCount_cnt` | double | count | L3 Q&A 질문 수 |
| `K_LimpHomeTorqueLimit_Nm` | double | Nm | 림프홈 토크 제한 |
| `sg01Ftti` | double | s | Safety Goal FTTI |
| `p1Fdti` / `p1Frti` | double | s | PSM-01 FDTI/FRTI |
| `l3Fdti` / `l3Frti` | double | s | L3 FDTI/FRTI |
| `P_ENG_MaxTorque_Nm`, `P_ENG_IdleTorque_Nm`, `P_ENG_Tau_s` | double | Nm/Nm/s | 엔진 플랜트 파라미터 |
| `P_THR_LimpHomeAngle_pct`, `P_THR_Tau_s` | double | %/s | 스로틀 플랜트 파라미터 |
| `P_VEH_NominalSpeed_mps` | double | m/s | 차량 공칭 속도 |
| `T_L3_QnaCycle_s` | double | s | L3 Q&A 주기(40ms 태스크) |

**플랜트 스텁**: `Plant_ThrottleActuator`, `Plant_EngineTorque` (`@SlPlantStubBinding`).

**완료 게이트**: `.sldd` 내 파라미터/Bus/Enum 개수 == SysML 바인딩 수, 미정의 파라미터 0건, `EGAS_Safety_Profile.xml` 로드 성공.

---

## 2. Phase 2 — System Composer 아키텍처 (`build_02_*.m`)

**목표**: `EGAS_RevA_Arch.slx` (rootComponent `EGAS_RevA_System`)를 단일 모델 폐루프 시뮬레이션용 **물리 통합 실행 구조(방식 A)**로 생성. (구 `EGAS_RevA_Alloc.mldatx` SW→HW Allocation은 SW가 HW 내부에 직접 배치되므로 폐기)

**컴포넌트 계층**:
- `EGAS_RevA_System` 하위 물리 실행 블록 6개: `HW_PedalSensor`(`SensorHW`), `HW_MCU`(`MCU`), `HW_PowerStage`(`PowerOutputStage`, `LC05_L2OutputStage` 동작 담당), `HW_L3_ASIC`(`Level3ASIC`, `LC06_L3Monitor` 동작 담당), `HW_ThrottleActuator`(`ActuatorHW`), `Plant_EngineTorque`(`ActuatorHW`)
- `HW_MCU` 내부: `LC01_L1InputDiagnostics`, `LC02_L1Control`(`Level1`), `LC03_L2Monitor_SUD`, `LC04_L2Reaction`(`Level2`)
  - `LC03_L2Monitor_SUD` 하위: `SUD_L2_1_PermissibleTorque`, `SUD_L2_2_ActualTorque`, `SUD_L2_3_ExcessJudge`, `SUD_L2_4_ExternalRequestGuard`, `SUD_L2_5_ThrottleActuatorDiag`, `SUD_L2_6_SafeStateCoordinator`
- 모든 컴포넌트에 `SampleTimeSec`/`WCETSec`/`TaskGroupName` 설정, 모든 포트에 `EGAS_RevA_Dict.sldd` Data Interface 할당(Phase 1의 12개 + 내부 신호 Bus 15개 추가 = Interface 27개).

**13개 타이밍 커넥터**(`ConnectorTiming` 스테레오타입): 기존 물리 커넥터 10개 + `Conn_SPI_QnA_Question`, `Conn_PwrStage_ThrottleCmdTap`, `Conn_Throttle_to_Engine`(`actualThrottleAngle` → `Plant_EngineTorque.throttleAngleIn`, 스로틀→엔진 폐루프). `Conn_SPI_QnA*`는 10ms↔40ms 멀티레이트 속성 포함.

**완료 게이트**: 미연결 포트 0건, Interface 할당률 100%, `_MISSING_STEREOTYPE` 0건, `Update Diagram` 통과.

---

## 3. Phase 3 — Simulink/Stateflow Behavior 구현

### 3-A: 스텁 일괄 링크 (`build_03a_*.m`)
12개 Behavior(7 Stateflow + 2 Plant + 기타) 스텁을 아키텍처 리프 컴포넌트에 링크하고 `EGAS_RevA_Arch` `Update Diagram` 통과시킨다.

### 3-B: PSM-02 Torque Excess 1차 수직 슬라이스 (`build_03b_*.m`)
Stateflow 3종(`SM_LC04_L2Reaction`, `SM_LC05_L2OutputStage`, `SM_SUD03_ExcessJudge`) + 연속 플랜트 2종(`Plant_EngineTorque`, `Plant_ThrottleActuator`) 구현, PSM-02 FTTI 1차 검증.

### 3-C: 나머지 Stateflow 구현 (`build_03c_*.m`)
`SM_LC01_PvsDiagnostics`, `SM_SUD04_ExternalRequestGuard`, `SM_SUD05_ThrottleActuatorDiag`, `SM_LC06_L3Monitor` 구현 (10ms/1ms/40ms 멀티레이트), 래치 정책(`selfHealingAfterDebounce` / `powerCycleOnly`) 일치 검증.

**완료 게이트**: 7개 Stateflow 차트 lint 0 오류, 멀티레이트 통합 시뮬레이션 성공.

---

## 4. Phase 4 — Requirements, V&V, FTTI 검증

### 4-A: Requirements 동기화 (`build_04a_*.m`)
`EGAS_RevA_Requirements.slreqx`(`EGAS_v6_Safety_And_System_Reqs`, sysmlToSlreqx 동기화) + `EGAS_RevA_TraceLinks.slmx` 생성, RTM 보고서 생성.

### 4-B: 검증 (`build_04b_*.m`)
- 하네스: `EGAS_RevA_FTTI_Harness.slx`
- Fault Injection 6건: `Fault_PVS1_Bias`, `Fault_L1_TorqueDemandBias`, `Fault_TPS1_Drift`, `Fault_Throttle_StuckOpen`, `Fault_ExtCAN_Timeout`, `Fault_MCU_QnA_Hang`
- Simulink Test 케이스 7건: `TC_PSM01_PVS_Deviation`, `TC_PSM02_TorqueExcess`, `TC_PSM03a_TPS_Drift`, `TC_PSM03_ThrottleStuck`, `TC_PSM04_ExternalCanTimeout`, `TC_PSM05_L3_ShutOff`, `TC_NOM01_NominalDriving`
- FTTI(FDTI+FRTI) 자동 검증 (`@SltTimingAssessmentBinding`, `@SltSafeStateAssertionBinding`)

**완료 게이트**: 7개 테스트 케이스 Pass, FTTI 예산 내 충족. 예산 초과 시 `/tune-revb` 스킬로 병목 분해 및 파라미터 튜닝.

---

## 공통 빌드 계약 (모든 Phase)

- Solver: Fixed-step `ode3`, 기본 샘플타임 1ms, `t=[0,3]s`, Multitasking 활성화.
- 모든 빌드 스크립트는 멱등성 보장, 실행 전 `check_matlab_code` 정적 검사, 실행 중 오류 시 원인 분석 후 자가 수정.
- 각 Phase 종료 시 완료 게이트를 MATLAB 코드로 직접 검증하여 표로 보고.
