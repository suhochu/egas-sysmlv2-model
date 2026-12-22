library package EgasSemanticLibrary {
    doc
    /* Purpose: Item-independent 3-Level Safety Monitoring Architecture SysML v2 Semantic Library grounded in the "Standardized E-Gas Monitoring Concept" (Version 6.0). 
     * Captures the reusable 3-Level Monitoring pattern across both classic external-ASIC (Fig. 3) and Lockstep-Core/EMM (Fig. 4) ECU architectures—including Level 1 Function, Level 2 Function Monitoring (torque/acceleration/overrun/raw signals), 
     * Level 3 Controller Monitoring (Q&A protocol, µC-internal HW tests, drive-cycle test policies), separated PowerOutputStage vs. IndependentShutoffPath roles, and EGAS mechanism taxonomy—without coupling to any specific vehicle item or powertrain.
     * Usage: Import this library into any EGAS-compliant ECU architecture model (`public import EgasSemanticLibrary::*;`). 
     * Apply role stereotypes (`#egasFc`, `#egasL1`, `#egasL2`, `#egasL3Sw`, `#egasL3Mm`, `#egasEmm`, `#egasHwBlock`, `#egasOutputStage`, `#egasShutoffPath`), 
     * Q&A protocol types (`QnaQuestion`, `QnaAnswer`, `QnaCommunicationPort`), Q&A protocol configuration (`QnaProtocolConfig`), raw-signal and test-policy metadata (`@EgasRawSignal`, `@EgasDiagnosticTestPolicy`), 
     * and `@EgasSafetyMechanism` across functional, logical, and technical layers.
     */
    public import MonitoringLevels::*;
    public import ArchitectureRoles::*;
    public import ControllerMonitoring::*;
    public import SafetyMechanisms::*;

    // =========================================================================
    // 1. MonitoringLevels: EGAS 3-Level Hierarchy, Confirmation, L2 Principles
    //    & Drive-Cycle Phases (EGAS v6.0 Sections 3, 5, 10.1.1, 10.1.3, 10.1.5)
    // =========================================================================
    package MonitoringLevels {
        doc
        /* Purpose: Core EGAS v6.0 enumerations for the 3-Level Monitoring hierarchy, fault debouncing states, error multiplicity classes, 
         * Level 2 monitoring principles, drive-cycle test execution phases, reaction reversibility, and driver warning modes.
         * Usage: Reference these enums in architectural role attributes, safety mechanism metadata, diagnostic test policies, and fault-confirmation state models.
         */

        enum def MonitoringLevel {
            doc
            /* Purpose: Identifies which tier of the standardized 3-Level Monitoring hierarchy an architectural element, shutoff path, or safety mechanism belongs to (EGAS v6.0 Sec. 10.1.1).
             * Usage: Bound automatically on `Level1FunctionUnit`, `Level2MonitorUnit`, `Level3MonitorSoftware`, `MonitoringModule`, and `ErrorManagementModule`, and set explicitly in `@EgasSafetyMechanism` and `IndependentShutoffPath`.
             */
            enum L1; // Level 1 (Function Level): nominal control functions, I/O component diagnostics, and fault reaction actuation.
            enum L2; // Level 2 (Function Monitoring Level): independent functional monitoring verifying L1 behavior and commanding safe-state reactions.
            enum L3; // Level 3 (Controller Monitoring Level): independent hardware/software supervision of MCU program flow, instruction/core integrity, and shutoff path.
        }

        enum def EgasFaultConfirmationState {
            doc
            /* Purpose: Models the EGAS 3-state fault debouncing progression from healthy operation to confirmed defect (EGAS v6.0 Sec. 5, EGAS_e-47–48).
             * Usage: Use in diagnostic/debouncing state machines or status signals distinguishing transient spikes from confirmed faults.
             */
            enum faultFree; // No fault condition detected; diagnostic debounce counter is at zero.
            enum assumedDefected; // Fault condition detected and debounce timer/counter is running, but confirmation threshold is not yet reached.
            enum confirmedDefected; // Fault persisted past the confirmation threshold; safety reaction or safe-state transition is mandated.
        }

        enum def EgasErrorMultiplicityKind {
            doc
            /* Purpose: Classifies single vs. multi-point error occurrences according to EGAS v6.0 definitions (Sec. 3, EGAS_e-18–21).
             * Usage: Use in fault/error analyses or dependent-failure documentation to distinguish single-error coverage from latent/double/dual-error assumptions.
             */
            enum singleError; // A single isolated error occurring in a previously fault-free system.
            enum latentError; // An undetected existing error that remains hidden until revealed by a test or combined with a second error.
            enum doubleError; // Two causally independent errors occurring simultaneously or within a short detection/reaction window.
            enum dualError; // Two causally independent errors occurring sequentially beyond a short period (typically an undetected latent error followed by a second error).
        }

        enum def L2MonitoringPrinciple {
            doc
            /* Purpose: Classifies the standardized EGAS v6.0 Level 2 continuous monitoring principles applicable across gasoline, diesel, hybrid, and electric powertrains (Sec. 10.1.3, EGAS_e-205, 578, 610–633).
             * Usage: Bind to `@EgasSafetyMechanism { l2Principle = L2MonitoringPrinciple::<value>; }` on Level 2 monitoring mechanisms.
             */
            enum torqueComparison; // Compares separately calculated permissible engine torque against estimated actual engine torque (Fig. 5, 6, 8).
            enum accelerationComparison; // Compares permissible vs. actual vehicle acceleration using wheel/vehicle speed or inertial acceleration sensor (A-SaCo; Fig. 7, 9, 11, 13).
            enum overrunMonitoring; // Parallel monitoring path detecting impermissible fuel injection during overrun at idle demand (Fig. 10).
            enum driverDemandPlausibility; // Stationary and dynamic reference-curve plausibility check limiting Level 1 driver demand (Sec. 10.1.3.9, Fig. 14–15).
        }

        enum def EgasTestExecutionPhase {
            doc
            /* Purpose: Distinguishes the three normative EGAS v6.0 driving-cycle execution phases for safety self-tests (EGAS_e-17, 337, 403–404, 639, 642, 648).
             * Usage: Assign to `@EgasDiagnosticTestPolicy { executionPhase = ...; }` to formalize pre-start gating and power-latch retest rules.
             */
            enum initialization; // Executed after ignition-on prior to authorizing engine start/propulsion.
            enum cyclicRuntime; // Executed periodically during active vehicle operation.
            enum powerLatchFollowUp; // Executed during ECU power-latch after ignition-off (if failed, mandatory retest in next initialization).
        }

        enum def EgasReactionReversibility {
            doc
            /* Purpose: Specifies whether a fault reaction may recover within the same driving cycle or remains latched until restart/repair (EGAS v6.0 Sec. 5, EGAS_e-49; Sec. 11).
             * Usage: Bind to `@EgasSafetyMechanism { reversibility = ...; }` or fault-reaction specifications.
             */
            enum reversible; // Reaction can be controllably reset without non-continuous transitions once the fault heals.
            enum irreversible; // Reaction (e.g., irreversible ICO, latched output-stage shutoff) remains active until the next driving cycle.
        }

        enum def EgasDriverWarningKind {
            doc
            /* Purpose: Classifies how the driver is informed when faults cause unintended or degraded system reactions (EGAS v6.0 Sec. 5, EGAS_e-52).
             * Usage: Bind to `@EgasSafetyMechanism { driverWarning = ...; }` to document HMI warning obligations.
             */
            enum none; // No explicit driver warning required for this mechanism.
            enum opticalWarning; // Visual dashboard indicator or warning lamp alerts the driver.
            enum drivingBehaviorModification; // Noticeable degradation (e.g., torque/power limitation) informs the driver.
        }
    } // package MonitoringLevels

    // =========================================================================
    // 2. ArchitectureRoles: Item-Independent 3-Level Logical & Technical Roles
    //    (EGAS v6.0 Sections 9 & 10.1, Fig. 3 & Fig. 4 — reusable across LV / TV)
    // =========================================================================
    package ArchitectureRoles {
        doc
        /* Purpose: Item-independent EGAS architectural role base definitions and semantic metadata tags separating structural hardware/software nodes (`PartUsage`) from independent shutoff connections (`ConnectionUsage`) and raw-signal annotations.
         * Usage: Specialize the abstract definitions or apply `#egasFc`, `#egasL1`, `#egasL2`, `#egasL3Sw`, `#egasL3Mm`, `#egasEmm`, `#egasHwBlock`, `#egasOutputStage`, `#egasShutoffPath`, and `@EgasRawSignal` onto logical and technical elements.
         */
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;
        private import FunctionalSafetySemanticLibrary::Types::AsilLevel;
        private import FunctionalSafetySemanticLibrary::Types::AsilOrigin;
        private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis
                ::AsilAllocatedComponent;
        private import MonitoringLevels::MonitoringLevel;
        private import ControllerMonitoring::QnaProtocolConfig;

        abstract part def FunctionController :> AsilAllocatedComponent {
            doc
            /* Purpose: Abstract main processing unit (FC) hosting Level 1 control software, Level 2 monitoring software, and Level 3 software partner (`L3_SW`), supporting both standard (Fig. 3) and Lockstep-Core (Fig. 4) microcontrollers.
             * Usage: Specialize or apply via `#egasFc` on the primary ECU microcontroller; set `isLockstepCore = true` when using µC-internal lockstep hardware monitoring (EGAS_e-634, 654).
             */
            attribute isLockstepCore : Boolean default false;
        }

        abstract part def MonitoringModule :> AsilAllocatedComponent {
            doc
            /* Purpose: Abstract physically independent hardware monitoring module (`L3_MM`, e.g., watchdog ASIC or secondary controller) supervising the Function Controller via Q&A and driving an independent shutoff path (EGAS v6.0 Sec. 10.1.5), with `monitoringLevel` defaulted to `L3` and optional `qnaConfig` protocol parameters.
             * Usage: Specialize or apply `#egasL3Mm` on external watchdog/monitoring hardware to formalize hardware-level independence against common-cause ECU failures, and optionally redefine `qnaConfig` with project Q&A bounds.
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L3;
            attribute qnaConfig : QnaProtocolConfig [0..1];
        }

        abstract part def Level1FunctionUnit :> AsilAllocatedComponent {
            doc
            /* Purpose: Abstract Level 1 functional component executing nominal control, I/O component diagnostics, and actuation commands (EGAS v6.0 Sec. 10.1.1), with `monitoringLevel` defaulted to `L1`.
             * Usage: Apply via `#egasL1` on supervised L1 components to clearly separate them from independent L2 monitoring units.
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L1;
        }

        abstract part def Level2MonitorUnit :> AsilAllocatedComponent {
            doc
            /* Purpose: Abstract Level 2 central functional monitoring or reaction component independently verifying L1 behavior and triggering safe states (EGAS v6.0 Sec. 9, 10.1.3), with `monitoringLevel` defaulted to `L2`.
             * Usage: Apply via `#egasL2` on L2 functional monitoring and safe-state reaction components.
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L2;
        }

        abstract part def Level3MonitorSoftware :> AsilAllocatedComponent {
            doc
            /* Purpose: Abstract Level 3 monitoring software (`L3_SW`) running on the Function Controller to compute Q&A partial results, verify program flow/memory, and supervise `L3_MM` (EGAS v6.0 Sec. 10.1.5), with `monitoringLevel` defaulted to `L3`.
             * Usage: Apply via `#egasL3Sw` on the on-controller L3 responder component to distinguish it from both L1 control and the external `MonitoringModule`.
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L3;
        }

        abstract part def ErrorManagementModule :> AsilAllocatedComponent {
            doc
            /* Purpose: Abstract microcontroller-internal Hardware Error Management Module (EMM) aggregating ECC, MPU, and Lockstep-Core faults to independently disable output stages or trigger HW reset (EGAS v6.0 Fig. 4, 18, 20; EGAS_e-38, 634–636).
             * Usage: Apply via `#egasEmm` on internal safety-management hardware blocks in Lockstep-Core ECU architectures.
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L3;
        }

        abstract part def AutonomousHwBlock :> AsilAllocatedComponent {
            doc
            /* Purpose: Abstract programmable autonomous hardware block (e.g., Timing Processing Unit TPU, PCP, or angle/time-synchronous co-processor) affecting safety-relevant outputs independently of the main CPU core (EGAS v6.0 EGAS_e-36, Sec. 10.1.5.5, Fig. 4).
             * Usage: Apply via `#egasHwBlock` on co-processors or timer/trigger units that require dedicated RAM/ROM and calculation plausibility monitoring.
             */
        }

        abstract part def PowerOutputStage :> AsilAllocatedComponent {
            doc
            /* Purpose: Abstract power-determining actuator output stage or safety-relevant bus cut-off hardware controlled by redundant `Enable` shutoff paths (EGAS v6.0 Fig. 3 & Fig. 4, Sec. 10.1.5.8).
             * Usage: Apply via `#egasOutputStage` on hardware power stages or logical output-gating components (e.g., `powerStage`, `l2Output`) that physically remove actuation energy when any independent shutoff path de-asserts enable.
             */
        }

        abstract connection def IndependentShutoffPath {
            doc
            /* Purpose: Abstract independent enable/shutoff signal path connecting a monitoring/reaction trigger source (FC/L2, `L3_MM`, or `EMM`) to a `PowerOutputStage`, verified once per driving cycle via shutoff path test (EGAS v6.0 EGAS_e-54–55, Sec. 10.1.5.8, Fig. 3/4).
             * Usage: Apply via `#egasShutoffPath` on logical shutoff channels or physical hardwired shutoff lines (`ConnectionUsage`); ends are left unconstrained so both port-to-port and part-to-part connections are valid.
             */
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin default AsilOrigin::inherited;
            attribute sourceLevel : MonitoringLevel;
            end triggerEnd;
            end outputStageEnd;
        }

        metadata def EgasRawSignal {
            doc
            /* Purpose: Marks a port, signal item, flow, or channel as an unmodified EGAS "Raw Signal" sampled directly from HW input registers or data bus without Level 1 preprocessing (EGAS v6.0 Sec. 3, EGAS_e-28–30, 182, 236).
             * Usage: Attach `@EgasRawSignal` to Level 2 input ports, signals, or channels so formal audits can verify Level 2 does not depend on Level 1-processed values.
             */
        }

        // Abstract usages for SemanticMetadata typing
        abstract part functionControllerUnit : FunctionController [*];
        abstract part level1Unit : Level1FunctionUnit [*];
        abstract part level2Unit : Level2MonitorUnit [*];
        abstract part level3SwUnit : Level3MonitorSoftware [*];
        abstract part monitoringModuleUnit : MonitoringModule [*];
        abstract part errorManagementModuleUnit : ErrorManagementModule [*];
        abstract part autonomousHwBlockUnit : AutonomousHwBlock [*];
        abstract part powerOutputStageUnit : PowerOutputStage [*];
        abstract connection shutoffPathConnection : IndependentShutoffPath [*];

        // Semantic metadata tags for concise annotation in Logical/Technical views
        metadata def <egasFc> FunctionControllerMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#egasFc` typing a `PartUsage` as a `FunctionController` (FC).
             * Usage: Prefix the primary ECU microcontroller as `#egasFc part mcu { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = functionControllerUnit meta SysML::Usage;
        }

        metadata def <egasL1> Level1Metadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#egasL1` typing a `PartUsage` as a `Level1FunctionUnit`.
             * Usage: Prefix L1 logical or physical parts as `#egasL1 part myControlUnit { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = level1Unit meta SysML::Usage;
        }

        metadata def <egasL2> Level2Metadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#egasL2` typing a `PartUsage` as a `Level2MonitorUnit`.
             * Usage: Prefix L2 monitoring or reaction parts as `#egasL2 part myMonitorUnit { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = level2Unit meta SysML::Usage;
        }

        metadata def <egasL3Sw> Level3SwMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#egasL3Sw` typing a `PartUsage` as a `Level3MonitorSoftware`.
             * Usage: Prefix on-controller L3 responder parts as `#egasL3Sw part myL3Software { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = level3SwUnit meta SysML::Usage;
        }

        metadata def <egasL3Mm> Level3MmMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#egasL3Mm` typing a `PartUsage` as a `MonitoringModule` (`L3_MM`).
             * Usage: Prefix external L3 monitoring hardware or logical parts as `#egasL3Mm part myWatchdogModule { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = monitoringModuleUnit meta SysML::Usage;
        }

        metadata def <egasEmm> ErrorManagementModuleMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#egasEmm` typing a `PartUsage` as an `ErrorManagementModule` (EMM).
             * Usage: Prefix internal hardware error management units as `#egasEmm part emm { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = errorManagementModuleUnit meta SysML::Usage;
        }

        metadata def <egasHwBlock> AutonomousHwBlockMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#egasHwBlock` typing a `PartUsage` as an `AutonomousHwBlock` (e.g., TPU/PCP).
             * Usage: Prefix autonomous programmable co-processors as `#egasHwBlock part tpu { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = autonomousHwBlockUnit meta SysML::Usage;
        }

        metadata def <egasOutputStage> PowerOutputStageMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#egasOutputStage` typing a `PartUsage` as a `PowerOutputStage`.
             * Usage: Prefix power-determining output stages as `#egasOutputStage part powerStage { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = powerOutputStageUnit meta SysML::Usage;
        }

        metadata def <egasShutoffPath> IndependentShutoffPathMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#egasShutoffPath` typing a `ConnectionUsage` as an `IndependentShutoffPath`.
             * Usage: Prefix logical or physical independent shutoff lines as `#egasShutoffPath connection l3ShutOffLine ...`.
             */
            :> annotatedElement : SysML::ConnectionUsage;
            :>> baseType = shutoffPathConnection meta SysML::Usage;
        }
    } // package ArchitectureRoles

    // =========================================================================
    // 3. ControllerMonitoring: Level 3 Q&A Protocol, Test Paths, Reactions
    //    & Drive-Cycle Test Policies (EGAS v6.0 Section 10.1.5, Fig. 17–20)
    // =========================================================================
    package ControllerMonitoring {
        doc
        /* Purpose: Reusable EGAS Level 3 Question-and-Answer (Q&A) controller monitoring protocol items, port interface, comprehensive SW/HW test-path taxonomy, 
         * fault-reaction steps, Q&A protocol config, and drive-cycle diagnostic test policies (EGAS v6.0 Sec. 10.1.5).
         * Usage: Use `QnaQuestion`/`QnaAnswer` in functional flows and L3 state machines, `QnaCommunicationPort` (and `~QnaCommunicationPort`) 
         * on L3 interfaces, `QnaProtocolConfig` for normative Q&A bounds, and `@EgasDiagnosticTestPolicy` for startup/cyclic/power-latch test gating.
         */
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import MonitoringLevels::EgasTestExecutionPhase;

        enum def L3TestPathKind {
            doc
            /* Purpose: Enumerates the software and µC-internal hardware diagnostic test paths under EGAS v6.0 Level 3 controller monitoring (Sec. 10.1.5, Fig. 17–20).
             * Usage: Reference in L3 diagnostic coverage specifications, verification cases, or Q&A/EMM test-path allocations.
             */
            enum programFlowCheck; // Verifies deterministic execution order and timeslots of monitored Level 2 modules (Sec. 10.1.5.3, EGAS_e-373–374).
            enum commandSetTest; // Function-specific or auto-generated CPU instruction-set test verifying processor core arithmetic/logic (Sec. 10.1.5.3 a–b).
            enum lockstepComparison; // Hardware lockstep-core comparison detecting processor-core computation divergence (Sec. 10.1.5.3 c, EGAS_e-654).
            enum adcTest; // Verifies analog-to-digital converter gradient, offset, and register/MUX stuck faults (Sec. 10.1.5.9).
            enum ramRomCyclicTest; // Software cyclic RAM/stack and ROM/Flash integrity verification (EGAS_e-641–648, Fig. 19–20).
            enum eccMemoryMonitoring; // Hardware ECC RAM/ROM error detection including correction-count threshold monitoring (EGAS_e-649, Fig. 20).
            enum mpuPermissionCheck; // Hardware Memory Protection Unit (MPU) violation monitoring enforcing FFI across ASIL partitions (Fig. 20, EGAS_e-664).
            enum hwErrorDetectionConfigCheck; // Cyclic/init verification that µC-internal error detection hardware (ECC, MPU, Lockstep) remains properly configured (EGAS_e-640, 656).
            enum hwErrorDetectionLatentTest; // Pre-start latent-defect test verifying error-detection HW penetrates the shutdown path (EGAS_e-639).
            enum programmableHwBlockTest; // Parameter/program memory and plausibility monitoring of autonomous HW blocks such as TPU/PCP (Sec. 10.1.5.5).
            enum internalPeripheryProtection; // Detection of addressing, data corruption, delay, and configuration faults on internal peripherals (Sec. 10.1.5.6).
            enum interCoreDataProtection; // Protection of safety-relevant data exchange across multi-core processors against falsification (Sec. 10.1.5.7).
            enum monitoringModuleSelfTest; // `L3_SW` transmits intentional wrong answers to verify `L3_MM` error-counter increment and liveness (Sec. 10.1.5.1.2).
            enum shutoffPathTest; // Verifies once per driving cycle that FC and `L3_MM` shutoff paths physically disable the output stage (Sec. 10.1.5.8).
        }

        enum def L3FaultReactionKind {
            doc
            /* Purpose: Classifies the escalating fault-reaction and reset steps executed by `L3_MM`, `L3_SW`, or `EMM` under EGAS v6.0 (Sec. 3, 10.1.5.10, Fig. 17–20).
             * Usage: Reference in L3 monitoring state machines, watchdog/EMM reaction specifications, or memory-test fault-handling tables.
             */
            enum incrementErrorCounter; // Increments the L3 wrong-answer counter without yet cutting off actuation (below fault threshold).
            enum disableOutputStages; // Immediately asserts an independent shutoff path to de-energize power-determining output stages.
            enum swReset; // Software-initiated controller reset via function call (e.g., ROM/RAM test or EMM config fault; EGAS_e-32).
            enum hwReset; // Hardware-initiated reset via external watchdog/`L3_MM` or internal EMM (EGAS_e-33, Fig. 18, 20).
            enum inhibitEngineStart; // Blocks engine run authorization until required pre-start tests (e.g., shutoff path, ROM) pass (EGAS_e-337, 404).
            enum remainInBootBlock; // Keeps ECU in boot block on incomplete/corrupted flash programming or repeated reset lockout (EGAS_e-430, 499, 501).
            enum retestInNextInit; // Schedules mandatory re-execution of a failed follow-up/power-latch test during the next initialization (EGAS_e-403, 648).
            enum permanentShutoffLockout; // Latches power-stage shutoff (currentless) until vehicle restart after exceeding max allowed resets (EGAS_e-422–423).
        }

        item def QnaQuestion {
            doc
            /* Purpose: Cyclic challenge payload transmitted from `L3_MM` to `L3_SW` carrying `questionId` and current `errorCounterStatus`.
             * Usage: Type challenge outputs on `L3_MM`, inputs on `L3_SW`, and Q&A item flows across functional and logical layers.
             */
            attribute questionId : Integer;
            attribute errorCounterStatus : Integer;
        }

        item def QnaAnswer {
            doc
            /* Purpose: Combined numerical diagnostic response returned from `L3_SW` to `L3_MM`, carrying `combinedTestResult`, validity flag `isValid`, and `isIntentionalFaultCheck` for `L3_MM` self-testing.
             * Usage: Type response flows from `L3_SW` to `L3_MM` and guard L3 monitoring state transitions using `ans.isValid`.
             */
            attribute combinedTestResult : Integer;
            attribute isValid : Boolean default true;
            attribute isIntentionalFaultCheck : Boolean default false;
        }

        port def QnaCommunicationPort {
            doc
            /* Purpose: Bidirectional Q&A interface between `L3_MM` (provider: `out question`, `in answer`) and `L3_SW` (conjugated `~QnaCommunicationPort` on the Function Controller).
             * Usage: Instantiate `port qnaPort : QnaCommunicationPort;` on the monitoring module and `port qnaPort : ~QnaCommunicationPort;` on the Function Controller to guarantee directional port symmetry.
             */
            out item question : QnaQuestion;
            in item answer : QnaAnswer;
        }

        attribute def QnaProtocolConfig {
            doc
            /* Purpose: Quantitative configuration structure specifying normative Level 3 Q&A supervision bounds (iteration period <= 80 ms, >= 10 questions, asymmetric error-counter increments/decrements, answer timing window, and max resets per driving cycle; EGAS v6.0 Sec. 10.1.5.1–10.1.5.4, 10.1.5.10).
             * Usage: Redefine `MonitoringModule::qnaConfig` or instantiate `attribute qnaConfig : QnaProtocolConfig { ... }` on an L3 module or task using project catalog constants (`ISQ::DurationValue` supported).
             */
            attribute maxIterationPeriod : DurationValue;
            attribute minQuestionCount : Integer;
            attribute faultReactionThreshold : Integer [0..1];
            attribute errorIncrementStep : Integer [0..1];
            attribute errorDecrementStep : Integer [0..1];
            attribute maxResetsPerDriveCycle : Integer [0..1];
            attribute answerWindowMin : DurationValue [0..1];
            attribute answerWindowMax : DurationValue [0..1];
        }

        metadata def EgasDiagnosticTestPolicy {
            doc
            /* Purpose: Normative EGAS v6.0 execution-phase and start-gating policy for startup, cyclic, and power-latch self-tests (shutoff path test, ROM/RAM check, ECC latent-defect test; EGAS_e-337, 403–404, 639, 642, 648).
             * Usage: Attach to diagnostic actions, tasks, or safety mechanisms to make start-authorization blocking and power-latch retest rules machine-auditable.
             */
            attribute executionPhase : EgasTestExecutionPhase [1..*];
            attribute blocksEngineStartOnFailure : Boolean default false;
            attribute retestInNextInitOnFault : Boolean default false;
            attribute intervalDriveCycles : Integer [0..1];
        }
    } // package ControllerMonitoring

    // =========================================================================
    // 4. SafetyMechanisms: EGAS Specialization of ISO 26262 SafetyMechanism
    // =========================================================================
    package SafetyMechanisms {
        doc
        /* Purpose: EGAS-specific specialization of ISO 26262 `SafetyMechanism` adding `monitoringLevel` (`L1`/`L2`/`L3`), item-independent `EgasMechanismCategory`, optional `l2Principle`, reaction `reversibility`, and `driverWarning`.
         * Usage: Specialize into an item-specific metadata def (adding project-specific typed fault modes if needed) or apply `@EgasSafetyMechanism` directly on active safety mechanisms.
         */
        private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis::SafetyMechanism;
        private import MonitoringLevels::MonitoringLevel;
        private import MonitoringLevels::L2MonitoringPrinciple;
        private import MonitoringLevels::EgasReactionReversibility;
        private import MonitoringLevels::EgasDriverWarningKind;

        enum def EgasMechanismCategory {
            doc
            /* Purpose: Categorizes item-independent EGAS v6.0 safety mechanisms across Levels 1, 2, and 3 (Sec. 5, 9, 10.1–10.3).
             * Usage: Assign to `@EgasSafetyMechanism { egasCategory = EgasMechanismCategory::<value>; }` for structured 3-level compliance reporting.
             */
            enum signalRangeCheck; // Single-channel electrical/value range check detecting short-to-ground, short-to-battery, or open-circuit faults.
            enum redundantSensorPlausibility; // Dual-channel cross-comparison between redundant sensors to detect drift or single-channel failure.
            enum actuatorPlausibility; // Comparison of commanded vs. actual actuator position/response to detect stuck or sluggish actuators.
            enum externalRequestProtection; // Checksum, alive-counter, timeout, and plausibility checks protecting external controller requests.
            enum continuousFunctionalMonitoring; // Level 2 independent calculation comparing estimated actual output against permissible limits (torque/acceleration/overrun).
            enum driverDemandPlausibility; // Stationary and dynamic driver-demand reference-curve check in Level 2 (Sec. 10.1.3.9).
            enum faultReactionMonitoring; // Level 2 supervision verifying that Level 1 actually executes commanded fault reactions (e.g., ICO; EGAS_e-206, 242, 531–532).
            enum programFlowCheck; // Program flow control verifying sequence and timeslots of safety-critical Level 2/3 modules (EGAS_e-208, 373).
            enum qnaControllerMonitoring; // Level 3 cyclic Question-and-Answer supervision of the main Function Controller by an independent module.
            enum hwErrorDetection; // µC-internal hardware error detection (Lockstep-Core, ECC, MPU, EMM; EGAS_e-637–656).
            enum independentShutoffPath; // Hardware-enforced output cut-off path independent of L1 control software.
            enum shutoffPathSelfTest; // Pre-drive or power-latch test verifying that FC and L3 shutoff paths actually disable the output stage.
            enum adcSelfTest; // Periodic ADC diagnostic verifying gradient, offset, and register/MUX integrity.
            enum memoryIntegrityTest; // Cyclic/startup RAM and ROM checksum, complement, or ECC test detecting memory corruption.
            enum powerSupplyMonitoring; // Supply voltage drift/out-of-range supervision triggering controllable reactions (EGAS_e-55, 502–503).
            enum programmingIntegrityCheck; // Flash programming completeness/integrity verification keeping ECU in boot block on fault (EGAS_e-498–501).
            enum safeEngineStop; // Independent safe engine stop on ignition-off (T15=off) bypassing the main controller (Sec. 10.3.1, EGAS_e-440–441).
        }

        metadata def EgasSafetyMechanism :> SafetyMechanism {
            doc
            /* Purpose: EGAS 3-level specialization of ISO 26262 `SafetyMechanism` binding each active mechanism to its `monitoringLevel` (`L1`/`L2`/`L3`), optional `egasCategory`, `l2Principle`, `reversibility`, and `driverWarning`.
             * Usage: Specialize in a project common package or apply directly to parts, ports, channels, tasks, and chains so automated safety audits can slice mechanisms by ISO 26262 kind, EGAS level, and reaction properties.
             */
            attribute monitoringLevel : MonitoringLevel;
            attribute egasCategory : EgasMechanismCategory [0..1];
            attribute l2Principle : L2MonitoringPrinciple [0..1];
            attribute reversibility : EgasReactionReversibility [0..1];
            attribute driverWarning : EgasDriverWarningKind [0..1];
        }
    } // package SafetyMechanisms
} // library package EgasSemanticLibrary
