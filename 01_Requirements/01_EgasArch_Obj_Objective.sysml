package EgasArch_Obj_Objective {
    doc
    /* SPES 2020 Requirements Viewpoint (RV) item-level goal model defining the operational system objectives (`SafeTorqueObjective`, `ResponsiveTorqueObjective`) of the EGAS product itself. Project/methodology objectives (`OBJ-PRJ-01`–`05`) are governed separately in `06_Architecture_Governance`. Establishes problem-space mission intent—centralized safety-first arbitration of conflicting torque requests—before stakeholder concerns, safety goals, or technical requirements are derived. */
    private import EgasArch_Common_Foundation::*;

    @AbstractionScope {
        fidelity = FidelityLevel::conceptual;
        excludedDomains = (ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434);
    }
    @ToolingBinding {
        targets = ToolTargetKind::SysIDE;
        role = ToolArtifactRole::requirementSpecification;
    }

    #obj requirement SafeTorqueObjective {
        doc
        /* Hard top-level system objective requiring EGAS torque control to deliver requested torque without unintended vehicle acceleration. Anchors the primary safety mission addressing conflicting torque demands and hardware/software faults. */
        @GoalData {
            kind = GoalKind::hard;
            refinement = GoalRefinementKind::AND;
        }
    }

    #obj requirement ResponsiveTorqueObjective {
        doc
        /* Soft top-level system objective requiring EGAS torque control to deliver requested torque precisely with a predictable accelerator pedal response. Captures nominal drivability and control-quality expectations that must be balanced against safety overrides. */
        @GoalData {
            kind = GoalKind::soft;
            refinement = GoalRefinementKind::AND;
        }
    }
} // package EgasArch_Obj_Objective
