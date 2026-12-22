library package FunctionalSafetySemanticLibrary {
    doc
    /* Purpose: Domain-independent ISO 26262 Functional Safety SysML v2 Semantic Library covering risk classifications, HARA/Safety Goals, Safety Requirements (FSR/TSR/SSR/HSR), Causal Fault Ontology, Timing Constraints, Safety Mechanisms, and Dependent Failure Analysis (CCF/FFI).
     * Usage: Import this library into any automotive safety architecture model (`public import FunctionalSafetySemanticLibrary::*;`). Use its enums, stereotypes (`#hara`, `#sg`, `#fsr`, `#tsr`, `#ssr`, `#hsr`, `#safeUC`), fault-graph connections, timing constraints, and DFA/FFI constructs without coupling the library to any specific vehicle item or monitoring concept.
     */
    public import Types::*;
    public import HARA::*;
    public import SafetyRequirements::*;
    public import FaultOntology::*;
    public import TimingAndTemplates::*;
    public import ArchitectureAndAnalysis::*;
    private import Metaobjects::SemanticMetadata;

    // =========================================================================
    // 1. Types: ISO 26262 Core Classifications & Abstract Safe State
    // =========================================================================
    package Types {
        doc
        /* Purpose: Core ISO 26262 enumerations (ASIL, HARA S/E/C, fault/mechanism/reaction taxonomies) and the abstract `SafeState` base type.
         * Usage: Reference these strongly-typed enums across HARA, safety requirements, fault catalogs, and `@SafetyMechanism` metadata instead of fragile string literals.
         */

        enum def AsilLevel {
            doc
            /* Purpose: ISO 26262-3 Automotive Safety Integrity Level classifying risk rigor from non-safety Quality Management (`QM`) to highest integrity (`D`).
             * Usage: Bind `:>> asil = AsilLevel::<value>;` on `HazardousEvent`, `SafetyGoal`, `FSR`/`TSR`/`SSR`/`HSR`, and `AsilAllocatedComponent`.
             */
            enum QM; // Quality Management: no ISO 26262 safety requirement beyond standard quality processes.
            enum A; // ASIL A: lowest automotive safety integrity level.
            enum B; // ASIL B: moderate automotive safety integrity level.
            enum C; // ASIL C: high automotive safety integrity level requiring stronger redundancy and verification.
            enum D; // ASIL D: highest automotive safety integrity level for life-threatening, uncontrollable hazards.
        }

        enum def SeverityClass {
            doc
            /* Purpose: ISO 26262-3 HARA Severity class estimating potential physical injury to vehicle occupants or road users.
             * Usage: Assign to `SecRating::severity` inside `#hara` `HazardousEvent` entries.
             */
            enum S0; // No injuries.
            enum S1; // Light and moderate injuries.
            enum S2; // Severe and life-threatening injuries (survival probable).
            enum S3; // Life-threatening injuries (survival uncertain) or fatal injuries.
        }

        enum def ExposureClass {
            doc
            /* Purpose: ISO 26262-3 HARA Probability of Exposure class estimating how often the operational situation occurs.
             * Usage: Assign to `SecRating::exposure` inside `#hara` `HazardousEvent` entries.
             */
            enum E0; // Incredible (extremely unlikely to ever occur in normal driving).
            enum E1; // Very low probability (occurs less often than once a year for most drivers).
            enum E2; // Low probability (occurs a few times a year).
            enum E3; // Medium probability (occurs once a month or more often).
            enum E4; // High probability (occurs during almost every drive, >10% of operating time).
        }

        enum def ControllabilityClass {
            doc
            /* Purpose: ISO 26262-3 HARA Controllability class estimating the driver's or road user's ability to avoid harm once the hazard occurs.
             * Usage: Assign to `SecRating::controllability` inside `#hara` `HazardousEvent` entries.
             */
            enum C0; // Controllable in general (driver can easily avoid harm).
            enum C1; // Simply controllable (>99% of average drivers can avoid harm).
            enum C2; // Normally controllable (>90% of average drivers can avoid harm).
            enum C3; // Difficult to control or uncontrollable (<90% of average drivers can avoid harm).
        }

        enum def SafetyRequirementLevel {
            doc
            /* Purpose: Identifies the ISO 26262 V-Model abstraction tier of a safety requirement.
             * Usage: Use in requirement classification, audit queries, or traceability reports spanning Part 3 through Part 6.
             */
            enum FSR; // Functional Safety Requirement (ISO 26262-3): architecture-level safety measure derived from a Safety Goal.
            enum TSR; // Technical Safety Requirement (ISO 26262-4): system-level verifiable technical/timing specification refining FSRs.
            enum SSR; // Software Safety Requirement (ISO 26262-6): software-level requirement refining TSRs for SW design/test.
            enum HSR; // Hardware Safety Requirement (ISO 26262-5): hardware-level requirement refining TSRs for HW design/metrics.
        }

        enum def AsilOrigin {
            doc
            /* Purpose: Records whether an element's ASIL was directly inherited from its parent requirement/component or reduced via ISO 26262-9 ASIL decomposition.
             * Usage: Bind `:>> asilOrigin = AsilOrigin::<value>;` on safety requirements and `AsilAllocatedComponent`s (defaults to `inherited`).
             */
            enum inherited; // ASIL inherited unchanged from the parent Safety Goal, FSR, or architectural allocation.
            enum decomposed; // ASIL tailored/reduced across sufficiently independent redundant elements per ISO 26262-9 Clause 5.
        }

        enum def FaultClass {
            doc
            /* Purpose: ISO 26262-5 fault classification determining how a defect contributes to Safety Goal violation.
             * Usage: Assign to `SafetyFault::faultClass` when cataloging root faults in a fault model.
             */
            enum singlePoint; // Uncovered fault that directly violates a Safety Goal on its own (no safety mechanism prevents it).
            enum residual; // Portion of a hardware/system fault not covered by a safety mechanism that can directly violate a Safety Goal.
            enum dualPointDetected; // Fault that violates a Safety Goal only in combination with a second fault, and is detected by a safety mechanism.
            enum dualPointLatent; // Undetected fault that remains hidden until a second independent fault causes a Safety Goal violation.
            enum safe; // Fault that cannot significantly contribute to a Safety Goal violation either alone or in combination.
        }

        enum def DefectState {
            doc
            /* Purpose: Generic two-state fault confirmation status during diagnostic debouncing.
             * Usage: Use in domain-independent fault-detection status signals or diagnostic attributes.
             */
            enum assumed; // Initial fault indication detected; debounce confirmation window is still in progress.
            enum confirmed; // Fault has persisted past the debounce threshold and is officially confirmed for reaction.
        }

        enum def MechanismKind {
            doc
            /* Purpose: Domain-independent ISO 26262 safety mechanism functional category.
             * Usage: Assign to `@SafetyMechanism { kind = MechanismKind::<value>; }` on every active safety mechanism element.
             */
            enum plausibility; // Cross-checks redundant signals or physical models against expected bounds.
            enum monitor; // Continuously supervises functional behavior or timing against safe envelopes.
            enum watchdog; // Independent time/sequence supervisor verifying controller liveness and program flow.
            enum redundancy; // Structural duplication of sensing, computation, or actuation channels to tolerate faults.
            enum hardwareShutOff; // Dedicated hardware-enforced de-energization or cut-off path independent of main software.
            enum selfTest; // Startup or cyclic diagnostic test verifying latent-fault coverage of memories, converters, or shutoff paths.
        }

        enum def ReactionKind {
            doc
            /* Purpose: Domain-independent fault-reaction category describing how a system transitions to or maintains a safe state.
             * Usage: Use in safety-reaction specifications, safe-state mappings, or fault-handling analyses.
             */
            enum degradedOperation; // Continues reduced-capability operation within safe bounds without entering emergency limp-home.
            enum limpHome; // Restricts actuation or propulsion power to a controllable low level so the operator can safely exit danger.
            enum safeShutOff; // De-energizes actuators or removes motive energy completely to reach a fail-silent safe state.
            enum softwareReset; // Restarts affected software partitions or controllers via software command to clear transient faults.
            enum hardwareReset; // Triggers an external hardware reset pulse (e.g., from a watchdog) to recover a hung controller.
        }

        enum def SmScopeKind {
            doc
            /* Purpose: Identifies which segment of the Fault -> Detection -> Reaction -> SafeState chain a safety mechanism element implements.
             * Usage: Assign to `@SafetyMechanism { scope = SmScopeKind::<value>; }` so audits can distinguish detectors, reactors, and full chains.
             */
            enum detection; // Element senses, compares, debounces, or confirms a fault (FDTI contributor).
            enum reaction; // Element executes power limiting, cut-off, or hardware shut-off (FRTI contributor).
            enum endToEnd; // Composite logical or deployed safety mechanism chain spanning both detection and reaction (full FTTI).
        }

        enum def SmElementKind {
            doc
            /* Purpose: Specifies the SysML v2 / architectural realization kind of an annotated safety mechanism element.
             * Usage: Assign to `@SafetyMechanism { elementKind = SmElementKind::<value>; }` to enable uniform cross-layer filtering in safety catalog views.
             */
            enum hwElement; // Physical hardware component (e.g., watchdog IC, hardware power stage, redundant sensor).
            enum swTask; // Periodic real-time software or hardware execution task.
            enum physicalPort; // Safety-relevant physical hardware port or pin interface.
            enum physicalChannel; // Physical bus or dedicated wire carrying safety-critical signals.
            enum logicalChain; // Platform-independent end-to-end `LogicalSafetyMechanism` chain in the logical layer.
            enum deploymentChain; // Concrete deployed physical safety mechanism chain in the technical layer.
        }

        enum def SmAbstractionLevel {
            doc
            /* Purpose: Indicates the architectural abstraction tier at which a safety mechanism element is defined.
             * Usage: Assign to `@SafetyMechanism { abstractionLevel = SmAbstractionLevel::<value>; }` to slice logical vs. physical mechanisms.
             */
            enum logical; // Platform-independent logical architecture mechanism.
            enum physical; // Concrete physical hardware element, port, channel, or scheduled task.
            enum deployment; // End-to-end physical deployment chain binding logical mechanisms onto hardware and tasks.
        }

        abstract state def SafeState {
            doc
            /* Purpose: ISO 26262-1 abstract Safe State base definition representing an operating mode without an unreasonable level of risk.
             * Usage: Specialize into concrete project safe states in your system context or behavior package so Safety Goals, FSRs, TSRs, and Safety Mechanisms reference strongly-typed states.
             */
        }
    } // package Types

    // =========================================================================
    // 2. HARA: Hazard Analysis, Risk Assessment & Safety Goals (Part 3 Clause 6)
    // =========================================================================
    package HARA {
        doc
        /* Purpose: ISO 26262-3 Clause 6 HARA (`SecRating`, `HazardousEvent`) and top-level `SafetyGoal` definitions with `#hara` and `#sg` stereotypes.
         * Usage: Instantiate in your hazard/safety-goal package to formalize risk ratings, explicitly excluded QM hazards, and authoritative Safety Goal roots.
         */
        private import SysML::*;
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Types::*;

        attribute def SecRating {
            doc
            /* Purpose: ISO 26262-3 HARA Severity / Exposure / Controllability risk tuple determining ASIL.
             * Usage: Bind inside a `#hara` `HazardousEvent` usage's `rating` attribute whenever the hazard is safety-relevant (ASIL A–D).
             */
            attribute severity : SeverityClass;
            attribute exposure : ExposureClass;
            attribute controllability : ControllabilityClass;
        }

        item def HazardousEvent {
            doc
            /* Purpose: First-class ISO 26262-3 HARA entry binding a `hazard` description, resulting `asil`, optional `SecRating`, and optional `exclusionReason` (for QM hazards).
             * Usage: Instantiate via `#hara item ...` to capture both active safety hazards and explicitly excluded QM scenarios for audit completeness.
             */
            attribute hazard : String [1];
            attribute asil : AsilLevel [1];
            attribute rating : SecRating [0..1];
            attribute exclusionReason : String [0..1];
        }

        requirement def SafetyGoal {
            doc
            /* Purpose: Top-level ISO 26262-3 Safety Goal requirement carrying `safetyGoalId`, `ftti`, `asil`, source `hazardousEvent`, and valid `safeState`s.
             * Usage: Instantiate via `#sg requirement <'SG-01'> ...` as the authoritative root for all derived FSRs, FTTI timing budgets, and validation cases.
             */
            attribute safetyGoalId : String [1];
            attribute ftti : DurationValue;
            attribute asil : AsilLevel;
            item hazardousEvent : HazardousEvent [1];
            ref state safeState : SafeState [1..*];
        }

        // Abstract usages & SemanticMetadata stereotypes (#hara, #sg)
        abstract item hazardousEvent : HazardousEvent [*];
        abstract requirement safetyGoal : SafetyGoal [*];

        metadata def <hara> HazardousEventMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#hara` typing an `ItemUsage` as a `HazardousEvent`.
             * Usage: Prefix HARA entries as `#hara item <'HARA-01'> myHazard { ... }`.
             */
            :> annotatedElement : SysML::ItemUsage;
            :>> baseType = hazardousEvent meta SysML::Usage;
        }

        metadata def <sg> SafetyGoalMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#sg` typing a `RequirementUsage` as a `SafetyGoal`.
             * Usage: Prefix Safety Goal usages as `#sg requirement <'SG-01'> mySafetyGoal { ... }`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = safetyGoal meta SysML::Usage;
        }
    } // package HARA

    // =========================================================================
    // 3. SafetyRequirements: FSC (FSR, Part 3 Cl.7) & TSC (TSR, Part 4)
    // =========================================================================
    package SafetyRequirements {
        doc
        /* Purpose: ISO 26262 V-Model safety requirement hierarchy (`FSR`, `TSR`, `SSR`, `HSR`) and semantic stereotypes (`#fsr`, `#tsr`, `#ssr`, `#hsr`) enforcing typed upward traceability.
         * Usage: Apply `#fsr` for Functional Safety Concepts, `#tsr` for Technical Safety Concepts, and `#ssr`/`#hsr` for downstream software and hardware safety refinement.
         */
        private import SysML::*;
        private import ISQ::DurationValue;
        private import Types::*;
        private import HARA::SafetyGoal;

        requirement def FunctionalSafetyRequirement {
            doc
            /* Purpose: ISO 26262-3 Functional Safety Requirement (FSR) derived from a `SafetyGoal`, carrying `asil`, `asilOrigin`, optional `ftti`, and target `safeState`s.
             * Usage: Instantiate via `#fsr` and bind `:>> safetyGoal = <yourSafetyGoal>;` to allocate safety responsibilities to preliminary system elements.
             */
            ref requirement safetyGoal : SafetyGoal [1];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        requirement def TechnicalSafetyRequirement {
            doc
            /* Purpose: ISO 26262-4 Technical Safety Requirement (TSR) refining one or more FSRs into verifiable system or subsystem technical, timing, or interface constraints.
             * Usage: Instantiate via `#tsr` and bind `:>> functionalSafetyRequirement = ...;` to bridge the Functional Safety Concept to architecture design and verification.
             */
            ref requirement functionalSafetyRequirement : FunctionalSafetyRequirement [1..*];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        requirement def SoftwareSafetyRequirement {
            doc
            /* Purpose: ISO 26262-6 Software Safety Requirement (SSR) refining one or more TSRs for software architecture and unit/integration verification.
             * Usage: Instantiate via `#ssr` in downstream software safety packages, binding `:>> technicalSafetyRequirement = ...;`.
             */
            ref requirement technicalSafetyRequirement : TechnicalSafetyRequirement [1..*];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        requirement def HardwareSafetyRequirement {
            doc
            /* Purpose: ISO 26262-5 Hardware Safety Requirement (HSR) refining one or more TSRs for hardware architectural and metric verification.
             * Usage: Instantiate via `#hsr` in downstream hardware safety packages, binding `:>> technicalSafetyRequirement = ...;`.
             */
            ref requirement technicalSafetyRequirement : TechnicalSafetyRequirement [1..*];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        // Abstract usages & SemanticMetadata stereotypes (#fsr, #tsr, #ssr, #hsr)
        abstract requirement functionalSafetyRequirement : FunctionalSafetyRequirement [*];
        abstract requirement technicalSafetyRequirement : TechnicalSafetyRequirement [*];
        abstract requirement softwareSafetyRequirement : SoftwareSafetyRequirement [*];
        abstract requirement hardwareSafetyRequirement : HardwareSafetyRequirement [*];

        metadata def <fsr> FunctionalSafetyRequirementMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#fsr` typing a `RequirementUsage` as a `FunctionalSafetyRequirement`.
             * Usage: Prefix FSR usages as `#fsr requirement <'FSR-01'> myFsr { ... }`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = functionalSafetyRequirement meta SysML::Usage;
        }

        metadata def <tsr> TechnicalSafetyRequirementMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#tsr` typing a `RequirementUsage` as a `TechnicalSafetyRequirement`.
             * Usage: Prefix TSR usages as `#tsr requirement <'TSR-01'> myTsr { ... }`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = technicalSafetyRequirement meta SysML::Usage;
        }

        metadata def <ssr> SoftwareSafetyRequirementMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#ssr` typing a `RequirementUsage` as a `SoftwareSafetyRequirement`.
             * Usage: Prefix software safety requirements as `#ssr requirement <'SSR-01'> mySsr { ... }`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = softwareSafetyRequirement meta SysML::Usage;
        }

        metadata def <hsr> HardwareSafetyRequirementMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#hsr` typing a `RequirementUsage` as a `HardwareSafetyRequirement`.
             * Usage: Prefix hardware safety requirements as `#hsr requirement <'HSR-01'> myHsr { ... }`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = hardwareSafetyRequirement meta SysML::Usage;
        }
    } // package SafetyRequirements

    // =========================================================================
    // 4. FaultOntology: ISO 26262-1 Causal Chain (Decoupled Nodes & Connections)
    // =========================================================================
    package FaultOntology {
        doc
        /* Purpose: ISO 26262-1 first-class causal fault ontology decoupling fault/error/failure nodes from directed propagation connections (`FaultManifestation`, `ErrorPropagation`, `FailureViolation`) and `#MitigatesFault`.
         * Usage: Instantiate fault, error, and failure nodes in a shared fault catalog, wire causal propagation edges for FMEA/FTA, connect boundary failures to Safety Goals via `FailureViolation`, and tag safety-mechanism coverage dependencies with `#MitigatesFault`.
         */
        private import SysML::*;
        private import ScalarValues::*;
        private import Types::*;
        private import HARA::SafetyGoal;

        // Independent Causal Occurrence Definitions (zero mutual references)
        occurrence def SafetyFault {
            doc
            /* Purpose: Root physical or logical defect modeled as an independent occurrence (`faultMode`, `faultClass`, `isPermanent`, `causeDescription`).
             * Usage: Instantiate in your fault catalog as the leaf source of FMEA/FTA propagation chains and the target of `#MitigatesFault` coverage checks and fault-injection scenarios.
             */
            attribute faultMode : String;
            attribute faultClass : FaultClass;
            attribute isPermanent : Boolean;
            attribute causeDescription : String;
        }

        occurrence def SafetyError {
            doc
            /* Purpose: Internal abnormal condition (`errorState`) activated inside a system element by one or more `SafetyFault`s.
             * Usage: Instantiate in your fault catalog and connect from `SafetyFault` via `FaultManifestation`.
             */
            attribute errorState : String;
        }

        occurrence def SafetyFailure {
            doc
            /* Purpose: System or element boundary failure mode (`failureMode`) resulting from propagated internal `SafetyError`s.
             * Usage: Instantiate in your fault catalog, connect from `SafetyError` via `ErrorPropagation`, and link to a `SafetyGoal` via `FailureViolation`.
             */
            attribute failureMode : String;
        }

        // Decoupled Causal Propagation Connections (supports both FMEA and FTA)
        connection def FaultManifestation {
            doc
            /* Purpose: Directed causal edge from a root `SafetyFault` to the internal `SafetyError` it activates (supports N:M FMEA/FTA graphs).
             * Usage: Instantiate as `connection : FaultManifestation connect myFault to myError;`.
             */
            end fault : SafetyFault;
            end error : SafetyError;
        }

        connection def ErrorPropagation {
            doc
            /* Purpose: Directed causal edge from an internal `SafetyError` to the boundary `SafetyFailure` it causes.
             * Usage: Instantiate as `connection : ErrorPropagation connect myError to myFailure;`.
             */
            end error : SafetyError;
            end failure : SafetyFailure;
        }

        connection def FailureViolation {
            doc
            /* Purpose: Directed causal edge from a boundary `SafetyFailure` to the `SafetyGoal` it would violate if unmitigated.
             * Usage: Instantiate in the Safety Goal package (to keep dependencies unidirectional from requirements to the fault catalog) as `connection : FailureViolation connect myFailure to mySafetyGoal;`.
             */
            end failure : SafetyFailure;
            end violatedGoal : SafetyGoal;
        }

        metadata def MitigatesFault {
            doc
            /* Purpose: Dependency stereotype (`#MitigatesFault dependency`) linking a logical or physical Safety Mechanism to the `SafetyFault`(s) it detects or mitigates.
             * Usage: Prefix coverage links as `#MitigatesFault dependency mySmMitigates from mySafetyMechanism to myFault;` for automated fault-coverage auditing.
             */
            :> annotatedElement : SysML::Dependency;
        }
    } // package FaultOntology

    // =========================================================================
    // 5. TimingAndTemplates: ISO 26262-1 Timing Constraints & Reusable Templates
    // =========================================================================
    package TimingAndTemplates {
        doc
        /* Purpose: Reusable ISO 26262-1 timing constraint definitions (`FdtiConstraint`, `FrtiConstraint`, `FttiConstraint`), `#safeUC` use-case template, and `FttiSafetyReactionRequirementTemplate`.
         * Usage: Instantiate timing constraints inside `#safeUC` use-case objectives and type FTTI-bound TSRs with `FttiSafetyReactionRequirementTemplate`.
         */
        private import SysML::*;
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Types::*;
        private import SafetyRequirements::TechnicalSafetyRequirement;

        constraint def FdtiConstraint {
            doc
            /* Purpose: Formal Fault Detection Time Interval (FDTI) inequality (`measuredFdti <= maxFdti`) verifying fault onset-to-confirmation latency.
             * Usage: Instantiate inside safety scenario objectives as `require constraint : FdtiConstraint { in :>> measuredFdti = ...; in :>> maxFdti = fdtiBudget; }`.
             */
            in measuredFdti : DurationValue;
            in maxFdti : DurationValue;
            measuredFdti <= maxFdti
        }

        constraint def FrtiConstraint {
            doc
            /* Purpose: Formal Fault Reaction Time Interval (FRTI) inequality (`measuredFrti <= maxFrti`) verifying fault confirmation-to-safe-state latency.
             * Usage: Instantiate inside safe-state transition scenarios as `require constraint : FrtiConstraint { in :>> measuredFrti = ...; in :>> maxFrti = frtiBudget; }`.
             */
            in measuredFrti : DurationValue;
            in maxFrti : DurationValue;
            measuredFrti <= maxFrti
        }

        constraint def FttiConstraint {
            doc
            /* Purpose: Formal Fault Tolerant Time Interval (FTTI) inequality (`measuredFdti + measuredFrti <= maxFtti`, ISO 26262-1) ensuring combined detection and reaction stays within FTTI.
             * Usage: Instantiate inside `#safeUC` objectives binding `measuredFdti`, `measuredFrti`, and `maxFtti = ftti`.
             */
            in measuredFdti : DurationValue;
            in measuredFrti : DurationValue;
            in maxFtti : DurationValue;
            measuredFdti + measuredFrti <= maxFtti
        }

        abstract use case def SafetyUseCaseDef {
            doc
            /* Purpose: Abstract base template for safety-critical operational use cases carrying `ftti`, `fdtiBudget`, and `frtiBudget` timing budgets.
             * Usage: Apply via `#safeUC` on fault-handling scenarios and bind `ftti`, `fdtiBudget`, and `frtiBudget` from your project's safety parameter catalog.
             */
            attribute ftti : DurationValue;
            attribute fdtiBudget : DurationValue [0..1];
            attribute frtiBudget : DurationValue [0..1];
        }

        abstract use case safetyUseCaseUsage : SafetyUseCaseDef [*];
        metadata def <safeUC> SafetyUseCaseMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#safeUC` typing a `UseCaseUsage` as a `SafetyUseCaseDef`.
             * Usage: Prefix safety-critical use cases as `#safeUC use case <UC_Safe> mySafetyScenario { ... }`.
             */
            :> annotatedElement : SysML::UseCaseUsage;
            :>> baseType = safetyUseCaseUsage meta SysML::Usage;
        }

        requirement def FttiSafetyReactionRequirementTemplate :> TechnicalSafetyRequirement {
            doc
            /* Purpose: Reusable ISO 26262 FTTI TSR template enforcing that whenever `faultPresent` holds, `faultDetected`, `safeStateEntered`, and `measuredFdti + measuredFrti <= ftti` must be satisfied.
             * Usage: Type FTTI-governed TSR usages with `: FttiSafetyReactionRequirementTemplate` (compatible with `#tsr`) and bind `:>> ftti` plus the fault and latency attributes.
             */
            attribute :>> ftti [1];
            attribute faultPresent : Boolean;
            attribute faultDetected : Boolean;
            attribute safeStateEntered : Boolean;
            attribute measuredFdti : DurationValue;
            attribute measuredFrti : DurationValue;

            assume constraint {
                faultPresent
            }
            require constraint {
                faultDetected and safeStateEntered and measuredFdti + measuredFrti <= ftti
            }
        }
    } // package TimingAndTemplates

    // =========================================================================
    // 6. ArchitectureAndAnalysis: Safety Mechanisms, Deployment Flow & DFA (CCF/FFI)
    // =========================================================================
    package ArchitectureAndAnalysis {
        doc
        /* Purpose: Architectural safety constructs including `@SafetyMechanism` metadata, `AsilAllocatedComponent`, `LogicalSafetyMechanism`, and ISO 26262-9 Dependent Failure Analysis elements (`<CCF>`, `<FFI>`).
         * Usage: Specialize `AsilAllocatedComponent` for safety-relevant components, instantiate `LogicalSafetyMechanism`, `<CCF>`, and `<FFI>` in logical architecture models, satisfy `<FFI>` in technical deployment, and verify them in formal V&V cases.
         */
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Parts::Part;
        private import Ports::Port;
        private import Actions::Action;
        private import Connections::Connection;
        private import Types::*;
        private import FaultOntology::SafetyFault;

        metadata def SafetyMechanism {
            doc
            /* Purpose: Domain-independent ISO 26262 Safety Mechanism metadata annotating active detection, reaction, or end-to-end elements across heterogeneous SysML v2 kinds.
             * Usage: Apply directly or specialize for a domain/project, attaching to active hardware, tasks, ports, channels, and chains while excluding passive host nodes.
             */
            attribute smId : String;
            attribute kind : MechanismKind;
            attribute scope : SmScopeKind;
            attribute elementKind : SmElementKind;
            attribute abstractionLevel : SmAbstractionLevel;
            attribute targetFaultModes : String [1..*];
        }

        abstract part def AsilAllocatedComponent {
            doc
            /* Purpose: Abstract base definition for any logical or physical component carrying an ISO 26262 `asil` allocation and `asilOrigin`.
             * Usage: Specialize on all safety-relevant logical and physical components so only ASIL-typed components participate in `LogicalSafetyMechanism`, `<CCF>`, and `<FFI>` references.
             */
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin default AsilOrigin::inherited;
        }

        occurrence def LogicalSafetyMechanism {
            doc
            /* Purpose: End-to-end logical Safety Mechanism chain linking `detectionComponents`, `reactionComponents`, interconnecting `channels`, `targetSafeState`, and timing budgets (`fdtiBudget`, `frtiBudget`, `fttiLimit`).
             * Usage: Instantiate in logical architecture models to represent coherent cross-component safety chains and connect each chain to its mitigated faults via `#MitigatesFault`.
             */
            attribute lsmId : String;
            ref part detectionComponents : AsilAllocatedComponent [1..*];
            ref part reactionComponents : AsilAllocatedComponent [1..*];
            ref channels : Connection [1..*];
            ref state targetSafeState : SafeState [1..*];
            attribute fdtiBudget : DurationValue [0..1];
            attribute frtiBudget : DurationValue [0..1];
            attribute fttiLimit : DurationValue;
        }

        occurrence def <CCF> CommonCauseFailure {
            doc
            /* Purpose: ISO 26262-9 Dependent Failure Analysis (DFA) Common-Cause Failure occurrence binding failure `mode`, `effect`, `affectedComponents`, and `detectedByComponents`.
             * Usage: Instantiate in logical or technical architecture models to represent shared-resource failure vulnerabilities as strongly-typed elements verifiable by formal DFA analyses.
             */
            attribute mode : String;
            attribute effect : String;
            ref part affectedComponents : AsilAllocatedComponent [1..*];
            ref part detectedByComponents : AsilAllocatedComponent [0..*];
        }

        requirement def <FFI> FreedomFromInterference {
            doc
            /* Purpose: ISO 26262-9 Freedom-From-Interference (FFI) and independence requirement between a `protectedPath` and `isolatedFrom` elements across `sharedResources` and `ffiChannels`.
             * Usage: Instantiate as a `requirement` in logical architecture models, satisfy it with technical hardware/memory isolation mechanisms, and verify it in formal verification cases.
             */
            ref part protectedPath : AsilAllocatedComponent [1..*];
            ref part isolatedFrom : AsilAllocatedComponent [1..*];
            ref part sharedResources : Part [0..*];
            ref ffiChannels : Connection [0..*];
            attribute demonstrated : Boolean default false;
        }
    } // package ArchitectureAndAnalysis
} // library package FunctionalSafetySemanticLibrary
