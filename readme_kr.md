# EGAS v6.0 SysML v2 System & Functional Safety Architecture

**Standardized E-Gas Monitoring Concept (v6.0)**, **ISO 26262:2018**, **SPES 2020**, 그리고 **ISO/IEC/IEEE 42010**을 기반으로 구축된 전자식 스로틀 제어(EGAS) 시스템의 OMG SysML v2 모델 아키텍처 저장소입니다.

총 **42개의 `.sysml` 파일**(약 14,071 라인)로 구성되어 있으며, 벤더 중립적인 코어 아키텍처(`00_Common` ~ `06_Architecture_Governance`)와 실행 가능한 **MathWorks(System Composer / Simulink / Stateflow / Fault Analyzer / Simulink Test / Requirements Toolbox)** 및 **Formal Reasoner** 바인딩 계층(`07_Revisions`)을 엄격히 분리하여 설계되었습니다.

---

## 1. 프로젝트 핵심 목표 및 설계 원칙

본 모델은 `06_Architecture_Governance/06_1_EgasArch_Project_Objectives.sysml`에 정의된 5대 아키텍처 목표(`OBJ-PRJ-01` ~ `OBJ-PRJ-05`)를 따릅니다.

| 목표 ID | 명칭 | 핵심 내용 |
| :--- | :--- | :--- |
| **OBJ-PRJ-01** | SPES 2020 4-Viewpoint 아키텍처 | 요구사항(RV), 기능(FV), 논리(LV), 기술(TV) 4개 관점과 수직 추상화 계층(Layer 0 System ↔ Layer 1 `SUD-L2`) 분리 |
| **OBJ-PRJ-02** | ISO 26262 & EGAS v6.0 안전 개념 | `SG-01` (ASIL B, FTTI = 1 s) 기반 `FSR-01`~`07` 도출 및 L1/L2/L3 3계층 모니터링, 5개 End-to-End 안전 메커니즘(`LSM`/`PSM-01`~`05`)과 V-Model V&V 완결 |
| **OBJ-PRJ-03** | 도메인 분리 시맨틱 라이브러리 | 5개 벤더 중립 코어 라이브러리와 1개 독립 `MathWorksSemanticLibrary` 분리, 단방향 의존성(`Library → 00_Common → 01_~07_`) 강제 |
| **OBJ-PRJ-04** | Simulink/Stateflow 실행 통합 | 8개 상태 머신, 주기 태스크(`Ts`), 4계층 파라미터 카탈로그, 고장 주입 시나리오를 `07_Revisions` 바인딩을 통해 MathWorks 도구와 1:1 연계 |
| **OBJ-PRJ-05** | Formal Reasoner 자동 감사 | 타이밍 예산(FDTI/FRTI/FTTI), MCU 스케줄링, 고장 전파 온톨로지(`FLT→ERR→FAIL→SG`), CCF/FFI 독립성, 100% 고장 커버리지를 정적 검증 |

---

## 2. 아키텍처 계층 구조 및 의존성 방향

모든 패키지는 순환 의존성을 원천 차단하기 위해 엄격한 단방향 계층 구조를 유지합니다. 5개의 벤더 중립 코어 라이브러리는 `EgasArch_Common_Foundation` 파사드(Facade)를 통해서만 재수출되며, 도구 종속 메타데이터(`MathWorksSemanticLibrary`)는 오직 `07_Revisions` 계층에서만 임포트됩니다.

```mermaid
flowchart TB
    LIB["Library/ (5 Core Vendor-Neutral Libraries)"] --> COM["00_Common/ (Foundation Facade, 4-Tier Catalog, Signals, Faults)"]
    MWLIB["Library/MathWorks_Semantic_Library.sysml"] --> REV["07_Revisions/ (SampleRev.A, V&V Campaign, MathWorks Binding)"]
    COM --> RV["01_Requirements/ (RV: Objectives, HARA, SG-01, Context, SHRs, FSRs, UCs, Behavior, SYSRs)"]
    RV --> FV["02_Functional/ (FV: FBB UF-01..15, FWB FN-01..26)"]
    FV --> LV["03_Logical/ (LV: LBB, LWB LC-01..06, Layer-1 SUD-L2, 7 Leaf SMs, LSM-01..05, CCF/FFI)"]
    LV --> TV["04_Techincal/ (TV: HW Platform, Schedulers/Tasks, PSM-01..05 Deployment, Dynamic Scenarios)"]
    TV --> VV["05_VandV/ (Reusable Validation VAL-* & Verification VER-* Templates)"]
    VV --> GOV["06_Architecture_Governance/ (OBJ-PRJ-01..05, AC-01..05, VP-01..06, 33 SysIDE Views)"]
    VV --> REV
```

