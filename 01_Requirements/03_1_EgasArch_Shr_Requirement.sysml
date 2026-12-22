package EgasArch_Shr_Requirement {
    doc
    /* Stakeholder Requirements (SHR) package defining 5 nominal, arbitration, and process compliance requirements (`Shr-01`–`05`) derived from stakeholder concerns. Separates non-safety stakeholder needs and ISO 26262 process compliance (`#shr`) from functional safety requirements (`#fsr` in `03_2_Shr_Fsr`) for clean V-Model validation. */
    private import RequirementDerivation::*;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Needs_Concern::*;
    private import EgasArch_Ctx_Context::*;

    @AbstractionScope {
        fidelity = FidelityLevel::quantitativeAnalytical;
        excludedDomains = (ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434);
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner);
        role = ToolArtifactRole::requirementSpecification;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::nominalPerformance;
        requiresExternalValidation = true;
    }

    // Nominal & Process Stakeholder Requirements (#shr from SystemArchitectureSemanticLibrary;
    // Functional Safety Requirements are separated in EgasArch_Shr_Fsr)

    #shr requirement <'Shr-01'> SteadyStatePrecisionRequirement {
        doc
        /* Stakeholder requirement mandating that delivered engine torque track requested torque in steady state with small error and small overshoot (legacy SHR-02, SHR-02-1). Captures driver expectations for accurate, smooth propulsion control during nominal driving. */
        subject egasSystem :> egasContext.egas;

        @GoalData {
            kind = GoalKind::soft;
        }
        @SourceRef {
            document = "Legacy SHR-02-1 (Tier 1 supplier interview)";
        }
    }

    #shr requirement <'Shr-02'> TorqueInterventionRequirement {
        doc
        /* Stakeholder requirement mandating that valid external ECU torque-reduction requests reduce air, fuel, and ignition commands within `interventionResponseBudget` and restore driver demand on release (legacy SHR-04). Ensures vehicle stability and transmission systems (ESP, TCU, AC) can safely coordinate torque reductions with EGAS. */

        subject egasSystem :> egasContext.egas;

        @GoalData {
            kind = GoalKind::hard;
            refinement = GoalRefinementKind::AND;
        }
        @SourceRef {
            document = "Legacy SHR-04 (chassis control meeting minutes)";
        }
    }

    #shr requirement <'Shr-03'> PedalResponseRequirement {
        doc
        /* Stakeholder requirement mandating that air and fuel commands respond to accelerator pedal input within `pedalResponseBudget`, while yielding to safety reactions in `EgasArch_Shr_Fsr` (legacy SHR-08). Ensures responsive, predictable longitudinal drivability without compromising safety priority. */

        subject egasSystem :> egasContext.egas;

        @GoalData {
            kind = GoalKind::soft;
        }
        @SourceRef {
            document = "Legacy SHR-08 (vehicle dynamics and ergonomics guidelines)";
        }
    }

    #shr requirement <'Shr-04'> FunctionalSafetyComplianceRequirement {
        doc
        /* Process stakeholder requirement mandating that EGAS system development conform to ISO 26262 for the ASIL of `SG-01` (ASIL B; `EGAS-e90`, legacy SHR-P01). Establishes the regulatory lifecycle compliance obligation audited via work-product inspection. */
        subject egasSystem :> egasContext.egas;

        frame functionalSafetyConcern;

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e90";
        }
    }

    #shr requirement <'Shr-05'> BrakeOverrideRequirement {
        doc
        /* Hard stakeholder requirement mandating order-independent brake priority over accelerator/cruise propulsion demand while moving, limiting propulsion to a controllable maximum (EGAS 10.1.2.4). Guarantees driver braking authority overrides conflicting propulsion inputs regardless of actuation sequence. */
        subject egasSystem :> egasContext.egas;

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247");
        }
    }

    // Derivation traceability: Concerns -> Stakeholder Requirements
    #derivation connection precisionShrFromConcern {
        end #original requirement ::> preciseControlConcern;
        end #derive requirement ::> SteadyStatePrecisionRequirement;
    }

    #derivation connection interventionShrFromConcern {
        end #original requirement ::> torqueArbitrationConcern;
        end #derive requirement ::> TorqueInterventionRequirement;
    }

    #derivation connection pedalResponseShrFromConcern {
        end #original requirement ::> drivabilityAndResponseConcern;
        end #derive requirement ::> PedalResponseRequirement;
    }

    #derivation connection complianceShrFromConcern {
        end #original requirement ::> functionalSafetyConcern;
        end #derive requirement ::> FunctionalSafetyComplianceRequirement;
    }

    #derivation connection brakeOverrideShrFromConcern {
        end #original requirement ::> torqueArbitrationConcern;
        end #derive requirement ::> BrakeOverrideRequirement;
    }
} // package EgasArch_Shr_Requirement
