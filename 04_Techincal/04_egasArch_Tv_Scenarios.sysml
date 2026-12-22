package EgasArch_Tv_Scenarios {
    doc
    /* SPES 2020 Technical Viewpoint — Dynamic Simulation Stimulus and Observation Contracts
     * (`SCN-SM01`..`SCN-SM05`, `SCN-NOM01`) for MathWorks Simulink Test. All observed outputs
     * and event timestamps are unbound `out` attributes populated strictly by simulation runs
     * (zero hardcoded pass values and zero static worst-case timing formulas, which are isolated
     * in `VER-ARCH01-DEF`). Depends strictly downward on `00_Common`, `01_Requirements`, and
     * `04_Techincal` to preserve unidirectional folder layering.
     */
    private import ScalarValues::*;
    private import SI::*;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Catalog::DesignParameterContracts::*;
    private import EgasArch_Common_Faults::*;
    private import EgasArch_Ctx_Context::TorqueLimited;
    private import EgasArch_Ctx_Context::FuelCutOff;
    private import EgasArch_Ctx_Context::FullCutOff;
    private import EgasArch_Tv_Deployment::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Common_Catalog::SafetyTargets::*;
    private import EgasArch_Tv_Hardware::technicalEgasPlatform;
    private import EgasArch_Tv_Tasks::*;

    @AbstractionScope {
        fidelity = FidelityLevel::executableBehavioral;
        excludedDomains = ExclusionDomainKind::continuousPlantPhysics;
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest);
        role = ToolArtifactRole::faultInjectionScenario;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::simulationBoundary;
        requiresExternalValidation = true;
    }

    // =========================================================================
    // Base Dynamic Fault-Injection Scenario Contract
    // =========================================================================
    action def SafetyMechanismScenario {
        doc
        /* Reusable dynamic fault-injection scenario contract shared by `SCN-SM01`..`SCN-SM05`.
         * Receives revision-specific calibration & plant stub contracts as inputs and exposes
         * unbound simulation-logged outputs plus timestamp-derived `measuredFdti/Frti/Ftti`.
         */
        in ref calibration : EgasCalibrationProfile [1];
        in ref plantContract : SimPlantParameterContract [1];

        ref deployedSm : PhysicalSafetyMechanismDeployment [1];
        ref injectedFault : SafetyFault [1..*];
        ref state targetSafeState : SafeState [1];

        // Dynamic Stimulus Timing Parameters
        in attribute nominalPedalCmd : PercentQuantity = 40.0 as PercentQuantity;
        in attribute tFaultInject : DurationQuantity = 1.0 [s];
        in attribute faultDuration : DurationQuantity = 1.5 [s];
        in attribute simStopTime : DurationQuantity = plantContract.simStopTime;

        // Dynamic Simulation Observations (populated from Simulink logged signals)
        out attribute faultConfirmed : Boolean;
        out attribute safeStateEntered : Boolean;
        out attribute opticalWarningObserved : Boolean;
        out attribute tFaultConfirmed : DurationQuantity;
        // Electrical/command safe-state timestamp at `powerStage` output gating
        out attribute tSafeStateCmdReached : DurationQuantity;
        // Physical safe-state timestamp when plant torque settles within safe threshold
        out attribute tPhysicalTorqueSafe : DurationQuantity;
        // Primary ECU-level safe-state endpoint (aligned with `p1Frti` / `l3Frti` budgets)
        out attribute tSafeStateReached : DurationQuantity = tSafeStateCmdReached;

        // Derived Dynamic Timing Measurements (Electrical FRTI + Physical Plant FTTI)
        out attribute measuredFdti : DurationQuantity = tFaultConfirmed - tFaultInject;
        out attribute measuredFrti : DurationQuantity = tSafeStateReached - tFaultConfirmed;
        out attribute measuredFrtiPhysical : DurationQuantity =
            tPhysicalTorqueSafe - tFaultConfirmed;
        out attribute measuredFtti : DurationQuantity = measuredFdti + measuredFrti;
        out attribute measuredFttiPhysical : DurationQuantity = measuredFdti + measuredFrtiPhysical;
    }

    // =========================================================================
    // SCN-SM01: Pedal Sensor (PVS1/PVS2) Plausibility Fault -> TorqueLimited
    // =========================================================================
    action def <'SCN-SM01'> Sm01PedalFaultScenario :> SafetyMechanismScenario {
        doc
        /* PSM-01 (L1): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> TorqueLimited.
         * Legend: [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Confirmed -> Safe State)  |  Total = FTTI
         */
        ref :>> deployedSm = psm01_PedalPlausibilityLimpHome;
        ref :>> injectedFault = faultPvsDeviation;
        ref state :>> targetSafeState [1] : TorqueLimited;

        attribute injectedPvs1 : PercentQuantity = 60.0 as PercentQuantity;
        attribute injectedPvs2 : PercentQuantity = 45.0 as PercentQuantity;

        attribute observedDeliveredTorque : TorqueQuantity;

        // Physical Lifelines (Pedal HW -> L1 Control Task -> L2 Reaction/Output Task -> Power Stage)
        part pedalHw :> technicalEgasPlatform.pedalHw {
            event occurrence t0_faultOnset;
        }

        action l1Control :> l1ControlTask {
            event occurrence recvPvsAnalog;
            then event occurrence startFdtiCheck;
            then event occurrence t1_faultConfirmed;
            then event occurrence sendLimitedDemand;
        }

        action l2Reaction :> l2ReactionOutputTask {
            event occurrence recvLimitedDemand;
            then event occurrence sendLimpHomeCmd;
        }

        part powerStage :> technicalEgasPlatform.powerStage {
            event occurrence recvLimpHomeCmd;
            then event occurrence applyTorqueCap;
            then event occurrence t2_torqueLimitedReached;
        }

        // FDTI Phase (PVS1/PVS2 15% Split -> Plausibility Fault Confirmed)
        message faultOnsetPvsChannelSplit of AccelerationPedalPosition
            from pedalHw.t0_faultOnset to l1Control.recvPvsAnalog {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        message confirmPvsPlausibilityFault
            from l1Control.startFdtiCheck to l1Control.t1_faultConfirmed {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        // FRTI Phase (L1 Limp-Home Demand -> L2 Reaction/Output -> Power Stage -> TorqueLimited)
        message forwardLimitedTorqueDemand of TorqueDemand
            from l1Control.sendLimitedDemand to l2Reaction.recvLimitedDemand {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        message applyLimpHomeTorqueLimit of ThrottleControlCommand
            from l2Reaction.sendLimpHomeCmd to powerStage.recvLimpHomeCmd {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        message enterTorqueLimited
            from powerStage.applyTorqueCap to powerStage.t2_torqueLimitedReached {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        // Timing Budget Constraints
        constraint fdtiBudget { measuredFdti <= p1Fdti }
        constraint frtiBudget { measuredFrti <= p1Frti }
        constraint fttiBudget { measuredFtti <= sg01Ftti }
    }

    // =========================================================================
    // SCN-SM02: L2 Torque Excess -> TorqueLimited + Optical Warning (Vertical Slice Target)
    // =========================================================================
    action def <'SCN-SM02'> Sm02TorqueExcessScenario :> SafetyMechanismScenario {
        doc
        /* PSM-02 (L2): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> TorqueLimited.
         * Legend: [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Confirmed -> Safe State)  |  Total = FTTI
         */
        ref :>> deployedSm = psm02_TorqueMonitoringSafeState;
        ref :>> injectedFault = faultTorqueExcess;
        ref state :>> targetSafeState [1] : TorqueLimited;

        attribute injectedTorqueExcessOffset : TorqueQuantity = 60 [N * m];

        attribute observedPermissibleTorque : TorqueQuantity;
        attribute observedActualTorque : TorqueQuantity;

        // Physical Lifelines (Tasks & Power Stage)
        action l1Control :> l1ControlTask {
            event occurrence t0_faultOnset;
        }

        action l2Monitor :> l2MonitorTask {
            event occurrence recvTorqueExcess;
            then event occurrence startFdtiDebounce;
            then event occurrence t1_faultConfirmed;
            then event occurrence sendSafeStateReq;
        }

        action l2Reaction :> l2ReactionOutputTask {
            event occurrence recvSafeStateReq;
            then event occurrence sendTorqueLimitCmd;
        }

        part powerStage :> technicalEgasPlatform.powerStage {
            event occurrence recvTorqueLimitCmd;
            then event occurrence applyTorqueCap;
            then event occurrence t2_torqueLimitedReached;
        }

        // FDTI Phase (Fault Onset -> Fault Confirmed, <= p1Fdti)
        message faultOnsetTorqueExcess of EngineSensorData
            from l1Control.t0_faultOnset to l2Monitor.recvTorqueExcess {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        message debounceConfirmTorqueExcess
            from l2Monitor.startFdtiDebounce to l2Monitor.t1_faultConfirmed {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        // FRTI Phase (Fault Confirmed -> Safe State Reached, <= p1Frti; Total = FTTI <= sg01Ftti)
        message requestStage1SafeState of SafeStateRequest
            from l2Monitor.sendSafeStateReq to l2Reaction.recvSafeStateReq {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        message applyLimpHomeTorqueLimit of ThrottleControlCommand
            from l2Reaction.sendTorqueLimitCmd to powerStage.recvTorqueLimitCmd {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        message enterTorqueLimited
            from powerStage.applyTorqueCap to powerStage.t2_torqueLimitedReached {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        // Timing Budget Constraints (Bound to SafetyMechanismScenario & SafetyTargets)
        constraint fdtiBudget { measuredFdti <= p1Fdti }
        constraint frtiBudget { measuredFrti <= p1Frti }
        constraint fttiBudget { measuredFtti <= sg01Ftti }
    }

    // =========================================================================
    // SCN-SM03a: Throttle Position Sensor (TPS1/TPS2) Drift Fault -> FuelCutOff (ICO)
    // =========================================================================
    action def <'SCN-SM03a'> Sm03aTpsDriftFaultScenario :> SafetyMechanismScenario {
        doc
        /* PSM-03a (L2 ICO, FLT-03 TPS1/TPS2 Drift): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> FuelCutOff. */
        ref :>> deployedSm = psm03_ThrottleActuatorIcoEscalation;
        ref :>> injectedFault = faultTpsPlausibility;
        ref state :>> targetSafeState [1] : FuelCutOff;

        attribute injectedTps1 : PercentQuantity = 35.0 as PercentQuantity;
        attribute injectedTps2 : PercentQuantity = 20.0 as PercentQuantity;

        attribute observedIcoActive : Boolean;
        attribute observedThrottlePowerEnabled : Boolean;

        part throttleHw :> technicalEgasPlatform.throttleHw {
            event occurrence t0_faultOnsetTpsDrift;
        }

        action l2Monitor :> l2MonitorTask {
            event occurrence recvTpsDrift;
            then event occurrence startFdtiCheck;
            then event occurrence t1_faultConfirmed;
            then event occurrence sendIcoReq;
        }

        action l2Reaction :> l2ReactionOutputTask {
            event occurrence recvIcoReq;
            then event occurrence assertIcoOut;
        }

        part powerStage :> technicalEgasPlatform.powerStage {
            event occurrence recvL2IcoLine;
            then event occurrence cutFuelAndThrottlePower;
            then event occurrence t2_fuelCutOffReached;
        }

        message faultOnsetTpsChannelDrift of ThrottlePositionFeedback
            from throttleHw.t0_faultOnsetTpsDrift to l2Monitor.recvTpsDrift {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }
        message confirmTpsPlausibilityFault
            from l2Monitor.startFdtiCheck to l2Monitor.t1_faultConfirmed {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }
        message requestIrreversibleIco of InjectionCutOffRequest
            from l2Monitor.sendIcoReq to l2Reaction.recvIcoReq {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }
        message assertL2IcoLine of InjectionCutOffRequest
            from l2Reaction.assertIcoOut to powerStage.recvL2IcoLine {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }
        message enterFuelCutOff
            from powerStage.cutFuelAndThrottlePower to powerStage.t2_fuelCutOffReached {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        constraint fdtiBudget { measuredFdti <= p1Fdti }
        constraint frtiBudget { measuredFrti <= p1Frti }
        constraint fttiBudget { measuredFtti <= sg01Ftti }
    }

    // =========================================================================
    // SCN-SM03: Throttle Actuator Stuck Fault (FLT-04) -> FuelCutOff (ICO)
    // =========================================================================
    action def <'SCN-SM03'> Sm03ThrottleActuatorFaultScenario :> SafetyMechanismScenario {
        doc
        /* PSM-03 (L2 ICO, FLT-04 Throttle Stuck): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> FuelCutOff.
         * Legend: [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Confirmed -> ICO Safe State)  |  Total = FTTI
         */
        ref :>> deployedSm = psm03_ThrottleActuatorIcoEscalation;
        ref :>> injectedFault = faultThrottleActuatorStuck;
        ref state :>> targetSafeState [1] : FuelCutOff;

        attribute commandedThrottleAngle : PercentQuantity = 20.0 as PercentQuantity;
        attribute stuckThrottleAngle : PercentQuantity = 45.0 as PercentQuantity;

        attribute observedIcoActive : Boolean;
        attribute observedThrottlePowerEnabled : Boolean;

        // Physical Lifelines (Throttle HW -> L2 Monitor -> L2 Reaction -> Power Stage)
        part throttleHw :> technicalEgasPlatform.throttleHw {
            event occurrence t0_faultOnset;
        }

        action l2Monitor :> l2MonitorTask {
            event occurrence recvTpsFeedback;
            then event occurrence startFdtiCheck;
            then event occurrence t1_faultConfirmed;
            then event occurrence sendIcoReq;
        }

        action l2Reaction :> l2ReactionOutputTask {
            event occurrence recvIcoReq;
            then event occurrence assertIcoOut;
        }

        part powerStage :> technicalEgasPlatform.powerStage {
            event occurrence recvL2IcoLine;
            then event occurrence cutFuelAndThrottlePower;
            then event occurrence t2_fuelCutOffReached;
        }

        // FDTI Phase (Throttle Stuck 45% vs 20% -> TPS/Actuator Fault Confirmed)
        message faultOnsetThrottleStuck of ThrottlePositionFeedback
            from throttleHw.t0_faultOnset to l2Monitor.recvTpsFeedback {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        message confirmActuatorStuckFault
            from l2Monitor.startFdtiCheck to l2Monitor.t1_faultConfirmed {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        // FRTI Phase (Irreversible L2 ICO via l2IcoLine -> FuelCutOff Reached)
        message requestIrreversibleIco of InjectionCutOffRequest
            from l2Monitor.sendIcoReq to l2Reaction.recvIcoReq {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        message assertL2IcoLine of InjectionCutOffRequest
            from l2Reaction.assertIcoOut to powerStage.recvL2IcoLine {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        message enterFuelCutOff
            from powerStage.cutFuelAndThrottlePower to powerStage.t2_fuelCutOffReached {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        // Timing Budget Constraints
        constraint fdtiBudget { measuredFdti <= p1Fdti }
        constraint frtiBudget { measuredFrti <= p1Frti }
        constraint fttiBudget { measuredFtti <= sg01Ftti }
    }

    // =========================================================================
    // SCN-SM04: External CAN Torque-Increase Request Fault -> TorqueLimited
    // =========================================================================
    action def <'SCN-SM04'> Sm04ExternalRequestFaultScenario :> SafetyMechanismScenario {
        doc
        /* PSM-04 (L2 CAN): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> TorqueLimited.
         * Legend: [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Inhibit -> Safe State)  |  Total = FTTI
         */
        ref :>> deployedSm = psm04_ExternalAndInputProtection;
        ref :>> injectedFault = faultExternalCan;
        ref state :>> targetSafeState [1] : TorqueLimited;

        attribute injectedTorqueIncreaseDelta : TorqueQuantity = 40 [N * m];
        attribute injectedCanSilenceDuration : DurationQuantity = 120 [milli * s];

        attribute observedRequestInhibited : Boolean;

        // Physical Lifelines (MCU CAN Rx -> L2 Monitor -> L2 Reaction -> Power Stage)
        part mcu :> technicalEgasPlatform.mcu {
            event occurrence t0_faultOnsetCanRx;
        }

        action l2Monitor :> l2MonitorTask {
            event occurrence recvExternalCanReq;
            then event occurrence startFdtiCheck;
            then event occurrence t1_faultConfirmed;
            then event occurrence sendSafeStateReq;
        }

        action l2Reaction :> l2ReactionOutputTask {
            event occurrence recvSafeStateReq;
            then event occurrence sendTorqueLimitCmd;
        }

        part powerStage :> technicalEgasPlatform.powerStage {
            event occurrence recvTorqueLimitCmd;
            then event occurrence applyTorqueCap;
            then event occurrence t2_torqueLimitedReached;
        }

        // FDTI Phase (Corrupted/Silent CAN Torque Request -> Fault Confirmed)
        message faultOnsetCorruptedCanRequest of TorqueInterventionRequest
            from mcu.t0_faultOnsetCanRx to l2Monitor.recvExternalCanReq {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        message confirmCanTimeoutOrCrcFault
            from l2Monitor.startFdtiCheck to l2Monitor.t1_faultConfirmed {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        // FRTI Phase (Inhibit Request & Apply Torque Limit -> TorqueLimited Reached)
        message inhibitRequestAndEscalate of SafeStateRequest
            from l2Monitor.sendSafeStateReq to l2Reaction.recvSafeStateReq {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        message applyLimpHomeTorqueLimit of ThrottleControlCommand
            from l2Reaction.sendTorqueLimitCmd to powerStage.recvTorqueLimitCmd {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        message enterTorqueLimited
            from powerStage.applyTorqueCap to powerStage.t2_torqueLimitedReached {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        // Timing Budget Constraints
        constraint fdtiBudget { measuredFdti <= p1Fdti }
        constraint frtiBudget { measuredFrti <= p1Frti }
        constraint fttiBudget { measuredFtti <= sg01Ftti }
    }

    // =========================================================================
    // SCN-SM05: L3 Independent Controller Monitoring -> Hardwired FullCutOff
    // =========================================================================
    action def <'SCN-SM05'> Sm05L3ShutOffScenario :> SafetyMechanismScenario {
        doc
        /* PSM-05 (L3 HW): FTTI = FDTI (<= l3Fdti 240 ms) + FRTI (<= l3Frti 300 ms) <= sg01Ftti (1000 ms) -> FullCutOff.
         * Legend: [Blue] Nominal Q&A  |  [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Hardwired Shut-Off)  |  Total = FTTI
         */
        ref :>> deployedSm = psm05_L3ControllerMonitoringShutOff;
        ref :>> injectedFault = faultControllerIntegrity;
        ref state :>> targetSafeState [1] : FullCutOff;

        attribute injectedWrongAnswerBurst : Integer = 3;

        attribute observedShutOffLatched : Boolean;
        attribute observedPowerStageDisabled : Boolean;

        // Physical Lifelines (MCU -> Independent L3 ASIC -> Power Stage)
        part mcu :> technicalEgasPlatform.mcu {
            event occurrence recvQnaQuestion;
            then event occurrence t0_faultOnsetSendWrongAns;
        }

        part l3Asic :> technicalEgasPlatform.l3Asic {
            event occurrence sendQnaQuestion;
            then event occurrence recvWrongQnaAnswer;
            then event occurrence startFdtiCount;
            then event occurrence t1_faultConfirmed;
            then event occurrence assertL3ShutOffLine;
        }

        part powerStage :> technicalEgasPlatform.powerStage {
            event occurrence recvL3ShutOffLine;
            then event occurrence cutPowerStage;
            then event occurrence t2_fullCutOffLatched;
        }

        // Pre-fault Cyclic SPI Q&A Challenge (default blue)
        message spiQnaChallenge of QnaQuestion from l3Asic.sendQnaQuestion to mcu.recvQnaQuestion;

        // FDTI Phase (Fault Onset -> Fault Confirmed, <= l3Fdti)
        message faultOnsetInvalidQnaAnswer of QnaAnswer
            from mcu.t0_faultOnsetSendWrongAns to l3Asic.recvWrongQnaAnswer {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        message countWrongQnaAnswers from l3Asic.startFdtiCount to l3Asic.t1_faultConfirmed {
            @TimingPhase { phase = TimingPhaseKind::fdti; }
        }

        // FRTI Phase (Fault Confirmed -> Safe State Reached, <= l3Frti; Total = FTTI <= sg01Ftti)
        message assertHardwiredShutOff of ShutOffRequest
            from l3Asic.assertL3ShutOffLine to powerStage.recvL3ShutOffLine {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        message latchFullCutOff from powerStage.cutPowerStage to powerStage.t2_fullCutOffLatched {
            @TimingPhase { phase = TimingPhaseKind::frti; }
        }

        // Timing Budget Constraints (Bound to SafetyMechanismScenario & SafetyTargets)
        constraint fdtiBudget { measuredFdti <= l3Fdti }
        constraint frtiBudget { measuredFrti <= l3Frti }
        constraint fttiBudget { measuredFtti <= sg01Ftti }
    }

    // =========================================================================
    // SCN-NOM01: Fault-Free Nominal Driving Cycle (Zero False-Positive Baseline)
    // =========================================================================
    action def <'SCN-NOM01'> NominalDrivingScenario {
        doc
        /* Multi-phase fault-free nominal driving stimulus and observation contract verifying
         * pedal step tracking, overshoot, external torque reduction/release, brake override,
         * and zero spurious safety reactions (`VER-NOM01`).
         */
        in ref calibration : EgasCalibrationProfile [1];
        in ref plantContract : SimPlantParameterContract [1];

        in attribute tPedalStep : DurationQuantity = 0.5 [s];
        in attribute pedalStepTarget : PercentQuantity = 50.0 as PercentQuantity;
        in attribute tExtReductionStart : DurationQuantity = 1.2 [s];
        in attribute extReductionDelta : TorqueQuantity = -30 [N * m];
        in attribute tExtReductionRelease : DurationQuantity = 1.7 [s];
        in attribute tBrakeOverrideStart : DurationQuantity = 2.1 [s];
        in attribute tBrakeOverrideRelease : DurationQuantity = 2.6 [s];
        in attribute simStopTime : DurationQuantity = plantContract.simStopTime;

        out attribute measuredTrackingError : PercentQuantity;
        out attribute measuredOvershoot : PercentQuantity;
        out attribute measuredPedalLatency : DurationQuantity;
        out attribute measuredInterventionLatency : DurationQuantity;
        out attribute brakePriorityHeld : Boolean;
        out attribute driverDemandRestored : Boolean;
        out attribute falsePositiveFaultTriggered : Boolean;
        out attribute spuriousSafeStateEntered : Boolean;
    }
} // package EgasArch_Tv_Scenarios