---

## 3. 저장소 디렉토리 및 파일 구성

| 디렉토리 | 파일 수 | 주요 패키지 및 역할 |
| :--- | :---: | :--- |
| **`Library/`** | 6 | 도메인 독립 시맨틱 라이브러리: `SystemArchitecture`, `SPES2020`, `FunctionalSafety`, `Egas`, `ModelOntology`, `MathWorksSemanticLibrary` |
| **`00_Common/`** | 4 | `EgasArch_Common_Foundation`(라이브러리 파사드, 단위, 메타데이터), `Catalog`(4계층 정량 파라미터), `Signals`(25개 신호/페이로드), `Faults`(`FLT-01`~`06` → `ERR-01`~`06` → `FAIL-01`~`03`) |
| **`01_Requirements/`** | 10 | 운영 목표(2), 이해관계자(3) & 우려사항(6), HARA(4) & `SG-01`, 시스템 컨텍스트(`egasContext`), `Shr-01`~`05`, `FSR-01`~`07`, `UC1`~`5`/`UC_Common`, `EgasBehavior`, `SYSR-01`~`21` |
| **`02_Functional/`** | 2 | Functional Black-Box(`UF-G1`: `UF-01`~`15`) 및 Functional White-Box(`UF-G1-WB`: `FN-01`~`26`) |
| **`03_Logical/`** | 5 | Logical Black-Box(`LBB-EGAS`), Layer-0 LWB(`LC-PED`, `LC-THR`, `LC-01`~`06`, `LSM-01`~`05`, 4 CCF, 2 FFI), Layer-1 `SUD-L2` 요구사항(`SUD-L2-01`~`06`) 및 6개 내부 유닛, 7개 Leaf 상태 머신 |
| **`04_Techincal/`** | 4 | 물리 하드웨어 토폴로지(`TV-PLAT`: 5개 노드, 13개 버스/라인), 스케줄러(2) & 주기 태스크(4), `PSM-01`~`05` 물리 배포 및 FFI 충족, 동적 고장 주입 시나리오(`SCN-SM01`~`05`, `SCN-SM03a`, `SCN-NOM01`) |
| **`05_VandV/`** | 2 | 리비전 독립적 재사용 V&V 템플릿: Validation 6종(`VAL-SG01-DEF`, `VAL-SHR01`~`05-DEF`) 및 Verification 9종(`VER-SM01`~`05-DEF`, `VER-SM03A-DEF`, `VER-ARCH01`~`02-DEF`, `VER-NOM01-DEF`) |
| **`06_Architecture_Governance/`** | 4 | ISO/IEC/IEEE 42010 거버넌스: `OBJ-PRJ-01`~`05`, 4개 아키텍처 이해관계자 & `AC-01`~`05`, 6개 Viewpoint(`VP-01`~`06`), 33개 SysIDE View(`VW-01`~`VW-11`) |
| **`07_Revisions/`** | 4 | `EgasDesignRevision` 계약, `SampleRev.A` 구체화(`REV-A`), 20개 `SampleRev.A` V&V 캠페인, MathWorks 실행 바인딩(`REV-A-MW` 및 7개 Simulink Test 바인딩) |
| **Root (`SysideViews.sysml`)** | 1 | Sensmetry SysIDE Grid View(`TableView`, `MatrixView`, `NavigationSteps`) 정의 라이브러리 |

> **참고**: 기술 관점(Technical Viewpoint) 디렉토리명은 저장소 원본 표기인 `04_Techincal/`을 유지합니다.

---

## 4. EGAS 3계층 모니터링 및 기능 안전 아키텍처

