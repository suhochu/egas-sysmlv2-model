package EgasArch_Needs_Concern {
    doc
    /* SPES 2020 RV operational stakeholder concern model defining 6 EGAS item concerns (`Concern-01`–`06`), their derivation from system objectives, and explicit inter-concern `#GoalConflict` / `#GoalContribution` relationships. Architecture/methodology concerns (`AC-01`–`05`) live separately in `06_Architecture_Governance`. Translates strategic objectives into stakeholder-specific risk and quality concerns and documents why safety overrides drivability when conflicts occur. */
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Obj_Objective::*;
    private import EgasArch_Needs_Stakeholder::*;
    private import EgasArch_Ctx_Context::egasContext;
    private import RequirementDerivation::*;

    @AbstractionScope {
        fidelity = FidelityLevel::conceptual;
        excludedDomains = (ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434);
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner);
        role = ToolArtifactRole::requirementSpecification;
    }

    // hard concerns refine SafeTorqueObjective, soft concerns refine ResponsiveTorqueObjective
    concern <'Concern-01'> unintendedAccelerationConcern {
        doc
        /* Safety concern held by `Driver` and `SafetyRegulator` that the engine must not accelerate without a driver request. */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
        stakeholder safetyRegulator : SafetyRegulator;
    }

    concern <'Concern-02'> hardwareFailureConcern {
        doc
        /* Safety concern held by `SafetyRegulator` that sensor, actuator, or controller hardware faults shall not cause unintended acceleration and shall guarantee a safe state. */
        subject egasSystem :> egasContext.egas;
        stakeholder safetyRegulator : SafetyRegulator;
    }

    concern <'Concern-03'> functionalSafetyConcern {
        doc
        /* Regulatory compliance concern held by `SafetyRegulator` requiring demonstrable conformance to ISO 26262 so faults do not injure occupants. */
        subject egasSystem :> egasContext.egas;
        stakeholder safetyRegulator : SafetyRegulator;
    }

    concern <'Concern-04'> torqueArbitrationConcern {
        doc
        /* Control-authority concern held by `Driver` and `PlatformEngineer` that conflicting torque requests and simultaneous brake/accelerator inputs shall preserve driver control. */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
        stakeholder platformEngineer : PlatformEngineer;
    }

    concern <'Concern-05'> preciseControlConcern {
        doc
        /* Nominal control-accuracy concern held by `Driver` that engine torque shall track requested torque with small error and minimal delay. */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
    }

    concern <'Concern-06'> drivabilityAndResponseConcern {
        doc
        /* Nominal drivability concern held by `Driver` that vehicle propulsion shall respond immediately and predictably to pedal input without jerk. */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
    }

    #GoalConflict dependency arbitrationConflictsDrivability
        from torqueArbitrationConcern
        to drivabilityAndResponseConcern {
        doc
        /* Goal conflict recording that immediate brake-override torque limiting introduces vehicle jerk. */
    }
    #GoalConflict dependency hardwareFailureConflictsDrivability
        from hardwareFailureConcern
        to drivabilityAndResponseConcern {
        doc
        /* Goal conflict recording that fault reactions (limp-home, ICO, or full cut-off) cause abrupt torque reduction and jerk. */
    }
    #GoalContribution dependency preciseControlSupportsDrivability
        from preciseControlConcern
        to drivabilityAndResponseConcern {
        doc
        /* Positive goal contribution indicating that tight steady-state torque tracking and low overshoot reduce acceleration/deceleration jerk. */
    }

    #derivation connection unintendedAccelerationFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> unintendedAccelerationConcern;
    }

    #derivation connection hardwareFailureFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> hardwareFailureConcern;
    }

    #derivation connection functionalSafetyFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> functionalSafetyConcern;
    }

    #derivation connection torqueArbitrationFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> torqueArbitrationConcern;
    }

    #derivation connection preciseControlFromResponsiveTorque {
        end #original egasObjective ::> ResponsiveTorqueObjective;
        end #derive concern ::> preciseControlConcern;
    }

    #derivation connection drivabilityAndResponseFromResponsiveTorque {
        end #original egasObjective ::> ResponsiveTorqueObjective;
        end #derive concern ::> drivabilityAndResponseConcern;
    }
} // package EgasArch_Needs_Concern
