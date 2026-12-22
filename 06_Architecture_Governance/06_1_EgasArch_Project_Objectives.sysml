package EgasArch_Project_Objectives {
    doc
    /* ISO/IEC/IEEE 42010 Architecture Governance package defining the 5 strategic Project & Methodology Objectives (`OBJ-PRJ-01`–`05`) governing how the EGAS SysML v2 architecture model is structured, verified, simulated, and audited. Aligns top-level modeling and methodology intent (SPES 2020, ISO 26262 & EGAS v6.0, Domain-Separated Semantic Libraries, Simulink/Stateflow Integration, Reasoner Formal Audit) cleanly apart from the EGAS product's operational mission objectives in `01_Requirements`. */
    private import EgasArch_Common_Foundation::*;

    @AbstractionScope {
        fidelity = FidelityLevel::conceptual;
        excludedDomains = (ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434);
    }
    @ToolingBinding {
        targets = ToolTargetKind::SysIDE;
        role = ToolArtifactRole::requirementSpecification;
    }

    #obj requirement <'OBJ-PRJ-01'> Spes2020ArchitectureObjective {
        doc
        /* Hard project objective to separate the EGAS system across four SPES 2020 viewpoints (Requirements, Functional, Logical, Technical) and abstraction layers (Layer 0 Black-Box <-> Layer 1 White-Box / L2 SUD). Guarantees disciplined separation of concerns and vertical granularity refinement across all architecture artifacts. */
        @GoalData {
            kind = GoalKind::hard;
            refinement = GoalRefinementKind::AND;
        }
    }

    #obj requirement <'OBJ-PRJ-02'> Iso26262EgasSafetyObjective {
        doc
        /* Hard project objective to structure the HARA-derived Safety Goal (`SG-01`, ASIL B), Functional Safety Requirements (`FSR-01`–`07`), and EGAS 3-Level Monitoring Concept (L1 Function Control / L2 Function Monitoring / L3 Controller Monitoring) into five end-to-end Safety Mechanisms (`LSM-01`–`05` / `PSM-01`–`05`) with full V-Model V&V closure. Ensures the model delivers an auditable ISO 26262 functional safety concept compliant with EGAS v6.0. */
        @GoalData {
            kind = GoalKind::hard;
            refinement = GoalRefinementKind::AND;
        }
    }

    #obj requirement <'OBJ-PRJ-03'> SemanticLibraryDecouplingObjective {
        doc
        /* Hard project objective to isolate reusable metadata, enumerations, and domain concepts across six domain-separated semantic libraries (five vendor-neutral core libraries: `SystemArchitecture`, `SPES2020`, `FunctionalSafety`, `Egas`, `ModelOntology` decoupled via `EgasArch_Common_Foundation`, plus the standalone toolchain binding library `MathWorksSemanticLibrary` imported exclusively in `07_Revisions`). Prevents vendor/project lock-in across `01_Requirements`–`06_Architecture_Governance`, preserves semantic library reusability across vehicle programs, and enforces strict unidirectional layering (`Library -> 00_Common -> 01_~07_`). */
        @GoalData {
            kind = GoalKind::hard;
            refinement = GoalRefinementKind::AND;
        }
    }

    #obj requirement <'OBJ-PRJ-04'> SimulinkSimulationIntegrationObjective {
        doc
        /* Hard project objective to link logical/physical state transitions (`VW-10`) and fault-injection scenarios (`VW-11`) with MathWorks System Composer and Simulink/Stateflow dynamic simulation models to verify safety mechanism behavior and FDTI/FRTI responses. Bridges static SysML v2 architecture specifications to executable MIL/SIL simulation via `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml` and `MathWorksSemanticLibrary` without manual parameter drift. */
        @GoalData {
            kind = GoalKind::hard;
            refinement = GoalRefinementKind::AND;
        }
    }

    #obj requirement <'OBJ-PRJ-05'> ReasonerFormalAuditObjective {
        doc
        /* Hard project objective to enable automated formal reasoning and compliance auditing (`VW-12`) over quantitative timing budgets, fault propagation ontology (`VW-07`), Freedom From Interference (FFI), and V-Model traceability rules. Detects timing, independence, and fault-coverage defects statically before dynamic simulation or hardware testing. */
        @GoalData {
            kind = GoalKind::hard;
            refinement = GoalRefinementKind::AND;
        }
    }
} // package EgasArch_Project_Objectives