### 4.1 HARA, Safety Goal 및 단조 안전 상태(Monotonic Safe States)

- **Safety Goal (`SG-01` / `SZ-01`)**: 의도치 않은 차량 가속 방지 (`haraSz01`: **S2 / E4 / C2 → ASIL B**, **FTTI = 1,000 ms**). 나머지 3개 위험 이벤트(`haraSz02`~`04`)는 QM으로 명시적 제외(`exclusionReason` 기록).
- **3단계 단조 안전 상태 에스컬레이션 (`EgasBehavior`)**: 한 번 진입한 안전 상태는 동일 주행 사이클 내에서 하위 단계로 완화되지 않으며, 더 심각한 고장 발생 시 상위 단계로만 전이됩니다. 정상 복귀는 `IgnitionOffEvent`(Terminal 15 Off) 이후 다음 주행 사이클에서만 허용됩니다.

```mermaid
stateDiagram-v2
    [*] --> OffState
    OffState --> DrivingState : "IgnitionOnEvent (T15 On)"
    DrivingState --> OffState : "IgnitionOffEvent"
    state DrivingState {
        [*] --> driverDemand
        driverDemand --> externalIntervention : "TorqueInterventionRequest (delta < 0)"
        driverDemand --> brakeOverride : "BrakePedalPosition (Brake Priority)"
        externalIntervention --> brakeOverride : "BrakePedalPosition"
        externalIntervention --> driverDemand : "InterventionReleasedEvent"
        brakeOverride --> driverDemand : "InterventionReleasedEvent"
    }
    DrivingState --> TorqueLimited : "Torque Excess / PVS Fault / Ext CAN Fault"
    DrivingState --> FuelCutOff : "TPS Drift / Throttle Stuck (cutOffRequired)"
    DrivingState --> FullCutOff : "ControllerFaultEvent (L3 ASIC)"
    state SafeState {
        TorqueLimited --> FuelCutOff : "Actuator / TPS Cut-Off Fault"
        TorqueLimited --> FullCutOff : "ControllerFaultEvent"
        FuelCutOff --> FullCutOff : "ControllerFaultEvent"
    }
    SafeState --> OffState : "IgnitionOffEvent (T15 Off)"
```

| 단계 | Safe State | 안전 반응 및 제약 |
| :---: | :--- | :--- |
| **Stage 1** | `TorqueLimited` (Limp-Home) | 추진 토크를 `limpHomeTorqueLimit` (**≤ 50 N·m**)으로 제한하여 저속 제어 가능성 유지, 운전자 경고 출력 |
| **Stage 2** | `FuelCutOff` (L2 SW ICO) | 공기 경로/스로틀 제어 상실 시 `l2IcoLine`을 통해 비가역 연료 분사 차단(ICO) 및 스로틀 파워 스테이지 비활성화 |
| **Stage 3** | `FullCutOff` (L3 HW Shut-Off) | 독립 L3 ASIC(`HW-L3`)이 `l3ShutOffLine` 하드와이어드로 `HW-PWR` 출력단을 직접 차단하고 래치(Latch) 유지 |

### 4.2 End-to-End 안전 메커니즘 (`LSM-01`~`05` / `PSM-01`~`05`) 및 고장 온톨로지

6개의 근본 고장(`FLT-01`~`06`)은 내부 오류(`ERR-01`~`06`)와 경계 고장(`FAIL-01`~`03`)을 거쳐 `SG-01` 위반 경로로 연결되며, 5개의 논리/물리 안전 메커니즘이 100% 커버합니다(`#MitigatesFault`).

