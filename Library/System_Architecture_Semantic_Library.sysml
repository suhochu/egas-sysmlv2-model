library package SystemArchitectureSemanticLibrary {
    doc
    /* Purpose: Domain-independent Systems Engineering and System Architecture SysML v2 Semantic Library aligned with ISO/IEC/IEEE 15288 and 42010. Provides reusable traceability, stakeholder, objective, requirement, scenario contract, and interface/allocation primitives decoupled from any safety standard, methodology, or product domain.
     * Usage: Import this library into your project's foundation or architecture packages (`public import SystemArchitectureSemanticLibrary::*;`) to annotate provenance (`@SourceRef`), record decisions (`@ArchitecturalDecision`), type objectives/requirements/use cases (`#obj`, `#shr`, `#syr`, `#nominalUC`), and express Design-by-Contract constraints (`Precondition`, `Postcondition`, `Invariant`).
     */
    public import Traceability::*;
    public import StakeholdersAndObjectives::*;
    public import Requirements::*;
    public import ScenariosAndContracts::*;
    public import ArchitecturePrimitives::*;
    private import Metaobjects::SemanticMetadata;

    // =========================================================================
    // 1. Traceability: Provenance & Architectural Decision Metadata
    // =========================================================================
    package Traceability {
        doc
        /* Purpose: Provenance and Architecture Decision Record (ADR) metadata package that anchors model elements to external authoritative documents and captures design rationale inside the AST.
         * Usage: Annotate requirements, parameters, components, and key design choices with `@SourceRef` and `@ArchitecturalDecision` across any architecture layer.
         */
        private import ScalarValues::*;

        metadata def SourceRef {
            doc
            /* Purpose: Links any model element to its authoritative external specification, standard clause, interview record, or baseline document for audit traceability.
             * Usage: Attach inside requirements, catalog parameters, or architectural elements, e.g.:
             *   `@SourceRef { document = "Spec v1.0"; itemId = ("REQ-101", "REQ-102"); page = 12; }`
             */
            attribute document : String;
            attribute itemId : String [0..*];
            attribute page : Integer [0..1];
        }

        enum def DecisionStatusKind {
            doc
            /* Purpose: Tracks the governance lifecycle state of an Architecture Decision Record (`@ArchitecturalDecision`).
             * Usage: Assign to `@ArchitecturalDecision { status = DecisionStatusKind::<value>; }` (defaults to `accepted`).
             */
            enum proposed; // Candidate architectural decision currently under review and not yet baselined.
            enum accepted; // Approved and active architectural decision governing the current model baseline.
            enum deprecated; // Legacy decision retained only for historical reference and no longer recommended for new elements.
            enum superseded; // Former decision explicitly replaced by a newer ADR.
        }

        metadata def ArchitecturalDecision {
            doc
            /* Purpose: Lightweight Architecture Decision Record (ADR) metadata preserving non-obvious engineering trade-offs and design rationale directly in the SysML v2 AST.
             * Usage: Attach to packages, components, or requirements where an intentional design choice must be documented and protected, e.g.:
             *   `@ArchitecturalDecision { adrId = "ADR-01"; status = DecisionStatusKind::accepted; rationale = "..."; }`
             */
            attribute adrId : String;
            attribute status : DecisionStatusKind default DecisionStatusKind::accepted;
            attribute rationale : String;
        }
    } // package Traceability

    // =========================================================================
    // 2. StakeholdersAndObjectives: Stakeholder Roles & Top-Level Objectives
    // =========================================================================
    package StakeholdersAndObjectives {
        doc
        /* Purpose: Base definitions for stakeholder roles, prioritization ranks, and top-level system objectives in the problem space.
         * Usage: Specialize `Stakeholder` when modeling human or organizational roles, and tag top-level mission or project objectives with `#obj`.
         */
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        enum def StakeholderPriorityKind {
            doc
            /* Purpose: Qualitative priority ranking used to weigh competing stakeholder concerns and resolve requirement trade-offs.
             * Usage: Bind `:>> priority = StakeholderPriorityKind::<value>;` on concrete `Stakeholder` part definitions or usages.
             */
            enum Critical; // Mission-essential, safety, or regulatory stakeholder whose mandatory needs override all lower priorities.
            enum High; // Primary operational or customer stakeholder with major influence on core capabilities and architecture.
            enum Medium; // Supporting engineering, integration, or lifecycle stakeholder with moderate trade-off weight.
            enum Low; // Informative or peripheral stakeholder considered when higher-priority constraints are already satisfied.
        }

        abstract part def Stakeholder {
            doc
            /* Purpose: Abstract base definition for any external or internal stakeholder role carrying an explicit `priority`.
             * Usage: Specialize as `part def Operator :> Stakeholder { :>> priority = StakeholderPriorityKind::Critical; }` so concerns, viewpoints, and requirements reference strongly-typed roles.
             */
            attribute priority : StakeholderPriorityKind;
        }

        abstract requirement def SystemObjective {
            doc
            /* Purpose: Abstract top-level objective expressing strategic system or project mission intent prior to decomposition into concerns and verifiable requirements.
             * Usage: Do not instantiate directly; apply the `#obj` semantic metadata tag to concrete top-level objective `requirement` usages.
             */
        }

        abstract requirement systemObjective : SystemObjective [*];

        metadata def <obj> SystemObjectiveMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#obj` typing a `RequirementUsage` as a `SystemObjective` so strategic goals remain distinct from verifiable stakeholder or system requirements.
             * Usage: Prefix top-level objective declarations as `#obj requirement <'OBJ-01'> myObjective { ... }`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = systemObjective meta SysML::Usage;
        }
    } // package StakeholdersAndObjectives

    // =========================================================================
    // 3. Requirements: Stakeholder & System Requirements and Reusable Templates
    // =========================================================================
    package Requirements {
        doc
        /* Purpose: Problem-space (`StakeholderRequirement`) and solution-space (`SystemRequirement`) base definitions plus reusable formal timing templates.
         * Usage: Tag problem-space stakeholder needs with `#shr`, solution-space verifiable system requirements with `#syr`, and specialize `ResponseTimeRequirementTemplate` for latency-bound requirements.
         */
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        abstract requirement def StakeholderRequirement {
            doc
            /* Purpose: Abstract base definition for a stakeholder-level requirement capturing an externally observable need or expectation in the problem space (validation level).
             * Usage: Apply via `#shr` on stakeholder requirement usages to separate problem-space expectations from solution-space system requirements.
             */
        }

        abstract requirement stakeholderRequirement : StakeholderRequirement [*];

        metadata def <shr> StakeholderRequirementMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#shr` typing a `RequirementUsage` as a `StakeholderRequirement`.
             * Usage: Prefix stakeholder requirement usages as `#shr requirement <'SHR-01'> myStakeholderReq { ... }`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = stakeholderRequirement meta SysML::Usage;
        }

        abstract requirement def SystemRequirement {
            doc
            /* Purpose: Abstract base definition for a solution-space system requirement specifying verifiable black-box or subsystem behavior, performance, or interfaces.
             * Usage: Apply via `#syr` on verifiable system requirements to provide a uniform AST supertype for verification and allocation queries.
             */
        }

        abstract requirement systemRequirement : SystemRequirement [*];

        metadata def <syr> SystemRequirementMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#syr` typing a `RequirementUsage` as a `SystemRequirement`.
             * Usage: Prefix solution-space system requirement usages as `#syr requirement <'SYSR-01'> mySystemReq { ... }`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = systemRequirement meta SysML::Usage;
        }

        requirement def ResponseTimeRequirementTemplate :> SystemRequirement {
            doc
            /* Purpose: Reusable formal timing requirement template enforcing `measuredResponseTime <= maxResponseTime` whenever `preconditionActive` holds.
             * Usage: Type latency-bound requirements with `: ResponseTimeRequirementTemplate` (compatible with `#syr`) and bind `preconditionActive`, `measuredResponseTime`, and `maxResponseTime`.
             */
            attribute preconditionActive : Boolean;
            attribute measuredResponseTime : DurationValue;
            attribute maxResponseTime : DurationValue;

            assume constraint {
                preconditionActive
            }
            require constraint {
                measuredResponseTime <= maxResponseTime
            }
        }
    } // package Requirements

    // =========================================================================
    // 4. ScenariosAndContracts: Use Case Classification & Behavioral Contracts
    // =========================================================================
    package ScenariosAndContracts {
        doc
        /* Purpose: Behavioral Design-by-Contract constraint definitions (`Precondition`, `Postcondition`, `Invariant`) and nominal use-case classification (`#nominalUC`).
         * Usage: Use inside operational scenario/use-case packages to classify normal-operation use cases (`#nominalUC`) and formalize objective contracts.
         */
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        constraint def Precondition {
            doc
            /* Purpose: Design-by-Contract constraint specifying a state or input condition that must hold before a scenario or operation begins.
             * Usage: Instantiate inside a use case `objective` as `assume constraint pre_name : Precondition { ... }`.
             */
        }

        constraint def Postcondition {
            doc
            /* Purpose: Design-by-Contract constraint specifying an observable outcome guaranteed upon completion of a scenario or operation.
             * Usage: Instantiate inside a use case `objective` as `require constraint post_name : Postcondition { ... }`.
             */
        }

        constraint def Invariant {
            doc
            /* Purpose: Design-by-Contract constraint specifying a condition that must remain continuously true throughout a scenario or state execution.
             * Usage: Instantiate inside a use case `objective` as `assume constraint inv_name : Invariant { ... }`.
             */
        }

        abstract use case def NominalUseCaseDef {
            doc
            /* Purpose: Abstract base definition for nominal operational use cases describing intended black-box capabilities under fault-free conditions.
             * Usage: Apply via `#nominalUC` to fault-free operational scenarios to distinguish them from exception or fault-handling use cases.
             */
        }

        abstract use case nominalUseCase : NominalUseCaseDef [*];

        metadata def <nominalUC> NominalUseCaseMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#nominalUC` typing a `UseCaseUsage` as a `NominalUseCaseDef`.
             * Usage: Prefix fault-free operational use cases as `#nominalUC use case <UC1> myNominalScenario { ... }`.
             */
            :> annotatedElement : SysML::UseCaseUsage;
            :>> baseType = nominalUseCase meta SysML::Usage;
        }
    } // package ScenariosAndContracts

    // =========================================================================
    // 5. ArchitecturePrimitives: General Interface & Allocation Classifications
    // =========================================================================
    package ArchitecturePrimitives {
        doc
        /* Purpose: General-purpose interface medium and cross-layer allocation classification enumerations and metadata.
         * Usage: Attach `@InterfaceClassification` to ports/connections and `@AllocationData` to allocations or dependencies when domain-neutral classification is needed.
         */
        private import ScalarValues::*;

        enum def InterfaceKind {
            doc
            /* Purpose: Classifies the physical or logical transmission medium of a port or connection.
             * Usage: Assign to `@InterfaceClassification { kind = InterfaceKind::<value>; }` on ports or connections.
             */
            enum physical; // Mechanical, hydraulic, pneumatic, or thermal energy/material exchange.
            enum logical; // Platform-independent signal or message flow between logical components before bus/wire binding.
            enum electrical; // Direct analog voltage/current, discrete digital I/O, PWM, or power-supply lines.
            enum dataBus; // Shared serial or networked communication bus (e.g., CAN, SPI, FlexRay, Ethernet).
            enum softwareApi; // Intra-node software function call, shared memory buffer, or runtime interface.
        }

        enum def AllocationKind {
            doc
            /* Purpose: Classifies the architectural mapping direction of a cross-layer allocation or traceability link.
             * Usage: Assign to `@AllocationData { kind = AllocationKind::<value>; }` on `allocate` or `dependency` statements.
             */
            enum requirementToFunction; // Maps a requirement to a black-box or white-box functional element.
            enum functionToLogical; // Allocates a functional action onto a logical component.
            enum logicalToPhysical; // Deploys a logical component or channel onto physical hardware or communication buses.
            enum softwareToHardware; // Binds a periodic software task or partition onto a physical computing resource.
        }

        metadata def InterfaceClassification {
            doc
            /* Purpose: Tags a port or connection with its `InterfaceKind` so interface audits can filter by physical, electrical, bus, or software medium.
             * Usage: Attach inside a port or connection as `@InterfaceClassification { kind = InterfaceKind::dataBus; }`.
             */
            attribute kind : InterfaceKind;
        }

        metadata def AllocationData {
            doc
            /* Purpose: Tags an allocation or dependency with its `AllocationKind` to make cross-layer mapping direction explicitly queryable.
             * Usage: Attach inside an allocation or dependency as `@AllocationData { kind = AllocationKind::functionToLogical; }`.
             */
            attribute kind : AllocationKind;
        }
    } // package ArchitecturePrimitives
} // library package SystemArchitectureSemanticLibrary
