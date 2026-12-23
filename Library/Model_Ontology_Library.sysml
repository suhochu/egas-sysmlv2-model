library package ModelOntologyLibrary {
    doc
    /* Purpose: Domain-independent model-semantics ontology library providing strongly-typed metadata for abstraction boundaries, downstream tool bindings, and modeling assumptions.
     * Usage: Import this library into a common foundation package (e.g., `public import ModelOntologyLibrary::*;`) or directly into model packages. Annotate packages and key definitions with `@AbstractionScope`, `@ToolingBinding`, and `@ModelingAssumption` so both human reviewers and automated reasoners can inspect model boundaries without parsing free-text prose.
     */
    public import AbstractionAndScope::*;
    public import ToolingIntegration::*;
    public import ModelingAssumptions::*;

    // =========================================================================
    // 1. Abstraction Level & Scope Exclusion Metadata
    // =========================================================================
    package AbstractionAndScope {
        doc
        /* Purpose: Closed-world fidelity and domain-exclusion ontology that distinguishes what is formally modeled from what is intentionally abstracted away.
         * Usage: Apply `@AbstractionScope` at the top of any model package using `FidelityLevel` and `ExclusionDomainKind` literals.
         */

        enum def FidelityLevel {
            doc
            /* Purpose: Classifies the modeling precision and execution fidelity tier of a package or model element.
             * Usage: Assign to `@AbstractionScope { fidelity = FidelityLevel::<value>; }` on packages or major definitions.
             */
            enum conceptual; // High-level intent, objectives, concerns, stakeholders, or governance viewpoints without discrete execution semantics.
            enum logicalDiscrete; // Discrete signals, interfaces, functions, or logical component architectures without physical timing or continuous dynamics.
            enum quantitativeAnalytical; // Closed-form numeric budgets, timing equations, or static verification formulas evaluated analytically.
            enum executableBehavioral; // Stateful behavior, guarded transitions, or event-ordered operational scenarios executable in simulation tools.
            enum physicalHardware; // Concrete hardware topology, processing nodes, physical buses, power rails, and periodic real-time tasks.
        }

        enum def ExclusionDomainKind {
            doc
            /* Purpose: Enumerates engineering domains explicitly excluded from a model element's scope to prevent false completeness assumptions during reviews or audits.
             * Usage: List one or more values in `@AbstractionScope { excludedDomains = (...); }` whenever a domain is intentionally out of scope.
             */
            enum continuousPlantPhysics; // Continuous-time physical dynamics (e.g., mechanical, thermal, fluid, or vehicle kinematics).
            enum electricalCircuitLevel; // Analog/digital circuit schematics, PCB routing, pin impedances, and EMC/ESD electrical transients.
            enum softwareCodeLevel; // Source-code implementation details, compiler behavior, RTOS/middleware configuration, and low-level memory layout.
            enum quantitativeFitPmhf; // Quantitative hardware failure-rate (FIT) calculations, architectural metrics, and probabilistic random hardware failure analysis.
            enum dualPointLatentFaults; // Multi-point or long-term latent fault combinations beyond single-point fault analysis scope.
            enum sotifIso21448; // ISO 21448 Safety of the Intended Functionality (performance limitations, perception misuse, or triggering conditions).
            enum cybersecurityIso21434; // ISO/SAE 21434 cybersecurity threats, attack paths, and cryptographic controls.
            enum manufacturingService; // Production-line calibration, end-of-line testing, field servicing, maintenance, and decommissioning procedures.
        }

        metadata def AbstractionScope {
            doc
            /* Purpose: Declares an element's abstraction fidelity and explicitly excluded engineering domains for machine-checked scope audits.
             * Usage: Attach inside a package or major definition, e.g.:
             *   `@AbstractionScope { fidelity = FidelityLevel::logicalDiscrete; excludedDomains = (ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel); }`
             */
            attribute fidelity : FidelityLevel;
            attribute excludedDomains : ExclusionDomainKind [0..*];
        }
    } // package AbstractionAndScope

    // =========================================================================
    // 2. Downstream Tooling & Pipeline Binding Metadata
    // =========================================================================
    package ToolingIntegration {
        doc
        /* Purpose: Typed downstream tool-target and artifact-role metadata driving automated authoring, simulation, and formal-reasoning tool pipelines.
         * Usage: Attach `@ToolingBinding` to packages or elements so export scripts and compliance views know which external tools consume them and in what role.
         */

        enum def ToolTargetKind {
            doc
            /* Purpose: Identifies the downstream engineering, simulation, or verification tool that consumes the annotated SysML v2 element.
             * Usage: Provide one or more targets in `@ToolingBinding { targets = (...); }`.
             */
            enum SysIDE; // OMG SysML v2 authoring, syntax/semantic validation, and AST inspection environment.
            enum SystemComposer; // Structural architecture modeling tool for component hierarchies, port/bus interfaces, and allocations.
            enum SimulinkPlant; // Continuous/discrete dynamic plant and control-loop simulation environment.
            enum StateflowChart; // State-chart environment executing modal state machines and guarded transition logic.
            enum SimulinkTest; // Automated test-harness environment executing scenario-based and fault-injection test cases (MIL/SIL).
            enum RequirementsToolbox; // Requirements authoring, .slreqx/.slmx traceability linking, and RTM coverage reporting environment.
            enum FormalReasoner; // Automated static reasoner or compliance auditor evaluating constraints, independence rules, and traceability invariants.
        }

        enum def ToolArtifactRole {
            doc
            /* Purpose: Specifies the semantic role of the annotated package or element when exported to or queried by downstream tools.
             * Usage: Assign a single role in `@ToolingBinding { role = ToolArtifactRole::<value>; }`.
             */
            enum architectureStructure; // Structural hierarchy of system context, functions, logical components, or physical hardware nodes.
            enum requirementSpecification; // Objectives, stakeholder needs, concerns, safety goals, or technical/system requirements.
            enum interfaceBus; // Shared signal payloads, port definitions, and bus/interface dictionaries.
            enum stateMachine; // System-level or component-level behavioral state machines and guarded transitions.
            enum periodicTask; // Real-time schedulers and periodic software/hardware task definitions with period, WCET, and priority.
            enum parameterCatalog; // Single-source-of-truth numeric constants, thresholds, and timing budgets.
            enum faultInjectionScenario; // Operational use cases or fault-injection timelines for scenario/test execution.
            enum staticInvariant; // Formal verification/validation cases, timing inequalities, or architectural compliance checks.
            enum auditView; // Architecture governance viewpoints, views, and review/traceability matrices.
        }

        metadata def ToolingBinding {
            doc
            /* Purpose: Binds a package or element to its target engineering tools and downstream export/audit role.
             * Usage: Attach inside a package alongside `@AbstractionScope`, e.g.:
             *   `@ToolingBinding { targets = (ToolTargetKind::SysIDE, ToolTargetKind::StateflowChart); role = ToolArtifactRole::stateMachine; }`
             */
            attribute targets : ToolTargetKind [1..*];
            attribute role : ToolArtifactRole;
        }
    } // package ToolingIntegration

    // =========================================================================
    // 3. Modeling Assumption Classification Metadata
    // =========================================================================
    package ModelingAssumptions {
        doc
        /* Purpose: Typed classification of architectural and engineering modeling assumptions that require visibility or external test/HIL validation.
         * Usage: Attach `@ModelingAssumption` to packages or elements whose validity relies on unmodeled physical, timing, or environmental assumptions.
         */
        private import ScalarValues::*;

        enum def AssumptionImpactKind {
            doc
            /* Purpose: Classifies the primary engineering dimension impacted if the underlying modeling assumption is violated.
             * Usage: Assign to `@ModelingAssumption { impact = AssumptionImpactKind::<value>; }`.
             */
            enum safetyCritical; // Violation could directly invalidate a safety goal, safe-state transition, or fault-containment claim.
            enum timingBudget; // Violation could break detection/reaction latency budgets or real-time task schedulability margins.
            enum independenceFfi; // Violation could compromise Freedom From Interference (FFI) or common-cause independence claims.
            enum simulationBoundary; // Assumption governs stimulus/plant approximations at the simulation boundary (affects MIL/SIL fidelity).
            enum nominalPerformance; // Violation impacts nominal quality, accuracy, or user experience without directly breaching safety.
        }

        metadata def ModelingAssumption {
            doc
            /* Purpose: Marks packages or elements relying on key engineering assumptions and flags whether external test/HIL validation is mandatory.
             * Usage: Attach inside packages containing timing budgets, state machines, hardware delays, or V&V assumptions, e.g.:
             *   `@ModelingAssumption { impact = AssumptionImpactKind::timingBudget; requiresExternalValidation = true; }`
             */
            attribute impact : AssumptionImpactKind;
            attribute requiresExternalValidation : Boolean;
        }
    } // package ModelingAssumptions
} // library package ModelOntologyLibrary