| SM ID | 레벨 | 대상 고장 (`FLT`) | 탐지 주체 (LV / TV) | 반응 주체 및 경로 | 목표 안전 상태 | 타이밍 예산 (FDTI / FRTI) |
| :--- | :---: | :--- | :--- | :--- | :--- | :--- |
| **LSM/PSM-01** | L1 | `FLT-01` (PVS1/PVS2 편차) | `LC-PED`, `LC-01` (`TASK-L1`, `pvsAnalogBus`) | `LC-02` (`TASK-L1`) | `TorqueLimited` | ≤ 500 ms / ≤ 300 ms |
| **LSM/PSM-02** | L2 | `FLT-02` (L1 과잉 토크) | `LC-03` / `SUD-L2-1..3` (`TASK-L2M`, `pvsAnalogBus`, `engineSensorBus`) | `LC-04`, `LC-05` (`TASK-L2R`, `mcuToPowerStageCtrl`, `HW-PWR`) | `TorqueLimited` | ≤ 500 ms / ≤ 300 ms |
| **LSM/PSM-03** | L2 | `FLT-03` (TPS 드리프트)<br>`FLT-04` (스로틀 고착) | `LC-THR`, `LC-03` / `SUD-L2-5` (`TASK-L2M`, `tpsAnalogBus`) | `LC-04`, `LC-05` (`TASK-L2R`, `mcu.l2IcoOut` → `l2IcoLine` → `HW-PWR`) | `FuelCutOff` (비가역 ICO) | ≤ 500 ms / ≤ 300 ms |
| **LSM/PSM-04** | L2 | `FLT-05` (외부 CAN 결함/타임아웃) | `LC-03` / `SUD-L2-4`, `LC-01` (`TASK-L2M`, `vehicleCanBus`) | `LC-02`, `LC-04` (`TASK-L2R`, `HW-PWR`) | `TorqueLimited` | ≤ 500 ms / ≤ 300 ms |
| **LSM/PSM-05** | L3 | `FLT-06` (MCU 무결성/행) | `LC-06`, `LC-02` (`HW-L3`, `TASK-L3`, `spiQnaBus`) | `LC-05` (`l3Asic.hardwiredShutOffOut` → `l3ShutOffLine` → `HW-PWR`) | `FullCutOff` (하드와이어드) | ≤ 240 ms / ≤ 300 ms |

### 4.3 종속 고장 분석 (DFA: CCF & FFI)

- **Common-Cause Failures (4건)**: `ccfSharedAccelerationInput` (PVS 공유 경로), `ccfSharedSensorInput` (엔진 센서 공유 경로), `ccfSharedThrottleFeedbackPath` (TPS 탭 경로), `ccfSharedEcu` (공유 ECU 전원/클럭/메모리).
- **Freedom From Interference (2건)**:
  - `indepL2FromL1`: 동일 `HW-MCU` 상의 L1(`TASK-L1`)과 L2(`TASK-L2M`, `TASK-L2R`) 간 간섭 배제를 **MPU 메모리 보호(`hasMpuProtection = true`)** 및 **엄격한 우선순위(`L2R > L2M > L1`)**로 충족.
  - `indepL3FromL1L2`: L3(`HW-L3`)을 독립 전원 도메인(`vddL3Independent`), 독립 클럭 도메인(`clkL3Independent`), 별도 스케줄러(`SCH-L3`), 전용 하드와이어드 차단선(`l3ShutOffLine`)으로 물리적 격리.

---

## 5. 물리 플랫폼, 태스크 스케줄링 및 `SampleRev.A` 정량 파라미터

### 5.1 하드웨어 노드 및 태스크 스케줄 (`04_Techincal` & `SampleRev.A`)

5개의 물리 노드(`HW-PED`, `HW-MCU`, `HW-L3`, `HW-PWR`, `HW-THR`)와 2개의 스케줄러(`SCH-MCU`: 고정 우선순위 선점형, `SCH-L3`: 시간 트리거형)로 구성됩니다.

| 태스크 ID | 스케줄러 / 호스트 | 할당 논리 컴포넌트 | 주기 (`period`) | WCET | 데드라인 | 우선순위 | 비고 |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **`TASK-L2R`** | `SCH-MCU` / `HW-MCU` | `LC-04`, `LC-05` | 10 ms | 1 ms | 10 ms | **4 (최고)** | L2 안전 반응 및 출력단 제어 |
| **`TASK-L2M`** | `SCH-MCU` / `HW-MCU` | `LC-03` (`SUD-L2`) | 10 ms | 2 ms | 10 ms | **3** | L2 토크/TPS/CAN 모니터링 |
| **`TASK-L1`** | `SCH-MCU` / `HW-MCU` | `LC-01`, `LC-02` | 10 ms | 2 ms | 10 ms | **2** | L1 입력 진단, 토크 중재, L3 Q&A 응답 |
| **`TASK-L3`** | `SCH-L3` / `HW-L3` | `LC-06` | 40 ms | 1 ms | 40 ms | **1** | 독립 L3 ASIC Q&A (규격 상한 80 ms) |

