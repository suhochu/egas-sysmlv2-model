package EgasArch_Lbb_Logical {
    doc
    /* SPES 2020 Logical Viewpoint — Logical Black-Box (LBB, Abstraction Layer 0) defining `logicalEgasBb` (`LBB-EGAS`) and its three top-level subsystem boundaries (`LBB-PED`, `LBB-ECU`, `LBB-THR`) per EGAS v6.0 Figure 1. Establishes the structural black-box baseline before internal ECU logical decomposition, guaranteeing exact port and boundary continuity between the Requirements Context (`egasContext.egas`) and Logical White-Box (`logicalEgasWb`). */
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Ctx_Context::egasContext;

    @AbstractionScope {
        fidelity = FidelityLevel::logicalDiscrete;
        excludedDomains = (ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::softwareCodeLevel);
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer);
        role = ToolArtifactRole::architectureStructure;
    }

    part <'LBB-EGAS'> logicalEgasBb :> egasContext.egas {
        doc
        /* Logical black-box representation (`LBB-EGAS`) of the EGAS System of Interest (SPES Section 6.6 Step 1), inheriting all 8 boundary ports, boundary delegations, and internal subsystem interconnections from `egasContext.egas`. Anchors the Logical Viewpoint to the exact validated system boundary defined in the Requirements Context without port drift. */
        part <'LBB-PED'> accelerationPedal :>> accelerationPedal {
            doc
            /* Logical black box for the accelerator pedal subsystem (`EGAS SReq-01`). */
        }

        part <'LBB-ECU'> ecu :>> ecu {
            doc
            /* Logical black box for the engine control unit subsystem (`EGAS SReq-03~07`). */
        }

        part <'LBB-THR'> throttleValve :>> throttleValve {
            doc
            /* Logical black box for the throttle valve subsystem (`EGAS SReq-02`). */
        }
    }
} // package EgasArch_Lbb_Logical
