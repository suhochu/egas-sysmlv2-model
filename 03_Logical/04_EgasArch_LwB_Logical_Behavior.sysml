package EgasArch_Lwb_Behavior {
    doc
    /* SPES 2020 Logical Viewpoint — Leaf Component State Machines (Section 6.6 Step 4),
     * defining total behavioral state machines across all 5 Safety Mechanisms:
     * `LC-01` (`SM-LC01`, PSM-01), `LC-04` (`SM-LC04`), `LC-05` (`SM-LC05`),
     * `LC-06` (`SM-LC06`, PSM-05), and Layer-1 SUD units `excessJudgeUnit` (`SM-SUD02`, PSM-02),
     * `externalRequestGuardUnit` (`SM-SUD04`, PSM-04), and `throttleActuatorDiagUnit`
     * (`SM-SUD05`, PSM-03). Parameterized for revision-specific calibration binding and
     * augmented with explicit state-entry output contracts for MathWorks Stateflow generation.
     */
    private import ScalarValues::Boolean;
    private import ScalarValues::Integer;
    private import SI::*;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Signals::AccelerationPedalPosition;
    private import EgasArch_Common_Signals::ThrottleControlCommand;
    private import EgasArch_Common_Signals::ThrottlePositionFeedback;
    private import EgasArch_Common_Signals::TorqueInterventionRequest;
    private import EgasArch_Common_Signals::SafeStateRequest;
    private import EgasArch_Common_Signals::ThrottleFaultStatus;
    private import EgasArch_Common_Signals::InjectionCutOffRequest;
    private import EgasArch_Common_Signals::ShutOffRequest;
    private import EgasArch_Common_Signals::TorqueExcessFlag;
    private import EgasArch_Beh_Behavior::IgnitionOnEvent;
    private import EgasArch_Beh_Behavior::IgnitionOffEvent;
    private import EgasArch_Beh_Behavior::ControllerFaultEvent;

    @AbstractionScope {
        fidelity = FidelityLevel::executableBehavioral;
        excludedDomains = (
            ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel,
        );
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::StateflowChart,);
        role = ToolArtifactRole::stateMachine;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::safetyCritical;
        requiresExternalValidation = true;
    }

    state def <'SM-LC04'> L2ReactionStateMachine {
        doc
        /* Monotonic safe-state escalation state machine for `LC-04` (`l2Reaction`):
         * `normalPassThrough` -> `stage1TorqueLimited` -> `stage2FuelCutOff` (ICO),
         * with explicit state-entry output contracts for Stateflow generation.
         */
        out attribute torqueLimitActive : Boolean = false;
        out attribute icoLatched : Boolean = false;
        out attribute opticalWarningActive : Boolean = false;

        entry;
        then normalPassThrough;

        state normalPassThrough {
            entry action setNominalOutputs {
                assign torqueLimitActive := false;
                then assign icoLatched := false;
                then assign opticalWarningActive := false;
            }
        }

        state stage1TorqueLimited {
            entry action setStage1Outputs {
                assign torqueLimitActive := true;
                then assign icoLatched := false;
                then assign opticalWarningActive := true;
            }
        }

        state stage2FuelCutOff {
            entry action setStage2Outputs {
                assign torqueLimitActive := true;
                then assign icoLatched := true;
                then assign opticalWarningActive := true;
            }
        }

        transition enterStage1OnSafeReq
            first normalPassThrough
            accept req : SafeStateRequest
            if req.requested then stage1TorqueLimited;

        transition enterStage1OnThrottleFault
            first normalPassThrough
            accept tf : ThrottleFaultStatus
            if tf.faultConfirmed then stage1TorqueLimited;

        transition enterStage2Directly
            first normalPassThrough
            accept ico : InjectionCutOffRequest
            if ico.icoRequested then stage2FuelCutOff;

        transition escalateStage1ToStage2
            first stage1TorqueLimited
            accept ico : InjectionCutOffRequest
            if ico.icoRequested then stage2FuelCutOff;

        transition resetStage1OnNextCycle
            first stage1TorqueLimited accept ev : IgnitionOnEvent then normalPassThrough;

        transition resetStage2OnNextCycle
            first stage2FuelCutOff accept ev : IgnitionOnEvent then normalPassThrough;
    }

    state def <'SM-LC05'> L2OutputStateMachine {
        doc
        /* Output-stage actuation and latched shut-off state machine for `LC-05` (`l2Output`),
         * spanning `activeOutput`, `injectionCutOff`, `latchedShutOff`, and `ignitionOffStopped`.
         */
        out attribute throttlePowerStageEnabled : Boolean = true;
        out attribute fuelInjectionEnabled : Boolean = true;
        out attribute shutOffLatched : Boolean = false;

        entry;
        then activeOutput;

        state activeOutput {
            entry action enableOutputs {
                assign throttlePowerStageEnabled := true;
                then assign fuelInjectionEnabled := true;
                then assign shutOffLatched := false;
            }
        }

        state injectionCutOff {
            entry action enforceIcoOutputs {
                assign throttlePowerStageEnabled := false;
                then assign fuelInjectionEnabled := false;
                then assign shutOffLatched := false;
            }
        }

        state latchedShutOff {
            entry action enforceFullShutOff {
                assign throttlePowerStageEnabled := false;
                then assign fuelInjectionEnabled := false;
                then assign shutOffLatched := true;
            }
        }

        state ignitionOffStopped {
            entry action stopEngineOutputs {
                assign throttlePowerStageEnabled := false;
                then assign fuelInjectionEnabled := false;
                then assign shutOffLatched := false;
            }
        }

        transition enterIcoFromActive
            first activeOutput
            accept ico : InjectionCutOffRequest
            if ico.icoRequested then injectionCutOff;

        transition latchShutOffFromActive
            first activeOutput accept so : ShutOffRequest if so.requested then latchedShutOff;

        transition escalateIcoToShutOff
            first injectionCutOff accept so : ShutOffRequest if so.requested then latchedShutOff;

        transition stopOnIgnitionOff
            first activeOutput accept ev : IgnitionOffEvent then ignitionOffStopped;

        transition stopFromIcoOnIgnitionOff
            first injectionCutOff accept ev : IgnitionOffEvent then ignitionOffStopped;

        transition stopFromLatchOnIgnitionOff
            first latchedShutOff accept ev : IgnitionOffEvent then ignitionOffStopped;

        transition resetIcoOnNextCycle
            first injectionCutOff accept ev : IgnitionOnEvent then activeOutput;

        transition releaseLatchOnNextCycle
            first latchedShutOff accept ev : IgnitionOnEvent then activeOutput;

        transition restartFromIgnitionOff
            first ignitionOffStopped accept ev : IgnitionOnEvent then activeOutput;
    }

    state def <'SM-LC06'> L3MonitorStateMachine {
        doc
        /* Independent Level 3 controller monitoring state machine for `LC-06` (`l3Monitor`),
         * parameterized by `wrongAnswerThreshold` and `qnaCycleTimeout` (bound from active
         * `EgasDesignRevision`) and latching `shutOffRequested` on wrong-answer burst,
         * MCU hang timeout (`ERR-06`), or `ControllerFaultEvent`.
         */
        attribute wrongAnswerThreshold : Integer;
        attribute qnaCycleTimeout : DurationQuantity;
        attribute wrongAnswerCount : Integer = 0;
        out attribute shutOffRequested : Boolean = false;

        entry;
        then monitoringNominal;

        state monitoringNominal {
            entry action clearShutOff {
                assign shutOffRequested := false;
            }
        }

        state faultCounting;

        state shutOffLatched {
            entry action assertShutOff {
                assign shutOffRequested := true;
            }
        }

        transition detectWrongAnswer
            first monitoringNominal
            accept ans : QnaAnswer
            if not ans.isValid do assign wrongAnswerCount := wrongAnswerCount + 1
            then faultCounting;

        transition incrementWrongAnswer
            first faultCounting
            accept ans : QnaAnswer
            if not ans.isValid and wrongAnswerCount + 1 < wrongAnswerThreshold
                do assign wrongAnswerCount := wrongAnswerCount + 1
            then faultCounting;

        transition recoverOnValidAnswer
            first faultCounting
            accept ans : QnaAnswer
            if ans.isValid do assign wrongAnswerCount := 0
            then monitoringNominal;

        transition triggerShutOffOnThreshold
            first faultCounting
            accept ans : QnaAnswer
            if not ans.isValid and wrongAnswerCount + 1 >= wrongAnswerThreshold
                do assign wrongAnswerCount := wrongAnswerCount + 1
            then shutOffLatched;

        transition detectQnaTimeout
            first monitoringNominal
            accept after qnaCycleTimeout
            do assign wrongAnswerCount := wrongAnswerCount + 1
            then faultCounting;

        transition incrementOnQnaTimeout
            first faultCounting
            accept after qnaCycleTimeout
            if wrongAnswerCount + 1 < wrongAnswerThreshold
                do assign wrongAnswerCount := wrongAnswerCount + 1
            then faultCounting;

        transition triggerShutOffOnQnaTimeout
            first faultCounting
            accept after qnaCycleTimeout
            if wrongAnswerCount + 1 >= wrongAnswerThreshold
                do assign wrongAnswerCount := wrongAnswerCount + 1
            then shutOffLatched;

        transition triggerShutOffOnControllerFault
            first monitoringNominal accept ev : ControllerFaultEvent then shutOffLatched;

        transition escalateCountingOnControllerFault
            first faultCounting accept ev : ControllerFaultEvent then shutOffLatched;

        transition resetL3OnNextCycle
            first shutOffLatched
            accept ev : IgnitionOnEvent
            do assign wrongAnswerCount := 0
            then monitoringNominal;
    }

    state def <'SM-SUD02'> ExcessJudgeStateMachine {
        doc
        /* Debounce confirmation state machine for Layer-1 SUD `excessJudgeUnit` (`SUD-L2-02`, `FN-04`),
         * parameterized by `confirmationTime` (bound from active `EgasDesignRevision.calibration`)
         * and asserting `excessConfirmedFlag` only after continuous persistence.
         */
        attribute confirmationTime : DurationQuantity;
        out attribute excessConfirmedFlag : Boolean = false;

        entry;
        then normalMonitoring;

        state normalMonitoring {
            entry action clearConfirmation {
                assign excessConfirmedFlag := false;
            }
        }

        state excessPending;

        state excessConfirmed {
            entry action assertConfirmation {
                assign excessConfirmedFlag := true;
            }
        }

        transition detectInitialExcess
            first normalMonitoring
            accept flag : TorqueExcessFlag
            if flag.excessDetected then excessPending;

        transition clearTransientExcess
            first excessPending
            accept flag : TorqueExcessFlag
            if not flag.excessDetected then normalMonitoring;

        transition confirmPersistentExcess
            first excessPending accept after confirmationTime then excessConfirmed;

        transition resetExcessJudgeOnNextCycle
            first excessConfirmed accept ev : IgnitionOnEvent then normalMonitoring;
    }

    state def <'SM-LC01'> PvsDiagnosticsStateMachine {
        doc
        /* Dual-channel accelerator pedal plausibility debounce state machine for `LC-01`
         * (`l1InputDiagnostics`, PSM-01 / `SYSR-05`), parameterized by `pvsDeviationLimit`
         * and `pvsConfirmationTime` from `EgasDesignRevision.calibration`.
         */
        attribute pvsDeviationLimit : PercentQuantity;
        attribute pvsConfirmationTime : DurationQuantity;
        out attribute pedalFaultConfirmed : Boolean = false;
        out attribute safeStateRequested : Boolean = false;

        entry;
        then pvsHealthy;

        state pvsHealthy {
            entry action clearPvsFault {
                assign pedalFaultConfirmed := false;
                then assign safeStateRequested := false;
            }
        }

        state pvsDeviationPending;

        state pvsFaultConfirmed {
            entry action assertPvsFault {
                assign pedalFaultConfirmed := true;
                then assign safeStateRequested := true;
            }
        }

        transition detectPvsDeviation
            first pvsHealthy
            accept pvs : AccelerationPedalPosition
            if (
                pvs.pvs1Percentage - pvs.pvs2Percentage > pvsDeviationLimit or
                pvs.pvs2Percentage - pvs.pvs1Percentage > pvsDeviationLimit
            )
                then pvsDeviationPending;

        transition clearTransientPvsDeviation
            first pvsDeviationPending
            accept pvs : AccelerationPedalPosition
            if (
                pvs.pvs1Percentage - pvs.pvs2Percentage <= pvsDeviationLimit and
                pvs.pvs2Percentage - pvs.pvs1Percentage <= pvsDeviationLimit
            )
                then pvsHealthy;

        transition confirmPersistentPvsFault
            first pvsDeviationPending accept after pvsConfirmationTime then pvsFaultConfirmed;

        transition resetPvsDiagOnNextCycle
            first pvsFaultConfirmed accept ev : IgnitionOnEvent then pvsHealthy;
    }

    state def <'SM-SUD04'> ExternalRequestGuardStateMachine {
        doc
        /* External CAN torque-request E2E/timeout protection state machine for Layer-1 SUD
         * `externalRequestGuardUnit` (`SUD-L2-4`, PSM-04 / `SYSR-08`), parameterized by
         * `extRequestTimeout` from `EgasDesignRevision.calibration`.
         */
        attribute extRequestTimeout : DurationQuantity;
        attribute lastAliveCounter : Integer = -1;
        out attribute externalFaultConfirmed : Boolean = false;
        out attribute safeStateRequested : Boolean = false;

        entry;
        then externalMonitoringNominal;

        state externalMonitoringNominal {
            entry action clearExternalFault {
                assign externalFaultConfirmed := false;
                then assign safeStateRequested := false;
            }
        }

        state externalFaultLatched {
            entry action assertExternalFault {
                assign externalFaultConfirmed := true;
                then assign safeStateRequested := true;
            }
        }

        transition refreshValidExternalFrame
            first externalMonitoringNominal
            accept req : TorqueInterventionRequest
            if req.checksum != 0 and req.aliveCounter != lastAliveCounter
                do assign lastAliveCounter := req.aliveCounter
            then externalMonitoringNominal;

        transition detectCorruptedTorqueIncrease
            first externalMonitoringNominal
            accept req : TorqueInterventionRequest
            if (
                req.requestedTorqueDelta > 0 [N * m] and
                (req.checksum == 0 or req.aliveCounter == lastAliveCounter)
            )
                then externalFaultLatched;

        transition detectExternalCanTimeout
            first externalMonitoringNominal
            accept after extRequestTimeout
            then externalFaultLatched;

        transition resetExternalGuardOnNextCycle
            first externalFaultLatched
            accept ev : IgnitionOnEvent
            do assign lastAliveCounter := -1
            then externalMonitoringNominal;
    }

    state def <'SM-SUD05'> ThrottleActuatorDiagStateMachine {
        doc
        /* Dual-channel TPS plausibility (`FLT-03`) and throttle actuator tracking error
         * (`FLT-04`) debounce state machine for Layer-1 SUD `throttleActuatorDiagUnit`
         * (`SUD-L2-5`, PSM-03 / `SYSR-07`, `SYSR-09`), parameterized by `tpsDeviationLimit`,
         * `throttleTrackingErrorLimit`, and `tpsConfirmationTime`.
         */
        attribute tpsDeviationLimit : PercentQuantity;
        attribute throttleTrackingErrorLimit : PercentQuantity;
        attribute tpsConfirmationTime : DurationQuantity;
        attribute lastCommandedAngle : PercentQuantity = 0.0 as PercentQuantity;
        out attribute throttleFaultConfirmed : Boolean = false;
        out attribute icoRequested : Boolean = false;
        out attribute safeStateRequested : Boolean = false;

        entry;
        then throttleHealthy;

        state throttleHealthy {
            entry action clearThrottleFault {
                assign throttleFaultConfirmed := false;
                then assign icoRequested := false;
                then assign safeStateRequested := false;
            }
        }

        state tpsOrTrackingPending;

        state icoFaultConfirmed {
            entry action assertThrottleIcoFault {
                assign throttleFaultConfirmed := true;
                then assign icoRequested := true;
                then assign safeStateRequested := true;
            }
        }

        transition trackThrottleCommand
            first throttleHealthy
            accept cmd : ThrottleControlCommand
            do assign lastCommandedAngle := cmd.targetAngle
            then throttleHealthy;

        transition detectTpsOrTrackingFault
            first throttleHealthy
            accept fb : ThrottlePositionFeedback
            if (
                fb.tps1Percentage - fb.tps2Percentage > tpsDeviationLimit or
                fb.tps2Percentage - fb.tps1Percentage > tpsDeviationLimit or
                fb.tps1Percentage - lastCommandedAngle > throttleTrackingErrorLimit or
                lastCommandedAngle - fb.tps1Percentage > throttleTrackingErrorLimit
            )
                then tpsOrTrackingPending;

        transition clearTransientThrottleFault
            first tpsOrTrackingPending
            accept fb : ThrottlePositionFeedback
            if (
                fb.tps1Percentage - fb.tps2Percentage <= tpsDeviationLimit and
                fb.tps2Percentage - fb.tps1Percentage <= tpsDeviationLimit and
                fb.tps1Percentage - lastCommandedAngle <= throttleTrackingErrorLimit and
                lastCommandedAngle - fb.tps1Percentage <= throttleTrackingErrorLimit
            )
                then throttleHealthy;

        transition confirmPersistentThrottleIco
            first tpsOrTrackingPending accept after tpsConfirmationTime then icoFaultConfirmed;

        transition resetThrottleDiagOnNextCycle
            first icoFaultConfirmed accept ev : IgnitionOnEvent then throttleHealthy;
    }
} // package EgasArch_Lwb_Behavior