- **MCU CPU 사용률**: `(2 + 2 + 1) ms / 10 ms = 50%` (하모닉 데드라인 10 ms 내 스케줄 가능).
- **버스 및 스위칭 지연**: `pvsAnalogBus`, `tpsAnalogBus`, `engineSensorBus`, `spiQnaBus`, `l2IcoLine`, `l3ShutOffLine`, `mcuToPowerStageCtrl` 각 `1 ms` / `vehicleCanBus` `2 ms` (프레임 주기 10 ms) / `powerStage.shutOffSwitchingTime` `5 ms`.

### 5.2 4계층 파라미터 카탈로그 (`EgasArch_Common_Catalog` & `SampleRev.A`)

요구사항 합격 기준(고정값)과 리비전별 튜닝 파라미터(가변값)를 분리하여, 설계 변경 시 검증 기준이 흔들리지 않도록 보장합니다.

| 구분 | 주요 파라미터 및 기준값 |
| :--- | :--- |
| **EGAS v6.0 규격 상수** | `qnaCycleMax = 80 ms`, `qnaQuestionCountMin = 10`, `torqueMonitorDetectionReactionBenchmark = 500 ms`, 시동 전 셧다운 경로 및 ROM 무결성 테스트 매 주행 사이클(1) 필수 |
| **기능/성능 목표 (고정)** | 정상 상태 추종 오차 ≤ `5.0%`, 최대 오버슈트 ≤ `10.0%`, 외부 개입/브레이크 오버라이드 응답 ≤ `50 ms`, 페달 응답 ≤ `100 ms`, 림프홈 토크 ≤ `50 N·m`, 브레이크 오버라이드 토크 ≤ `30 N·m` |
| **안전 타이밍 목표 (고정)** | `sg01Ftti = 1 s`, Path P1(`p1Fdti = 500 ms`, `p1Frti = 300 ms`), Path P3(`l3Fdti = 240 ms`, `l3Frti = 300 ms`), 의도치 않은 가속 판정 임계치(`15 N·m`, `200 ms`) |
| **`SampleRev.A` 캘리브레이션** | `sudConfirmationTime = 100 ms`, `pvsDeviationLimit = 5.0%` (`50 ms`), `tpsDeviationLimit = 5.0%`, `throttleTrackingErrorLimit = 7.0%` (`50 ms`), `extRequestTimeout = 100 ms`, `l3WrongAnswerThreshold = 3`, `l3ConfiguredQuestionCount = 12` |
| **`SampleRev.A` 플랜트 계약** | `maxEngineTorque = 250 N·m`, `idleTorque = 15 N·m`, `defaultThrottleAngle = 8.0%`, `tauThrottle = 30 ms`, `tauEngine = 80 ms`, `nominalTestVehicleSpeed = 16.7 m/s`, `simStepSize = 1 ms`, `simStopTime = 3 s` |

---

## 6. V-Model V&V 체계 및 MathWorks 실행 바인딩

### 6.1 재사용 V&V 템플릿 (`05_VandV`) 및 `SampleRev.A` 캠페인 (`07_Revisions`)

모든 검증/유효성 확인 케이스는 `designRev : EgasDesignRevision`을 입력받는 `verification def` 템플릿으로 정의되어 있으며, `EgasArch_RevA_Campaign`에서 총 **20개의 실행 케이스**로 인스턴스화됩니다.

- **Layer A — 동적 고장 주입 검증 (6건, Simulink Test)**: `VER-SM01-RevA`, `VER-SM02-RevA`, `VER-SM03a-RevA` (`FLT-03`), `VER-SM03-RevA` (`FLT-04`), `VER-SM04-RevA`, `VER-SM05-RevA` (전기적 FTTI 및 물리적 토크 안정화 FTTI 동시 판정).
- **Layer B — 정적 형식 추론 검증 (2건, Formal Reasoner)**:
  - `VER-ARCH01-RevA`: 캘리브레이션 예산 적합성, MCU 스케줄링 및 우선순위, L3 Q&A 주기, 전 SM 최악 FDTI/FRTI 부등식 정적 검증.
  - `VER-ARCH02-RevA`: L3 전원/클럭/노드 물리적 독립성, MCU MPU 보호, `powerStage` 독립 하드웨어 차단, 6개 고장/5개 PSM 100% 커버리지 검증.
