package EgasArch_Tv_Deployment {
    doc
    /* SPES 2020 Technical Viewpoint — Viewpoint Mapping & Physical Safety Mechanism Deployment (Section 7.3), allocating logical components and channels onto execution tasks, hardware nodes, and physical buses, deploying `PSM-01` through `PSM-05`, closing `indepL2FromL1` / `indepL3FromL1L2` FFI satisfactions, and linking `PSM-01`..`05` to `FLT-01`..`06` via `#MitigatesFault`. Bridges the hardware-independent Logical Viewpoint (`03_Logical`) to the concrete Technical Platform (`04_Physical`), isolating exclusively active Detection -> Reaction -> SafeState physical elements per safety mechanism chain for ISO 26262 auditability. */
    private import Allocations::*;
    private import ModelingMetadata::*;
    private import Parts::Part;
    private import Ports::Port;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Faults::*;
    private import EgasArch_Lwb_Logical::*;
    private import EgasArch_Lwb_L2Monitor::l2MonitorSud;
    private import EgasArch_Tv_Hardware::*;
    private import EgasArch_Tv_Tasks::*;

    @AbstractionScope {
        fidelity = FidelityLevel::physicalHardware;
        excludedDomains = (
            ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::softwareCodeLevel,
        );
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
        role = ToolArtifactRole::staticInvariant;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::independenceFfi;
        requiresExternalValidation = false;
    }

    // =========================================================================
    // 1. Logical Component -> Execution Task Allocations
    // =========================================================================
    allocation deployLc01ToTask : Allocation
        allocate logicalEgasWb.ecu.l1InputDiagnostics to l1ControlTask;
    allocation deployLc02ToTask : Allocation allocate logicalEgasWb.ecu.l1Control to l1ControlTask;
    allocation deployLc03ToTask : Allocation allocate logicalEgasWb.ecu.l2Monitor to l2MonitorTask;
    allocation deploySudL2ToTask : Allocation allocate l2MonitorSud to l2MonitorTask;
    allocation deployLc04ToTask : Allocation
        allocate logicalEgasWb.ecu.l2Reaction to l2ReactionOutputTask;
    allocation deployLc05ToTask : Allocation
        allocate logicalEgasWb.ecu.l2Output to l2ReactionOutputTask;
    allocation deployLc06ToTask : Allocation allocate logicalEgasWb.ecu.l3Monitor to l3QnaTask;

    // =========================================================================
    // 2. Execution Task & Subsystem LC -> Physical Hardware Allocations
    // =========================================================================
    allocation deployL1TaskToMcu : Allocation allocate l1ControlTask to technicalEgasPlatform.mcu;
    allocation deployL2MTaskToMcu : Allocation allocate l2MonitorTask to technicalEgasPlatform.mcu;
    allocation deployL2RTaskToMcu : Allocation
        allocate l2ReactionOutputTask to technicalEgasPlatform.mcu;
    allocation deployL3TaskToAsic : Allocation allocate l3QnaTask to technicalEgasPlatform.l3Asic;

    allocation deployOutputStageToHw : Allocation
        allocate logicalEgasWb.ecu.l2Output to technicalEgasPlatform.powerStage;
    allocation deployPedalLcToHw : Allocation
        allocate logicalEgasWb.accelerationPedal to technicalEgasPlatform.pedalHw;
    allocation deployThrottleLcToHw : Allocation
        allocate logicalEgasWb.throttleValve to technicalEgasPlatform.throttleHw;

    // =========================================================================
    // 3. Logical Channel -> Physical Communication Resource Allocations
    // =========================================================================
    allocation mapL3QnaToSpi : Allocation
        allocate logicalEgasWb.ecu.l3QnaChannel to technicalEgasPlatform.spiQnaBus;
    allocation mapL3ShutOffToHardwired : Allocation
        allocate logicalEgasWb.ecu.l3ShutOffChannel to technicalEgasPlatform.l3ShutOffLine;
    allocation mapL2IcoToHardwired : Allocation
        allocate logicalEgasWb.ecu.reactIcoToOutChannel to technicalEgasPlatform.l2IcoLine;
    allocation mapTpsFeedbackToAdc : Allocation
        allocate logicalEgasWb.ecu.tpsFeedbackTapChannel to technicalEgasPlatform.tpsAnalogBus;
    allocation mapExternalRequestToCan : Allocation
        allocate logicalEgasWb.ecu.torqueIntervention to technicalEgasPlatform.vehicleCanBus;

    allocation deployMcuSchedulerToMcu : Allocation
        allocate mcuScheduler to technicalEgasPlatform.mcu;
    allocation deployL3SchedulerToAsic : Allocation
        allocate l3AsicScheduler to technicalEgasPlatform.l3Asic;

    // =========================================================================
    // 4. Physical-Level Safety Mechanism Deployment (ISO 26262: PSM-01 ~ PSM-05)
    // Reused 5 times across PSM-01 ~ PSM-05; includes ONLY active Detection /
    // Reaction / Safe-State elements per SM chain.
    // =========================================================================
    occurrence def PhysicalSafetyMechanismDeployment {
        doc
        /* Reusable physical deployment record binding a `LogicalSafetyMechanism` to its active physical `detectionTasks`, `reactionTasks`, `safetyHwMechanisms`, `safetyPorts`, and `safetyChannels`. */
        ref logicalSm : LogicalSafetyMechanism [1];
        ref action detectionTasks : ExecutionTask [1..*];
        ref action reactionTasks : ExecutionTask [0..*];
        ref part safetyHwMechanisms : Part [0..*];
        ref safetyPorts : Port [0..*];
        ref safetyChannels : PhysicalCommunicationChannel [1..*];
    }

    occurrence <'PSM-01'> psm01_PedalPlausibilityLimpHome : PhysicalSafetyMechanismDeployment {
        doc
        /* Physical deployment of `LSM-01` (`PSM-01`): `PVS1`/`PVS2` plausibility detection and limp-home torque limitation executed by `l1ControlTask` over `pvsAnalogBus`. Maps Level 1 pedal-fault containment onto concrete physical software and ADC resources while excluding the generic host `mcu` and fault-originating `pedalHw`. */
        ref :>> logicalSm = lsm01_PedalPlausibilityLimpHome;
        ref action :>> detectionTasks = l1ControlTask;
        ref action :>> reactionTasks = l1ControlTask;
        ref :>> safetyChannels = technicalEgasPlatform.pvsAnalogBus;

        @EgasItemSafetyMechanism {
            smId = "PSM-01";
            kind = MechanismKind::plausibility;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = "pvsChannelDeviation";
            monitoringLevel = MonitoringLevel::L1;
            egasCategory = EgasMechanismCategory::redundantSensorPlausibility;
            reversibility = EgasReactionReversibility::reversible;
            driverWarning = EgasDriverWarningKind::drivingBehaviorModification;
            targetFaults = FaultModeKind::pvsChannelDeviation;
        }

        #refinement dependency PSM01RefinesLSM01
            from psm01_PedalPlausibilityLimpHome
            to lsm01_PedalPlausibilityLimpHome;
    }

    occurrence <'PSM-02'> psm02_TorqueMonitoringSafeState : PhysicalSafetyMechanismDeployment {
        doc
        /* Physical deployment of `LSM-02` (`PSM-02`): Level 2 torque-excess detection (`l2MonitorTask`) and safe-state reaction (`l2ReactionOutputTask` -> `powerStage`) over `pvsAnalogBus`, `engineSensorBus`, and `mcuToPowerStageCtrl`. Realizes continuous Level 2 functional monitoring and safe-state actuation across higher-priority MCU tasks and the actuator power stage while excluding generic `mcu`. */
        ref :>> logicalSm = lsm02_TorqueMonitoringSafeState;
        ref action :>> detectionTasks = l2MonitorTask;
        ref action :>> reactionTasks = l2ReactionOutputTask;
        ref part :>> safetyHwMechanisms = technicalEgasPlatform.powerStage;
        ref :>> safetyChannels = (
            technicalEgasPlatform.pvsAnalogBus, technicalEgasPlatform.engineSensorBus,
            technicalEgasPlatform.mcuToPowerStageCtrl,
        );

        @EgasItemSafetyMechanism {
            smId = "PSM-02";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = "torqueExcess";
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::continuousFunctionalMonitoring;
            l2Principle = L2MonitoringPrinciple::torqueComparison;
            reversibility = EgasReactionReversibility::reversible;
            driverWarning = EgasDriverWarningKind::drivingBehaviorModification;
            targetFaults = FaultModeKind::torqueExcess;
        }

        #refinement dependency PSM02RefinesLSM02
            from psm02_TorqueMonitoringSafeState
            to lsm02_TorqueMonitoringSafeState;
    }

    occurrence <'PSM-03'> psm03_ThrottleActuatorIcoEscalation : PhysicalSafetyMechanismDeployment {
        doc
        /* Physical deployment of `LSM-03` (`PSM-03`): TPS/actuator fault detection (`l2MonitorTask` via `tpsAnalogBus`) and irreversible ICO reaction (`l2ReactionOutputTask` -> `mcu.l2IcoOut` -> `l2IcoLine` -> `powerStage`). Establishes a dedicated hardwired Stage 2 ICO path from Level 2 reaction to the power stage, excluding generic `mcu` and fault-originating `throttleHw`. */
        ref :>> logicalSm = lsm03_ThrottleActuatorIcoEscalation;
        ref action :>> detectionTasks = l2MonitorTask;
        ref action :>> reactionTasks = l2ReactionOutputTask;
        ref part :>> safetyHwMechanisms = technicalEgasPlatform.powerStage;
        ref :>> safetyPorts = technicalEgasPlatform.mcu.l2IcoOut;
        ref :>> safetyChannels = (
            technicalEgasPlatform.tpsAnalogBus, technicalEgasPlatform.l2IcoLine,
        );

        @EgasItemSafetyMechanism {
            smId = "PSM-03";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = ("tpsPlausibilityDrift", "throttleActuatorStuck",);
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::actuatorPlausibility;
            reversibility = EgasReactionReversibility::irreversible;
            driverWarning = EgasDriverWarningKind::opticalWarning;
            targetFaults = (
                FaultModeKind::tpsPlausibilityDrift, FaultModeKind::throttleActuatorStuck,
            );
        }

        #refinement dependency PSM03RefinesLSM03
            from psm03_ThrottleActuatorIcoEscalation
            to lsm03_ThrottleActuatorIcoEscalation;
    }

    occurrence <'PSM-04'> psm04_ExternalAndInputProtection : PhysicalSafetyMechanismDeployment {
        doc
        /* Physical deployment of `LSM-04` (`PSM-04`): external CAN torque-request CRC/alive/timeout validation (`vehicleCanBus` + `l2MonitorTask`) and inhibition/ safe-state reaction (`l2ReactionOutputTask` -> `powerStage`). Maps external ECU bus-fault detection and containment onto concrete CAN and Level 2 task resources while excluding the generic `mcu` host. */
        ref :>> logicalSm = lsm04_ExternalAndInputProtection;
        ref action :>> detectionTasks = l2MonitorTask;
        ref action :>> reactionTasks = l2ReactionOutputTask;
        ref part :>> safetyHwMechanisms = technicalEgasPlatform.powerStage;
        ref :>> safetyChannels = technicalEgasPlatform.vehicleCanBus;

        @EgasItemSafetyMechanism {
            smId = "PSM-04";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = "externalCanFault";
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::externalRequestProtection;
            reversibility = EgasReactionReversibility::reversible;
            driverWarning = EgasDriverWarningKind::drivingBehaviorModification;
            targetFaults = FaultModeKind::externalCanFault;
        }

        #refinement dependency PSM04RefinesLSM04
            from psm04_ExternalAndInputProtection
            to lsm04_ExternalAndInputProtection;
    }

    occurrence <'PSM-05'> psm05_L3ControllerMonitoringShutOff : PhysicalSafetyMechanismDeployment {
        doc
        /* Physical deployment of `LSM-05` (`PSM-05`): independent Level 3 Q&A monitoring (`l3Asic` + `l3QnaTask` over `spiQnaBus`) and pure hardware shut-off reaction (`l3Asic.hardwiredShutOffOut` -> `l3ShutOffLine` -> `powerStage`). Bypasses the main MCU completely on controller integrity failure, delivering hardware-independent Stage 3 `FullCutOff` (`reactionTasks` intentionally empty). */
        ref :>> logicalSm = lsm05_L3ControllerMonitoringShutOff;
        ref action :>> detectionTasks = l3QnaTask;
        ref part :>> safetyHwMechanisms = (
            technicalEgasPlatform.l3Asic, technicalEgasPlatform.powerStage,
        );
        ref :>> safetyPorts = technicalEgasPlatform.l3Asic.hardwiredShutOffOut;
        ref :>> safetyChannels = (
            technicalEgasPlatform.spiQnaBus, technicalEgasPlatform.l3ShutOffLine,
        );

        @EgasItemSafetyMechanism {
            smId = "PSM-05";
            kind = MechanismKind::watchdog;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = "controllerIntegrityFault";
            monitoringLevel = MonitoringLevel::L3;
            egasCategory = EgasMechanismCategory::qnaControllerMonitoring;
            reversibility = EgasReactionReversibility::irreversible;
            driverWarning = EgasDriverWarningKind::opticalWarning;
            targetFaults = FaultModeKind::controllerIntegrityFault;
        }

        #refinement dependency PSM05RefinesLSM05
            from psm05_L3ControllerMonitoringShutOff
            to lsm05_L3ControllerMonitoringShutOff;
    }

    // =========================================================================
    // 5. FFI Requirement Satisfaction & CCF Mitigation Traceability
    //    (Formal independence checks are executed in VER-ARCH-02 rather than asserted as axioms.)
    // =========================================================================
    satisfy indepL2FromL1 by technicalEgasPlatform.mcu;
    satisfy indepL3FromL1L2 by technicalEgasPlatform;

    #refinement dependency l3PhysicalSeparationMitigatesCcf
        from technicalEgasPlatform::l3Asic, l3QnaTask
        to ccfSharedEcu;

    // =========================================================================
    // First-Class Fault Mitigation Traceability (PSM-01 ~ PSM-05 -> FLT-01 ~ FLT-06)
    // =========================================================================
    #MitigatesFault dependency psm01MitigatesPvsFault
        from psm01_PedalPlausibilityLimpHome
        to faultPvsDeviation;
    #MitigatesFault dependency psm02MitigatesTorqueExcess
        from psm02_TorqueMonitoringSafeState
        to faultTorqueExcess;
    #MitigatesFault dependency psm03MitigatesThrottleFaults
        from psm03_ThrottleActuatorIcoEscalation
        to faultTpsPlausibility, faultThrottleActuatorStuck;
    #MitigatesFault dependency psm04MitigatesExternalCanFault
        from psm04_ExternalAndInputProtection
        to faultExternalCan;
    #MitigatesFault dependency psm05MitigatesControllerFault
        from psm05_L3ControllerMonitoringShutOff
        to faultControllerIntegrity;
} // package EgasArch_Tv_Deployment
