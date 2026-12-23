# EGAS v6.0 SysML v2 System & Functional Safety Architecture

An OMG SysML v2 architecture repository for an Electronic Throttle Control (EGAS) system built on the **Standardized E-Gas Monitoring Concept (v6.0)**, **ISO 26262:2018**, **SPES 2020**, and **ISO/IEC/IEEE 42010**.

Comprising **42 `.sysml` files** (~14,071 lines), the model strictly separates the vendor-neutral core architecture (`00_Common` – `06_Architecture_Governance`) from the executable **MathWorks (System Composer / Simulink / Stateflow / Fault Analyzer / Simulink Test / Requirements Toolbox)** and **Formal Reasoner** binding layer (`07_Revisions`).

---

## 1. Core Project Objectives & Design Principles

This model follows the five strategic architecture objectives (`OBJ-PRJ-01` – `OBJ-PRJ-05`) defined in `06_Architecture_Governance/06_1_EgasArch_Project_Objectives.sysml`.

| Objective ID | Name | Key Focus |
| :--- | :--- | :--- |
| **OBJ-PRJ-01** | SPES 2020 4-Viewpoint Architecture | Separates Requirements (RV), Functional (FV), Logical (LV), and Technical (TV) viewpoints alongside vertical abstraction layers (Layer 0 System ↔ Layer 1 `SUD-L2`) |
| **OBJ-PRJ-02** | ISO 26262 & EGAS v6.0 Safety Concept | Derives `FSR-01`–`07` from `SG-01` (ASIL B, FTTI = 1 s), implements 3-level monitoring (L1/L2/L3), and closes 5 end-to-end safety mechanisms (`LSM`/`PSM-01`–`05`) with V-Model V&V |
| **OBJ-PRJ-03** | Domain-Separated Semantic Libraries | Isolates 5 vendor-neutral core libraries and 1 standalone `MathWorksSemanticLibrary`, enforcing strict unidirectional layering (`Library → 00_Common → 01_~07_`) |
| **OBJ-PRJ-04** | Simulink/Stateflow Executable Integration | Links 8 state machines, periodic tasks (`Ts`), the 4-tier parameter catalog, and fault-injection scenarios 1:1 to MathWorks tools via `07_Revisions` bindings |
| **OBJ-PRJ-05** | Automated Formal Reasoner Audit | Statically verifies timing budgets (FDTI/FRTI/FTTI), MCU schedulability, causal fault ontology (`FLT→ERR→FAIL→SG`), CCF/FFI independence, and 100% fault coverage |

---

## 2. Architecture Layering & Dependency Direction

All packages enforce a strict unidirectional dependency hierarchy to prevent circular imports. The 5 vendor-neutral core libraries are re-exported exclusively through the `EgasArch_Common_Foundation` facade, while tool-specific metadata (`MathWorksSemanticLibrary`) is imported only inside `07_Revisions`.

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

## 3. Repository Structure & File Overview