- **Layer C — 정상 주행 기준선 검증 (1건, Simulink Test)**: `VER-NOM01-RevA` (페달 스텝, 외부 토크 감속, 브레이크 오버라이드, 오탐/오동작 0건 확인).
- **ISO 26262-4 Clause 8 Validation (11건)**: `SG-01` 6대 고장 매트릭스(`VAL-SG01-F1`~`F6-RevA`) + 이해관계자 요구사항 5종(`VAL-SHR01`~`05-RevA`, 이 중 `VAL-SHR04`는 프로세스 감사 전용).

### 6.2 MathWorks MBD / MCP 실행 바인딩 (`03_EgasArch_RevA_MathWorksBinding.sysml`)

`sampleRevA_MathWorks` (`REV-A-MW`)는 다음 MathWorks 산출물과의 1:1 자동 생성 및 연계를 메타데이터로 선언합니다.

- **System Composer**: `EGAS_RevA_Arch` (`EGAS_RevA_Dict.sldd`, `EGAS_Safety_Profile`, SW-to-HW 할당 세트 `EGAS_RevA_Alloc.mldatx`).
- **Simulink Solver & Plant**: 고정 스텝 `ode3` (`1 ms`, `3.0 s`, 멀티태스킹 활성), 연속 플랜트 스텁 `EGAS_Plant_Throttle.slx` (`tau = 30 ms`) 및 `EGAS_Plant_Engine.slx` (`tau = 80 ms`).
- **Stateflow Charts (7종)**: `SM_LC01_PvsDiagnostics`, `SM_LC04_L2Reaction`, `SM_LC05_L2OutputStage`, `SM_LC06_L3Monitor`, `SM_SUD03_ExcessJudge`, `SM_SUD04_ExternalRequestGuard`, `SM_SUD05_ThrottleActuatorDiag`.
- **Simulink Fault Analyzer & Test**: `EGAS_RevA_FTTI_Harness` / `EGAS_RevA_FTTI_Tests.mldatx` 내 7개 테스트 케이스(`VER-SM01..05-RevA-MW`, `VER-SM03a-RevA-MW`, `VER-NOM01-RevA-MW`).
- **Requirements Toolbox**: `EGAS_RevA_Requirements.slreqx` 및 `EGAS_RevA_TraceLinks.slmx` (`implements` / `verifies` 링크 및 RTM 자동 생성).

---

## 7. 아키텍처 거버넌스: Viewpoint 및 SysIDE View 카탈로그

`06_Architecture_Governance`는 6개의 Viewpoint(`VP-01`~`06`)와 **33개의 SysIDE View**(`DiagramViews` 23종 + `GridViews` 10종)를 제공합니다.

