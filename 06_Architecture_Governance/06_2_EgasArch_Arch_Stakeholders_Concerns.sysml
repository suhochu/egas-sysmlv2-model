package EgasArch_Arch_Stakeholders_Concerns {
    doc
    /* ISO/IEC/IEEE 42010 Architecture Governance stakeholder and concern package defining 4 architecture/methodology stakeholders (`SystemsArchitect`, `SafetyAssessor`, `SimulationEngineer`, `FormalAuditEngineer`) and 5 Architecture Concerns (`AC-01`–`05`) derived from `EgasArch_Project_Objectives`. Separates model-governance stakeholders and methodology concerns cleanly from the EGAS product's operational stakeholders (`Driver`, `SafetyRegulator`, `PlatformEngineer`) and system concerns (`Concern-01`–`06`) in `01_Requirements`, ensuring zero folder-level circular dependencies. */
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Project_Objectives::*;
    private import EgasArch_Ctx_Context::egasContext;
    private import EgasArch_Tv_Hardware::technicalEgasPlatform;
    private import RequirementDerivation::*;

    @AbstractionScope {
        fidelity = FidelityLevel::conceptual;
        excludedDomains = ExclusionDomainKind::manufacturingService;
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner);
        role = ToolArtifactRole::requirementSpecification;
    }

    // =========================================================================
    // 1. Architecture & Methodology Stakeholders (ISO/IEC/IEEE 42010)
    // =========================================================================
    part def SystemsArchitect :> Stakeholder {
        doc
        /* Architecture methodology stakeholder (`Critical` priority) accountable for SPES 2020 4-viewpoint consistency, abstraction-layer alignment, and domain-separated semantic library governance. */
        :>> priority = StakeholderPriorityKind::Critical;
    }

    part def SafetyAssessor :> Stakeholder {
        doc
        /* Independent ISO 26262 functional safety assessor (`Critical` priority) auditing HARA/SG/FSR/TSR derivation, 3-level EGAS safety mechanisms, FFI/CCF independence, and V-Model V&V closure. */
        :>> priority = StakeholderPriorityKind::Critical;
    }

    part def SimulationEngineer :> Stakeholder {
        doc
        /* Model-based simulation and test engineer (`High` priority) integrating SysML v2 state machines, periodic task rates, parameter catalogs, and fault-injection scenarios into MathWorks Simulink/Stateflow. */
        :>> priority = StakeholderPriorityKind::High;
    }

    part def FormalAuditEngineer :> Stakeholder {
        doc
        /* Formal methods and ontology reasoning engineer (`High` priority) executing automated SysML v2 reasoner audits over timing equations, fault-propagation graphs, FFI constraints, and library layering rules. */
        :>> priority = StakeholderPriorityKind::High;
    }

    // =========================================================================
    // 2. Architecture & Methodology Concerns (AC-01 ~ AC-05)
    // =========================================================================
    concern <'AC-01'> spesConsistencyConcern {
        doc
        /* Architecture concern that Requirements, Functional, Logical, and Technical viewpoints maintain traceably consistent Black-Box / White-Box / Layer-1 SUD decomposition. */
        subject egasSystem :> egasContext.egas;
        stakeholder architect : SystemsArchitect;
        stakeholder assessor : SafetyAssessor;
    }

    concern <'AC-02'> iso26262EgasComplianceConcern {
        doc
        /* Architecture concern that `SG-01` (ASIL B), `FSR-01`–`07`, `SYSR-01`–`21`, `SUD-L2-01`–`06`, and the 5 EGAS 3-level Safety Mechanisms (`LSM`/`PSM-01`–`05`) achieve complete ISO 26262 traceability and V-Model V&V closure. */
        subject egasSystem :> egasContext.egas;
        stakeholder assessor : SafetyAssessor;
        stakeholder architect : SystemsArchitect;
    }

    concern <'AC-03'> libraryDecouplingConcern {
        doc
        /* Architecture concern that the 6 domain-separated semantic libraries (5 vendor-neutral core libraries imported exclusively via `EgasArch_Common_Foundation` plus the standalone `MathWorksSemanticLibrary` isolated to `07_Revisions`) remain independent of EGAS project packages with strict unidirectional layering (`Library -> 00_Common -> 01_~07_`). */
        subject egasSystem :> egasContext.egas;
        stakeholder architect : SystemsArchitect;
        stakeholder auditor : FormalAuditEngineer;
    }

    concern <'AC-04'> simulinkIntegrationConcern {
        doc
        /* Architecture concern that logical/physical state machines, task periods (`Ts`), quantitative catalogs, and fault-injection test sequences map unambiguously to MathWorks System Composer and Simulink/Stateflow models. */
        subject egasSystem :> egasContext.egas;
        stakeholder simEngineer : SimulationEngineer;
        stakeholder architect : SystemsArchitect;
    }

    concern <'AC-05'> formalReasoningAuditConcern {
        doc
        /* Architecture concern that timing budgets (FDTI/FRTI/FTTI, MCU utilization, L3 Q&A cycle), fault propagation ontology, CCF/FFI independence, and 100% `#MitigatesFault` coverage are formally verifiable by automated reasoners. */
        subject platform :> technicalEgasPlatform;
        stakeholder auditor : FormalAuditEngineer;
        stakeholder assessor : SafetyAssessor;
    }

    // =========================================================================
    // 3. Derivation Traceability: Project Objectives -> Architecture Concerns
    // =========================================================================
    #derivation connection ac01FromSpesObjective {
        end #original projectObjective ::> Spes2020ArchitectureObjective;
        end #derive concern ::> spesConsistencyConcern;
    }

    #derivation connection ac02FromIso26262Objective {
        end #original projectObjective ::> Iso26262EgasSafetyObjective;
        end #derive concern ::> iso26262EgasComplianceConcern;
    }

    #derivation connection ac03FromLibraryDecouplingObjective {
        end #original projectObjective ::> SemanticLibraryDecouplingObjective;
        end #derive concern ::> libraryDecouplingConcern;
    }

    #derivation connection ac04FromSimulinkObjective {
        end #original projectObjective ::> SimulinkSimulationIntegrationObjective;
        end #derive concern ::> simulinkIntegrationConcern;
    }

    #derivation connection ac05FromReasonerObjective {
        end #original projectObjective ::> ReasonerFormalAuditObjective;
        end #derive concern ::> formalReasoningAuditConcern;
    }
} // package EgasArch_Arch_Stakeholders_Concerns