| Directory | Files | Key Packages & Responsibilities |
| :--- | :---: | :--- |
| **`Library/`** | 6 | Domain-independent semantic libraries: `SystemArchitecture`, `SPES2020`, `FunctionalSafety`, `Egas`, `ModelOntology`, `MathWorksSemanticLibrary` |
| **`00_Common/`** | 4 | `EgasArch_Common_Foundation` (library facade, units, metadata), `Catalog` (4-tier quantitative parameters), `Signals` (25 signals/payloads), `Faults` (`FLT-01`–`06` → `ERR-01`–`06` → `FAIL-01`–`03`) |
| **`01_Requirements/`** | 10 | Operational objectives (2), stakeholders (3) & concerns (6), HARA (4) & `SG-01`, system context (`egasContext`), `Shr-01`–`05`, `FSR-01`–`07`, `UC1`–`5`/`UC_Common`, `EgasBehavior`, `SYSR-01`–`21` |
| **`02_Functional/`** | 2 | Functional Black-Box (`UF-G1`: `UF-01`–`15`) and Functional White-Box (`UF-G1-WB`: `FN-01`–`26`) |
| **`03_Logical/`** | 5 | Logical Black-Box (`LBB-EGAS`), Layer-0 LWB (`LC-PED`, `LC-THR`, `LC-01`–`06`, `LSM-01`–`05`, 4 CCFs, 2 FFIs), Layer-1 `SUD-L2` requirements (`SUD-L2-01`–`06`) & 6 internal units, 7 leaf state machines |
| **`04_Techincal/`** | 4 | Physical HW topology (`TV-PLAT`: 5 nodes, 13 buses/lines), schedulers (2) & periodic tasks (4), `PSM-01`–`05` physical deployment & FFI satisfaction, dynamic fault-injection scenarios (`SCN-SM01`–`05`, `SCN-SM03a`, `SCN-NOM01`) |
| **`05_VandV/`** | 2 | Revision-independent reusable V&V templates: 6 Validation templates (`VAL-SG01-DEF`, `VAL-SHR01`–`05-DEF`) and 9 Verification templates (`VER-SM01`–`05-DEF`, `VER-SM03A-DEF`, `VER-ARCH01`–`02-DEF`, `VER-NOM01-DEF`) |
| **`06_Architecture_Governance/`** | 4 | ISO/IEC/IEEE 42010 governance: `OBJ-PRJ-01`–`05`, 4 architecture stakeholders & `AC-01`–`05`, 6 Viewpoints (`VP-01`–`06`), 33 SysIDE Views (`VW-01`–`VW-11`) |
| **`07_Revisions/`** | 4 | `EgasDesignRevision` contract, `SampleRev.A` realization (`REV-A`), 20-case `SampleRev.A` V&V campaign, MathWorks executable binding (`REV-A-MW` & 7 Simulink Test bindings) |
| **Root (`SysideViews.sysml`)** | 1 | Sensmetry SysIDE Grid View (`TableView`, `MatrixView`, `NavigationSteps`) definition library |

> **Note**: The Technical Viewpoint directory preserves the original repository spelling `04_Techincal/`.

---

## 4. EGAS 3-Level Monitoring & Functional Safety Architecture

### 4.1 HARA, Safety Goal & Monotonic Safe States

- **Safety Goal (`SG-01` / `SZ-01`)**: Prevent unintended vehicle acceleration (`haraSz01`: **S2 / E4 / C2 → ASIL B**, **FTTI = 1,000 ms**). The other three hazardous events (`haraSz02`–`04`) are explicitly excluded as QM with documented `exclusionReason`.
- **3-Stage Monotonic Safe-State Escalation (`EgasBehavior`)**: Once entered, a safe state never relaxes to a less restrictive stage within the same driving cycle and may only escalate upward on higher-severity faults. Return to normal operation is permitted only after `IgnitionOffEvent` (Terminal 15 Off) in the next driving cycle.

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

| Stage | Safe State | Safety Reaction & Constraints |
| :---: | :--- | :--- |
| **Stage 1** | `TorqueLimited` (Limp-Home) | Caps propulsion torque to `limpHomeTorqueLimit` (**≤ 50 N·m**) to preserve low-speed controllability and activates driver warning |
| **Stage 2** | `FuelCutOff` (L2 SW ICO) | Triggers irreversible Injection Cut-Off (ICO) via `l2IcoLine` and de-energizes the throttle power stage upon loss of air-path/throttle control |
| **Stage 3** | `FullCutOff` (L3 HW Shut-Off) | Independent L3 ASIC (`HW-L3`) directly cuts off `HW-PWR` output stages via hardwired `l3ShutOffLine` and latches engine stop |

### 4.2 End-to-End Safety Mechanisms (`LSM-01`–`05` / `PSM-01`–`05`) & Fault Ontology

Six root faults (`FLT-01`–`06`) propagate through internal errors (`ERR-01`–`06`) and boundary failures (`FAIL-01`–`03`) to `SG-01` violation links, with 100% coverage by five logical and physical safety mechanisms (`#MitigatesFault`).

