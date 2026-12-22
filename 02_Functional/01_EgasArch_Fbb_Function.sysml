package EgasArch_Fbb_Function {
    doc
    /* SPES 2020 Functional Viewpoint — Functional Black-Box (FBB) specification defining the complete General User Function hierarchy (`UF-G1` / `egasUf` containing `UF-01` through `UF-15`), boundary parameter bindings, inter-UF signal flows, and refinement traceability to requirements and black-box behavior. Bridges the Requirements Viewpoint (FSR-01..07, SYSR-01..21, EgasBehavior) to architecture-independent user functions before decomposing into atomic white-box functions (FWB) or allocating to logical components (LWB). */
    private import ScalarValues::Boolean;
    private import ModelingMetadata::*;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Sysr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Beh_Behavior::*;

    @AbstractionScope {
        fidelity = FidelityLevel::logicalDiscrete;
        excludedDomains = (
            ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel,
        );
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,);
        role = ToolArtifactRole::architectureStructure;
    }

    // Single-use UF-01 ~ UF-15 and UF-G1 definitions are inlined directly as usages inside
    // `#FunctionalBlackBox action <'UF-G1'> egasUf` (eliminating 16 single-use action defs).
    // `activeStates` strongly references the authoritative operating states of
    // `EgasArch_Beh_Behavior::egasBehavior` (zero String literals -> Reasoner-ready).
    #FunctionalBlackBox action <'UF-G1'> egasUf {
        doc
        /* EGAS Functional Black-Box (UF-01..UF-15). */
        // System Boundary Inputs (7) & Outputs (3) aligned 1:1 with EgasSystem (10 boundary ports)
        in driverPedal : DriverPedalActuation;
        in cruiseControl : CruiseControlRequest;
        in brakePosition : BrakePedalPosition;
        in torqueRequest : TorqueInterventionRequest;
        in engineSensor : EngineSensorData;
        in ignitionInput : IgnitionSignal;
        in vehicleSpeedInput : VehicleSpeedData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
        out warning : DashboardWarning;
        action <'UF-01'> torqueComparison {
            doc
            /* Compare actual vs. permissible torque (SYSR-01). */
            in pedalPosition : AccelerationPedalPosition;
            in cruiseControl : CruiseControlRequest;
            in brakePosition : BrakePedalPosition;
            in torqueRequest : TorqueInterventionRequest;
            in engineSensor : EngineSensorData;
            out excessFlag : TorqueExcessFlag;
            ref state activeStates [1..*];
        }

        action <'UF-02'> excessConfirmation {
            doc
            /* Debounce torque excess & request safe state (SYSR-02). */
            in excessFlag : TorqueExcessFlag;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-03'> safeStateEnforcement {
            doc
            /* Enforce safe state, ICO & driver warning (SYSR-03,21). */
            in safeStateRequest : SafeStateRequest;
            in throttleFault : ThrottleFaultStatus;
            in injectionCutOff : InjectionCutOffRequest;
            in demand : TorqueDemand;
            out safeDemand : TorqueDemand;
            out injectionCutOffOut : InjectionCutOffRequest;
            out warning : DashboardWarning;
            ref state activeStates [1..*];
        }

        action <'UF-04'> pedalSensorFaultDetection {
            doc
            /* Check PVS1/PVS2 pedal plausibility (SYSR-05). */
            in pedalPosition : AccelerationPedalPosition;
            out pedalFault : PedalFaultStatus;
            ref state activeStates [1..*];
        }

        action <'UF-05'> limpHomeTorqueLimit {
            doc
            /* Cap torque to limp-home on pedal fault (SYSR-06). */
            in pedalFault : PedalFaultStatus;
            in safeStateRequest : SafeStateRequest;
            in demand : TorqueDemand;
            out limitedDemand : TorqueDemand;
            ref state activeStates [1..*];
        }

        action <'UF-06'> torqueArbitration {
            doc
            /* Arbitrate pedal, CC, brake & ext. torque (SYSR-10..15). */
            in pedalPosition : AccelerationPedalPosition;
            in cruiseControl : CruiseControlRequest;
            in brakePosition : BrakePedalPosition;
            in torqueRequest : TorqueInterventionRequest;
            in vehicleSpeedInput : VehicleSpeedData;
            in pedalFault : PedalFaultStatus;
            in externalRequestFault : ExternalRequestFaultStatus;
            in safeStateRequest : SafeStateRequest;
            out demand : TorqueDemand;
            ref state activeStates [1..*];
        }

        action <'UF-07'> pedalOutputResponse {
            doc
            /* Generate throttle/fuel cmds & L3 shut-off (SYSR-14,19). */
            in demand : TorqueDemand;
            in engineSensor : EngineSensorData;
            in ignitionInput : IgnitionSignal;
            in injectionCutOff : InjectionCutOffRequest;
            in shutOffRequest : ShutOffRequest;
            out throttleCommand : ThrottleControlCommand;
            out fuelCommand : FuelIgnitionCommand;
            attribute shutOffLatched : Boolean = true {
                @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e403", "EGAS-e404",); }
            }
            ref state activeStates [1..*];
        }

        action <'UF-08'> controllerMonitoring {
            doc
            /* L3 Q&A & controller integrity monitor (SYSR-04,20). */
            in ignitionInput : IgnitionSignal;
            in qnaAnswer : QnaAnswer;
            out qnaQuestion : QnaQuestion;
            out shutOffRequest : ShutOffRequest;
            ref state activeStates [1..*];
        }

        action <'UF-09'> qnaAnswering {
            doc
            /* Answer L3 Q&A challenges in MCU (SYSR-04). */
            in qnaQuestion : QnaQuestion;
            out qnaAnswer : QnaAnswer;
            ref state activeStates [1..*];
        }

        action <'UF-10'> throttleSensorFaultDetection {
            doc
            /* Check TPS1/TPS2 throttle plausibility (SYSR-07). */
            in engineSensor : EngineSensorData;
            in throttleFeedback : ThrottlePositionFeedback;
            out throttleFault : ThrottleFaultStatus;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-11'> externalTorqueRequestProtection {
            doc
            /* Validate external ECU & CC torque requests (SYSR-08). */
            in torqueRequest : TorqueInterventionRequest;
            in cruiseControl : CruiseControlRequest;
            out externalRequestFault : ExternalRequestFaultStatus;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-12'> actuatorErrorDetection {
            doc
            /* Detect throttle/fuel actuator errors & ICO (SYSR-09). */
            in throttleCommand : ThrottleControlCommand;
            in throttleFeedback : ThrottlePositionFeedback;
            in engineSensor : EngineSensorData;
            out injectionCutOff : InjectionCutOffRequest;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-13'> brakeAndCruiseSensorFaultDetection {
            doc
            /* Check brake & CC lever sensor plausibility (SYSR-18). */
            in brakePosition : BrakePedalPosition;
            in cruiseControl : CruiseControlRequest;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-14'> pedalSensing {
            doc
            /* Transduce pedal travel to PVS1/PVS2 (SYSR-16). */
            in driverPedal : DriverPedalActuation;
            out pedalPosition : AccelerationPedalPosition;
            ref state activeStates [1..*];
        }

        action <'UF-15'> throttleActuationAndSensing {
            doc
            /* Actuate throttle & return TPS1/TPS2 (SYSR-17). */
            in throttleCommand : ThrottleControlCommand;
            out airFlow : IntakeAirFlow;
            out throttleFeedback : ThrottlePositionFeedback;
            ref state activeStates [1..*];
        }

        // System Boundary Parameter Bindings (zero dangling pins across UF-01 ~ UF-15)
        bind driverPedal = pedalSensing.driverPedal;

        bind cruiseControl = torqueComparison.cruiseControl;
        bind cruiseControl = torqueArbitration.cruiseControl;
        bind cruiseControl = externalTorqueRequestProtection.cruiseControl;
        bind cruiseControl = brakeAndCruiseSensorFaultDetection.cruiseControl;

        bind brakePosition = torqueComparison.brakePosition;
        bind brakePosition = torqueArbitration.brakePosition;
        bind brakePosition = brakeAndCruiseSensorFaultDetection.brakePosition;

        bind torqueRequest = torqueComparison.torqueRequest;
        bind torqueRequest = torqueArbitration.torqueRequest;
        bind torqueRequest = externalTorqueRequestProtection.torqueRequest;

        bind engineSensor = torqueComparison.engineSensor;
        bind engineSensor = pedalOutputResponse.engineSensor;
        bind engineSensor = throttleSensorFaultDetection.engineSensor;
        bind engineSensor = actuatorErrorDetection.engineSensor;

        bind ignitionInput = pedalOutputResponse.ignitionInput;
        bind ignitionInput = controllerMonitoring.ignitionInput;
        bind vehicleSpeedInput = torqueArbitration.vehicleSpeedInput;

        bind throttleActuationAndSensing.airFlow = airFlow;
        bind pedalOutputResponse.fuelCommand = fuelCommand;
        bind safeStateEnforcement.warning = warning;

        // Pedal sensing (boundary DriverPedalActuation -> redundant PVS1/PVS2)
        flow pedalSensing.pedalPosition to torqueComparison.pedalPosition;
        flow pedalSensing.pedalPosition to pedalSensorFaultDetection.pedalPosition;
        flow pedalSensing.pedalPosition to torqueArbitration.pedalPosition;

        // Torque monitoring & safe-state request chain (L2)
        flow torqueComparison.excessFlag to excessConfirmation.excessFlag;
        flow excessConfirmation.safeStateRequest to safeStateEnforcement.safeStateRequest;
        flow excessConfirmation.safeStateRequest to torqueArbitration.safeStateRequest;
        flow excessConfirmation.safeStateRequest to limpHomeTorqueLimit.safeStateRequest;

        // External torque request protection chain (L2, FSR-04 / SYSR-08)
        flow
            externalTorqueRequestProtection.externalRequestFault
            to torqueArbitration.externalRequestFault;
        flow
            externalTorqueRequestProtection.safeStateRequest
            to safeStateEnforcement.safeStateRequest;
        flow externalTorqueRequestProtection.safeStateRequest to torqueArbitration.safeStateRequest;
        flow
            externalTorqueRequestProtection.safeStateRequest
            to limpHomeTorqueLimit.safeStateRequest;

        // Throttle sensor & actuator fault monitoring chains (L2, FSR-02 / FSR-05)
        flow
            throttleActuationAndSensing.throttleFeedback
            to throttleSensorFaultDetection.throttleFeedback;
        flow
            throttleActuationAndSensing.throttleFeedback to actuatorErrorDetection.throttleFeedback;
        flow throttleSensorFaultDetection.throttleFault to safeStateEnforcement.throttleFault;
        flow throttleSensorFaultDetection.safeStateRequest to safeStateEnforcement.safeStateRequest;
        flow throttleSensorFaultDetection.safeStateRequest to torqueArbitration.safeStateRequest;
        flow throttleSensorFaultDetection.safeStateRequest to limpHomeTorqueLimit.safeStateRequest;
        flow actuatorErrorDetection.injectionCutOff to safeStateEnforcement.injectionCutOff;
        flow actuatorErrorDetection.safeStateRequest to safeStateEnforcement.safeStateRequest;
        flow actuatorErrorDetection.safeStateRequest to torqueArbitration.safeStateRequest;
        flow actuatorErrorDetection.safeStateRequest to limpHomeTorqueLimit.safeStateRequest;

        // Pedal, brake, and cruise sensor fault chains (L1, FSR-01 / FSR-03)
        flow pedalSensorFaultDetection.pedalFault to limpHomeTorqueLimit.pedalFault;
        flow pedalSensorFaultDetection.pedalFault to torqueArbitration.pedalFault;
        flow
            brakeAndCruiseSensorFaultDetection.safeStateRequest
            to safeStateEnforcement.safeStateRequest;
        flow
            brakeAndCruiseSensorFaultDetection.safeStateRequest
            to torqueArbitration.safeStateRequest;
        flow
            brakeAndCruiseSensorFaultDetection.safeStateRequest
            to limpHomeTorqueLimit.safeStateRequest;

        // Arbitrated demand -> safe-state enforcement -> output response -> throttle actuation
        flow torqueArbitration.demand to safeStateEnforcement.demand;
        flow torqueArbitration.demand to limpHomeTorqueLimit.demand;
        flow limpHomeTorqueLimit.limitedDemand to safeStateEnforcement.demand;
        flow safeStateEnforcement.safeDemand to pedalOutputResponse.demand;
        flow safeStateEnforcement.injectionCutOffOut to pedalOutputResponse.injectionCutOff;
        flow pedalOutputResponse.throttleCommand to throttleActuationAndSensing.throttleCommand;
        flow pedalOutputResponse.throttleCommand to actuatorErrorDetection.throttleCommand;

        // Independent L3 controller monitoring & shut-off path (bypasses L1 arbitration & L2 reaction)
        flow controllerMonitoring.shutOffRequest to pedalOutputResponse.shutOffRequest;
        flow controllerMonitoring.qnaQuestion to qnaAnswering.qnaQuestion;
        flow qnaAnswering.qnaAnswer to controllerMonitoring.qnaAnswer;
    }

    // =========================================================================
    // Refinement Traceability: User Functions -> FSR-01 ~ FSR-07 (7/7)
    //                          & SYSR-01 ~ SYSR-21 (21/21)
    // In SysML v2, `satisfy ... by ...` binds to a requirement's structural
    // `subject` (Part in 03_Logical); functional Actions trace via
    // `#refinement dependency` (consistent with 03_4_EgasArch_Beh_Behavior).
    // =========================================================================
    #refinement dependency uf01RefinesReqs
        from egasUf::torqueComparison
        to fsr06_TorqueExcessSafeState, sysrTorqueComparison;

    #refinement dependency uf02RefinesReqs
        from egasUf::excessConfirmation
        to fsr06_TorqueExcessSafeState, sysrExcessConfirmation;

    #refinement dependency uf03RefinesReqs
        from egasUf::safeStateEnforcement
        to
            fsr02_ThrottleSensorPlausibility,
            fsr04_ExternalTorqueRequestProtection,
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            sysrSafeStateEnforcement,
            sysrIgnitionOffSafeEngineStop,
            sysrSafeStateEscalation;

    #refinement dependency uf04RefinesReqs
        from egasUf::pedalSensorFaultDetection
        to
            fsr01_PedalSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            sysrPedalSensorFaultDetection;

    #refinement dependency uf05RefinesReqs
        from egasUf::limpHomeTorqueLimit
        to fsr01_PedalSensorPlausibility, sysrLimpHomeTorqueLimit;

    #refinement dependency uf06RefinesReqs
        from egasUf::torqueArbitration
        to
            fsr04_ExternalTorqueRequestProtection,
            sysrBrakeOverrideTorque,
            sysrArbitrationPriority,
            sysrInterventionReduction,
            sysrInterventionRelease,
            sysrSteadyStateTracking;

    #refinement dependency uf07RefinesReqs
        from egasUf::pedalOutputResponse
        to
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            fsr07_FunctionControllerMonitoring,
            sysrControllerMonitoring,
            sysrPedalOutputResponse,
            sysrSteadyStateTracking,
            sysrIgnitionOffSafeEngineStop,
            sysrPowerAndProgrammingMonitoring,
            sysrSafeStateEscalation;

    #refinement dependency uf08RefinesReqs
        from egasUf::controllerMonitoring
        to
            fsr07_FunctionControllerMonitoring,
            sysrControllerMonitoring,
            sysrPowerAndProgrammingMonitoring;

    #refinement dependency uf09RefinesReqs
        from egasUf::qnaAnswering
        to fsr07_FunctionControllerMonitoring, sysrControllerMonitoring;

    #refinement dependency uf10RefinesReqs
        from egasUf::throttleSensorFaultDetection
        to
            fsr02_ThrottleSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            sysrThrottleSensorFaultDetection;

    #refinement dependency uf11RefinesReqs
        from egasUf::externalTorqueRequestProtection
        to fsr04_ExternalTorqueRequestProtection, sysrExternalTorqueRequestProtection;

    #refinement dependency uf12RefinesReqs
        from egasUf::actuatorErrorDetection
        to fsr05_ActuatorErrorDetection, sysrActuatorErrorDetection;

    #refinement dependency uf13RefinesReqs
        from egasUf::brakeAndCruiseSensorFaultDetection
        to fsr03_SensorSystemFaultDetection, sysrBrakeAndCruiseSensorFaultDetection;

    #refinement dependency uf14RefinesReqs
        from egasUf::pedalSensing
        to fsr01_PedalSensorPlausibility, sysrPedalRedundantSignals;

    #refinement dependency uf15RefinesReqs
        from egasUf::throttleActuationAndSensing
        to fsr02_ThrottleSensorPlausibility, sysrThrottleRedundantSignals;

    // =========================================================================
    // Direct Behavior Refinement Traceability: UFs -> EgasArch_Beh_Behavior (8 Actions)
    // =========================================================================
    #refinement dependency ufsRefineDeliverPropulsion
        from
            egasUf::pedalSensing,
            egasUf::torqueArbitration,
            egasUf::pedalOutputResponse,
            egasUf::throttleActuationAndSensing
        to DeliverRequestedPropulsion;

    #refinement dependency ufsRefineExternalReduction
        from egasUf::torqueArbitration, egasUf::pedalOutputResponse
        to ApplyExternalTorqueReduction;

    #refinement dependency ufsRefineBrakeOverride
        from egasUf::torqueArbitration, egasUf::pedalOutputResponse
        to ApplyBrakeOverride;

    #refinement dependency ufsRefineRejectExternal
        from egasUf::externalTorqueRequestProtection, egasUf::torqueArbitration
        to RejectFaultyExternalRequest;

    #refinement dependency ufsRefineLimitPower
        from egasUf::limpHomeTorqueLimit, egasUf::safeStateEnforcement, egasUf::pedalOutputResponse
        to LimitPropulsionPower;

    #refinement dependency ufsRefineCutOffPropulsion
        from egasUf::safeStateEnforcement, egasUf::controllerMonitoring, egasUf::pedalOutputResponse
        to CutOffPropulsion;

    #refinement dependency ufsRefineDetectAndConfirmFault
        from
            egasUf::torqueComparison,
            egasUf::excessConfirmation,
            egasUf::pedalSensorFaultDetection,
            egasUf::controllerMonitoring,
            egasUf::qnaAnswering,
            egasUf::throttleSensorFaultDetection,
            egasUf::externalTorqueRequestProtection,
            egasUf::actuatorErrorDetection,
            egasUf::brakeAndCruiseSensorFaultDetection
        to DetectAndConfirmFault;

    #refinement dependency uf03RefinesWarnDriver from egasUf::safeStateEnforcement to WarnDriver;
} // package EgasArch_Fbb_Function

