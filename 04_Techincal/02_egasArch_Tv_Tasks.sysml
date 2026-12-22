package EgasArch_Tv_Tasks {
    doc
    /* SPES 2020 Technical Viewpoint — Execution Schedulers & Periodic Software/ASIC Tasks (Sections 7.2.2, 7.2.6), defining `mcuScheduler` (`SCH-MCU`), `l3AsicScheduler` (`SCH-L3`), and 4 periodic execution tasks (`TASK-L1`, `TASK-L2M`, `TASK-L2R`, `TASK-L3`) with explicit `period`, `wcet`, `deadline`, `priority`, and `@EgasItemSafetyMechanism` tags. Establishes the temporal execution model required to verify harmonic MCU schedulability, enforce strict priority ordering (`L2R > L2M > L1`), bound L3 Q&A cycle times, and anchor discrete sample times (`Ts`) for Simulink / System Composer simulation. */
    private import ScalarValues::*;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Catalog::EgasStandard::*;
    private import EgasArch_Common_Catalog::SafetyTargets::sg01Asil;
    private import EgasArch_Tv_Hardware::*;

    @AbstractionScope {
        fidelity = FidelityLevel::physicalHardware;
        excludedDomains = ExclusionDomainKind::softwareCodeLevel;
    }
    @ToolingBinding {
        targets = (
            ToolTargetKind::SysIDE, ToolTargetKind::SimulinkPlant, ToolTargetKind::FormalReasoner,
        );
        role = ToolArtifactRole::periodicTask;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::timingBudget;
        requiresExternalValidation = true;
    }

    // =========================================================================
    // 1. Reusable Scheduler & Task Definitions (Reused 2+ times)
    // =========================================================================
    part def Scheduler {
        doc
        /* Execution scheduler bound to a single physical `EgasComputingResource` with a typed `SchedulingPolicyKind`. */
        attribute policy : SchedulingPolicyKind;
        ref part hostNode : EgasComputingResource [1];
    }

    action def ExecutionTask :> SoftwareTask {
        doc
        /* Periodic software or ASIC execution task specializing SPES 2020 `SoftwareTask` with inherited `period`, `deadline`, `wcet`, `priority`, plus `asil` and `scheduler`. */
        attribute asil : AsilLevel = sg01Asil;
        ref part scheduler : Scheduler [1];
    }

    // =========================================================================
    // 2. Platform Schedulers (Main MCU & Independent L3 ASIC)
    // =========================================================================
    part <'SCH-MCU'> mcuScheduler : Scheduler {
        doc
        /* Fixed-priority preemptive RTOS scheduler hosted on `technicalEgasPlatform.mcu`. */
        :>> policy = SchedulingPolicyKind::fixedPriorityPreemptive;
        ref part :>> hostNode = technicalEgasPlatform.mcu;
    }

    part <'SCH-L3'> l3AsicScheduler : Scheduler {
        doc
        /* Independent time-triggered hardware scheduler hosted on `technicalEgasPlatform.l3Asic`. */
        :>> policy = SchedulingPolicyKind::timeTriggered;
        ref part :>> hostNode = technicalEgasPlatform.l3Asic;
    }

    // =========================================================================
    // 3. Periodic Execution Tasks (Simulink Sample Time & Timing Budget Anchors)
    // =========================================================================
    action <'TASK-L1'> l1ControlTask : ExecutionTask {
        doc
        /* Periodic Level 1 control and input-diagnostics task (`period = 10 ms`, `wcet = 2 ms`, `deadline = 10 ms`, `priority = 2`) scheduled on `mcuScheduler`. Executes `LC-01` (`l1InputDiagnostics`) and `LC-02` (`l1Control`) at a 10 ms control cadence while yielding CPU priority to Level 2 monitoring and reaction. */
        ref part :>> scheduler = mcuScheduler;
        @SafetyMechanismElement {
            smeId = "SME-TK-01";
            elementKind = SmeElementKind::swTask;
            role = SmScopeKind::endToEnd;
            monitoringLevel = MonitoringLevel::L1;
            asil = AsilLevel::B;
            realizedPsmIds = "PSM-01";
        }
    }

    action <'TASK-L2M'> l2MonitorTask : ExecutionTask {
        doc
        /* Periodic Level 2 functional monitoring task (`period = 10 ms`, `wcet = 2 ms`, `deadline = 10 ms`, `priority = 3`) scheduled on `mcuScheduler`. Executes `LC-03` / `SUD-L2` (`l2MonitorSud`) at higher priority than `l1ControlTask` to guarantee timely torque-excess, TPS/actuator, and external-CAN fault detection. */
        ref part :>> scheduler = mcuScheduler;
        @SafetyMechanismElement {
            smeId = "SME-TK-02";
            elementKind = SmeElementKind::swTask;
            role = SmScopeKind::detection;
            monitoringLevel = MonitoringLevel::L2;
            asil = AsilLevel::B;
            realizedPsmIds = ("PSM-02", "PSM-03", "PSM-04",);
        }
    }

    action <'TASK-L2R'> l2ReactionOutputTask : ExecutionTask {
        doc
        /* Highest-priority MCU task (`period = 10 ms`, `wcet = 1 ms`, `deadline = 10 ms`, `priority = 4`) scheduled on `mcuScheduler`. Executes `LC-04` (`l2Reaction`) and `LC-05` (`l2Output`) with top MCU priority so safe-state demand override, ICO assertion, and driver warning cannot be delayed by lower-priority tasks within `p1Frti`. */
        ref part :>> scheduler = mcuScheduler;
        @SafetyMechanismElement {
            smeId = "SME-TK-03";
            elementKind = SmeElementKind::swTask;
            role = SmScopeKind::reaction;
            monitoringLevel = MonitoringLevel::L2;
            asil = AsilLevel::B;
            realizedPsmIds = ("PSM-02", "PSM-03", "PSM-04",);
        }
    }

    action <'TASK-L3'> l3QnaTask : ExecutionTask {
        doc
        /* Independent Level 3 Q&A controller-monitoring task (`period = 40 ms <= qnaCycleMax 80 ms`, `wcet = 1 ms`, `deadline = 40 ms`, `priority = 1`) scheduled on `l3AsicScheduler`. Executes `LC-06` (`l3Monitor`) on the physically separate `l3Asic` to detect main-MCU integrity faults within `l3WrongAnswerThreshold * 40 ms` and assert hardwired shut-off. */
        ref part :>> scheduler = l3AsicScheduler;
        attribute qnaConfig : QnaProtocolConfig {
            :>> maxIterationPeriod = qnaCycleMax;
            :>> minQuestionCount = qnaQuestionCountMin;
        }
        @EgasDiagnosticTestPolicy {
            executionPhase = (
                EgasTestExecutionPhase::initialization, EgasTestExecutionPhase::cyclicRuntime,
            );
            blocksEngineStartOnFailure = engineStartRequiresSuccessfulShutdownPathTest;
            intervalDriveCycles = shutdownPathTestIntervalDriveCycles;
        }
        @SafetyMechanismElement {
            smeId = "SME-TK-04";
            elementKind = SmeElementKind::swTask;
            role = SmScopeKind::detection;
            monitoringLevel = MonitoringLevel::L3;
            asil = AsilLevel::B;
            realizedPsmIds = "PSM-05";
        }
    }
} // package EgasArch_Tv_Tasks