| SM ID | Level | Target Fault (`FLT`) | Detection (LV / TV) | Reaction & Path | Target Safe State | Timing Budget (FDTI / FRTI) |
| :--- | :---: | :--- | :--- | :--- | :--- | :--- |
| **LSM/PSM-01** | L1 | `FLT-01` (PVS1/PVS2 Deviation) | `LC-PED`, `LC-01` (`TASK-L1`, `pvsAnalogBus`) | `LC-02` (`TASK-L1`) | `TorqueLimited` | ≤ 500 ms / ≤ 300 ms |
| **LSM/PSM-02** | L2 | `FLT-02` (L1 Torque Excess) | `LC-03` / `SUD-L2-1..3` (`TASK-L2M`, `pvsAnalogBus`, `engineSensorBus`) | `LC-04`, `LC-05` (`TASK-L2R`, `mcuToPowerStageCtrl`, `HW-PWR`) | `TorqueLimited` | ≤ 500 ms / ≤ 300 ms |
| **LSM/PSM-03** | L2 | `FLT-03` (TPS Drift)<br>`FLT-04` (Throttle Stuck) | `LC-THR`, `LC-03` / `SUD-L2-5` (`TASK-L2M`, `tpsAnalogBus`) | `LC-04`, `LC-05` (`TASK-L2R`, `mcu.l2IcoOut` → `l2IcoLine` → `HW-PWR`) | `FuelCutOff` (Irreversible ICO) | ≤ 500 ms / ≤ 300 ms |
| **LSM/PSM-04** | L2 | `FLT-05` (External CAN Fault/Timeout) | `LC-03` / `SUD-L2-4`, `LC-01` (`TASK-L2M`, `vehicleCanBus`) | `LC-02`, `LC-04` (`TASK-L2R`, `HW-PWR`) | `TorqueLimited` | ≤ 500 ms / ≤ 300 ms |
| **LSM/PSM-05** | L3 | `FLT-06` (MCU Integrity/Hang) | `LC-06`, `LC-02` (`HW-L3`, `TASK-L3`, `spiQnaBus`) | `LC-05` (`l3Asic.hardwiredShutOffOut` → `l3ShutOffLine` → `HW-PWR`) | `FullCutOff` (Hardwired) | ≤ 240 ms / ≤ 300 ms |

### 4.3 Dependent Failure Analysis (DFA: CCF & FFI)

- **Common-Cause Failures (4)**: `ccfSharedAccelerationInput` (shared PVS path), `ccfSharedSensorInput` (shared engine sensor path), `ccfSharedThrottleFeedbackPath` (TPS tap path), and `ccfSharedEcu` (shared ECU power/clock/memory).
- **Freedom From Interference (2)**:
  - `indepL2FromL1`: Isolates L2 (`TASK-L2M`, `TASK-L2R`) from L1 (`TASK-L1`) on the shared `HW-MCU` via **MPU memory protection (`hasMpuProtection = true`)** and **strict priority ordering (`L2R > L2M > L1`)**.
  - `indepL3FromL1L2`: Physically isolates L3 (`HW-L3`) via an independent power domain (`vddL3Independent`), independent clock domain (`clkL3Independent`), dedicated scheduler (`SCH-L3`), and hardwired shut-off line (`l3ShutOffLine`).

---

## 5. Physical Platform, Task Scheduling & `SampleRev.A` Quantitative Parameters

### 5.1 Hardware Nodes & Task Schedule (`04_Techincal` & `SampleRev.A`)

The physical platform consists of 5 hardware nodes (`HW-PED`, `HW-MCU`, `HW-L3`, `HW-PWR`, `HW-THR`) and 2 schedulers (`SCH-MCU`: fixed-priority preemptive; `SCH-L3`: time-triggered).

