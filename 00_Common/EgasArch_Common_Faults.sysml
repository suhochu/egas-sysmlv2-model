package EgasArch_Common_Faults {
    doc
    /* ISO 26262-1 fault ontology: FLT -> ERR -> FAIL. */
    private import ScalarValues::*;
    private import EgasArch_Common_Foundation::*;

    @AbstractionScope {
        fidelity = FidelityLevel::logicalDiscrete;
        excludedDomains = (
            ExclusionDomainKind::quantitativeFitPmhf, ExclusionDomainKind::dualPointLatentFaults,
            ExclusionDomainKind::cybersecurityIso21434,
        );
    }

    @ToolingBinding {
        targets = (
            ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner, ToolTargetKind::SimulinkTest,
        );
        role = ToolArtifactRole::staticInvariant;
    }

    @ModelingAssumption {
        impact = AssumptionImpactKind::safetyCritical;
        requiresExternalValidation = false;
    }

    // =========================================================================
    // 1. Boundary Failure Modes (FAIL-01 ~ FAIL-03)
    // =========================================================================
    occurrence <'FAIL-01'> failUnintendedTorque : SafetyFailure {
        doc
        /* Unintended excess propulsion torque (SG-01). */
        :>> failureMode = "Unintended excess engine torque delivery";
    }

    occurrence <'FAIL-02'> failLossOfThrottleControl : SafetyFailure {
        doc
        /* Loss of throttle air-path control (needs ICO). */
        :>> failureMode =
            "Loss of electronic throttle control (stuck-open or unplausible air path)";
    }

    occurrence <'FAIL-03'> failControllerUnresponsive : SafetyFailure {
        doc
        /* Main MCU lockup/corruption (needs L3 shut-off). */
        :>> failureMode = "Function controller lockup, wrong computation, or power/ROM corruption";
    }

    // =========================================================================
    // 2. Internal Error States (ERR-01 ~ ERR-06)
    // =========================================================================
    occurrence <'ERR-01'> errPvsChannelDeviation : SafetyError {
        doc
        /* PVS1/PVS2 divergence > pvsDeviationLimit. */
        :>> errorState = "|PVS1 - PVS2| exceeds pvsDeviationLimit";
    }

    occurrence <'ERR-02'> errTorqueExcess : SafetyError {
        doc
        /* Estimated actual torque > permissible torque. */
        :>> errorState = "Estimated actual torque exceeds permissible torque";
    }

    occurrence <'ERR-03'> errTpsPlausibilityDrift : SafetyError {
        doc
        /* TPS1/TPS2 drift or engine-load implausibility. */
        :>> errorState = "TPS1/TPS2 channel deviation or engine-load implausibility";
    }

    occurrence <'ERR-04'> errThrottleTrackingDeviation : SafetyError {
        doc
        /* Throttle tracking error > limit. */
        :>> errorState =
            "Commanded vs. actual throttle position exceeds throttleTrackingErrorLimit";
    }

    occurrence <'ERR-05'> errExternalCanTimeoutOrCrc : SafetyError {
        doc
        /* External CAN CRC error or alive timeout. */
        :>> errorState = "External torque request CAN CRC error or alive-counter timeout";
    }

    occurrence <'ERR-06'> errQnaWrongAnswerOrHang : SafetyError {
        doc
        /* L3 Q&A wrong answers >= limit or MCU hang. */
        :>> errorState = "Consecutive wrong Q&A answers >= l3WrongAnswerThreshold or MCU hang";
    }

    // =========================================================================
    // 3. First-Class Safety Fault Instances (FLT-01 ~ FLT-06)
    // =========================================================================
    occurrence <'FLT-01'> faultPvsDeviation : SafetyFault {
        doc
        /* PVS1/PVS2 electrical/mechanical fault (FSR-01). */
        :>> faultMode = "pvsChannelDeviation";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "Single-channel electrical short/open or mechanical offset on PVS1/PVS2";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e95", "EGAS-e105", "EGAS-e445",); }
    }

    occurrence <'FLT-02'> faultTorqueExcess : SafetyFault {
        doc
        /* L1 torque calc/arbitration fault (FSR-06). */
        :>> faultMode = "torqueExcess";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = false;
        :>> causeDescription =
            "L1 torque calculation or arbitration fault commanding excess propulsion torque";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e110", "EGAS-e121", "EGAS-e439",); }
    }

    occurrence <'FLT-03'> faultTpsPlausibility : SafetyFault {
        doc
        /* TPS1/TPS2 sensor drift/fault (FSR-02). */
        :>> faultMode = "tpsPlausibilityDrift";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "Single-channel drift or electrical fault on throttle position sensor TPS1/TPS2";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e468",); }
    }

    occurrence <'FLT-04'> faultThrottleActuatorStuck : SafetyFault {
        doc
        /* Throttle stuck/H-bridge/fuel fault (FSR-05). */
        :>> faultMode = "throttleActuatorStuck";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "Throttle valve mechanical clamping, H-bridge output-stage, or fuel-quantity error";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e109", "EGAS-e165", "EGAS-e488",); }
    }

    occurrence <'FLT-05'> faultExternalCan : SafetyFault {
        doc
        /* Corrupted/stale external CAN request (FSR-04). */
        :>> faultMode = "externalCanFault";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = false;
        :>> causeDescription =
            "Corrupted, unauthorized, or timed-out external ECU torque-increasing CAN frame";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e51", "EGAS-e108", "EGAS-e494",); }
    }

    occurrence <'FLT-06'> faultControllerIntegrity : SafetyFault {
        doc
        /* MCU CPU/ROM/power integrity fault (FSR-07). */
        :>> faultMode = "controllerIntegrityFault";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "MCU CPU instruction error, program-flow fault, ROM corruption, or supply failure";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e111", "EGAS-e339", "EGAS-e383",); }
    }

    // =========================================================================
    // 4. Causal Propagation Connections (Fault -> Error -> Failure)
    // =========================================================================

    // Fault -> Error (FaultManifestation)
    connection flt01ManifestsErr01 : FaultManifestation
        connect faultPvsDeviation to errPvsChannelDeviation;
    connection flt02ManifestsErr02 : FaultManifestation
        connect faultTorqueExcess to errTorqueExcess;
    connection flt03ManifestsErr03 : FaultManifestation
        connect faultTpsPlausibility to errTpsPlausibilityDrift;
    connection flt04ManifestsErr04 : FaultManifestation
        connect faultThrottleActuatorStuck to errThrottleTrackingDeviation;
    connection flt05ManifestsErr05 : FaultManifestation
        connect faultExternalCan to errExternalCanTimeoutOrCrc;
    connection flt06ManifestsErr06 : FaultManifestation
        connect faultControllerIntegrity to errQnaWrongAnswerOrHang;

    // Error -> Failure (ErrorPropagation)
    connection err01PropagatesToFail01 : ErrorPropagation
        connect errPvsChannelDeviation to failUnintendedTorque;
    connection err02PropagatesToFail01 : ErrorPropagation
        connect errTorqueExcess to failUnintendedTorque;
    connection err03PropagatesToFail02 : ErrorPropagation
        connect errTpsPlausibilityDrift to failLossOfThrottleControl;
    connection err04PropagatesToFail02 : ErrorPropagation
        connect errThrottleTrackingDeviation to failLossOfThrottleControl;
    connection err05PropagatesToFail01 : ErrorPropagation
        connect errExternalCanTimeoutOrCrc to failUnintendedTorque;
    connection err06PropagatesToFail03 : ErrorPropagation
        connect errQnaWrongAnswerOrHang to failControllerUnresponsive;
} // package EgasArch_Common_Faults
