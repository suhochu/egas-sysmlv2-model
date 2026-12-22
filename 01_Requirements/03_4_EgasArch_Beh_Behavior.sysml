package EgasArch_Beh_Behavior {
    doc
    /* System-level black-box behavior: observable events, actions, `EgasBehavior` state machine, and SHR/FSR refinements. */
    private import ScalarValues::*;
    private import SI::*;
    private import ModelingMetadata::*;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;

    @AbstractionScope {
        fidelity = FidelityLevel::executableBehavioral;
        excludedDomains = ExclusionDomainKind::continuousPlantPhysics;
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::StateflowChart);
        role = ToolArtifactRole::stateMachine;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::safetyCritical;
        requiresExternalValidation = true;
    }

    // System-Level Observable Events
    occurrence def IgnitionOnEvent {
        doc
        /* Terminal 15 ignition switch-on event. */
    }
    occurrence def IgnitionOffEvent {
        doc
        /* Terminal 15 ignition switch-off event (FSR-06). */
    }
    occurrence def UnintendedAccelerationEvent {
        doc
        /* Impermissible torque or unintended acceleration onset. */
    }
    occurrence def SensorOrActuatorFaultEvent {
        doc
        /* Confirmed pedal, throttle, brake, or actuator fault. */
        attribute cutOffRequired : Boolean;
    }
    occurrence def ExternalRequestFaultEvent {
        doc
        /* Faulty or missing external ECU torque-increase request. */
    }
    occurrence def ControllerFaultEvent {
        doc
        /* Confirmed engine function controller integrity fault. */
    }
    occurrence def InterventionReleasedEvent {
        doc
        /* Release of external torque reduction or brake override. */
    }

    // Externally Observable Black-Box Actions
    action def DeliverRequestedPropulsion {
        doc
        /* Convert pedal and sensor inputs into air/fuel commands. */
        in driverActuation : DriverPedalActuation;
        in engineSensor : EngineSensorData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
        out trackingError : PercentQuantity;
    }

    action def DetectAndConfirmFault {
        doc
        /* Detect and confirm input or actuator faults (FDTI). */
        in driverActuation : DriverPedalActuation;
        in engineSensor : EngineSensorData;
        in brakePosition : BrakePedalPosition [0..1];
        in ccRequest : CruiseControlRequest [0..1];
        out faultConfirmed : Boolean;
    }

    action def ApplyBrakeOverride {
        doc
        /* Limit propulsion when brake and torque demand overlap. */
        in driverActuation : DriverPedalActuation;
        in ccRequest : CruiseControlRequest [0..1];
        in brakePosition : BrakePedalPosition;
        in engineSensor : EngineSensorData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
    }

    action def ApplyExternalTorqueReduction {
        doc
        /* Reduce air/fuel for valid external torque reduction. */
        in externalRequest : TorqueInterventionRequest;
        in engineSensor : EngineSensorData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
    }

    action def RejectFaultyExternalRequest {
        doc
        /* Inhibit faulty or missing external torque request. */
        in externalRequest : TorqueInterventionRequest;
    }

    action def LimitPropulsionPower {
        doc
        /* Stage 1 safe state: cap propulsion to limp-home/idle. */
        in engineSensor : EngineSensorData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
    }

    action def CutOffPropulsion {
        doc
        /* Stage 2/3 safe state: cut fuel (ICO) or power stages. */
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
    }

    action def WarnDriver {
        doc
        /* Issue dashboard optical fault warning (UC_Common). */
        out warning : DashboardWarning;
    }

    // System-Level Black-Box State Machine
    state def EgasBehavior {
        doc
        /* System-level mode and monotonic safe-state machine. */
        entry;
        then off;

        state off : OffState {
            doc
            /* Ignition-off, engine-stopped state. */
        }

        state normalDriving : DrivingState {
            doc
            /* Nominal driving, external reduction, and brake override. */
            entry;
            then driverDemand;

            state driverDemand {
                do action deliver : DeliverRequestedPropulsion;
            }

            state externalIntervention {
                do action reduce : ApplyExternalTorqueReduction;
            }

            state brakeOverride {
                do action overrideOnBrake : ApplyBrakeOverride;
            }

            transition enterInterventionByEcu
                first driverDemand
                accept req : TorqueInterventionRequest
                if req.requestedTorqueDelta < 0 [N * m] then externalIntervention;

            transition enterOverrideByBrakeFromDriver
                first driverDemand
                accept brake : BrakePedalPosition
                if brake.stopLightSwitchActive or brake.brakeTestSwitchActive then brakeOverride;

            transition enterOverrideByBrakeFromIntervention
                first externalIntervention
                accept brake : BrakePedalPosition
                if brake.stopLightSwitchActive or brake.brakeTestSwitchActive then brakeOverride;

            transition returnFromIntervention
                first externalIntervention accept rel : InterventionReleasedEvent then driverDemand;

            transition returnFromBrakeOverride
                first brakeOverride accept rel : InterventionReleasedEvent then driverDemand;
        }

        state safeState : SafeState {
            doc
            /* One-way escalation (Stage 1 -> 2 -> 3); clears only after IgnitionOff. */
            state torqueLimited : TorqueLimited {
                doc
                /* Stage 1 (Limp-Home): Cap torque <= 50 N*m; low-speed driving allowed. */
                do action limitPower : LimitPropulsionPower;
            }
            state fuelCutOff : FuelCutOff {
                doc
                /* Stage 2 (L2 SW ICO): Cut fuel injection when air-path control fails. */
                do action cutOffFuel : CutOffPropulsion;
            }
            state fullCutOff : FullCutOff {
                doc
                /* Stage 3 (L3 HW): Independent ASIC cuts power stage & latches stop. */
                do action shutOffPower : CutOffPropulsion;
            }

            transition escalateToFuelCutOff
                first torqueLimited
                accept ev : SensorOrActuatorFaultEvent
                if ev.cutOffRequired then fuelCutOff;

            transition escalateTorqueLimitedToFullCutOff
                first torqueLimited accept ev : ControllerFaultEvent then fullCutOff;

            transition escalateToFullCutOff
                first fuelCutOff accept ev : ControllerFaultEvent then fullCutOff;
        }

        // Ignition On / Off transitions
        transition startDriving first off accept ev : IgnitionOnEvent then normalDriving;

        transition stopFromNormalDriving first normalDriving accept ev : IgnitionOffEvent then off;

        transition stopFromSafeState first safeState accept ev : IgnitionOffEvent then off;

        // Transitions from normalDriving (covers driverDemand, externalIntervention, and brakeOverride) to SafeState
        transition enterTorqueLimitedByExcess
            first normalDriving
            accept ev : UnintendedAccelerationEvent
            then safeState.torqueLimited;

        transition enterTorqueLimitedByExternalFault
            first normalDriving
            accept ev : ExternalRequestFaultEvent
            do action rejectExternal : RejectFaultyExternalRequest
            then safeState.torqueLimited;

        transition enterTorqueLimitedBySensorFault
            first normalDriving
            accept ev : SensorOrActuatorFaultEvent
            if not ev.cutOffRequired then safeState.torqueLimited;

        transition enterFuelCutOffByActuatorFault
            first normalDriving
            accept ev : SensorOrActuatorFaultEvent
            if ev.cutOffRequired then safeState.fuelCutOff;

        transition enterFullCutOffByControllerFault
            first normalDriving accept ev : ControllerFaultEvent then safeState.fullCutOff;
    }

    state egasBehavior : EgasBehavior;

    // Refinement Traceability: Behavior -> Runtime SHRs & All FSRs
    #refinement dependency behaviorRefinesRuntimeShrs
        from EgasBehavior
        to
            SteadyStatePrecisionRequirement,
            PedalResponseRequirement,
            TorqueInterventionRequirement,
            BrakeOverrideRequirement;

    #refinement dependency behaviorRefinesAllFsrs
        from EgasBehavior
        to
            fsr01_PedalSensorPlausibility,
            fsr02_ThrottleSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            fsr04_ExternalTorqueRequestProtection,
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            fsr07_FunctionControllerMonitoring;

    // Action-level fine-grained refinement links
    #refinement dependency deliverRefinesPrecisionShr
        from DeliverRequestedPropulsion
        to SteadyStatePrecisionRequirement;
    #refinement dependency deliverRefinesResponseShr
        from DeliverRequestedPropulsion
        to PedalResponseRequirement;
    #refinement dependency reductionRefinesInterventionShr
        from ApplyExternalTorqueReduction
        to TorqueInterventionRequirement;
    #refinement dependency brakeOverrideRefinesShr05
        from ApplyBrakeOverride
        to BrakeOverrideRequirement;
    #refinement dependency detectFaultRefinesDetectionFsrs
        from DetectAndConfirmFault
        to
            fsr01_PedalSensorPlausibility,
            fsr02_ThrottleSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            fsr07_FunctionControllerMonitoring;
    #refinement dependency rejectExternalRefinesFsr04
        from RejectFaultyExternalRequest
        to fsr04_ExternalTorqueRequestProtection;
    #refinement dependency limitPowerRefinesFsr03AndFsr06
        from LimitPropulsionPower
        to fsr03_SensorSystemFaultDetection, fsr06_TorqueExcessSafeState;
    #refinement dependency cutOffRefinesFsr05Fsr06Fsr07
        from CutOffPropulsion
        to
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            fsr07_FunctionControllerMonitoring;
    #refinement dependency warnDriverRefinesFsr06 from WarnDriver to fsr06_TorqueExcessSafeState;
} // package EgasArch_Beh_Behavior