| Task ID | Scheduler / Host | Allocated Logical Components | Period | WCET | Deadline | Priority | Role |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **`TASK-L2R`** | `SCH-MCU` / `HW-MCU` | `LC-04`, `LC-05` | 10 ms | 1 ms | 10 ms | **4 (Highest)** | L2 safe-state reaction & output stage control |
| **`TASK-L2M`** | `SCH-MCU` / `HW-MCU` | `LC-03` (`SUD-L2`) | 10 ms | 2 ms | 10 ms | **3** | L2 torque, TPS/actuator, and external CAN monitoring |
| **`TASK-L1`** | `SCH-MCU` / `HW-MCU` | `LC-01`, `LC-02` | 10 ms | 2 ms | 10 ms | **2** | L1 input diagnostics, torque arbitration, L3 Q&A responder |
| **`TASK-L3`** | `SCH-L3` / `HW-L3` | `LC-06` | 40 ms | 1 ms | 40 ms | **1** | Independent L3 ASIC Q&A supervision (≤ 80 ms normative max) |

- **MCU CPU Utilization**: `(2 + 2 + 1) ms / 10 ms = 50%` (schedulable within the harmonic 10 ms deadline).
- **Bus & Switching Delays**: `pvsAnalogBus`, `tpsAnalogBus`, `engineSensorBus`, `spiQnaBus`, `l2IcoLine`, `l3ShutOffLine`, and `mcuToPowerStageCtrl` at `1 ms` each; `vehicleCanBus` at `2 ms` (10 ms frame cycle); `powerStage.shutOffSwitchingTime` at `5 ms`.

### 5.2 4-Tier Parameter Catalog (`EgasArch_Common_Catalog` & `SampleRev.A`)

Fixed normative pass/fail criteria are strictly isolated from revision-variable calibration and plant parameters so design iterations cannot silently alter verification thresholds.

| Tier | Key Parameters & Thresholds |
| :--- | :--- |
| **EGAS v6.0 Normative Constants** | `qnaCycleMax = 80 ms`, `qnaQuestionCountMin = 10`, `torqueMonitorDetectionReactionBenchmark = 500 ms`, pre-start shutdown-path and ROM integrity self-tests required every driving cycle (`1`) |
| **Functional/Performance Targets (Fixed)** | Steady-state tracking error ≤ `5.0%`, max overshoot ≤ `10.0%`, external intervention/brake override latency ≤ `50 ms`, pedal response ≤ `100 ms`, limp-home torque ≤ `50 N·m`, brake override torque ≤ `30 N·m` |
| **Safety Timing Targets (Fixed)** | `sg01Ftti = 1 s`, Path P1 (`p1Fdti = 500 ms`, `p1Frti = 300 ms`), Path P3 (`l3Fdti = 240 ms`, `l3Frti = 300 ms`), unintended acceleration hazard threshold (`15 N·m`, `200 ms`) |
| **`SampleRev.A` Calibration** | `sudConfirmationTime = 100 ms`, `pvsDeviationLimit = 5.0%` (`50 ms`), `tpsDeviationLimit = 5.0%`, `throttleTrackingErrorLimit = 7.0%` (`50 ms`), `extRequestTimeout = 100 ms`, `l3WrongAnswerThreshold = 3`, `l3ConfiguredQuestionCount = 12` |
| **`SampleRev.A` Plant Contract** | `maxEngineTorque = 250 N·m`, `idleTorque = 15 N·m`, `defaultThrottleAngle = 8.0%`, `tauThrottle = 30 ms`, `tauEngine = 80 ms`, `nominalTestVehicleSpeed = 16.7 m/s`, `simStepSize = 1 ms`, `simStopTime = 3 s` |

---

## 6. V-Model V&V Framework & MathWorks Executable Binding

### 6.1 Reusable V&V Templates (`05_VandV`) & `SampleRev.A` Campaign (`07_Revisions`)

All validation and verification cases are authored as reusable `verification def` templates parameterized by `designRev : EgasDesignRevision`, and instantiated into **20 concrete execution cases** inside `EgasArch_RevA_Campaign`.

