package EgasArch_Lwb_L2Monitor {
    doc
    /* SPES 2020 Logical Viewpoint — Abstraction Layer 1 decomposition of the `l2Monitor` System Under Development (`SUD-L2` / `l2MonitorSud`) into 6 cohesive internal units, with full Layer-1 function allocations (`FN-01`..`05`, `FN-14`, `FN-21`, `FN-22`), `SUD-L2-01`..`06` requirement satisfactions, and refinement links to `LSM-02`..`04`. Demonstrates SPES 2020 vertical granularity refinement inside the Level 2 Functional Monitor, separating torque calculation, debounce confirmation, external request guarding, throttle/actuator diagnostics, and safe-state coordination. */
    private import Allocations::*;
    private import ModelingMetadata::*;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Signals::TorqueMonitorStatus;
    private import EgasArch_Common_Catalog::SafetyTargets::sg01Asil;
    private import EgasArch_Lwb_Behavior::ExcessJudgeStateMachine;
    private import EgasArch_Lwb_Behavior::ExternalRequestGuardStateMachine;
    private import EgasArch_Lwb_Behavior::ThrottleActuatorDiagStateMachine;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Sysr_L2Monitor::*;
    private import EgasArch_Fwb_Function::*;
    private import EgasArch_Lwb_Logical::SafeStateRequestPort;
    private import EgasArch_Lwb_Logical::ExternalRequestFaultPort;
    private import EgasArch_Lwb_Logical::ThrottleFaultPort;
    private import EgasArch_Lwb_Logical::InjectionCutOffPort;
    private import EgasArch_Lwb_Logical::ThrottleFeedbackTapPort;
    private import EgasArch_Lwb_Logical::ThrottleCommandTapPort;
    private import EgasArch_Lwb_Logical::logicalEgasWb;
    private import EgasArch_Lwb_Logical::lsm02_TorqueMonitoringSafeState;
    private import EgasArch_Lwb_Logical::lsm03_ThrottleActuatorIcoEscalation;
    private import EgasArch_Lwb_Logical::lsm04_ExternalAndInputProtection;

    @AbstractionScope {
        fidelity = FidelityLevel::logicalDiscrete;
        excludedDomains = ExclusionDomainKind::softwareCodeLevel;
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer);
        role = ToolArtifactRole::architectureStructure;
    }

    // Internal value channel reused across permissibleTorqueUnit, actualTorqueUnit, and excessJudgeUnit.
    port def TorqueValuePort {
        doc
        /* Internal Layer-1 value port transferring a scalar `TorqueQuantity`. Contract: Connects `permissibleTorqueUnit` and `actualTorqueUnit` outputs to conjugated `~TorqueValuePort` inputs on `excessJudgeUnit`. */
        out attribute torque : TorqueQuantity;
    }

    // Reused 6 times across the Layer-1 SUD units inside `l2MonitorSud`.
    part def L2MonitorUnitComponent :> Level2MonitorUnit {
        doc
        /* Reusable Layer-1 logical unit base type (`ASIL B`, `@AbstractionLayer 1`) instantiated by all 6 internal units of `l2MonitorSud`. */
        :>> asil = sg01Asil;
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e121", "EGAS-e122", "EGAS-e123", "EGAS-e204", "EGAS-e205");
        }
    }

    // Layer-1 SUD usage directly subsetting `logicalEgasWb.ecu.l2Monitor` (eliminating single-use `L2MonitorSudComponent`).
    part <'SUD-L2'> l2MonitorSud :> logicalEgasWb.ecu.l2Monitor {
        doc
        /* Layer-1 L2 Monitor SUD (6 internal units). */
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e108", "EGAS-e109", "EGAS-e110", "EGAS-e121", "EGAS-e123", "EGAS-e127");
        }

        // 1. Torque Monitoring Units (SUD-L2-01, SUD-L2-02; FN-01 ~ FN-05)
        part <'SUD-L2-1'> permissibleTorqueUnit : L2MonitorUnitComponent {
            doc
            /* Compute permissible torque from raw inputs (FN-01). */
            port accelerationInput : AccelerationInputPort {
                @EgasRawSignal;
            }
            port cruiseControlInput : CruiseControlPort;
            port brakeInput : BrakeInputPort {
                @EgasRawSignal;
            }
            port torqueIntervention : TorqueInterventionPort;
            port permissibleOut : TorqueValuePort;
        }

        part <'SUD-L2-2'> actualTorqueUnit : L2MonitorUnitComponent {
            doc
            /* Estimate actual torque from engine sensors (FN-02). */
            port sensorInput : SensorInputPort {
                @EgasRawSignal;
            }
            port actualOut : TorqueValuePort;
        }

        part <'SUD-L2-3'> excessJudgeUnit : L2MonitorUnitComponent {
            doc
            /* Compare torque, debounce & flag excess (FN-03..05). */
            port permissibleIn : ~TorqueValuePort;
            port actualIn : ~TorqueValuePort;
            port torqueMonitor {
                out item monitorStatus : TorqueMonitorStatus;
            }
            port excessSafeStateOut : SafeStateRequestPort;
            exhibit state excessJudgeBehavior : ExcessJudgeStateMachine;
        }

        // 2. External Torque Request Protection Unit (SUD-L2-05; FN-21)
        part <'SUD-L2-4'> externalRequestGuardUnit : L2MonitorUnitComponent {
            doc
            /* Check ext ECU & CC checksum/alive counter (FN-21). */
            port torqueIntervention : TorqueInterventionPort;
            port cruiseControlInput : CruiseControlPort;
            port externalFaultOut : ExternalRequestFaultPort;
            port extSafeStateOut : SafeStateRequestPort;
            exhibit state extGuardBehavior : ExternalRequestGuardStateMachine;
        }

        // 3. Throttle Sensor & Actuator Diagnostics Unit (SUD-L2-04, SUD-L2-06; FN-14, FN-22)
        part <'SUD-L2-5'> throttleActuatorDiagUnit : L2MonitorUnitComponent {
            doc
            /* Check TPS1/TPS2 & throttle actuator/ICO (FN-14,22). */
            port sensorInput : SensorInputPort {
                @EgasRawSignal;
            }
            port tpsFeedbackIn : ~ThrottleFeedbackTapPort {
                @EgasRawSignal;
            }
            port throttleCmdIn : ~ThrottleCommandTapPort;
            port throttleFaultOut : ThrottleFaultPort;
            port icoRequestOut : InjectionCutOffPort;
            port tpsSafeStateOut : SafeStateRequestPort;
            exhibit state throttleDiagBehavior : ThrottleActuatorDiagStateMachine;
        }

        // 4. L2 Safe-State Reaction Coordinator Unit (SUD-L2-03)
        part <'SUD-L2-6'> safeStateCoordinatorUnit : L2MonitorUnitComponent {
            port excessReqIn : ~SafeStateRequestPort;
            doc
            /* Merge L2 faults into safeStateRequestOut (SUD-L2-03). */
            port extReqIn : ~SafeStateRequestPort;
            port tpsReqIn : ~SafeStateRequestPort;
            port safeStateRequestOut : SafeStateRequestPort;
        }

        // Boundary Port Delegations (Parent l2Monitor -> Child Units)
        bind accelerationInput = permissibleTorqueUnit.accelerationInput;
        bind cruiseControlInput = permissibleTorqueUnit.cruiseControlInput;
        bind cruiseControlInput = externalRequestGuardUnit.cruiseControlInput;
        bind brakeInput = permissibleTorqueUnit.brakeInput;
        bind torqueIntervention = permissibleTorqueUnit.torqueIntervention;
        bind torqueIntervention = externalRequestGuardUnit.torqueIntervention;
        bind sensorInput = actualTorqueUnit.sensorInput;
        bind sensorInput = throttleActuatorDiagUnit.sensorInput;
        bind tpsFeedbackIn = throttleActuatorDiagUnit.tpsFeedbackIn;
        bind throttleCmdIn = throttleActuatorDiagUnit.throttleCmdIn;

        bind torqueMonitor = excessJudgeUnit.torqueMonitor;
        bind externalFaultOut = externalRequestGuardUnit.externalFaultOut;
        bind throttleFaultOut = throttleActuatorDiagUnit.throttleFaultOut;
        bind icoRequestOut = throttleActuatorDiagUnit.icoRequestOut;
        bind safeStateRequestOut = safeStateCoordinatorUnit.safeStateRequestOut;

        // Internal Unit Interconnections
        connect permissibleTorqueUnit.permissibleOut to excessJudgeUnit.permissibleIn;
        connect actualTorqueUnit.actualOut to excessJudgeUnit.actualIn;
        connect excessJudgeUnit.excessSafeStateOut to safeStateCoordinatorUnit.excessReqIn;
        connect externalRequestGuardUnit.extSafeStateOut to safeStateCoordinatorUnit.extReqIn;
        connect throttleActuatorDiagUnit.tpsSafeStateOut to safeStateCoordinatorUnit.tpsReqIn;
    }

    // =========================================================================
    // Layer-1 Function Allocations (FN-01~05, FN-14, FN-21, FN-22 -> SUD Units)
    // =========================================================================
    allocation sudFn01 : Allocation
        allocate egasUfWb.torqueComparison.derivePermissibleTorque
        to l2MonitorSud.permissibleTorqueUnit;
    allocation sudFn02 : Allocation
        allocate egasUfWb.torqueComparison.estimateActualTorque to l2MonitorSud.actualTorqueUnit;
    allocation sudFn03 : Allocation
        allocate egasUfWb.torqueComparison.compareTorque to l2MonitorSud.excessJudgeUnit;
    allocation sudFn04 : Allocation
        allocate egasUfWb.excessConfirmation.confirmExcessPersistence
        to l2MonitorSud.excessJudgeUnit;
    allocation sudFn05 : Allocation
        allocate egasUfWb.excessConfirmation.issueSafeStateRequest to l2MonitorSud.excessJudgeUnit;
    allocation sudFn14 : Allocation
        allocate egasUfWb.throttleSensorFaultDetection.checkThrottleSensor
        to l2MonitorSud.throttleActuatorDiagUnit;
    allocation sudFn21 : Allocation
        allocate egasUfWb.externalTorqueRequestProtection.validateExternalTorqueRequest
        to l2MonitorSud.externalRequestGuardUnit;
    allocation sudFn22 : Allocation
        allocate egasUfWb.actuatorErrorDetection.detectThrottleAndFuelActuatorError
        to l2MonitorSud.throttleActuatorDiagUnit;

    // =========================================================================
    // Layer-1 Requirement Satisfaction (Subject-Type-Safe) & Unit Traceability
    // =========================================================================
    satisfy sudTorqueComparison by l2MonitorSud;
    satisfy sudExcessConfirmation by l2MonitorSud;
    satisfy sudSafeStateEnforcement by l2MonitorSud;
    satisfy sudThrottleSensorFaultDetection by l2MonitorSud;
    satisfy sudExternalTorqueRequestProtection by l2MonitorSud;
    satisfy sudActuatorErrorDetection by l2MonitorSud;

    #refinement dependency sudTorqueUnitsRefineSud01
        from
            l2MonitorSud::permissibleTorqueUnit,
            l2MonitorSud::actualTorqueUnit,
            l2MonitorSud::excessJudgeUnit
        to sudTorqueComparison;

    #refinement dependency sudExcessJudgeRefinesSud02
        from l2MonitorSud::excessJudgeUnit
        to sudExcessConfirmation;

    #refinement dependency sudCoordinatorRefinesSud03
        from l2MonitorSud::safeStateCoordinatorUnit
        to sudSafeStateEnforcement;

    #refinement dependency sudThrottleDiagRefinesSud04And06
        from l2MonitorSud::throttleActuatorDiagUnit
        to sudThrottleSensorFaultDetection, sudActuatorErrorDetection;

    #refinement dependency sudExternalGuardRefinesSud05
        from l2MonitorSud::externalRequestGuardUnit
        to sudExternalTorqueRequestProtection;

    // =========================================================================
    // Layer-1 Safety Mechanism Refinement (SUD Units -> Layer-0 LSM-02 / LSM-03 / LSM-04)
    // =========================================================================
    #refinement dependency sudUnitsRefineSm02
        from
            l2MonitorSud::permissibleTorqueUnit,
            l2MonitorSud::actualTorqueUnit,
            l2MonitorSud::excessJudgeUnit,
            l2MonitorSud::safeStateCoordinatorUnit
        to lsm02_TorqueMonitoringSafeState;

    #refinement dependency sudUnitsRefineSm03
        from l2MonitorSud::throttleActuatorDiagUnit, l2MonitorSud::safeStateCoordinatorUnit
        to lsm03_ThrottleActuatorIcoEscalation;

    #refinement dependency sudUnitsRefineSm04
        from l2MonitorSud::externalRequestGuardUnit, l2MonitorSud::safeStateCoordinatorUnit
        to lsm04_ExternalAndInputProtection;
} // package EgasArch_Lwb_L2Monitor
