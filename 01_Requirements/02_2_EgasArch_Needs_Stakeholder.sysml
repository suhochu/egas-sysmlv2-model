package EgasArch_Needs_Stakeholder {
    doc
    /* Operational (SPES 2020 RV) stakeholder role definition package specializing `Stakeholder` for the 3 primary EGAS item stakeholder groups (`Driver`, `SafetyRegulator`, `PlatformEngineer`). Architecture/methodology stakeholders live separately in `06_Architecture_Governance`. Establishes stakeholder priorities and physical operator interfaces (`Driver` pedal/brake ports) referenced by concerns, context, scenarios, and ISO/IEC/IEEE 42010 viewpoints. */
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Signals::DriverPedalActuationPort;
    private import EgasArch_Common_Signals::DriverBrakeActuationPort;

    @AbstractionScope {
        fidelity = FidelityLevel::conceptual;
        excludedDomains = ExclusionDomainKind::manufacturingService;
    }
    @ToolingBinding {
        targets = ToolTargetKind::SysIDE;
        role = ToolArtifactRole::architectureStructure;
    }

    part def Driver :> Stakeholder {
        doc
        /* Human vehicle operator stakeholder (`Critical` priority) directly actuating accelerator and brake pedals via conjugated boundary ports. Acts both as a stakeholder framing safety/drivability concerns and as an active runtime actor in `egasContext` and operational use cases (`UC1`, `UC2`, `UC5`). */
        :>> priority = StakeholderPriorityKind::Critical;
        port P_pedalActuation : ~DriverPedalActuationPort;
        port P_brakeActuation : ~DriverBrakeActuationPort;
    }

    part def SafetyRegulator :> Stakeholder {
        doc
        /* Regulatory and functional safety assessment stakeholder (`Critical` priority) overseeing ISO 26262 compliance and fail-safe reliability. Represents the authority requiring traceable HARA, Safety Goal, DFA (CCF/FFI), and V-Model V&V evidence. */
        :>> priority = StakeholderPriorityKind::Critical;
    }

    part def PlatformEngineer :> Stakeholder {
        doc
        /* Systems/platform architect stakeholder (`High` priority) responsible for multi-source torque arbitration, 3-level architecture decomposition, and Simulink/reasoner integration. Represents the engineering consumer of SPES 2020 architecture views, deployment mappings, and simulation artifacts. */
        :>> priority = StakeholderPriorityKind::High;
    }
} // package EgasArch_Needs_Stakeholder
