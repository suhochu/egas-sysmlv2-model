package EgasArch_Viewpoints {
    doc
    /* ISO/IEC/IEEE 42010 & SPES 2020 Viewpoint definitions (`VP-01` through `VP-06`) framing 
     * 100% of Architecture Concerns (`AC-01`–`05` derived from `OBJ-PRJ-01`–`05`), 
     * 100% of RV System Concerns (`Concern-01`–`06`), and 
     * 100% of Governance and Operational Stakeholders. 
     * `VP-01`–`03` are realized by human-reviewable SysIDE views (`VW-01`–`11`),
     * while `VP-04`–`06` are non-visual, tool-consumed viewpoints directly consumed 
     * by MathWorks exporters, formal reasoners, and dependency audits.
     */
    private import EgasArch_Arch_Stakeholders_Concerns::*;
    private import EgasArch_Needs_Stakeholder::*;
    private import EgasArch_Needs_Concern::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Tv_Hardware::technicalEgasPlatform;
    private import EgasArch_Common_Foundation::*;

    @AbstractionScope {
        fidelity = FidelityLevel::conceptual;
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner);
        role = ToolArtifactRole::auditView;
    }

    // =========================================================================
    // VP-01: SPES 2020 4-Viewpoint Architecture & Behavior Consistency (OBJ-PRJ-01)
    // =========================================================================
    viewpoint <'VP-01'> vp01_spesArchitecture {
        doc
        /* Architecture and behavior consistency viewpoint (`VP-01`) framing SPES 2020 decomposition 
         * across Requirements (`egasContext`, `UC1`..`UC5`/`UC_Common`), 
         * Functional (`UF-01`..`15`, `FN-01`..`26`), 
         * Logical (`LWB` `LC-01`..`06`, `SUD-L2`), Technical Hardware Topology (`technicalEgasPlatform`), 
         * and executable State Machines (`EgasBehavior` plus 7 leaf SMs: `SM-LC01`, `SM-LC04/05/06`, `SM-SUD02`, `SM-SUD04`, `SM-SUD05`). Realized by `VW-01`–`05` and `VW-10a`/`10b`.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder systemsArchitect : SystemsArchitect;
        stakeholder architect : PlatformEngineer;
        stakeholder regulator : SafetyRegulator;
        stakeholder driver : Driver;
        frame spesConsistencyConcern;
        frame torqueArbitrationConcern;
        frame preciseControlConcern;
        frame drivabilityAndResponseConcern;
    }

    // =========================================================================
    // VP-02: ISO 26262 Safety Concept, Fault Ontology & V&V Closure (OBJ-PRJ-02)
    // =========================================================================
    viewpoint <'VP-02'> vp02_functionalSafetyConcept {
        doc
        /* Functional safety and V&V compliance viewpoint (`VP-02`) framing 
         * ISO 26262 top-down traceability (`SG-01` -> `FSR-01`..`07` -> `SYSR-01`..`21` -> `SUD-L2-01`..`06`), the `Fault -> Error -> Failure -> SZ-01` causal ontology, 
         * and zero-overlap V-Model V&V closure (Clause 8 Validation `VAL-*` 6 cases vs. Clause 7 Verification `VER-*` 9 templates including `VER-SM03A-DEF`). Realized by `VW-06a`/`06b`/`06c`, `VW-07`, and `VW-11`.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder assessor : SafetyAssessor;
        stakeholder regulator : SafetyRegulator;
        stakeholder driver : Driver;
        frame iso26262EgasComplianceConcern;
        frame unintendedAccelerationConcern;
        frame functionalSafetyConcern;
    }

    // =========================================================================
    // VP-03: End-to-End Safety Mechanism Chain & Deployment (OBJ-PRJ-02)
    // =========================================================================
    viewpoint <'VP-03'> vp03_safetyMechanismChain {
        doc
        /* Safety mechanism and deployment viewpoint (`VP-03`) isolating the 3-tier safety inventory—10 end-to-end `@EgasItemSafetyMechanism` chains (`LSM-01`..`05`, `PSM-01`..`05`), 
         * 16 physical `@SafetyMechanismElement` realizations (HW, Ports, Buses, Tasks), and
         *  8 `@SafetyRelevant` logical components—alongside Logical-to-Task, Task/Logical-to-HW, and Logical-to-Bus deployment matrices. Realized by `VW-08a`/`08b`/`08c` and `VW-09a`/`09b`/`09c`.
         */
        subject platform :> technicalEgasPlatform;
        stakeholder systemsArchitect : SystemsArchitect;
        stakeholder assessor : SafetyAssessor;
        stakeholder architect : PlatformEngineer;
        stakeholder regulator : SafetyRegulator;
        frame iso26262EgasComplianceConcern;
        frame hardwareFailureConcern;
        frame unintendedAccelerationConcern;
    }

    // =========================================================================
    // VP-04: MathWorks System Composer & Simulink/Stateflow Integration (OBJ-PRJ-04)
    // =========================================================================
    viewpoint <'VP-04'> vp04_simulinkSimulation {
        doc
        /* Non-visual, tool-consumed simulation integration viewpoint (`VP-04`) defining the 1:1 handoff contract to MathWorks tools without dedicated SysIDE diagrams: 
         * Stateflow charts (`EgasBehavior`, `SM-LC01`, `SM-LC04/05/06`, `SM-SUD02`, `SM-SUD04`, `SM-SUD05`), Simulink sample times/parameters (`ExecutionTask`, Catalogs, `SampleRevA`, `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml`), 
         * and Simulink Test sequences (`SCN-SM01`..`05` + `SCN-SM03a`, `VER-SM01`..`05` + `VER-SM03a`, `VER-NOM01`) via `MathWorksSemanticLibrary`. Satisfies `OBJ-PRJ-04` (`AC-04`).
         */
        subject egasSystem :> egasContext.egas;
        stakeholder simEngineer : SimulationEngineer;
        stakeholder architect : PlatformEngineer;
        frame simulinkIntegrationConcern;
        frame hardwareFailureConcern;
        frame torqueArbitrationConcern;
    }

    // =========================================================================
    // VP-05: Ontology & Formal Semantic Reasoning (OBJ-PRJ-05)
    // =========================================================================
    viewpoint <'VP-05'> vp05_ontologyReasoning {
        doc
        /* Non-visual, machine-evaluated reasoning viewpoint (`VP-05`) framing static constraints and ontology graphs checked directly by a SysML v2 Reasoner without SysIDE diagrams: 
         * MCU schedulability, L3 Q&A cycle, analytical FDTI/FRTI budgets, 4 CCF + 2 FFI independence checks, and 
         * 100% `#MitigatesFault` coverage (`VER-ARCH01`/`02`). Satisfies `OBJ-PRJ-05` (`AC-05`).
         */
        subject platform :> technicalEgasPlatform;
        stakeholder auditor : FormalAuditEngineer;
        stakeholder assessor : SafetyAssessor;
        stakeholder regulator : SafetyRegulator;
        stakeholder architect : PlatformEngineer;
        frame formalReasoningAuditConcern;
        frame functionalSafetyConcern;
        frame hardwareFailureConcern;
    }

    // =========================================================================
    // VP-06: Domain-Separated Semantic Libraries & Common Facade (OBJ-PRJ-03)
    // =========================================================================
    viewpoint <'VP-06'> vp06_semanticLibraryArchitecture {
        doc
        /* Non-visual dependency-governance viewpoint (`VP-06`) enforcing strict unidirectional layering 
         * `Library (5 core vendor-neutral semantic libraries + 1 standalone MathWorksSemanticLibrary) -> 00_Common (Foundation Facade, Catalog, Signals, Faults) -> 01_~07_` via automated package-import audits rather than visual diagrams. 
         * Satisfies `OBJ-PRJ-03` (`AC-03`).
         */
        subject egasSystem :> egasContext.egas;
        stakeholder systemsArchitect : SystemsArchitect;
        stakeholder auditor : FormalAuditEngineer;
        frame libraryDecouplingConcern;
    }
} // package EgasArch_Viewpoints

