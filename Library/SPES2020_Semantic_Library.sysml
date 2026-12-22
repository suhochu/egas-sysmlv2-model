library package SPES2020SemanticLibrary {
    doc
    /* Purpose: Lean, domain- and item-independent SPES 2020 Methodology Core SysML v2 Semantic Library grounded in Pohl et al. (Springer, 2012). Encodes the 2D SPES Engineering Matrix (4 Viewpoints x Abstraction Layers), Contract-Based Specification (HRC), and Platform-Independent Real-Time Constraints without low-level simulation or domain-specific bloat.
     * Usage: Import this library into any embedded-system project's foundation or viewpoint packages (`public import SPES2020SemanticLibrary::*;`). Rely on native SysML v2 relationships (`satisfy`, `refine`, `allocate`, `assume/require constraint`) together with this core vocabulary to keep perspectives, abstraction layers, and real-time constraints cleanly separated.
     */
    public import EngineeringMatrix::*;
    public import RequirementsViewpoint::*;
    public import FunctionalViewpoint::*;
    public import LogicalViewpoint::*;
    public import TechnicalViewpoint::*;
    public import RealTimeQualityAspect::*;

    // =========================================================================
    // 1. EngineeringMatrix: Viewpoints, Abstraction Layers, SUD, Mappings &
    //    HRC Contracts (SPES 2020 Ch. 3.4 - 3.6)
    // =========================================================================
    package EngineeringMatrix {
        doc
        /* Purpose: Core 2D SPES Engineering Matrix concepts defining orthogonal viewpoints, abstraction layers, System under Development (SUD), Operational Context, cross-viewpoint/cross-layer mappings, and Assumption/Guarantee contracts (HRC).
         * Usage: Annotate packages, SUD/context boundaries, and mappings to make vertical granularity (Layer 0 system vs. Layer 1+ subsystem SUD) and black-box/white-box perspectives machine-queryable; use `#spesContract` with native SysML v2 `assume constraint` and `require constraint` for HRC contracts.
         */
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        enum def SpesViewpointKind {
            doc
            /* Purpose: Enumerates the four orthogonal SPES 2020 engineering viewpoints.
             * Usage: Assign to `@ViewpointAssignment { spesviewpoint = ...; }` or `@CrossViewpointMapping` source/target attributes.
             */
            enum requirements; // Requirements Viewpoint (RV): stakeholder needs, operational context, goals, scenarios, and solution-oriented requirements.
            enum functional; // Functional Viewpoint (FV): platform-independent black-box user functions (FBB) and white-box decomposition (FWB).
            enum logical; // Logical Viewpoint (LV): hardware-agnostic logical components, channels, micro-architectures, and total leaf behavior (LBB/LWB).
            enum technical; // Technical Viewpoint (TV): concrete hardware/communication resources, schedulers, real-time tasks, and deployment mappings.
        }

        enum def ViewPerspectiveKind {
            doc
            /* Purpose: Distinguishes external interface-only modeling from internal structural decomposition within a SPES viewpoint.
             * Usage: Assign to `@ViewpointAssignment { perspective = ...; }` or `SystemFunction::perspective`.
             */
            enum blackBox; // External boundary view showing only observable ports, inputs/outputs, and end-to-end behavior (FBB, LBB).
            enum whiteBox; // Internal glass-box view decomposing the SUD into cooperating sub-functions or sub-components (FWB, LWB).
        }

        enum def EngineeringRelationKind {
            doc
            /* Purpose: Distinguishes the three fundamental SPES 2020 model-evolution relations (Ch. 3.4 - 3.5).
             * Usage: Assign to `@AbstractionLayerMapping { relationKind = EngineeringRelationKind::<value>; }`.
             */
            enum decomposition; // Partitioning a system element into interconnected sub-elements across hierarchy or abstraction layers.
            enum refinement; // Adding detail to an element while preserving its abstract behavioral or interface semantics.
            enum mapping; // Establishing an explicit traceability or allocation relation between elements of different viewpoints or layers.
        }

        enum def ContractAspectKind {
            doc
            /* Purpose: Identifies the viewpoint or quality aspect governed by a SPES Assumption/Guarantee contract (Ch. 3.6).
             * Usage: Bind `attribute aspect = ContractAspectKind::<value>;` on `#spesContract` requirements.
             */
            enum functional; // Functional input/output and behavioral contract.
            enum safety; // Safety integrity, failure-mode containment, or hazard mitigation contract.
            enum realTime; // Timing, latency, deadline, or throughput contract.
            enum structural; // Interface, resource budget, or architectural compatibility contract.
        }

        metadata def AbstractionLayer {
            doc
            /* Purpose: Identifies the SPES 2020 vertical granularity/abstraction layer (`layer`, optional `layerName`) of an element or System under Development (SUD).
             * Usage: Attach to system-level elements (`layer = 0`) and subsystem-level SUD elements (`@AbstractionLayer { layer = 1; }`) to prevent mixing granularity tiers.
             */
            attribute layer : Integer;
            attribute layerName : String [0..1];
        }

        metadata def ViewpointAssignment {
            doc
            /* Purpose: Explicitly declares which SPES viewpoint and black-box/white-box perspective a package or element belongs to, independent of folder or package naming conventions.
             * Usage: Attach to packages or top-level models, e.g. `@ViewpointAssignment { spesviewpoint = SpesViewpointKind::logical; perspective = ViewPerspectiveKind::whiteBox; }`.
             */
            attribute spesviewpoint : SpesViewpointKind;
            attribute perspective : ViewPerspectiveKind [0..1];
        }

        metadata def SystemUnderDevelopment {
            doc
            /* Purpose: Marks the exact part representing the System under Development (SUD) boundary at the current SPES abstraction layer.
             * Usage: Attach to the root system part in context/black-box/white-box models or to a decomposed subsystem SUD (`@SystemUnderDevelopment { layer = 1; }`).
             */
            attribute layer : Integer [0..1];
        }

        metadata def OperationalContext {
            doc
            /* Purpose: Marks elements belonging to the Operational System Context (external actors, environment, adjacent systems) interacting with the SUD at a given SPES abstraction layer (Ch. 3.5.4 & Ch. 4.2.1).
             * Usage: Attach to context packages or external actor parts; optionally specify `layer` when sibling components from Layer N form the context of a Layer N+1 subsystem SUD.
             */
            attribute layer : Integer [0..1];
        }

        metadata def CrossViewpointMapping {
            doc
            /* Purpose: Documents the direction of a traceability or allocation mapping between two adjacent SPES viewpoints.
             * Usage: Attach to `allocate` or `dependency` relationships (e.g., FV -> LV or LV -> TV) for automated completeness auditing.
             */
            attribute sourceViewpoint : SpesViewpointKind;
            attribute targetViewpoint : SpesViewpointKind;
        }

        metadata def AbstractionLayerMapping {
            doc
            /* Purpose: Traces an architectural element at a higher SPES abstraction layer (Layer N) to its corresponding subsystem SUD at Layer N+1 (Ch. 3.5.4).
             * Usage: Attach to `allocate` or `dependency` links between layers, e.g. `@AbstractionLayerMapping { sourceLayer = 0; targetLayer = 1; relationKind = EngineeringRelationKind::decomposition; }`.
             */
            attribute sourceLayer : Integer;
            attribute targetLayer : Integer;
            attribute relationKind : EngineeringRelationKind [0..1];
        }

        abstract requirement def SpesContract {
            doc
            /* Purpose: Abstract SPES 2020 Assumption/Guarantee Contract for Heterogeneous Rich Components (Ch. 3.6). Expresses environment assumptions via native SysML v2 `assume constraint` and component promises via `require constraint`.
             * Usage: Tag a requirement with `#spesContract` and populate `assume constraint` / `require constraint` clauses; use native SysML v2 `refine` dependencies for contract refinement.
             */
            attribute aspect : ContractAspectKind [0..1];
            attribute contractId : String [0..1];
        }

        abstract requirement spesContractUsage : SpesContract [*];

        metadata def <spesContract> SpesContractMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#spesContract` typing a `RequirementUsage` as a SPES `SpesContract`.
             * Usage: Prefix contract requirements as `#spesContract requirement myContract { assume constraint { ... } require constraint { ... } }`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = spesContractUsage meta SysML::Usage;
        }
    } // package EngineeringMatrix

    // =========================================================================
    // 2. RequirementsViewpoint (RV): Context, Goal, Scenario & Solution-Oriented
    //    Models (SPES 2020 Ch. 4.2)
    // =========================================================================
    package RequirementsViewpoint {
        doc
        /* Purpose: SPES 2020 Requirements Viewpoint (RV) vocabulary for Operational Context Entities, Goal Modeling, Scenario Modeling, and Solution-Oriented Requirements.
         * Usage: Apply inside Requirements Viewpoint packages to classify context entities, hard/soft goals, goal conflicts/contributions, scenario types, and solution-oriented requirement sub-models. Use native SysML v2 `satisfy`/`refine` for goal-to-requirement traceability.
         */
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        enum def ContextEntityKind {
            doc
            /* Purpose: Classifies an external entity in the Operational System Context interacting with or constraining the SUD (Ch. 4.2.1).
             * Usage: Bind `entityKind` on `ContextEntity` specializations or `#ctxEntity` usages.
             */
            enum humanActor; // Human user, operator, maintainer, or external stakeholder interacting with the SUD.
            enum externalSystem; // Adjacent technical system, peer device, sensor, or actuator outside the SUD boundary.
            enum physicalEnvironment; // Physical medium, ambient condition, or natural phenomenon affecting or affected by the SUD.
            enum regulatorySource; // External standard, legal regulation, or organizational policy constraining the SUD.
        }

        enum def GoalKind {
            doc
            /* Purpose: Classifies whether a SPES goal has binary pass/fail satisfaction criteria or qualitative optimization trade-offs.
             * Usage: Assign to `@GoalData { kind = GoalKind::<value>; }` on objectives, concerns, or goals.
             */
            enum hard; // Binary verifiable goal with an unambiguous pass/fail criterion (e.g., strict timing or safety compliance).
            enum soft; // Qualitative quality/trade-off goal satisfied to a degree rather than strictly true/false (e.g., usability, maintainability).
        }

        enum def GoalRefinementKind {
            doc
            /* Purpose: Specifies the logical decomposition rule combining sub-goals into a parent goal.
             * Usage: Assign to `@GoalData { refinement = GoalRefinementKind::<value>; }` on decomposed goals.
             */
            enum AND; // All child sub-goals must be satisfied simultaneously to achieve the parent goal.
            enum OR; // Satisfying at least one alternative child sub-goal is sufficient to achieve the parent goal.
        }

        enum def GoalContributionKind {
            doc
            /* Purpose: Expresses whether achieving one goal helps or hinders another goal.
             * Usage: Assign to `@GoalContribution { polarity = GoalContributionKind::<value>; }` on dependencies between concerns or goals.
             */
            enum positive; // Achieving the source goal supports or reinforces satisfaction of the target goal.
            enum negative; // Achieving the source goal impedes or creates trade-off tension with the target goal.
        }

        enum def ScenarioKind {
            doc
            /* Purpose: Classifies an operational scenario or use case by its execution flow category (SPES 2020 Ch. 4.2.3 & Ch. 15.2.1).
             * Usage: Assign to `@ScenarioData { kind = ScenarioKind::<value>; }` on operational use cases or scenarios.
             */
            enum main; // Primary nominal happy-path operational flow.
            enum alternative; // Valid non-fault variant flow triggered by optional features, modes, or overrides.
            enum exception; // Abnormal, fault, or degraded-mode flow triggering error handling or containment.
            enum negative; // Undesired, forbidden, or misuse scenario that the SUD must prevent or mitigate.
        }

        enum def SolutionReqModelKind {
            doc
            /* Purpose: Classifies a solution-oriented requirements artifact into SPES's three complementary requirement perspectives (Ch. 4.2.4).
             * Usage: Assign to `@SolutionRequirementData { modelKind = SolutionReqModelKind::<value>; }` on RV packages or artifacts.
             */
            enum structural; // Static context boundaries, system interfaces, ports, and information/data structures.
            enum operational; // Required system operations, use-case interactions, and input-to-output transformations.
            enum behavioral; // Externally visible state space, modes, transitions, triggers, and timed reactive protocols.
        }

        abstract part def ContextEntity {
            doc
            /* Purpose: Abstract SPES 2020 Operational Context Entity located outside the SUD boundary that exchanges material, energy, or information with the SUD (Ch. 4.2.1).
             * Usage: Specialize or apply via `#ctxEntity` to external actors, neighboring systems, and physical environment elements in Context Models.
             */
            attribute entityKind : ContextEntityKind;
        }

        abstract part contextEntity : ContextEntity [*];

        metadata def <ctxEntity> ContextEntityMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#ctxEntity` typing a `PartUsage` as a SPES `ContextEntity`.
             * Usage: Prefix external context parts as `#ctxEntity part operator { :>> entityKind = ContextEntityKind::humanActor; }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = contextEntity meta SysML::Usage;
        }

        metadata def GoalData {
            doc
            /* Purpose: Annotates an objective, concern, or requirement with its SPES `GoalKind` (`hard`/`soft`) and optional decomposition rule (`AND`/`OR`).
             * Usage: Attach inside concern or objective declarations, e.g. `@GoalData { kind = GoalKind::hard; refinement = GoalRefinementKind::AND; }`.
             */
            attribute kind : GoalKind;
            attribute refinement : GoalRefinementKind [0..1];
        }

        metadata def GoalConflict {
            doc
            /* Purpose: Marks a dependency representing an explicit trade-off conflict between two competing concerns or goals (SPES Ch. 4.2.2).
             * Usage: Prefix a dependency between competing concerns as `#GoalConflict dependency ... from concernA to concernB;`.
             */
        }

        metadata def GoalContribution {
            doc
            /* Purpose: Marks a dependency capturing a positive or negative contribution from one concern or goal to another.
             * Usage: Attach to a dependency as `#GoalContribution dependency ...` or `@GoalContribution { polarity = GoalContributionKind::positive; }`.
             */
            attribute polarity : GoalContributionKind [0..1];
        }

        metadata def ScenarioData {
            doc
            /* Purpose: Classifies a use case or scenario as `main`, `alternative`, `exception`, or `negative` per SPES 2020 RV guidelines.
             * Usage: Attach inside use cases, e.g. `@ScenarioData { kind = ScenarioKind::exception; }`.
             */
            attribute kind : ScenarioKind;
        }

        metadata def SolutionRequirementData {
            doc
            /* Purpose: Classifies a solution-oriented requirement model as `structural`, `operational`, or `behavioral`.
             * Usage: Attach to RV structural, scenario, or behavioral packages to document their SPES RV sub-model role.
             */
            attribute modelKind : SolutionReqModelKind;
        }
    } // package RequirementsViewpoint

    // =========================================================================
    // 3. FunctionalViewpoint (FV): Black-Box / White-Box Functions, Modes &
    //    Mode Channels (SPES 2020 Ch. 5)
    // =========================================================================
    package FunctionalViewpoint {
        doc
        /* Purpose: SPES 2020 Functional Viewpoint (FV) vocabulary for black-box user functions (FBB), white-box functional decomposition (FWB), operational modes, and mode channels capturing feature interactions.
         * Usage: Annotate FBB/FWB action hierarchies with `#FunctionalBlackBox` / `#FunctionalWhiteBox`, mark modes and feature-interaction mode channels with `@OperationalMode` / `@ModeChannel`, or tag part-based functions with `#spesFunc` (setting `perspective = ViewPerspectiveKind::whiteBox` for FWB functions).
         */
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;
        private import EngineeringMatrix::ViewPerspectiveKind;

        enum def UserFunctionKind {
            doc
            /* Purpose: Distinguishes composite user functions from atomic leaf user functions in the SPES User Function Hierarchy (Ch. 5.3).
             * Usage: Bind `functionKind` on `SystemFunction` usages to identify atomic user functions requiring explicit I/O interface behavior.
             */
            enum composite; // Grouping user function decomposed into subordinate user functions.
            enum atomic; // Leaf user function with a complete syntactic interface and observable I/O interface behavior.
        }

        abstract part def SystemFunction {
            doc
            /* Purpose: Abstract SPES 2020 System Function mapping inputs to outputs for a specific usage purpose (`blackBox` user function or `whiteBox` realization function).
             * Usage: Specialize or apply via `#spesFunc` when modeling functions as SysML v2 `part` blocks instead of `action` usages.
             */
            attribute perspective : ViewPerspectiveKind default ViewPerspectiveKind::blackBox;
            attribute functionKind : UserFunctionKind [0..1];
        }

        abstract part systemFunction : SystemFunction [*];

        metadata def <spesFunc> SystemFunctionMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#spesFunc` typing a `PartUsage` as a SPES `SystemFunction`.
             * Usage: Prefix part-based functional blocks as `#spesFunc part myFunction { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = systemFunction meta SysML::Usage;
        }

        metadata def FunctionalBlackBox {
            doc
            /* Purpose: Marks the root action or package belonging to the Functional Black-Box Model (FBB, SPES Ch. 5.3).
             * Usage: Prefix the top-level user-function network as `#FunctionalBlackBox action mySystemFunctions { ... }`.
             */
        }

        metadata def FunctionalWhiteBox {
            doc
            /* Purpose: Marks an internal functional decomposition belonging to the Functional White-Box Model (FWB, SPES Ch. 5.4).
             * Usage: Prefix the decomposed white-box function hierarchy as `#FunctionalWhiteBox action myWhiteBoxFunctions { ... }`.
             */
        }

        metadata def OperationalMode {
            doc
            /* Purpose: Marks a state or mode governing which system functions are active in the Functional Viewpoint (Ch. 5.2 - 5.3).
             * Usage: Attach to operating-mode states referenced by functional activation bindings or transmitted over mode channels.
             */
        }

        metadata def ModeChannel {
            doc
            /* Purpose: Marks a channel or connection transmitting abstract SUD operational modes between user functions to capture feature interactions and dependencies (Ch. 5.2 - 5.3).
             * Usage: Attach to connections between user functions; upon black-box composition, mode channels become internal and invisible outside the SUD.
             */
        }
    } // package FunctionalViewpoint

    // =========================================================================
    // 4. LogicalViewpoint (LV): Logical Component Architecture & Micro-Arch
    //    (SPES 2020 Ch. 6 & Ch. 3.5.3)
    // =========================================================================
    package LogicalViewpoint {
        doc
        /* Purpose: SPES 2020 Logical Viewpoint (LV) vocabulary for platform-independent Logical Components (composite and atomic leaves), Logical Channels with communication semantics, and Micro-Architectures.
         * Usage: Specialize `LogicalComponent` (or tag with `#logComp`), annotate inter-component connections with `@LogicalChannel`, and group function-realizing subsets with `@MicroArchitecture`.
         */
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        enum def LogicalComponentKind {
            doc
            /* Purpose: Distinguishes composite container components from atomic leaf components in the acyclic SPES Logical Component Hierarchy (Ch. 6.3).
             * Usage: Bind `componentKind` on `LogicalComponent` usages; atomic leaves must specify total behavior across all valid inputs.
             */
            enum composite; // Structural container composed of subordinate logical components and internal logical channels.
            enum atomic; // Leaf logical component whose complete input-to-output behavior is specified without further logical decomposition.
        }

        enum def LogicalCommunicationKind {
            doc
            /* Purpose: Specifies the platform-independent logical communication semantics of a `LogicalChannel` (SPES Ch. 6.3).
             * Usage: Assign to `@LogicalChannel { communicationKind = LogicalCommunicationKind::<value>; }` on logical connections.
             */
            enum synchronous; // Time-synchronous or clock-stepped logical channel with deterministic cycle semantics.
            enum asynchronous; // Buffered or unclocked asynchronous logical message channel.
            enum dataFlow; // Continuous or sampled signal/data-flow logical channel.
            enum eventBased; // Discrete event-triggered logical signaling channel.
        }

        abstract part def LogicalComponent {
            doc
            /* Purpose: Abstract SPES 2020 Logical Component encapsulating internal logical behavior behind well-defined typed logical interfaces (Ch. 6.3).
             * Usage: Specialize in logical part definitions or apply via `#logComp` on logical component usages before hardware deployment.
             */
            attribute componentKind : LogicalComponentKind [0..1];
            attribute hasTotalBehavior : Boolean [0..1];
        }

        abstract part logicalComponent : LogicalComponent [*];

        metadata def <logComp> LogicalComponentMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#logComp` typing a `PartUsage` as a SPES `LogicalComponent`.
             * Usage: Prefix logical component usages as `#logComp part myLogicalUnit { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = logicalComponent meta SysML::Usage;
        }

        metadata def LogicalChannel {
            doc
            /* Purpose: Marks a connection or item flow as a platform-independent logical communication channel, optionally specifying its communication semantics (SPES Ch. 6.3).
             * Usage: Attach to logical connections as `@LogicalChannel` or `@LogicalChannel { communicationKind = LogicalCommunicationKind::synchronous; }`.
             */
            attribute communicationKind : LogicalCommunicationKind [0..1];
        }

        metadata def MicroArchitecture {
            doc
            /* Purpose: Marks a cohesive subset of logical components and logical channels that collectively realize a single User Function (Ch. 3.5.3).
             * Usage: Attach to a package or composite logical part realizing a specific user function, optionally naming `realizedFunctionName`.
             */
            attribute realizedFunctionName : String [0..1];
        }
    } // package LogicalViewpoint

    // =========================================================================
    // 5. TechnicalViewpoint (TV): Resources, Schedulers, Tasks & Deployment
    //    (SPES 2020 Ch. 7 & Ch. 9.4)
    // =========================================================================
    package TechnicalViewpoint {
        doc
        /* Purpose: SPES 2020 Technical Viewpoint (TV) core vocabulary for hardware/communication/storage/device resources, scheduling policies, periodic/sporadic real-time software tasks, and LV -> TV deployment mappings.
         * Usage: Specialize `ComputingResource`, `CommunicationResource`, `StorageResource`, `DeviceResource`, `TechnicalComponent`, and `SoftwareTask` in technical architecture, scheduling, and deployment packages.
         */
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        enum def TechnicalResourceKind {
            doc
            /* Purpose: Classifies concrete physical platform elements in the Technical Viewpoint by hardware resource category.
             * Usage: Bind `:>> resourceKind = TechnicalResourceKind::<value>;` on `TechnicalComponent` specializations.
             */
            enum computingResource; // Active processing node executing software or hardware logic (e.g., MCU, CPU core, FPGA, ASIC).
            enum communicationResource; // Physical bus, serial link, or dedicated signal wire transporting data/signals (e.g., CAN, FlexRay, Ethernet, SPI, analog line).
            enum memoryResource; // Physical storage element (e.g., Flash/ROM, SRAM, MPU-protected RAM partition).
            enum sensorHardware; // Physical sensing transducer converting physical quantities into electrical signals.
            enum actuatorHardware; // Physical actuation or power-switching stage driving mechanical or electrical loads.
            enum powerSupply; // Independent voltage regulator, battery rail, or power-distribution supply.
        }

        enum def SchedulingPolicyKind {
            doc
            /* Purpose: Specifies the real-time scheduling discipline governing task or frame execution on a computing or communication resource (Ch. 7.2.2).
             * Usage: Assign to `@SchedulerConfig { policy = SchedulingPolicyKind::<value>; }` on scheduler definitions.
             */
            enum fixedPriorityPreemptive; // Higher-priority ready tasks immediately preempt lower-priority tasks (standard RTOS real-time scheduling).
            enum timeTriggered; // Tasks execute strictly on pre-computed static time slots for deterministic, jitter-free timing.
            enum roundRobin; // Equal-priority tasks share processor time slices cyclically in fixed quanta.
            enum nonPreemptive; // Running task executes to completion before the scheduler dispatches the next ready task.
            enum earliestDeadlineFirst; // Dynamic-priority scheduling dispatching the ready task with the nearest absolute deadline.
            enum hierarchical; // Multi-level scheduler coordinating subordinate schedulers or temporal partitions (Ch. 7.2.2).
        }

        enum def TaskActivationKind {
            doc
            /* Purpose: Classifies the arrival and triggering pattern of a `SoftwareTask` for real-time schedulability analysis (SPES Ch. 9.4.1).
             * Usage: Bind `activationKind` on `SoftwareTask` specializations; supply `minInterArrivalTime` for `sporadic` tasks.
             */
            enum periodic; // Task is activated repeatedly at a fixed `period`.
            enum sporadic; // Task is activated irregularly with a guaranteed lower bound (`minInterArrivalTime`) between consecutive activations.
            enum aperiodic; // Task is activated irregularly without a strict minimum inter-arrival bound.
            enum eventTriggered; // Task is activated upon receipt of an external interrupt, signal, or message event.
        }

        attribute def ExecutionTimeSpec {
            doc
            /* Purpose: Binds best-case (BCET) and worst-case (WCET) execution time bounds of a software task to a specific target hardware architecture (SPES Ch. 7.2.3 & Ch. 9.4.1).
             * Usage: Populate `executionSpecs` on `SoftwareTask` specializations when comparing deployment alternatives across target processors.
             */
            attribute targetArchitecture : String;
            attribute bcet : DurationValue [0..1];
            attribute wcet : DurationValue [0..1];
        }

        abstract part def TechnicalComponent {
            doc
            /* Purpose: Abstract SPES 2020 Technical Component representing any concrete hardware or platform resource implementing logical components (Ch. 7.2, MARTE-inspired Resource base).
             * Usage: Specialize for sensors, actuators, power supplies, memory, or execution nodes in the Technical Viewpoint and bind `resourceKind`.
             */
            attribute resourceKind : TechnicalResourceKind;
            attribute isActive : Boolean [0..1];
            attribute isProtected : Boolean [0..1];
            attribute resMult : Integer [0..1];
        }

        abstract part technicalComponent : TechnicalComponent [*];

        metadata def <techComp> TechnicalComponentMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#techComp` typing a `PartUsage` as a SPES `TechnicalComponent`.
             * Usage: Prefix concrete hardware usages as `#techComp part myHardwareUnit { ... }`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = technicalComponent meta SysML::Usage;
        }

        abstract part def StorageResource :> TechnicalComponent {
            doc
            /* Purpose: Abstract physical storage resource (Flash, ROM, SRAM, protected memory partition) pre-bound to `memoryResource` (Ch. 7.2.1).
             * Usage: Specialize for memory elements or compose inside `ComputingResource::localMemories` to specify capacity and access latency.
             */
            :>> resourceKind = TechnicalResourceKind::memoryResource;
            attribute capacityBytes : Integer [0..1];
            attribute accessLatency : DurationValue [0..1];
        }

        abstract part def ComputingResource :> TechnicalComponent {
            doc
            /* Purpose: Abstract processing host (MCU, CPU core, FPGA, ASIC) executing scheduled software/hardware tasks, pre-bound to `computingResource` (Ch. 7.2.1).
             * Usage: Specialize for active execution nodes so schedulers and periodic/sporadic tasks deploy onto them for schedulability and isolation analysis.
             */
            :>> resourceKind = TechnicalResourceKind::computingResource;
            attribute numCores : Integer [0..1];
            attribute mips : Real [0..1];
            part localMemories : StorageResource [0..*];
        }

        abstract part def CommunicationResource :> TechnicalComponent {
            doc
            /* Purpose: Abstract physical communication medium (bus, serial link, network, hardwired line) pre-bound to `communicationResource` with optional QoS timing properties (Ch. 7.2.1 & Ch. 9.4.2).
             * Usage: Specialize for physical buses or dedicated signal lines when modeling bandwidth, transport latency, jitter, and channel deployments.
             */
            :>> resourceKind = TechnicalResourceKind::communicationResource;
            attribute bandwidthBps : Real [0..1];
            attribute latency : DurationValue [0..1];
            attribute jitter : DurationValue [0..1];
        }

        abstract part def DeviceResource :> TechnicalComponent {
            doc
            /* Purpose: Abstract physical I/O device resource (sensor transducer, actuator stage, or peripheral controller) interfacing the technical platform with the physical environment (Ch. 7.2.1).
             * Usage: Specialize for concrete sensors or actuators and bind `resourceKind` to `sensorHardware` or `actuatorHardware`.
             */
            attribute samplingPeriod : DurationValue [0..1];
        }

        abstract action def SoftwareTask {
            doc
            /* Purpose: Abstract platform-specific schedulable software/hardware task carrying real-time timing attributes (`period`, `minInterArrivalTime`, `deadline`, `wcet`, `bcet`, `toleratedJitter`, `priority`, `activationKind`, and optional `executionSpecs`, SPES Ch. 7.2.3 & Ch. 9.4.1).
             * Usage: Specialize or apply via `#swTask` on periodic/sporadic/aperiodic task usages and bind timing attributes to support schedulability and end-to-end latency verification.
             */
            attribute activationKind : TaskActivationKind [0..1];
            attribute period : DurationValue [0..1];
            attribute minInterArrivalTime : DurationValue [0..1];
            attribute deadline : DurationValue [0..1];
            attribute wcet : DurationValue [0..1];
            attribute bcet : DurationValue [0..1];
            attribute toleratedJitter : DurationValue [0..1];
            attribute priority : Integer [0..1];
            attribute executionSpecs : ExecutionTimeSpec [0..*];
        }

        abstract action softwareTask : SoftwareTask [*];

        metadata def <swTask> SoftwareTaskMetadata :> SemanticMetadata {
            doc
            /* Purpose: Semantic metadata tag `#swTask` typing an `ActionUsage` as a SPES `SoftwareTask`.
             * Usage: Prefix periodic or sporadic task usages as `#swTask action <'TASK-01'> myPeriodicTask { ... }`.
             */
            :> annotatedElement : SysML::ActionUsage;
            :>> baseType = softwareTask meta SysML::Usage;
        }

        metadata def SchedulerConfig {
            doc
            /* Purpose: Declares the `SchedulingPolicyKind` governing a scheduler or computing resource.
             * Usage: Attach to scheduler elements, e.g. `@SchedulerConfig { policy = SchedulingPolicyKind::fixedPriorityPreemptive; }`.
             */
            attribute policy : SchedulingPolicyKind;
        }

        metadata def DeploymentMapping {
            doc
            /* Purpose: Marks an allocation mapping logical components, logical channels, or software tasks onto physical technical resources (SPES Ch. 7.3).
             * Usage: Attach to deployment `allocate` statements to support automated LV -> TV traceability audits.
             */
        }
    } // package TechnicalViewpoint

    // =========================================================================
    // 6. RealTimeQualityAspect: Platform-Independent Real-Time Constraints
    //    (SPES 2020 Ch. 9.1 - 9.3)
    // =========================================================================
    package RealTimeQualityAspect {
        doc
        /* Purpose: Lightweight crosscutting SPES 2020 Real-Time Quality Aspect vocabulary (Ch. 9.1 - 9.3) for attaching platform-independent hard/soft timing bounds across Requirements, Functional, and Logical viewpoints.
         * Usage: Annotate goals, scenarios, user functions, states, or logical operations with `@RealTimeRequirement`.
         */
        private import ISQ::DurationValue;

        enum def RealTimeClass {
            doc
            /* Purpose: Classifies a timing constraint as hard real-time (deadline miss is a system failure) or soft real-time (occasional deadline miss degrades quality of service) (SPES Ch. 9.1).
             * Usage: Assign to `@RealTimeRequirement { realTimeClass = RealTimeClass::<value>; }`.
             */
            enum hard; // Strict timing bound whose violation constitutes a system failure.
            enum soft; // Target timing bound whose occasional violation degrades performance without causing failure.
        }

        metadata def RealTimeRequirement {
            doc
            /* Purpose: Platform-independent SPES real-time timing specification attachable to goals, scenarios, operations, functions, states, or transitions (Ch. 9.1 - 9.3).
             * Usage: Attach to requirements, scenarios, or functions, e.g. `@RealTimeRequirement { realTimeClass = RealTimeClass::hard; endToEndLatency = 20 [ms]; }`.
             */
            attribute realTimeClass : RealTimeClass;
            attribute maxProcessingTime : DurationValue [0..1];
            attribute endToEndLatency : DurationValue [0..1];
            attribute deadline : DurationValue [0..1];
            attribute period : DurationValue [0..1];
        }
    } // package RealTimeQualityAspect
} // library package SPES2020SemanticLibrary
