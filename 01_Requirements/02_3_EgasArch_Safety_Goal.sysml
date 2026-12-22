package EgasArch_Safety_Goal {
    doc
    /* ISO 26262-3 Clause 6 Hazard Analysis & Risk Assessment (HARA) and Safety Goal package defining 4 hazardous events (`haraSz01`–`04`) and Safety Goal `SG-01` (`UnintendedAccelerationGoal`, ASIL B). Establishes the authoritative top-level functional safety target (`SZ-01`), FTTI, and allowable safe states (`TorqueLimited`, `FuelCutOff`, `FullCutOff`) for the EGAS item. */
    private import RequirementDerivation::*;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Faults::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Needs_Concern::*;
    private import ScalarValues::*;

    @AbstractionScope {
        fidelity = FidelityLevel::quantitativeAnalytical;
        excludedDomains = (ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434, ExclusionDomainKind::quantitativeFitPmhf);
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner);
        role = ToolArtifactRole::requirementSpecification;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::safetyCritical;
        requiresExternalValidation = true;
    }

    #hara item haraSz01 {
        doc
        /* Safety-relevant hazardous event (`EGAS-e83`) for unintended vehicle acceleration rated `S2 / E4 / C2 -> ASIL B` per ISO 26262-3 Table 4. */
        attribute :>> hazard = "Unintended vehicle acceleration";
        attribute :>> asil = AsilLevel::B;
        attribute :>> rating {
            attribute :>> severity = SeverityClass::S2;
            attribute :>> exposure = ExposureClass::E4;
            attribute :>> controllability = ControllabilityClass::C2;
            @SourceRef {
                document = "ISO 26262-3:2018";
                itemId = "Table 4";
            }
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e83";
        }
    }

    #hara item haraSz02 {
        doc
        /* Excluded QM hazardous event (`EGAS-e84`, `EGAS-e88`) for missing vehicle acceleration. */
        attribute :>> hazard = "Missing vehicle acceleration";
        attribute :>> asil = AsilLevel::QM;
        attribute :>> exclusionReason =
            "Controllable by the driver, so excluded from consideration.";
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e84", "EGAS-e88");
        }
    }

    #hara item haraSz03 {
        doc
        /* Excluded QM hazardous event (`EGAS-e85`, `EGAS-e88`) for unintended vehicle deceleration. */
        attribute :>> hazard = "Unintended vehicle deceleration";
        attribute :>> asil = AsilLevel::QM;
        attribute :>> exclusionReason =
            "Controllable by the driver, so excluded from consideration.";
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e85", "EGAS-e88");
        }
    }

    #hara item haraSz04 {
        doc
        /* Excluded QM hazardous event (`EGAS-e86`, `EGAS-e88`) for missing vehicle deceleration. */
        attribute :>> hazard = "Missing vehicle deceleration";
        attribute :>> asil = AsilLevel::QM;
        attribute :>> exclusionReason =
            "Controllable by the driver, so excluded from consideration.";
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e86", "EGAS-e88");
        }
    }

    #sg requirement <sg01> UnintendedAccelerationGoal {
        doc
        /* Top-level ISO 26262 Safety Goal (`SZ-01`, ASIL B) to prevent unintended vehicle acceleration within `sg01Ftti` by transitioning to `TorqueLimited`, `FuelCutOff`, or `FullCutOff`. Serves as the single authoritative safety root governing all FSRs, TSRs, L2 SUD requirements, safety mechanisms, and vehicle-level safety validation. */
        frame unintendedAccelerationConcern;

        subject egasSystem :> egasContext.egas;
        :>> safetyGoalId = "SZ-01";
        :>> ftti = EgasArch_Common_Catalog::SafetyTargets::sg01Ftti;
        :>> hazardousEvent = haraSz01;
        :>> asil = hazardousEvent.asil;
        :>> safeState = (
            egasSystem.behavior.safeState.torqueLimited, egasSystem.behavior.safeState.fuelCutOff,
            egasSystem.behavior.safeState.fullCutOff
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e87";
        }
    }

    // Derivation traceability: Safety Concerns -> Safety Goal (SG-01)
    #derivation connection sg01FromUnintendedAcceleration {
        end #original concern ::> unintendedAccelerationConcern;
        end #derive requirement ::> sg01;
    }

    #derivation connection sg01FromHardwareFailure {
        end #original concern ::> hardwareFailureConcern;
        end #derive requirement ::> sg01;
    }

    #derivation connection sg01FromTorqueArbitration {
        end #original concern ::> torqueArbitrationConcern;
        end #derive requirement ::> sg01;
    }

    // Failure -> SafetyGoal (FailureViolation; owned here to keep 00_Common -> 01_Requirements unidirectional)
    connection fail01ViolatesSg01 : FailureViolation connect failUnintendedTorque to sg01;
    connection fail02ViolatesSg01 : FailureViolation connect failLossOfThrottleControl to sg01;
    connection fail03ViolatesSg01 : FailureViolation connect failControllerUnresponsive to sg01;
} // package EgasArch_Safety_Goal