- **Layer A — Dynamic Fault-Injection Verification (6 cases, Simulink Test)**: `VER-SM01-RevA`, `VER-SM02-RevA`, `VER-SM03a-RevA` (`FLT-03`), `VER-SM03-RevA` (`FLT-04`), `VER-SM04-RevA`, `VER-SM05-RevA` (evaluating both electrical FTTI and physical plant torque-settling FTTI).
- **Layer B — Static Formal Reasoning (2 cases, Formal Reasoner)**:
  - `VER-ARCH01-RevA`: Statically verifies calibration budget compliance, harmonic MCU schedulability and priority order, L3 Q&A cycle bounds, and analytical worst-case FDTI/FRTI across all 5 safety mechanisms.
  - `VER-ARCH02-RevA`: Statically verifies L3 power/clock/node independence, MCU MPU protection, independent `powerStage` hardware shut-off, and 100% coverage of all 6 faults across 5 PSMs.
- **Layer C — Nominal Driving Baseline (1 case, Simulink Test)**: `VER-NOM01-RevA` (verifies pedal step tracking, external torque reduction, brake override, and zero false-positive safety trips).
- **ISO 26262-4 Clause 8 Validation (11 cases)**: `SG-01` 6-fault iteration matrix (`VAL-SG01-F1`–`F6-RevA`) plus 5 Stakeholder Requirement validations (`VAL-SHR01`–`05-RevA`, with `VAL-SHR04` scoped to process audit).

### 6.2 MathWorks MBD / MCP Executable Binding (`03_EgasArch_RevA_MathWorksBinding.sysml`)

`sampleRevA_MathWorks` (`REV-A-MW`) declares deterministic 1:1 generation and linkage metadata for the following MathWorks artifacts:

- **System Composer**: `EGAS_RevA_Arch` (`EGAS_RevA_Dict.sldd`, `EGAS_Safety_Profile`, SW-to-HW allocation set `EGAS_RevA_Alloc.mldatx`).
- **Simulink Solver & Plant Stubs**: Fixed-step `ode3` (`1 ms`, `3.0 s`, multitasking enabled), continuous plant stubs `EGAS_Plant_Throttle.slx` (`tau = 30 ms`) and `EGAS_Plant_Engine.slx` (`tau = 80 ms`).
- **Stateflow Charts (7)**: `SM_LC01_PvsDiagnostics`, `SM_LC04_L2Reaction`, `SM_LC05_L2OutputStage`, `SM_LC06_L3Monitor`, `SM_SUD03_ExcessJudge`, `SM_SUD04_ExternalRequestGuard`, `SM_SUD05_ThrottleActuatorDiag`.
- **Simulink Fault Analyzer & Test**: 7 executable test cases in `EGAS_RevA_FTTI_Harness` / `EGAS_RevA_FTTI_Tests.mldatx` (`VER-SM01..05-RevA-MW`, `VER-SM03a-RevA-MW`, `VER-NOM01-RevA-MW`).
- **Requirements Toolbox**: `EGAS_RevA_Requirements.slreqx` and `EGAS_RevA_TraceLinks.slmx` (`implements` / `verifies` links and automated RTM generation).

---

## 7. Architecture Governance: Viewpoints & SysIDE View Catalog

`06_Architecture_Governance` defines 6 ISO/IEC/IEEE 42010 Viewpoints (`VP-01`–`06`) and **33 SysIDE Views** (`DiagramViews`: 23, `GridViews`: 10).