| Viewpoint | 대상 및 소비 주체 | 제공 View (`06_4_EgasArch_Views.sysml`) |
| :--- | :--- | :--- |
| **VP-01** (`vp01_spesArchitecture`) | SPES 4-Viewpoint & 상태 머신 일관성 (SysIDE) | `VW-01`(컨텍스트), `VW-02`/`02a`~`02f`(UC & 시퀀스), `VW-03-1`/`03-2`(FBB/FWB), `VW-04-1`/`04-2`/`04-3`(논리 시스템/ECU/SUD-L2), `VW-05`(HW 토폴로지), `VW-10a`/`10b`(시스템 & 7개 Leaf 상태 머신) |
| **VP-02** (`vp02_functionalSafetyConcept`) | ISO 26262 안전 개념, 고장 온톨로지 & V&V (SysIDE) | `VW-06a`(FSR→SYSR 매트릭스), `VW-06b`(SYSR→SUD-L2 매트릭스), `VW-06c`(TSR 테이블), `VW-07`(고장 전파 온톨로지), `VW-11`(V-Model V&V 카탈로그) |
| **VP-03** (`vp03_safetyMechanismChain`) | 3티어 안전 메커니즘 & 배포 매트릭스 (SysIDE) | `VW-08a`(LSM/PSM 카탈로그), `VW-08b`(16개 물리 SME 테이블), `VW-08c`(8개 안전 관련 논리 컴포넌트), `VW-09a`/`09b`/`09c`(Logical→Task→HW→Bus 매트릭스), `VW-09d1`~`09d5` + `09d3a`(물리 FTTI 시퀀스) |
| **VP-04** (`vp04_simulinkSimulation`) | MathWorks 실행 연계 (비시각적 / 도구 소비) | `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml` 메타데이터 계약 |
| **VP-05** (`vp05_ontologyReasoning`) | 형식 추론 및 정적 감사 (비시각적 / Reasoner 소비) | `VER-ARCH01-DEF`, `VER-ARCH02-DEF`, Fault Ontology, CCF/FFI 불변식 |
| **VP-06** (`vp06_semanticLibraryArchitecture`) | 라이브러리 단방향 계층 감사 (비시각적 / 의존성 감사) | `Library → 00_Common → 01_~07_` 패키지 임포트 규칙 |

---

## 8. 모델 활용 및 신규 설계 리비전 확장 가이드

### 8.1 SysIDE에서 모델 탐색 및 감사
1. 저장소 루트를 **Sensmetry SysIDE** 워크스페이스로 엽니다(`SysideViews.sysml` 포함).
2. `06_Architecture_Governance/06_4_EgasArch_Views.sysml`의 `DiagramViews`와 `GridViews`를 열어 컨텍스트(`VW-01`), EGAS 3계층 ECU 구조(`VW-04-2`), 물리 FTTI 시퀀스(`VW-09d1`~`09d5`), 추적성 매트릭스(`VW-06a`/`06b`, `VW-09a`~`09c`), V&V 카탈로그(`VW-11`)를 확인합니다.

### 8.2 신규 설계 리비전(`SampleRev.B` 등) 생성 방법
`01_Requirements` ~ `05_VandV`의 코어 모델이나 요구사항 합격 기준을 수정하지 않고, `07_Revisions/`에 새로운 리비전만 파생(Subsetting & Redefinition)하면 됩니다.

```sysml
part <'REV-B'> sampleRevB :> sampleRevA {
    :>> revisionId = "SampleRev.B";
    part :>> calibration {
        :>> sudConfirmationTime = 80 [milli * s];
    }
    action :>> l2MonitorTask {
        :>> period = 5 [milli * s];
    }
}
```

이후 `02_1_EgasArch_RevA_Campaign.sysml`을 복제하여 `designRev = sampleRevB`로 재바인딩하면 동일한 20개의 V&V 검증/유효성 확인 케이스를 즉시 재실행할 수 있습니다.

---

## 9. 모델링 범위 및 명시적 제외 도메인 (`@AbstractionScope`)

본 모델은 각 패키지의 `@AbstractionScope` 메타데이터를 통해 다음 도메인을 명시적으로 모델 범위 외로 선언합니다.

- **연속 플랜트 물리 동역학 (`continuousPlantPhysics`)**: 스로틀/엔진 연속 ODE는 Simulink/Simscape 스텁(`EGAS_Plant_*.slx`)에 위임하고, SysML v2에는 파라미터 계약(`SimPlantParameterContract`)만 보유
- **회로/PCB 및 소스 코드 수준 (`electricalCircuitLevel`, `softwareCodeLevel`)**: 회로도, 핀 임피던스, C 코드/컴파일러 구현 세부사항 제외
- **정량적 HW 고장률 및 다중 잠재 고장 (`quantitativeFitPmhf`, `dualPointLatentFaults`)**: FIT/PMHF 확률적 하드웨어 메트릭 및 이중 잠재 고장 조합 제외
- **SOTIF / 사이버보안 / 생산·서비스 (`sotifIso21448`, `cybersecurityIso21434`, `manufacturingService`)**: ISO 21448, ISO/SAE 21434, 양산/정비 절차 제외