| Viewpoint | Scope & Consumer | Realizing Views (`06_4_EgasArch_Views.sysml`) |
| :--- | :--- | :--- |
| **VP-01** (`vp01_spesArchitecture`) | SPES 4-Viewpoint & State Machine Consistency (SysIDE) | `VW-01` (Context), `VW-02`/`02a`–`02f` (UCs & Sequences), `VW-03-1`/`03-2` (FBB/FWB), `VW-04-1`/`04-2`/`04-3` (Logical System/ECU/SUD-L2), `VW-05` (HW Topology), `VW-10a`/`10b` (System & 7 Leaf State Machines) |
| **VP-02** (`vp02_functionalSafetyConcept`) | ISO 26262 Safety Concept, Fault Ontology & V&V (SysIDE) | `VW-06a` (FSR→SYSR Matrix), `VW-06b` (SYSR→SUD-L2 Matrix), `VW-06c` (TSR Table), `VW-07` (Fault Propagation Ontology), `VW-11` (V-Model V&V Catalog) |
| **VP-03** (`vp03_safetyMechanismChain`) | 3-Tier Safety Mechanisms & Deployment Matrices (SysIDE) | `VW-08a` (LSM/PSM Catalog), `VW-08b` (16 Physical SMEs Table), `VW-08c` (8 Safety-Relevant Logical Components), `VW-09a`/`09b`/`09c` (Logical→Task→HW→Bus Matrices), `VW-09d1`–`09d5` + `09d3a` (Physical FTTI Sequences) |
| **VP-04** (`vp04_simulinkSimulation`) | MathWorks Executable Integration (Non-Visual / Tool-Consumed) | `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml` metadata contract |
| **VP-05** (`vp05_ontologyReasoning`) | Formal Reasoning & Static Audit (Non-Visual / Reasoner-Consumed) | `VER-ARCH01-DEF`, `VER-ARCH02-DEF`, Fault Ontology, CCF/FFI invariants |
| **VP-06** (`vp06_semanticLibraryArchitecture`) | Library Unidirectional Layering Audit (Non-Visual / Dependency Audit) | `Library → 00_Common → 01_~07_` package import rules |

---

## 8. Usage & Extending to New Design Revisions

### 8.1 Exploring & Auditing in SysIDE
1. Open the repository root as a **Sensmetry SysIDE** workspace (including `SysideViews.sysml`).
2. Render views from `06_Architecture_Governance/06_4_EgasArch_Views.sysml` (`DiagramViews` and `GridViews`) to inspect the system context (`VW-01`), EGAS 3-level ECU architecture (`VW-04-2`), physical FTTI sequences (`VW-09d1`–`09d5`), traceability matrices (`VW-06a`/`06b`, `VW-09a`–`09c`), and V&V catalog (`VW-11`).

### 8.2 Deriving a New Design Revision (e.g., `SampleRev.B`)
Without modifying any core model or requirement threshold in `01_Requirements` – `05_VandV`, derive a new candidate revision in `07_Revisions/` via SysML v2 subsetting (`:>`) and redefinition (`:>>`):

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

Duplicate `02_1_EgasArch_RevA_Campaign.sysml` and rebind `designRev = sampleRevB` to re-run all 20 V&V cases against the new design candidate.

---

## 9. Modeling Scope & Explicit Exclusions (`@AbstractionScope`)

Each package declares its abstraction fidelity and explicitly excludes the following engineering domains via `@AbstractionScope`:

- **Continuous Plant Physics (`continuousPlantPhysics`)**: Continuous throttle/engine ODEs reside in external Simulink/Simscape stubs (`EGAS_Plant_*.slx`), while SysML v2 holds only the parameter contract (`SimPlantParameterContract`).
- **Circuit/PCB & Source Code Level (`electricalCircuitLevel`, `softwareCodeLevel`)**: Schematics, pin impedances, EMC/ESD, and C-code/compiler/RTOS implementation details are out of scope.
- **Quantitative HW Failure Metrics & Dual-Point Latent Faults (`quantitativeFitPmhf`, `dualPointLatentFaults`)**: Probabilistic FIT/PMHF calculations and multi-point latent fault combinations are excluded.
- **SOTIF, Cybersecurity & Manufacturing/Service (`sotifIso21448`, `cybersecurityIso21434`, `manufacturingService`)**: ISO 21448, ISO/SAE 21434, production calibration, and field servicing are excluded.
