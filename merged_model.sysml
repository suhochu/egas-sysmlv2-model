package EgasArch_Root {
    // Copyright (c) 2026 Sensmetry, UAB. All Rights Reserved.
    // Version 1.0
    library package <SV> SysideViews {
        public import NavigationSteps::*;
        public import TableViewDefinitions::*;
        public import MatrixViewDefinitions::*;

        abstract view def ContentView {
            doc
            /* Generic grid view element that contains reference to exposed elements as well as three
             * custom boolean attributes that allow additional control over the content displayed in the view.
             */
            baseViewElement [0..*] {
                doc
                /* This is a Syside-specific element that represents the exposed elements that survived the
                 * SysML filters as well as `ContentView` custom flags. Used for relative navigation steps in table view columns.
                 *
                 * Note that it is exclusive to Syside Grid Views and has no semantic meaning in the model.
                 */
            }
            attribute includeReferenceElements default false {
                doc
                /* Flag for controlling the appearance of reference elements and their subtrees. */
            }
            attribute includeAbstractElements default false {
                doc
                /* Flag for controlling the appearance of abstract elements and their subtrees. */
            }
            attribute recursiveFeatureExpose default true {
                doc
                /* Flag for walking the features of recursively exposed elements (`expose Pkg::**`),
                 * owned and inherited, at every depth rather than SysML's one inherited layer.
                 */
            }
        }

        package <TVD> TableViewDefinitions {
            enum def <ColRep> Representation {
                doc
                /* What aspect of the chain's target element a column renders.
                 * **Write-back**: editing is mostly determined by the representation.
                 *
                 * Currently editable representations:
                 * - `featureValue` (for `attributeUsage` only)
                 * - `specificDocumentation`
                 * - `language`
                 */
                declaredName {
                    doc
                    /* The declared name of the element. */
                }
                name {
                    doc
                    /* The name of the element. */
                }
                declaredShortName {
                    doc
                    /* The declared short name of the element. */
                }
                shortName {
                    doc
                    /* The short name of the element. */
                }
                qualifiedName {
                    doc
                    /* The qualified name of the element. */
                }
                combinedName {
                    doc
                    /* The short name and name of the element as `<shortName> name`.
                     * Either part is left out when the element has none.
                     */
                }
                combinedDeclaredName {
                    doc
                    /* The declared short name and declared name of the element as
                     * `<declaredShortName> declaredName`, exactly as the textual notation
                     * writes them. Either part is left out when it is not declared.
                     */
                }
                featureValue {
                    doc
                    /* The value of the target element itself (the chain must land on a
                     * feature).  Read-only for features that are not attribute usages, or when
                     * the value involves units, otherwise writable.
                     */
                }
                direction {
                    doc
                    /* The direction of the element. */
                }
                documentation {
                    doc
                    /* The concatenation of all documentation comments. */
                }
                specificDocumentation {
                    doc
                    /* The documentation of the target element with the name given in
                     * `documentationName` (use "" for nameless docs). Writable.
                     */
                    attribute documentationName default "";
                }
                'language' {
                    doc
                    /* The language-specific textual body of the target element, e.g. the
                     * `language "English"` body of a constraint. Writable.
                     *
                     * An empty `languageName` never matches anything: every cell
                     * degrades to the read-only column default.
                     */
                    attribute languageName default "English";
                }
            }

            view def <TV> TableView :> ContentView {
                private import ScalarValues::*;
                attribute maxRowHeight : Integer default 125;
                attribute globalFilter : String default null;
                ref columnOrder :> columnViews [0..*] ordered;
                view columnViews [0..*] {
                    doc
                    /* Subset these views to declare table columns.
                     *
                     * The order is preserved, unless overwritten in `columnOrder`
                     */
                    columnFeature [0..*] default baseViewElement {
                        doc
                        /* The feature that will be represented in the column.
                         *
                         * Example of how to set a custom feature:
                         *
                         *     ```
                         *     :>> columnFeature = SV::NS::Subject(baseViewElement);
                         *     ```
                         */
                    }
                    attribute featureRepresentation : ColRep :> ColRep::qualifiedName {
                        doc
                        /* Representation of the column's element.
                         *
                         * Example of how to set a custom representation:
                         *
                         *     ```
                         *     attribute :>> featureRepresentation :> ColRep::specificDocumentation {
                         *         attribute :>> documentationName = "spec";
                         *     }
                         *     ```
                         */
                    }
                    attribute defaultValue default "" {
                        doc
                        /* Shown when the chain reached this column's element but the
                         * representation returned nothing. A non-existent `attributeUsage`
                         * under `featureValue` also shows it, with the cell still
                         * editable — saving creates the attribute.
                         *
                         * Also shown when a `*List` column found nothing.
                         */
                    }
                    attribute notApplicableValue default "N/A" {
                        doc
                        /* Shown when the chain never resolved to an element (e.g. `Subject` on a part).
                         * Note that a non-existent `attributeUsage` under `featureValue` will show the
                         * `defaultValue` instead.
                         *
                         * Also shown when a `*Fan` column found nothing.
                         */
                    }
                    attribute columnWidth : Integer default 150;
                    attribute columnFilter : String default null;
                }
            }

            view def <HTV> HierarchicalTableView :> TableView {
                doc
                /* Shows its single expose as a feature tree (owned and inherited):
                 *
                 *     expose Car;          // one row: Car
                 *     expose Car::*;       // one level: Car's members
                 *     expose Car::**;      // Car and its feature tree
                 *     expose Car::*::**;   // the trees beneath Car, no Car row
                 *
                 * `filter` and the include flags judge every row; a row that fails
                 * is pruned with its subtree.
                 */
                attribute :>> recursiveFeatureExpose = true;
                attribute defaultCollapse default true;
                view hierarchicalColumn :> columnViews {
                    doc
                    /* The column that carries the tree: its cells are indented by
                     * their depth and hold the expand/collapse control.
                     *
                     * Redefine it to choose what the tree is labelled by and what element it represents
                     *
                     *     ```
                     *     view Name :>> hierarchicalColumn {
                     *         attribute :>> featureRepresentation :> ColRep::name;
                     *     }
                     *     ```
                     *
                     * The hierarchical column is different from other columns in that:
                     *
                     *  - It is always the first column, and no `columnOrder` can
                     *    move another column ahead of it.
                     *  - It cannot be hidden
                     *  - Its `columnFeature` may not contain a `Fan` step.
                     *
                     * It declares nothing of its own, so that a column can redefine
                     * it together with an inherited column
                     * (`view Name :>> Name, hierarchicalColumn;`) without inheriting
                     * two `featureRepresentation`s.
                     */
                }
            }
        } // package <TVD> TableViewDefinitions

        package <MVD> MatrixViewDefinitions {
            enum def <Dir> MatrixTraceabilityDirection {
                enum undirected {
                    doc
                    /* Row can either be in source or target, and column is the other of the two.
                     * Shows "✔" if relationship fits.
                     */
                }
                enum row2col {
                    doc
                    /* Source is row, target is column. Shows "↗" if relationship fits. */
                }
                enum col2row {
                    doc
                    /* Source is column, target is row. Shows "↙" if relationship fits. */
                }
            }

            enum def <Rep> MatrixElementRepresentation {
                enum name;
                enum shortName;
                enum qualifiedName;
                enum combinedName {
                    doc
                    /* The short name and name of the element as `<shortName> name`. */
                }
                enum combinedDeclaredName {
                    doc
                    /* `<declaredShortName> declaredName`, exactly as the textual notation
                     * writes them. An element that declares neither shows its qualified name.
                     */
                }
            }
            view def <MV> MatrixView {
                doc
                /* Rows and columns are the features (or definitions) their views expose
                 * and filter, exactly as a flat table does. A cell is a relationship
                 * element from `cellView` whose ends match a row and a column by element.
                 *
                 * With `isEditable = true` the matrix also writes: `cellView`'s `filter`
                 * must admit exactly one of the six writable shapes (connection,
                 * allocation, requirement derivation — each as a usage or as a
                 * definition), and that shape is what a cell edit creates. A matrix
                 * writing usages exposes exactly one Type in `cellView`, the context the
                 * connectors are written into.
                 */
                attribute isEditable default false;
                view rowView : ContentView [1] {
                    doc
                    /* Inside this view use `expose` and `filter` to specify what you want to see
                     * as rows in the matrix.
                     */
                    attribute representation : Rep default Rep::name;
                    attribute representDefinition default false {
                        doc
                        /* Show the representation of the definition typing the row's
                         * feature instead of the feature's own, when exactly one typing
                         * definition exists. Display only.
                         */
                    }
                }
                view columnView : ContentView [1] {
                    doc
                    /* Inside this view use `expose` and `filter` to specify what you want to see
                     * as columns in the matrix.
                     */
                    attribute representation : Rep default Rep::name;
                    attribute representDefinition default false {
                        doc
                        /* Show the representation of the definition typing the column's
                         * feature instead of the feature's own, when exactly one typing
                         * definition exists. Display only.
                         */
                    }
                    attribute verticalColumnNames default false;
                }
                view cellView : ContentView [1] {
                    doc
                    /* Inside this view use `expose` and `filter` to specify which
                     * relationship elements are cells, and `direction`,
                     * `showWeakTraceability` and `portsAreTransparent` to say how they are
                     * read. The filter selects cells only; it never prunes what the
                     * expose reaches.
                     */
                    attribute :>> includeReferenceElements default true;
                    attribute direction : Dir default Dir::undirected;
                    attribute showWeakTraceability default false {
                        doc
                        /* Marks a cell weakly when a relationship's ends are inside the row
                         * and column elements (their owning types or chain prefixes) or, for
                         * definition cells, specialise them.
                         */
                    }
                    attribute portsAreTransparent default false {
                        doc
                        /* If true, a connection end that is a port is folded onto what the
                         * connector reaches it through: its chain prefix (`a.p1` → `a`), or
                         * the connector's owning type for a bare end. Connection usages only.
                         */
                    }
                }
            }
        } // package <MVD> MatrixViewDefinitions

        package <NS> NavigationSteps {
            private import AbstractNavigationSteps::*;
            private import ScalarValues::*;

            // ////////////////////////////////////////////////////////////
            // Navigation Steps used for declaring table column elements
            // For Step types, see package <NS> AbstractNavigationSteps.
            // ////////////////////////////////////////////////////////////

            abstract calc def Heritage :> Step {
                doc
                /* The types the element specializes, walked transitively up to
                 * `depth` (-1 = unbounded). Explicit relationships only —
                 * implicit specializations of library base types are not
                 * included.
                 *
                 * **Applicable to:** SysML Types.
                 */
                in elements [1];
                in depth : Integer default -1 {
                    doc
                    /* Cutoff depth for the heritage walk. Set -1 for unbounded. */
                }
                return targets [0..*];
            }
            calc def HeritageList :> Heritage, List;
            calc def HeritageFan :> Heritage, FanOut;
            calc def HeritageFirst :> Heritage, First {
                doc
                /* `depth` is bound to 1 — passing an explicit depth is an error. */
                in elements [1];
                in depth : Integer = 1;
                return targets [0..1];
            }

            abstract calc def Definitions :> Step {
                doc
                /* The definitions typing the usage.
                 *
                 * Only typings written in the model: the implicit library typing
                 * every usage carries (`part loose;` is implicitly a
                 * `Parts::Part`) are ignored.
                 *
                 * **Applicable to:** SysML Usages.
                 */
                in elements [1];
                return targets [0..*];
            }
            calc def DefinitionsList :> Definitions, List;
            calc def DefinitionsFan :> Definitions, FanOut;
            calc def DefinitionsFirst :> Definitions, First {
                in elements [1];
                return targets [0..1];
            }

            abstract calc def Specializations :> Step {
                doc
                /* The definitions this definition directly specializes.
                 *
                 * **Applicable to:** SysML Definitions.
                 */
                in elements [1];
                return targets [0..*];
            }
            calc def SpecializationsList :> Specializations, List;
            calc def SpecializationsFan :> Specializations, FanOut;
            calc def SpecializationsFirst :> Specializations, First {
                in elements [1];
                return targets [0..1];
            }

            calc def Owner :> Single {
                doc
                /* The direct owner of an element. 
                 *
                 * **Applicable to:** SysML Namespaces.
                 */
            }

            abstract calc def Usages :> Step {
                doc
                /* The usage **features** of the element, owned and inherited,
                 * optionally narrowed to a `UsageKind`.
                 *
                 * The narrowing is exact unless `includeSubtypes` is true, which
                 * widens the kind to everything SysML derives from it — `itemUsage`
                 * then also admits parts. `flow`, `succession`, and `bind` usages
                 * fall under no kind but `usage`.
                 *
                 * Features declared in the standard library are excluded;
                 * third-party library features are kept.
                 *
                 * **Applicable to:** SysML Definitions and Usages.
                 */
                in elements [1];
                in kind : UsageKind default UsageKind::usage;
                in includeSubtypes : Boolean default false;
                return targets [0..*];
            }
            enum def UsageKind {
                enum usage; // any usage kind: match by name alone
                enum occurrenceUsage;
                enum attributeUsage;
                enum itemUsage;
                enum partUsage;
                enum portUsage;
                enum connectionUsage;
                enum actionUsage;
                enum constraintUsage;
                enum assertedConstraintUsage;
                enum requirementUsage;
            }
            calc def UsageList :> Usages, List;
            calc def UsageFan :> Usages, FanOut;
            calc def UsageFirst :> Usages, First {
                in elements [1];
                in kind : UsageKind default UsageKind::usage;
                in includeSubtypes : Boolean default false;
                return targets [0..1];
            }

            enum def NameType {
                enum name;
                enum shortName;
            }

            calc def NamedUsage :> First {
                doc
                /* The element's usage feature with this name — its effective name
                 * under `NameType::name` (usually the declared name), its short
                 * name under `NameType::shortName` — optionally narrowed to a
                 * `UsageKind`.
                 *
                 * **Applicable to:** SysML Definitions and Usages.
                 */
                in elements [1];
                in name : String;
                in nameType : NameType;
                in kind : UsageKind default UsageKind::usage;
                in includeSubtypes : Boolean default false;
                return targets [0..1];
            }

            abstract calc def RequirementConstraints :> Step {
                doc
                /* The requirement's `assume` / `require` constraints, own and
                 * inherited, optionally narrowed to one of the two kinds
                 * (`either`, the default, accepts both, in declaration order).
                 *
                 * Attachment, not metaclass: a plain or asserted constraint in
                 * the requirement body is not one of these — reach those through
                 * the `Usage*` family and its `UsageKind`.
                 *
                 * **Applicable to:** SysML Requirements.
                 */
                in elements [1];
                in kind : RequirementConstraintKindSV default RequirementConstraintKindSV::either;
                return targets [0..*];
            }
            enum def RequirementConstraintKindSV {
                enum required;
                enum assumed;
                enum either;
            }
            calc def RequirementConstraintsList :> RequirementConstraints, List;
            calc def RequirementConstraintsFan :> RequirementConstraints, FanOut;
            calc def RequirementConstraintsFirst :> RequirementConstraints, First {
                in elements [1];
                in kind : RequirementConstraintKindSV default RequirementConstraintKindSV::either;
                return targets [0..1];
            }

            calc def Subject :> Single {
                doc
                /* The subject the requirement or case declares, or inherits as a
                 * feature. A subject implied by the owner (a subrequirement, `verify`,
                 * objective or included use case without its own `subject`) is
                 * not inherited; declare the subject to show it.
                 *
                 * **Applicable to:** SysML Requirements and Cases.
                 */
                in elements [1];
                return targets [0..1];
            }

            abstract calc def Actors :> Step {
                doc
                /* The actors of the requirement or case, own and inherited, in
                 * declaration order.
                 *
                 * **Applicable to:** SysML Requirements and Cases.
                 */
                in elements [1];
                return targets [0..*];
            }
            calc def ActorsList :> Actors, List;
            calc def ActorsFan :> Actors, FanOut;
            calc def ActorsFirst :> Actors, First {
                in elements [1];
                return targets [0..1];
            }

            abstract calc def Stakeholders :> Step {
                doc
                /* The stakeholders of the requirement, own and inherited, in
                 * declaration order. Only the stakeholders a viewpoint declares
                 * itself, not those of the concerns it frames.
                 *
                 * **Applicable to:** SysML Requirements.
                 */
                in elements [1];
                return targets [0..*];
            }
            calc def StakeholdersList :> Stakeholders, List;
            calc def StakeholdersFan :> Stakeholders, FanOut;
            calc def StakeholdersFirst :> Stakeholders, First {
                in elements [1];
                return targets [0..1];
            }

            calc def Objective :> Single {
                doc
                /* The objective the case declares itself. An inherited objective
                 * is a plain requirement of the case.
                 *
                 * **Applicable to:** SysML Cases.
                 */
                in elements [1];
                return targets [0..1];
            }

            calc def MetadataUsageTag :> Single {
                doc
                /* The element's owned metadata tag (`@Tag { … }`), selected by
                 * the tag definition's name — its effective name under
                 * `NameType::name`, its short name under `NameType::shortName`.
                 * The tag usage's own name never matches: what `@` names is the
                 * definition.
                 *
                 * **Applicable to:** SysML Namespace.
                 */
                in elements [1];
                in name : String;
                in nameType : NameType;
                return targets [0..1];
            }
        } // package <NS> NavigationSteps

        package AbstractNavigationSteps {
            abstract calc def <Step> NavigationStep {
                doc
                /* The most generic navigation step: element in, collection out. */
                in elements [0..1];
                return targets [0..*]; // empty = navigation had no result
            }
            abstract calc def <Single> SinglevaluedStep :> Step {
                doc
                /* At most one target per input element, which may feed a further
                 * step.
                 */
            }
            abstract calc def <FanOut> FanOutStep :> Step {
                doc
                /* A step whose targets split the parent row into nested rows — the
                 * 1:N join of the table model.
                 *
                 * A `*Fan` call must be the outermost call of a named view-level ref
                 * (an *anchor*), never inline in a column or nested in another call:
                 *
                 *     ports = UsageFan(baseViewElement, UsageKind::portUsage);
                 *
                 * An anchor starts from `baseViewElement` or one other anchor, and
                 * feeds at most one further anchor — anchors form a chain, not a
                 * tree. A column then references one anchor and applies only non-Fan
                 * steps to it. Declaration order does not matter, and columns sharing
                 * an anchor are row-aligned.
                 */
            }
            abstract calc def <List> ListElements :> Step {
                doc
                /* A terminal step: every target rendered together in one cell. Its
                 * elements cannot feed another step, so a `*List` call may only be a
                 * chain's LAST step. Such a column is read-only for every row.
                 */
            }
            abstract calc def <First> FirstStep :> Single {
                doc
                /* For navigations that yield one target under the supported
                 * modelling pattern, even though SysML permits more —
                 * `DefinitionsFirst` for a usage typed by exactly one definition.
                 * Not a way to take the head of a list: if more targets exist the
                 * model deviates from the pattern, and the cell renders the first one
                 * read-only, with a note.
                 */
            }
        } // package AbstractNavigationSteps
    } // library package <SV> SysideViews
    package EgasArch_Common_Catalog {
        doc
        /* Unified 4-tier quantitative parameter catalog separating fixed normative/requirement
         * pass-fail criteria (`EgasStandard`, `RequirementTargets`, `SafetyTargets`) from
         * revision-variable design & simulation plant parameter contracts (`DesignParameterContracts`).
         * Preserves strict unidirectional layering (`Library -> 00_Common -> 01_~07_`) while
         * enabling revision-specific redefinition (`SampleRevA`, `SampleRevB`, ...) without
         * altering requirement pass/fail thresholds.
         */
        private import EgasArch_Common_Foundation::*;

        @AbstractionScope {
            fidelity = FidelityLevel::quantitativeAnalytical;
            excludedDomains = (
                ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::SimulinkPlant, ToolTargetKind::SimulinkTest,
                ToolTargetKind::FormalReasoner,
            );
            role = ToolArtifactRole::parameterCatalog;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::timingBudget;
            requiresExternalValidation = true;
        }

        // =========================================================================
        // 1. FIXED: EGAS v6.0 Normative Constants
        // =========================================================================
        package EgasStandard {
            doc
            /* Normative parameter catalog holding authoritative EGAS v6.0 standard benchmarks, Level 3 Q&A protocol bounds, and pre-start self-test rules. */
            private import ScalarValues::*;
            private import SI::*;

            attribute qnaCycleMax : DurationQuantity = 80 [milli * s] {
                doc
                /* Maximum permitted Level 3 Q&A supervision cycle period mandated by EGAS v6.0 (`EGAS-e369`). */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = "EGAS-e369";
                }
            }

            attribute qnaQuestionCountMin : Integer = 10 {
                doc
                /* Minimum number of distinct diagnostic questions required in the Level 3 Q&A challenge set (`EGAS-e340`, `EGAS-e383`). */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = ("EGAS-e340", "EGAS-e383",);
                }
            }

            attribute torqueMonitorDetectionReactionBenchmark : DurationQuantity = 500 [milli * s] {
                doc
                /* EGAS v6.0 benchmark duration for Level 2 torque-monitoring detection and reaction (`EGAS-e435`). */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = "EGAS-e435";
                }
            }

            attribute shutdownPathTestIntervalDriveCycles : Integer = 1 {
                doc
                /* Required execution interval (in driving cycles) for the independent shutdown-path self-test (`EGAS-e403`). */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = "EGAS-e403";
                }
            }

            attribute romIntegrityTestIntervalDriveCycles : Integer = 1 {
                doc
                /* Required execution interval (in driving cycles) for ECU ROM integrity verification (`EGAS-e642`). */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = "EGAS-e642";
                }
            }

            attribute engineStartRequiresSuccessfulShutdownPathTest : Boolean = true {
                doc
                /* Normative gating flag requiring a passed shutdown-path test before engine start is permitted (`EGAS-e404`). */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = "EGAS-e404";
                }
            }
        } // package EgasStandard

        // =========================================================================
        // 2. FIXED: Nominal Stakeholder & System Requirement Pass/Fail Thresholds
        // =========================================================================
        package RequirementTargets {
            doc
            /* Fixed quantitative pass/fail target catalog for nominal driving performance, torque arbitration response budgets, brake override limit, and limp-home torque limitation. */
            private import SI::*;

            attribute steadyStateTrackingLimit : PercentQuantity = 5.0 as PercentQuantity {
                doc
                /* Maximum allowable steady-state relative error between requested and delivered engine torque. */
                @SourceRef { document = "Legacy SHR-02-1 (Tier 1 supplier interview)"; }
            }

            attribute maxOvershootLimit : PercentQuantity = 10.0 as PercentQuantity {
                doc
                /* Maximum permissible transient torque overshoot during nominal step response (`val-Shr-01`, `VER-NOM01`). */
                @ModelingAssumption {
                    impact = AssumptionImpactKind::nominalPerformance;
                    requiresExternalValidation = true;
                }
            }

            attribute interventionResponseBudget : DurationQuantity = 50 [milli * s] {
                doc
                /* Maximum permitted latency from a brake override or valid external ECU torque-reduction request to air/fuel command reduction. */
                @SourceRef { document = "Legacy SHR-04 (chassis control meeting minutes)"; }
            }

            attribute pedalResponseBudget : DurationQuantity = 100 [milli * s] {
                doc
                /* Maximum permitted latency from driver accelerator pedal actuation to corresponding air and fuel/ignition command output in normal driving. */
                @SourceRef {
                    document = "Legacy SHR-08 (vehicle dynamics and ergonomics guidelines)";
                }
            }

            attribute limpHomeTorqueLimit : TorqueQuantity = 50 [N * m] {
                doc
                /* Maximum permissible engine torque delivered during Stage 1 Limp-Home (`TorqueLimited`) operation after a confirmed pedal sensor fault. */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = (
                        "EGAS-e445", "EGAS-e446", "EGAS-e447", "EGAS-e448", "EGAS-e449", "EGAS-e450",
                        "EGAS-e451", "EGAS-e452", "EGAS-e453", "EGAS-e454", "EGAS-e455", "EGAS-e456",
                        "EGAS-e457", "EGAS-e458", "EGAS-e459", "EGAS-e460", "EGAS-e461", "EGAS-e462",
                        "EGAS-e463", "EGAS-e464", "EGAS-e465",
                    );
                }
            }

            attribute brakeOverrideTorqueLimit : TorqueQuantity = 30 [N * m] {
                doc
                /* Maximum permissible propulsion torque under simultaneous service brake override while moving (`val-Shr-05`, EGAS 10.1.2.4). */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199",);
                }
            }
        } // package RequirementTargets

        // =========================================================================
        // 3. FIXED: ISO 26262 Safety Goal & Allocated Timing Budgets
        // =========================================================================
        package SafetyTargets {
            doc
            /* Authoritative fixed ISO 26262 safety target catalog defining `SG-01` ASIL/FTTI, Path P1 (L2) and Path P3 (L3) allocated FDTI/FRTI budgets, vehicle hazard thresholds, and budget-consistency constraints. Revision-variable calibration values are isolated in `DesignParameterContracts`. */
            private import SI::*;
            private import EgasStandard::torqueMonitorDetectionReactionBenchmark;

            attribute sg01Asil : AsilLevel = AsilLevel::B {
                doc
                /* Authoritative ISO 26262 ASIL classification (`ASIL B`) for Safety Goal `SG-01` (`EGAS-e83`). */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = "EGAS-e83";
                }
            }

            attribute sg01Ftti : DurationQuantity = 1 [s] {
                doc
                /* Fault Tolerant Time Interval (FTTI) of Safety Goal `SG-01` (`EGAS-e87`). */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = "EGAS-e87";
                }
            }

            attribute p1Fdti : DurationQuantity = torqueMonitorDetectionReactionBenchmark {
                doc
                /* Fixed allocated Fault Detection Time Interval (FDTI) budget for Path P1 (Level 2 monitoring and sensor/external fault confirmation), bound to `torqueMonitorDetectionReactionBenchmark`. */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = "EGAS-e435";
                }
            }

            attribute p1Frti : DurationQuantity = 300 [milli * s] {
                doc
                /* Fixed allocated Fault Reaction Time Interval (FRTI) budget for Path P1 (L2 safe-state reaction and actuator output stage transition). */
                @SourceRef {
                    document = "ISO 26262-1:2018";
                    itemId = "FTTI, FDTI and FRTI definitions";
                }
            }

            attribute l3Fdti : DurationQuantity = 240 [milli * s] {
                doc
                /* Fixed allocated Path P3 FDTI budget (3 * 80 ms EGAS Q&A benchmark) preserving `SYSR-04` and `LSM-05` contract bindings while letting revisions tune `l3WrongAnswerThreshold` and `l3QnaTask.period`. */
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = ("EGAS-e340", "EGAS-e369",);
                }
            }

            attribute l3Frti : DurationQuantity = 300 [milli * s] {
                doc
                /* Fixed allocated Level 3 Fault Reaction Time Interval (FRTI) budget for independent hardware shut-off (`FullCutOff`). */
                @SourceRef {
                    document = "ISO 26262-1:2018";
                    itemId = "FTTI, FDTI and FRTI definitions";
                }
            }

            attribute unintendedAccelTorqueThreshold : TorqueQuantity = 15 [N * m] {
                doc
                /* Vehicle-level hazard threshold defining excess delivered torque over permissible demand (`val-Sg-01`). */
                @ModelingAssumption {
                    impact = AssumptionImpactKind::safetyCritical;
                    requiresExternalValidation = true;
                }
            }

            attribute unintendedAccelDurationThreshold : DurationQuantity = 200 [milli * s] {
                doc
                /* Maximum tolerated continuous excess-torque duration before classifying sustained unintended vehicle acceleration (`val-Sg-01`). */
                @ModelingAssumption {
                    impact = AssumptionImpactKind::safetyCritical;
                    requiresExternalValidation = true;
                }
            }

            // Fixed requirement-level timing budget consistency constraints
            constraint p1TimingBudget {
                doc
                /* Non-asserted ISO 26262 Path P1 budget rule verifying `p1Fdti + p1Frti <= sg01Ftti`. */
                p1Fdti + p1Frti <= sg01Ftti
            }

            constraint p3TimingBudget {
                doc
                /* Non-asserted ISO 26262 Path P3 budget rule verifying `l3Fdti + l3Frti <= sg01Ftti`. */
                l3Fdti + l3Frti <= sg01Ftti
            }
        } // package SafetyTargets

        // =========================================================================
        // 4. REVISION-VARIABLE CONTRACTS (Redefined via `:>>` in SampleRevA / RevB / ...)
        // =========================================================================
        package DesignParameterContracts {
            doc
            /* Abstract parameter contracts for revision-specific safety mechanism calibration
             * and Simulink plant stub configuration. Concrete values are bound exclusively in
             * design revisions (`07_Revisions/02_EgasArch_SampleRevA.sysml`, etc.) while
             * continuous physics ODEs remain inside Simulink/Simscape.
             */
            private import ScalarValues::*;
            private import EgasStandard::qnaCycleMax;

            part def EgasCalibrationProfile {
                doc
                /* Revision-variable SM detection thresholds, debounce confirmation durations, and Level 3 Q&A configuration parameters. */
                attribute sudConfirmationTime : DurationQuantity {
                    @SourceRef {
                        document = "ISO 26262-1:2018";
                        itemId = "FTTI, FDTI and FRTI definitions";
                    }
                }
                attribute pvsDeviationLimit : PercentQuantity {
                    @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e105", "EGAS-e445",); }
                }
                attribute pvsConfirmationTime : DurationQuantity {
                    @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e105", "EGAS-e107",); }
                }
                attribute tpsDeviationLimit : PercentQuantity {
                    @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e106", "EGAS-e468",); }
                }
                attribute throttleTrackingErrorLimit : PercentQuantity {
                    @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e109", "EGAS-e488",); }
                }
                attribute tpsConfirmationTime : DurationQuantity {
                    @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e106", "EGAS-e109",); }
                }
                attribute extRequestTimeout : DurationQuantity {
                    @SourceRef {
                        document = "EGAS v6.0";
                        itemId = ("EGAS-e51", "EGAS-e108", "EGAS-e494",);
                    }
                }
                attribute l3WrongAnswerThreshold : Integer {
                    @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e340", "EGAS-e383",); }
                }
                attribute l3ConfiguredQuestionCount : Integer {
                    @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e340", "EGAS-e383",); }
                }
                attribute derivedL3MaxWindow : DurationQuantity =
                    l3WrongAnswerThreshold * qnaCycleMax {
                    doc
                    /* Derived worst-case Level 3 Q&A detection window at normative `qnaCycleMax`. */
                }
            }

            part def SimPlantParameterContract {
                doc
                /* Parameter-only contract for the external Simulink/Simscape plant stub
                 * (continuous throttle/engine ODEs reside inside Simulink, preserving SysML v2
                 * abstraction scope).
                 */
                attribute maxEngineTorque : TorqueQuantity;
                attribute idleTorque : TorqueQuantity;
                attribute defaultThrottleAngle : PercentQuantity;
                attribute tauThrottle : DurationQuantity;
                attribute tauEngine : DurationQuantity;
                attribute nominalTestVehicleSpeed : SpeedQuantity;
                attribute simStepSize : DurationQuantity;
                attribute simStopTime : DurationQuantity;
            }
        } // package DesignParameterContracts
    } // package EgasArch_Common_Catalog
    package EgasArch_Common_Faults {
        doc
        /* ISO 26262-1 fault ontology: FLT -> ERR -> FAIL. */
        private import ScalarValues::*;
        private import EgasArch_Common_Foundation::*;

        @AbstractionScope {
            fidelity = FidelityLevel::logicalDiscrete;
            excludedDomains = (
                ExclusionDomainKind::quantitativeFitPmhf, ExclusionDomainKind::dualPointLatentFaults,
                ExclusionDomainKind::cybersecurityIso21434,
            );
        }

        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner, ToolTargetKind::SimulinkTest,
            );
            role = ToolArtifactRole::staticInvariant;
        }

        @ModelingAssumption {
            impact = AssumptionImpactKind::safetyCritical;
            requiresExternalValidation = false;
        }

        // =========================================================================
        // 1. Boundary Failure Modes (FAIL-01 ~ FAIL-03)
        // =========================================================================
        occurrence <'FAIL-01'> failUnintendedTorque : SafetyFailure {
            doc
            /* Unintended excess propulsion torque (SG-01). */
            :>> failureMode = "Unintended excess engine torque delivery";
        }

        occurrence <'FAIL-02'> failLossOfThrottleControl : SafetyFailure {
            doc
            /* Loss of throttle air-path control (needs ICO). */
            :>> failureMode =
                "Loss of electronic throttle control (stuck-open or unplausible air path)";
        }

        occurrence <'FAIL-03'> failControllerUnresponsive : SafetyFailure {
            doc
            /* Main MCU lockup/corruption (needs L3 shut-off). */
            :>> failureMode =
                "Function controller lockup, wrong computation, or power/ROM corruption";
        }

        // =========================================================================
        // 2. Internal Error States (ERR-01 ~ ERR-06)
        // =========================================================================
        occurrence <'ERR-01'> errPvsChannelDeviation : SafetyError {
            doc
            /* PVS1/PVS2 divergence > pvsDeviationLimit. */
            :>> errorState = "|PVS1 - PVS2| exceeds pvsDeviationLimit";
        }

        occurrence <'ERR-02'> errTorqueExcess : SafetyError {
            doc
            /* Estimated actual torque > permissible torque. */
            :>> errorState = "Estimated actual torque exceeds permissible torque";
        }

        occurrence <'ERR-03'> errTpsPlausibilityDrift : SafetyError {
            doc
            /* TPS1/TPS2 drift or engine-load implausibility. */
            :>> errorState = "TPS1/TPS2 channel deviation or engine-load implausibility";
        }

        occurrence <'ERR-04'> errThrottleTrackingDeviation : SafetyError {
            doc
            /* Throttle tracking error > limit. */
            :>> errorState =
                "Commanded vs. actual throttle position exceeds throttleTrackingErrorLimit";
        }

        occurrence <'ERR-05'> errExternalCanTimeoutOrCrc : SafetyError {
            doc
            /* External CAN CRC error or alive timeout. */
            :>> errorState = "External torque request CAN CRC error or alive-counter timeout";
        }

        occurrence <'ERR-06'> errQnaWrongAnswerOrHang : SafetyError {
            doc
            /* L3 Q&A wrong answers >= limit or MCU hang. */
            :>> errorState = "Consecutive wrong Q&A answers >= l3WrongAnswerThreshold or MCU hang";
        }

        // =========================================================================
        // 3. First-Class Safety Fault Instances (FLT-01 ~ FLT-06)
        // =========================================================================
        occurrence <'FLT-01'> faultPvsDeviation : SafetyFault {
            doc
            /* PVS1/PVS2 electrical/mechanical fault (FSR-01). */
            :>> faultMode = "pvsChannelDeviation";
            :>> faultClass = FaultClass::singlePoint;
            :>> isPermanent = true;
            :>> causeDescription =
                "Single-channel electrical short/open or mechanical offset on PVS1/PVS2";
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e95", "EGAS-e105", "EGAS-e445",); }
        }

        occurrence <'FLT-02'> faultTorqueExcess : SafetyFault {
            doc
            /* L1 torque calc/arbitration fault (FSR-06). */
            :>> faultMode = "torqueExcess";
            :>> faultClass = FaultClass::singlePoint;
            :>> isPermanent = false;
            :>> causeDescription =
                "L1 torque calculation or arbitration fault commanding excess propulsion torque";
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e110", "EGAS-e121", "EGAS-e439",);
            }
        }

        occurrence <'FLT-03'> faultTpsPlausibility : SafetyFault {
            doc
            /* TPS1/TPS2 sensor drift/fault (FSR-02). */
            :>> faultMode = "tpsPlausibilityDrift";
            :>> faultClass = FaultClass::singlePoint;
            :>> isPermanent = true;
            :>> causeDescription =
                "Single-channel drift or electrical fault on throttle position sensor TPS1/TPS2";
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e468",); }
        }

        occurrence <'FLT-04'> faultThrottleActuatorStuck : SafetyFault {
            doc
            /* Throttle stuck/H-bridge/fuel fault (FSR-05). */
            :>> faultMode = "throttleActuatorStuck";
            :>> faultClass = FaultClass::singlePoint;
            :>> isPermanent = true;
            :>> causeDescription =
                "Throttle valve mechanical clamping, H-bridge output-stage, or fuel-quantity error";
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e109", "EGAS-e165", "EGAS-e488",);
            }
        }

        occurrence <'FLT-05'> faultExternalCan : SafetyFault {
            doc
            /* Corrupted/stale external CAN request (FSR-04). */
            :>> faultMode = "externalCanFault";
            :>> faultClass = FaultClass::singlePoint;
            :>> isPermanent = false;
            :>> causeDescription =
                "Corrupted, unauthorized, or timed-out external ECU torque-increasing CAN frame";
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e51", "EGAS-e108", "EGAS-e494",); }
        }

        occurrence <'FLT-06'> faultControllerIntegrity : SafetyFault {
            doc
            /* MCU CPU/ROM/power integrity fault (FSR-07). */
            :>> faultMode = "controllerIntegrityFault";
            :>> faultClass = FaultClass::singlePoint;
            :>> isPermanent = true;
            :>> causeDescription =
                "MCU CPU instruction error, program-flow fault, ROM corruption, or supply failure";
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e111", "EGAS-e339", "EGAS-e383",);
            }
        }

        // =========================================================================
        // 4. Causal Propagation Connections (Fault -> Error -> Failure)
        // =========================================================================

        // Fault -> Error (FaultManifestation)
        connection flt01ManifestsErr01 : FaultManifestation
            connect faultPvsDeviation to errPvsChannelDeviation;
        connection flt02ManifestsErr02 : FaultManifestation
            connect faultTorqueExcess to errTorqueExcess;
        connection flt03ManifestsErr03 : FaultManifestation
            connect faultTpsPlausibility to errTpsPlausibilityDrift;
        connection flt04ManifestsErr04 : FaultManifestation
            connect faultThrottleActuatorStuck to errThrottleTrackingDeviation;
        connection flt05ManifestsErr05 : FaultManifestation
            connect faultExternalCan to errExternalCanTimeoutOrCrc;
        connection flt06ManifestsErr06 : FaultManifestation
            connect faultControllerIntegrity to errQnaWrongAnswerOrHang;

        // Error -> Failure (ErrorPropagation)
        connection err01PropagatesToFail01 : ErrorPropagation
            connect errPvsChannelDeviation to failUnintendedTorque;
        connection err02PropagatesToFail01 : ErrorPropagation
            connect errTorqueExcess to failUnintendedTorque;
        connection err03PropagatesToFail02 : ErrorPropagation
            connect errTpsPlausibilityDrift to failLossOfThrottleControl;
        connection err04PropagatesToFail02 : ErrorPropagation
            connect errThrottleTrackingDeviation to failLossOfThrottleControl;
        connection err05PropagatesToFail01 : ErrorPropagation
            connect errExternalCanTimeoutOrCrc to failUnintendedTorque;
        connection err06PropagatesToFail03 : ErrorPropagation
            connect errQnaWrongAnswerOrHang to failControllerUnresponsive;
    } // package EgasArch_Common_Faults
    package EgasArch_Common_Foundation {
        doc
        /* Core foundation package shared across all EGAS architecture layers. Re-exports the semantic libraries and defines common physical units, 
         * fault/intervention enums, safety metadata, and state-check helpers.
         */
        private import ISQ::*;
        private import ScalarValues::*;

        // =========================================================================
        // 1. Semantic Library Facade (Single Decoupled Re-Export for 00_Common & 01_~06_)
        // =========================================================================
        public import SystemArchitectureSemanticLibrary::*;
        public import SPES2020SemanticLibrary::*;
        public import FunctionalSafetySemanticLibrary::*;
        public import EgasSemanticLibrary::*;
        public import ModelOntologyLibrary::*;

        @AbstractionScope {
            fidelity = FidelityLevel::logicalDiscrete;
            excludedDomains = (
                ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::softwareCodeLevel,
            );
        }

        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
            role = ToolArtifactRole::architectureStructure;
        }

        // =========================================================================
        // 2. Physical Quantity & Unit Types
        // =========================================================================
        attribute def DurationQuantity :> ISQ::DurationValue {
            doc
            /* Time duration (e.g., [s], [milli * s]). */
        }
        attribute def TorqueQuantity :> ISQ::TorqueValue {
            doc
            /* Mechanical engine torque (e.g., [N * m]). */
        }
        attribute def MassFlowRateQuantity :> ISQ::MassFlowRateValue {
            doc
            /* Air or fuel mass flow rate (e.g., [kg / s]). */
        }
        attribute def AngularVelocityQuantity :> ISQ::AngularVelocityValue {
            doc
            /* Rotational speed such as engine RPM (e.g., [rad / s]). */
        }
        attribute def PressureQuantity :> ISQ::PressureValue {
            doc
            /* Air or fluid pressure (e.g., [Pa]). */
        }
        attribute def SpeedQuantity :> ISQ::SpeedValue {
            doc
            /* Linear vehicle speed (e.g., [m / s]). */
        }

        alias PercentQuantity for Real;

        // =========================================================================
        // 3. Project-Specific Enumerations
        // =========================================================================
        enum def FaultModeKind {
            doc
            /* The 6 safety-relevant EGAS fault modes (pedal, TPS, throttle, torque excess, CAN, MCU). */
            enum pvsChannelDeviation;
            enum tpsPlausibilityDrift;
            enum throttleActuatorStuck;
            enum torqueExcess;
            enum externalCanFault;
            enum controllerIntegrityFault;
        }

        enum def InterventionKind {
            doc
            /* External ECU torque request type: absolute target value or relative offset. */
            enum absolute;
            enum relative;
        }

        // =========================================================================
        // 4. Item Safety-Mechanism Metadata
        // =========================================================================
        metadata def EgasItemSafetyMechanism :> EgasSafetyMechanism {
            doc
            /* Tag for end-to-end Safety Mechanisms (LSM/PSM) linking each mechanism to its typed targetFaults. */
            attribute targetFaults : FaultModeKind [1..*];
        }

        enum def SmeElementKind {
            doc
            /* Physical implementation type of a Safety Mechanism Element (HW, SW task, port, or channel). */
            enum hwElement;
            enum swTask;
            enum physicalPort;
            enum physicalChannel;
        }

        metadata def SafetyMechanismElement {
            doc
            /* Tag for a physical element (HW, task, port, channel) that implements one or more PSMs. */
            attribute smeId : String;
            attribute elementKind : SmeElementKind;
            attribute role : SmScopeKind;
            attribute monitoringLevel : MonitoringLevel;
            attribute asil : AsilLevel;
            attribute realizedPsmIds : String [1..*];
        }

        metadata def SafetyRelevant {
            doc
            /* Tag marking a logical element as functional-safety relevant without classifying it as a physical SME. */
            attribute asil : AsilLevel;
            attribute monitoringLevel : MonitoringLevel [0..1];
            attribute relatedLsmIds : String [0..*];
            attribute rationale : String [0..1];
        }

        enum def TimingPhaseKind {
            doc
            /* ISO 26262 FTTI timing interval phase (`fdti` detection vs. `frti` reaction). */
            enum fdti;
            enum frti;
        }

        metadata def TimingPhase {
            doc
            /* Tags a physical safety sequence message with its ISO 26262 FTTI phase (`fdti` or `frti`). */
            attribute phase : TimingPhaseKind;
        }

        // =========================================================================
        // 5. Behavioral Helper Calculations
        // =========================================================================
        calc def isInState {
            doc
            /* Returns true if targetState is currently active; used in scenario conditions and safety checks. */
            in targetState : States::StateAction [0..*];
            return : Boolean = SequenceFunctions::notEmpty(targetState);
        }
    } // package EgasArch_Common_Foundation
    package EgasArch_Common_Signals {
        doc
        /* Authoritative signal and payload dictionary defining all EGAS system boundary signals (10), internal subsystem signals (3), and ECU internal monitoring/control signals (12). Enforces uniform, strongly-typed item flows across RV context/scenarios, FV action flows, and LV logical channels without embedding numeric thresholds or timing limits in signal definitions. */
        private import ISQ::*;
        private import ScalarValues::*;
        private import EgasArch_Common_Foundation::*;

        @AbstractionScope {
            fidelity = FidelityLevel::logicalDiscrete;
            excludedDomains = (
                ExclusionDomainKind::electricalCircuitLevel,
                ExclusionDomainKind::continuousPlantPhysics,
            );
        }
        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,
                ToolTargetKind::SimulinkPlant,
            );
            role = ToolArtifactRole::interfaceBus;
        }

        // 1. System Boundary Signals (External Actors <-> EGAS-System, EGAS Fig 1)
        item def DriverPedalActuation {
            doc
            /* Mechanical/human accelerator pedal travel input from `driver` to `accelerationPedal` at the EGAS system boundary. */
            attribute accelerationPedalTravel : PercentQuantity;
        }

        item def DriverBrakeActuation {
            doc
            /* Mechanical/human service brake pedal travel input from `driver` to external `brake` system. */
            attribute brakePedalTravel : PercentQuantity;
        }

        item def CruiseControlRequest {
            doc
            /* Optional cruise control lever input (`active`, `cancelRequested`, optional `targetSpeed`) from `ccLever` to `ecu` (EGAS v6.0 Fig 1). */
            attribute active : Boolean;
            attribute cancelRequested : Boolean;
            attribute targetSpeed : SpeedQuantity [0..1];
        }

        item def BrakePedalPosition {
            doc
            /* Redundant brake system signal (`pressure`, `stopLightSwitchActive`, `brakeTestSwitchActive`) from `brake` to `ecu` (EGAS_e38, e198). */
            attribute pressure : PressureQuantity;
            attribute stopLightSwitchActive : Boolean;
            attribute brakeTestSwitchActive : Boolean;
        }

        item def EngineSensorData {
            doc
            /* Physical engine state feedback (`engineSpeed`, optional `intakeAirMassFlow`) from `engine` to `ecu` (EGAS_e137–e138). */
            attribute engineSpeed : AngularVelocityQuantity;
            attribute intakeAirMassFlow : MassFlowRateQuantity [0..1];
        }

        item def TorqueInterventionRequest {
            doc
            /* External ECU torque intervention frame (`requestedTorqueDelta`, `interventionType`, `aliveCounter`, `checksum`) from `externalEcu` (TCU, ESP, AC) to `ecu` (EGAS_e51, SReq-04). */
            attribute requestedTorqueDelta : TorqueQuantity;
            attribute interventionType : InterventionKind;
            attribute aliveCounter : Integer;
            attribute checksum : Integer;
        }

        item def IntakeAirFlow {
            doc
            /* Regulated intake air `massFlow` delivered from `throttleValve` to `engine` across the system boundary. */
            attribute massFlow : MassFlowRateQuantity;
        }

        item def FuelIgnitionCommand {
            doc
            /* Fuel injection and ignition actuation command (`injectionPulseWidth`) from `ecu` to `fuelSystem`. */
            attribute injectionPulseWidth : DurationQuantity;
        }

        item def DashboardWarning {
            doc
            /* Optical driver warning signal (`warningActive`) from `ecu` to `dashboard` HMI (EGAS_e52). */
            attribute warningActive : Boolean;
        }

        item def IgnitionSignal {
            doc
            /* Physical ignition switch status (`terminal15On`) used to trigger independent safe engine stop on ignition-off (EGAS SReq-06, `SYSR-19`). */
            attribute terminal15On : Boolean;
        }

        item def VehicleSpeedData {
            doc
            /* Vehicle longitudinal speed feedback (`vehicleSpeed`) used to determine moving-vehicle brake-override condition (`Shr-05`, `val-Shr-05`). */
            attribute vehicleSpeed : SpeedQuantity;
        }

        // 2. EGAS Internal Subsystem Signals (Pedal <-> ECU <-> ThrottleValve)
        item def AccelerationPedalPosition {
            doc
            /* Redundant dual-channel accelerator pedal sensor signals (`pvs1Percentage`, `pvs2Percentage`) from `accelerationPedal` to `ecu` (EGAS SReq-01, `SYSR-16`). */
            attribute pvs1Percentage : PercentQuantity;
            attribute pvs2Percentage : PercentQuantity;
        }

        item def ThrottleControlCommand {
            doc
            /* Electronic throttle actuation command (`targetAngle`, `powerStageEnabled`) from `ecu` to `throttleValve`. */
            attribute targetAngle : PercentQuantity;
            attribute powerStageEnabled : Boolean;
        }

        item def ThrottlePositionFeedback {
            doc
            /* Redundant dual-channel throttle position feedback (`tps1Percentage`, `tps2Percentage`) from `throttleValve` to `ecu` (EGAS SReq-02, `SYSR-17`). */
            attribute tps1Percentage : PercentQuantity;
            attribute tps2Percentage : PercentQuantity;
        }

        // 3. ECU Internal Signals (L1 / L2 / L3 & User Functions)
        item def TorqueDemand {
            doc
            /* Internal ECU absolute `requestedTorque` passed from L1 arbitration through L2 safe-state enforcement to the output stage. */
            attribute requestedTorque : TorqueQuantity;
        }

        item def TorqueExcessFlag {
            doc
            /* Boolean L2 comparison output (`excessDetected`) indicating whether estimated actual torque exceeds permissible torque. */
            attribute excessDetected : Boolean;
        }

        item def TorqueMonitorStatus {
            doc
            /* Observable L2 torque-monitoring diagnostic snapshot (`permissibleTorque`, `actualTorque`, `excessDetected`). */
            attribute permissibleTorque : TorqueQuantity;
            attribute actualTorque : TorqueQuantity;
            attribute excessDetected : Boolean;
        }

        item def SafeStateRequest {
            doc
            /* Confirmed L1/L2 fault reaction request (`requested`) commanding transition to Stage 1 (`TorqueLimited`) or higher safe state. */
            attribute requested : Boolean;
        }

        item def PedalFaultStatus {
            doc
            /* Confirmed dual-channel pedal sensor fault status (`faultConfirmed`) from `l1InputDiagnostics` (`UF-04`) to `l1Control` (`UF-05`, `UF-06`). */
            attribute faultConfirmed : Boolean;
        }

        item def ThrottleFaultStatus {
            doc
            /* Confirmed throttle position sensor or actuator fault status (`faultConfirmed`) from `l2Monitor` (`UF-10`) to `l2Reaction` (`UF-03`). */
            attribute faultConfirmed : Boolean;
        }

        item def ExternalRequestFaultStatus {
            doc
            /* Confirmed faulty or timed-out external torque-request status (`faultConfirmed`) from `l2Monitor` (`UF-11`) to `l1Control` (`UF-06`). */
            attribute faultConfirmed : Boolean;
        }

        item def BrakeCruiseFaultStatus {
            doc
            /* Confirmed brake-switch or cruise-lever sensor fault status (`faultConfirmed`, `cruiseControlSwitchedOff`; EGAS SReq-03, `SYSR-18`). */
            attribute faultConfirmed : Boolean;
            attribute cruiseControlSwitchedOff : Boolean;
        }

        item def PowerProgrammingFaultStatus {
            doc
            /* Confirmed ROM/program-flow integrity or power-supply fault status (`faultConfirmed`, `bootBlockOrShutoffActive`; EGAS SReq-06, `SYSR-20`). */
            attribute faultConfirmed : Boolean;
            attribute bootBlockOrShutoffActive : Boolean;
        }

        item def StartupSelfTestStatus {
            doc
            /* Pre-start Level 3 self-test result (`shutdownPathTestPassed`, `romIntegrityTestPassed`, `engineStartPermitted`; EGAS_e403, e404, e642). */
            attribute shutdownPathTestPassed : Boolean;
            attribute romIntegrityTestPassed : Boolean;
            attribute engineStartPermitted : Boolean;
        }

        item def InjectionCutOffRequest {
            doc
            /* Stage 2 Safe State (`FuelCutOff`) request (`icoRequested`, `irreversible`) from `l2Monitor` through `l2Reaction` to `l2Output` (EGAS_e34, `FSR-05`, `SYSR-09`). */
            attribute icoRequested : Boolean;
            attribute irreversible : Boolean;
        }

        item def ShutOffRequest {
            doc
            /* Stage 3 Safe State (`FullCutOff`) independent power-output-stage shut-off request (`requested`) from `l3Monitor` directly to `l2Output` (`FSR-07`, `SYSR-04`). */
            attribute requested : Boolean;
        }

        // 4. Shared Driver Boundary Port Definitions (decouples Needs_Stakeholder from Ctx_Context)
        port def DriverPedalActuationPort {
            doc
            /* Boundary port receiving mechanical accelerator pedal actuation from `driver` into `accelerationPedal`. */
            in item actuation : DriverPedalActuation;
        }

        port def DriverBrakeActuationPort {
            doc
            /* Context-level mechanical interface from `driver` to the external `brake` system. */
            in item actuation : DriverBrakeActuation;
        }

        port def IgnitionInputPort {
            doc
            /* Boundary port receiving physical Terminal 15 ignition switch status (`SYSR-19`). */
            in item ignition : IgnitionSignal;
        }

        port def VehicleSpeedPort {
            doc
            /* Boundary port receiving longitudinal vehicle speed from chassis/ESP ECU (`Shr-05`, `val-Shr-05`). */
            in item speedData : VehicleSpeedData;
        }
    } // package EgasArch_Common_Signals
    package EgasArch_Obj_Objective {
        doc
        /* SPES 2020 Requirements Viewpoint (RV) item-level goal model defining the operational system objectives (`SafeTorqueObjective`, `ResponsiveTorqueObjective`) of the EGAS product itself. Project/methodology objectives (`OBJ-PRJ-01`–`05`) are governed separately in `06_Architecture_Governance`. Establishes problem-space mission intent—centralized safety-first arbitration of conflicting torque requests—before stakeholder concerns, safety goals, or technical requirements are derived. */
        private import EgasArch_Common_Foundation::*;

        @AbstractionScope {
            fidelity = FidelityLevel::conceptual;
            excludedDomains = (
                ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434,
            );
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
    package EgasArch_Needs_Concern {
        doc
        /* SPES 2020 RV operational stakeholder concern model defining 6 EGAS item concerns (`Concern-01`–`06`), their derivation from system objectives, and explicit inter-concern `#GoalConflict` / `#GoalContribution` relationships. Architecture/methodology concerns (`AC-01`–`05`) live separately in `06_Architecture_Governance`. Translates strategic objectives into stakeholder-specific risk and quality concerns and documents why safety overrides drivability when conflicts occur. */
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Obj_Objective::*;
        private import EgasArch_Needs_Stakeholder::*;
        private import EgasArch_Ctx_Context::egasContext;
        private import RequirementDerivation::*;

        @AbstractionScope {
            fidelity = FidelityLevel::conceptual;
            excludedDomains = (
                ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
            role = ToolArtifactRole::requirementSpecification;
        }

        // hard concerns refine SafeTorqueObjective, soft concerns refine ResponsiveTorqueObjective
        concern <'Concern-01'> unintendedAccelerationConcern {
            doc
            /* Safety concern held by `Driver` and `SafetyRegulator` that the engine must not accelerate without a driver request. */
            subject egasSystem :> egasContext.egas;
            stakeholder driver : Driver;
            stakeholder safetyRegulator : SafetyRegulator;
        }

        concern <'Concern-02'> hardwareFailureConcern {
            doc
            /* Safety concern held by `SafetyRegulator` that sensor, actuator, or controller hardware faults shall not cause unintended acceleration and shall guarantee a safe state. */
            subject egasSystem :> egasContext.egas;
            stakeholder safetyRegulator : SafetyRegulator;
        }

        concern <'Concern-03'> functionalSafetyConcern {
            doc
            /* Regulatory compliance concern held by `SafetyRegulator` requiring demonstrable conformance to ISO 26262 so faults do not injure occupants. */
            subject egasSystem :> egasContext.egas;
            stakeholder safetyRegulator : SafetyRegulator;
        }

        concern <'Concern-04'> torqueArbitrationConcern {
            doc
            /* Control-authority concern held by `Driver` and `PlatformEngineer` that conflicting torque requests and simultaneous brake/accelerator inputs shall preserve driver control. */
            subject egasSystem :> egasContext.egas;
            stakeholder driver : Driver;
            stakeholder platformEngineer : PlatformEngineer;
        }

        concern <'Concern-05'> preciseControlConcern {
            doc
            /* Nominal control-accuracy concern held by `Driver` that engine torque shall track requested torque with small error and minimal delay. */
            subject egasSystem :> egasContext.egas;
            stakeholder driver : Driver;
        }

        concern <'Concern-06'> drivabilityAndResponseConcern {
            doc
            /* Nominal drivability concern held by `Driver` that vehicle propulsion shall respond immediately and predictably to pedal input without jerk. */
            subject egasSystem :> egasContext.egas;
            stakeholder driver : Driver;
        }

        #GoalConflict dependency arbitrationConflictsDrivability
            from torqueArbitrationConcern
            to drivabilityAndResponseConcern {
            doc
            /* Goal conflict recording that immediate brake-override torque limiting introduces vehicle jerk. */
        }
        #GoalConflict dependency hardwareFailureConflictsDrivability
            from hardwareFailureConcern
            to drivabilityAndResponseConcern {
            doc
            /* Goal conflict recording that fault reactions (limp-home, ICO, or full cut-off) cause abrupt torque reduction and jerk. */
        }
        #GoalContribution dependency preciseControlSupportsDrivability
            from preciseControlConcern
            to drivabilityAndResponseConcern {
            doc
            /* Positive goal contribution indicating that tight steady-state torque tracking and low overshoot reduce acceleration/deceleration jerk. */
        }

        #derivation connection unintendedAccelerationFromSafeTorque {
            end #original egasObjective ::> SafeTorqueObjective;
            end #derive concern ::> unintendedAccelerationConcern;
        }

        #derivation connection hardwareFailureFromSafeTorque {
            end #original egasObjective ::> SafeTorqueObjective;
            end #derive concern ::> hardwareFailureConcern;
        }

        #derivation connection functionalSafetyFromSafeTorque {
            end #original egasObjective ::> SafeTorqueObjective;
            end #derive concern ::> functionalSafetyConcern;
        }

        #derivation connection torqueArbitrationFromSafeTorque {
            end #original egasObjective ::> SafeTorqueObjective;
            end #derive concern ::> torqueArbitrationConcern;
        }

        #derivation connection preciseControlFromResponsiveTorque {
            end #original egasObjective ::> ResponsiveTorqueObjective;
            end #derive concern ::> preciseControlConcern;
        }

        #derivation connection drivabilityAndResponseFromResponsiveTorque {
            end #original egasObjective ::> ResponsiveTorqueObjective;
            end #derive concern ::> drivabilityAndResponseConcern;
        }
    } // package EgasArch_Needs_Concern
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
    package EgasArch_Safety_Goal {
        doc
        /* ISO 26262-3 Clause 6 Hazard Analysis & Risk Assessment (HARA) and Safety Goal package defining 4 hazardous events (`haraSz01`–`04`) and Safety Goal `SG-01` (`UnintendedAccelerationGoal`, ASIL B). Establishes the authoritative top-level functional safety target (`SZ-01`), FTTI, and allowable safe states (`TorqueLimited`, `FuelCutOff`, `FullCutOff`) for the EGAS item. */
        private import RequirementDerivation::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Faults::*;
        private import EgasArch_Ctx_Context::*;
        private import EgasArch_Needs_Concern::*;
        private import ScalarValues::*;

        @AbstractionScope {
            fidelity = FidelityLevel::quantitativeAnalytical;
            excludedDomains = (
                ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434,
                ExclusionDomainKind::quantitativeFitPmhf,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
            role = ToolArtifactRole::requirementSpecification;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::safetyCritical;
            requiresExternalValidation = true;
        }

        #hara item haraSz01 {
            doc
            /* Safety-relevant hazardous event (`EGAS-e83`) for unintended vehicle acceleration rated `S2 / E4 / C2 -> ASIL B` per ISO 26262-3 Table 4. */
            attribute :>> hazard = "Unintended vehicle acceleration";
            attribute :>> asil = AsilLevel::B;
            attribute :>> rating {
                attribute :>> severity = SeverityClass::S2;
                attribute :>> exposure = ExposureClass::E4;
                attribute :>> controllability = ControllabilityClass::C2;
                @SourceRef {
                    document = "ISO 26262-3:2018";
                    itemId = "Table 4";
                }
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = "EGAS-e83";
            }
        }

        #hara item haraSz02 {
            doc
            /* Excluded QM hazardous event (`EGAS-e84`, `EGAS-e88`) for missing vehicle acceleration. */
            attribute :>> hazard = "Missing vehicle acceleration";
            attribute :>> asil = AsilLevel::QM;
            attribute :>> exclusionReason =
                "Controllable by the driver, so excluded from consideration.";
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e84", "EGAS-e88",);
            }
        }

        #hara item haraSz03 {
            doc
            /* Excluded QM hazardous event (`EGAS-e85`, `EGAS-e88`) for unintended vehicle deceleration. */
            attribute :>> hazard = "Unintended vehicle deceleration";
            attribute :>> asil = AsilLevel::QM;
            attribute :>> exclusionReason =
                "Controllable by the driver, so excluded from consideration.";
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e85", "EGAS-e88",);
            }
        }

        #hara item haraSz04 {
            doc
            /* Excluded QM hazardous event (`EGAS-e86`, `EGAS-e88`) for missing vehicle deceleration. */
            attribute :>> hazard = "Missing vehicle deceleration";
            attribute :>> asil = AsilLevel::QM;
            attribute :>> exclusionReason =
                "Controllable by the driver, so excluded from consideration.";
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e86", "EGAS-e88",);
            }
        }

        #sg requirement <sg01> UnintendedAccelerationGoal {
            doc
            /* Top-level ISO 26262 Safety Goal (`SZ-01`, ASIL B) to prevent unintended vehicle acceleration within `sg01Ftti` by transitioning to `TorqueLimited`, `FuelCutOff`, or `FullCutOff`. Serves as the single authoritative safety root governing all FSRs, TSRs, L2 SUD requirements, safety mechanisms, and vehicle-level safety validation. */
            frame unintendedAccelerationConcern;

            subject egasSystem :> egasContext.egas;
            :>> safetyGoalId = "SZ-01";
            :>> ftti = EgasArch_Common_Catalog::SafetyTargets::sg01Ftti;
            :>> hazardousEvent = haraSz01;
            :>> asil = hazardousEvent.asil;
            :>> safeState = (
                egasSystem.behavior.safeState.torqueLimited,
                egasSystem.behavior.safeState.fuelCutOff, egasSystem.behavior.safeState.fullCutOff,
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = "EGAS-e87";
            }
        }

        // Derivation traceability: Safety Concerns -> Safety Goal (SG-01)
        #derivation connection sg01FromUnintendedAcceleration {
            end #original concern ::> unintendedAccelerationConcern;
            end #derive requirement ::> sg01;
        }

        #derivation connection sg01FromHardwareFailure {
            end #original concern ::> hardwareFailureConcern;
            end #derive requirement ::> sg01;
        }

        #derivation connection sg01FromTorqueArbitration {
            end #original concern ::> torqueArbitrationConcern;
            end #derive requirement ::> sg01;
        }

        // Failure -> SafetyGoal (FailureViolation; owned here to keep 00_Common -> 01_Requirements unidirectional)
        connection fail01ViolatesSg01 : FailureViolation connect failUnintendedTorque to sg01;
        connection fail02ViolatesSg01 : FailureViolation connect failLossOfThrottleControl to sg01;
        connection fail03ViolatesSg01 : FailureViolation connect failControllerUnresponsive to sg01;
    } // package EgasArch_Safety_Goal
    package EgasArch_Ctx_Context {
        doc
        /* SPES 2020 Requirements Viewpoint operational context model defining the EGAS System of Interest (`egasContext.egas`), its 3 internal subsystems (`accelerationPedal`, `ecu`, `throttleValve`), 8 external boundary ports, 7 external actors, top-level vehicle/safe states, and context-level item flows aligned with EGAS v6.0 Fig 1. Fixes the authoritative system boundary and subject targets (`egas`, `accelerationPedal`, `ecu`, `throttleValve`) inherited by all requirements, use cases, functional models, and logical black-box/white-box architectures. */
        private import EgasArch_Common_Signals::*;
        private import EgasArch_Needs_Stakeholder::Driver;
        private import EgasArch_Beh_Behavior::*;
        private import EgasArch_Common_Foundation::*;

        @AbstractionScope {
            fidelity = FidelityLevel::logicalDiscrete;
            excludedDomains = (
                ExclusionDomainKind::continuousPlantPhysics,
                ExclusionDomainKind::manufacturingService,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,);
            role = ToolArtifactRole::architectureStructure;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::simulationBoundary;
            requiresExternalValidation = true;
        }

        // Port Definitions (Reused 2+ times within EgasArch_Ctx_Context)

        port def AccelerationInputPort {
            doc
            /* Internal EGAS port carrying dual-channel pedal position (`PVS1`, `PVS2`) from `accelerationPedal` to `ecu`. */
            in item pedalPosition : AccelerationPedalPosition;
        }

        port def ThrottleControlPort {
            doc
            /* Bidirectional internal EGAS port between `ecu` and `throttleValve` carrying `out command` (`ThrottleControlCommand`) and `in feedback` (`TPS1`/`TPS2`). */
            out item command : ThrottleControlCommand;
            in item feedback : ThrottlePositionFeedback;
        }

        port def CruiseControlPort {
            doc
            /* Boundary port receiving optional cruise control lever requests from `ccLever` into `ecu` (EGAS v6.0 Fig 1). */
            in item ccRequest : CruiseControlRequest;
        }

        port def BrakeInputPort {
            doc
            /* Boundary port receiving redundant brake pressure and switch signals (`BrakePedalPosition`) from `brake` into `ecu`. */
            in item brakePosition : BrakePedalPosition;
        }

        port def SensorInputPort {
            doc
            /* Boundary port receiving physical engine sensor data (`engineSpeed`, `intakeAirMassFlow`) from `engine` into `ecu`. */
            in item engineSensor : EngineSensorData;
        }

        port def TorqueInterventionPort {
            doc
            /* Boundary port receiving E2E-protected `TorqueInterventionRequest` messages from external ECUs (TCU, ESP, AC) into `ecu`. */
            in item torqueRequest : TorqueInterventionRequest;
        }

        port def AirIntakePort {
            doc
            /* Boundary port outputting regulated `IntakeAirFlow` from `throttleValve` to `engine`. */
            out item airFlow : IntakeAirFlow;
        }

        port def FuelCommandPort {
            doc
            /* Boundary port outputting `FuelIgnitionCommand` from `ecu` to `fuelSystem`. */
            out item fuelCommand : FuelIgnitionCommand;
        }

        port def DashboardPort {
            doc
            /* Boundary port outputting optical `DashboardWarning` signals from `ecu` to `dashboard` HMI (EGAS_e52). */
            out item warning : DashboardWarning;
        }

        // Top-level Vehicle States (SafeState imported from FunctionalSafetySemanticLibrary::Types)
        state def OffState {
            doc
            /* Top-level vehicle/EGAS inactive state (ignition off, engine stopped). */
        }
        state def DrivingState {
            doc
            /* Top-level nominal operational state covering fault-free driver demand, external torque reduction, and brake override. */
        }
        state def TorqueLimited :> SafeState {
            doc
            /* Stage 1 Safe State (Limp-Home): Caps torque <= 50 N*m while keeping low-speed drivability. */
        }
        state def FuelCutOff :> SafeState {
            doc
            /* Stage 2 Safe State (L2 SW ICO): Cuts fuel injection when throttle/air-path control is lost. */
        }
        state def FullCutOff :> SafeState {
            doc
            /* Stage 3 Safe State (L3 HW Shut-Off): Independent ASIC cuts power stage and latches engine stop. */
        }

        // System Context Usage (EGAS-System + External Environment, EGAS v6.0 Fig 1)
        part egasContext {
            doc
            /* Operational system context aligned with EGAS v6.0 Fig 1, connecting the EGAS System of Interest (`egas`) to 7 external actors via 9 typed context-level item flows. Establishes a single unambiguous boundary shared across Requirements, Functional, and Logical viewpoints. */

            // System of Interest: EGAS-System (EGAS v6.0 Fig 1 dashed boundary)
            part egas {
                doc
                /* System of Interest (SoI) matching the EGAS v6.0 Fig 1 dashed boundary, exposing 8 external ports and composed of 3 internal subsystems (`accelerationPedal`, `ecu`, `throttleValve`) plus observable fault events and `EgasBehavior`. Defines the authoritative black-box boundary and Layer-0 subject for system-level requirements, scenarios, and V&V. */

                // System Boundary Ports
                port driverPedalInput : DriverPedalActuationPort;
                port cruiseControlInput : CruiseControlPort;
                port brakeInput : BrakeInputPort;
                port sensorInput : SensorInputPort;
                port torqueIntervention : TorqueInterventionPort;
                port airIntake : AirIntakePort;
                port fuelCommand : FuelCommandPort;
                port dashboardOutput : DashboardPort;
                port ignitionInput : IgnitionInputPort;
                port vehicleSpeedInput : VehicleSpeedPort;

                // Internal Subsystems (EGAS_e75~e77)
                part accelerationPedal {
                    doc
                    /* Internal EGAS subsystem (`EGAS_e75`, SReq-01) transducing mechanical driver pedal actuation into redundant dual-channel `PVS1`/`PVS2` signals for the ECU. Isolated as an SoI subsystem because EGAS v6.0 allocates `FSR-01` and `SYSR-16` directly to the pedal sensor assembly. */
                    port driverInput : DriverPedalActuationPort;
                    port pedalOutput : ~AccelerationInputPort;
                }

                part ecu {
                    doc
                    /* Internal EGAS Engine Control Unit subsystem (`EGAS_e76`, SReq-03–07) performing torque arbitration, diagnostics, and 3-Level Monitoring (L1/L2/L3). Primary computation and safety-reaction subsystem hosting most technical safety requirements and ECU-scoped verifications. */
                    port torqueMonitor {
                        doc
                        /* Internal ECU observability port exposing `TorqueMonitorStatus` (permissible vs. actual torque and excess flag). */
                        out item monitorStatus : TorqueMonitorStatus;
                    }
                    port accelerationInput : AccelerationInputPort;
                    port throttleControl : ThrottleControlPort;
                    port cruiseControlInput : CruiseControlPort;
                    port brakeInput : BrakeInputPort;
                    port sensorInput : SensorInputPort;
                    port torqueIntervention : TorqueInterventionPort;
                    port fuelCommand : FuelCommandPort;
                    port dashboardOutput : DashboardPort;
                    port ignitionInput : IgnitionInputPort;
                    port vehicleSpeedInput : VehicleSpeedPort;
                }

                part throttleValve {
                    doc
                    /* Internal EGAS subsystem (`EGAS_e77`, SReq-02) actuating intake airflow per ECU commands and returning redundant dual-channel `TPS1`/`TPS2` feedback. Isolated as an SoI subsystem because EGAS v6.0 allocates `FSR-02` and `SYSR-17` directly to the throttle valve assembly. */
                    port throttleControl : ~ThrottleControlPort;
                    port airIntake : AirIntakePort;
                }

                // Boundary Port Delegations
                bind driverPedalInput = accelerationPedal.driverInput;
                bind cruiseControlInput = ecu.cruiseControlInput;
                bind brakeInput = ecu.brakeInput;
                bind sensorInput = ecu.sensorInput;
                bind torqueIntervention = ecu.torqueIntervention;
                bind airIntake = throttleValve.airIntake;
                bind fuelCommand = ecu.fuelCommand;
                bind dashboardOutput = ecu.dashboardOutput;
                bind ignitionInput = ecu.ignitionInput;
                bind vehicleSpeedInput = ecu.vehicleSpeedInput;

                // Internal Subsystem Interconnections (Fig 1)
                connect accelerationPedal.pedalOutput to ecu.accelerationInput;
                connect ecu.throttleControl to throttleValve.throttleControl;

                // Observable System Fault / Mode Events
                event occurrence unintendedAcceleration : UnintendedAccelerationEvent;
                event occurrence sensorOrActuatorFault : SensorOrActuatorFaultEvent;
                event occurrence externalRequestFault : ExternalRequestFaultEvent;
                event occurrence controllerFault : ControllerFaultEvent;
                event occurrence interventionReleased : InterventionReleasedEvent;

                exhibit state behavior : EgasBehavior;
            }

            // External Actors / Systems (Outside EGAS-System Boundary, Fig 1)
            part driver : Driver;

            part ccLever [0..1] {
                doc
                /* Optional external cruise control lever actor (EGAS v6.0 Fig 1). */
                port ccOutput : ~CruiseControlPort;
            }

            part brake {
                doc
                /* External vehicle brake system/switch actor converting driver brake actuation into `BrakePedalPosition` (EGAS v6.0 Fig 1). */
                port driverInput : DriverBrakeActuationPort;
                port brakeOutput : ~BrakeInputPort;
            }

            part externalEcu {
                doc
                /* External vehicle ECU actor (e.g., TCU, ESP, AC, ACC) issuing torque intervention requests and vehicle speed over CAN (EGAS v6.0 Fig 1). */
                port requestOutput : ~TorqueInterventionPort;
                port vehicleSpeedOutput : ~VehicleSpeedPort;
            }

            part ignitionSwitch {
                doc
                /* External physical Terminal 15 ignition switch actor supplying ignition on/off state (`SYSR-19`). */
                port ignitionOutput : ~IgnitionInputPort;
            }

            part engine {
                doc
                /* External combustion engine and torque-affecting sensor actor receiving `IntakeAirFlow` and supplying `EngineSensorData` (EGAS v6.0 Fig 1). */
                port sensorOutput : ~SensorInputPort;
                port airInput : ~AirIntakePort;
            }

            part fuelSystem {
                doc
                /* External fuel injection and ignition actuator system receiving `FuelIgnitionCommand` from `ecu` (EGAS v6.0 Fig 1). */
                port commandInput : ~FuelCommandPort;
            }

            part dashboard {
                doc
                /* External instrument cluster HMI actor displaying optical `DashboardWarning` alerts to the driver (EGAS_e52). */
                port warningInput : ~DashboardPort;
            }

            // Context-Level Item Flows
            flow of DriverPedalActuation
                from driver.P_pedalActuation.actuation to egas.driverPedalInput.actuation;
            flow of DriverBrakeActuation
                from driver.P_brakeActuation.actuation to brake.driverInput.actuation;
            flow of BrakePedalPosition
                from brake.brakeOutput.brakePosition to egas.brakeInput.brakePosition;
            flow of CruiseControlRequest
                from ccLever.ccOutput.ccRequest to egas.cruiseControlInput.ccRequest;
            flow of TorqueInterventionRequest
                from externalEcu.requestOutput.torqueRequest
                to egas.torqueIntervention.torqueRequest;
            flow of EngineSensorData
                from engine.sensorOutput.engineSensor to egas.sensorInput.engineSensor;
            flow of IntakeAirFlow from egas.airIntake.airFlow to engine.airInput.airFlow;
            flow of FuelIgnitionCommand
                from egas.fuelCommand.fuelCommand to fuelSystem.commandInput.fuelCommand;
            flow of DashboardWarning
                from egas.dashboardOutput.warning to dashboard.warningInput.warning;
            flow of IgnitionSignal
                from ignitionSwitch.ignitionOutput.ignition to egas.ignitionInput.ignition;
            flow of VehicleSpeedData
                from externalEcu.vehicleSpeedOutput.speedData to egas.vehicleSpeedInput.speedData;
        }
    } // package EgasArch_Ctx_Context
    package EgasArch_Shr_Requirement {
        doc
        /* Stakeholder Requirements (SHR) package defining 5 nominal, arbitration, and process compliance requirements (`Shr-01`–`05`) derived from stakeholder concerns. Separates non-safety stakeholder needs and ISO 26262 process compliance (`#shr`) from functional safety requirements (`#fsr` in `03_2_Shr_Fsr`) for clean V-Model validation. */
        private import RequirementDerivation::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Needs_Concern::*;
        private import EgasArch_Ctx_Context::*;

        @AbstractionScope {
            fidelity = FidelityLevel::quantitativeAnalytical;
            excludedDomains = (
                ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
            role = ToolArtifactRole::requirementSpecification;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::nominalPerformance;
            requiresExternalValidation = true;
        }

        // Nominal & Process Stakeholder Requirements (#shr from SystemArchitectureSemanticLibrary;
        // Functional Safety Requirements are separated in EgasArch_Shr_Fsr)

        #shr requirement <'Shr-01'> SteadyStatePrecisionRequirement {
            doc
            /* Stakeholder requirement mandating that delivered engine torque track requested torque in steady state with small error and small overshoot (legacy SHR-02, SHR-02-1). Captures driver expectations for accurate, smooth propulsion control during nominal driving. */
            subject egasSystem :> egasContext.egas;

            @GoalData {
                kind = GoalKind::soft;
            }
            @SourceRef {
                document = "Legacy SHR-02-1 (Tier 1 supplier interview)";
            }
        }

        #shr requirement <'Shr-02'> TorqueInterventionRequirement {
            doc
            /* Stakeholder requirement mandating that valid external ECU torque-reduction requests reduce air, fuel, and ignition commands within `interventionResponseBudget` and restore driver demand on release (legacy SHR-04). Ensures vehicle stability and transmission systems (ESP, TCU, AC) can safely coordinate torque reductions with EGAS. */

            subject egasSystem :> egasContext.egas;

            @GoalData {
                kind = GoalKind::hard;
                refinement = GoalRefinementKind::AND;
            }
            @SourceRef {
                document = "Legacy SHR-04 (chassis control meeting minutes)";
            }
        }

        #shr requirement <'Shr-03'> PedalResponseRequirement {
            doc
            /* Stakeholder requirement mandating that air and fuel commands respond to accelerator pedal input within `pedalResponseBudget`, while yielding to safety reactions in `EgasArch_Shr_Fsr` (legacy SHR-08). Ensures responsive, predictable longitudinal drivability without compromising safety priority. */

            subject egasSystem :> egasContext.egas;

            @GoalData {
                kind = GoalKind::soft;
            }
            @SourceRef {
                document = "Legacy SHR-08 (vehicle dynamics and ergonomics guidelines)";
            }
        }

        #shr requirement <'Shr-04'> FunctionalSafetyComplianceRequirement {
            doc
            /* Process stakeholder requirement mandating that EGAS system development conform to ISO 26262 for the ASIL of `SG-01` (ASIL B; `EGAS-e90`, legacy SHR-P01). Establishes the regulatory lifecycle compliance obligation audited via work-product inspection. */
            subject egasSystem :> egasContext.egas;

            frame functionalSafetyConcern;

            @GoalData {
                kind = GoalKind::hard;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = "EGAS-e90";
            }
        }

        #shr requirement <'Shr-05'> BrakeOverrideRequirement {
            doc
            /* Hard stakeholder requirement mandating order-independent brake priority over accelerator/cruise propulsion demand while moving, limiting propulsion to a controllable maximum (EGAS 10.1.2.4). Guarantees driver braking authority overrides conflicting propulsion inputs regardless of actuation sequence. */
            subject egasSystem :> egasContext.egas;

            @GoalData {
                kind = GoalKind::hard;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247",);
            }
        }

        // Derivation traceability: Concerns -> Stakeholder Requirements
        #derivation connection precisionShrFromConcern {
            end #original requirement ::> preciseControlConcern;
            end #derive requirement ::> SteadyStatePrecisionRequirement;
        }

        #derivation connection interventionShrFromConcern {
            end #original requirement ::> torqueArbitrationConcern;
            end #derive requirement ::> TorqueInterventionRequirement;
        }

        #derivation connection pedalResponseShrFromConcern {
            end #original requirement ::> drivabilityAndResponseConcern;
            end #derive requirement ::> PedalResponseRequirement;
        }

        #derivation connection complianceShrFromConcern {
            end #original requirement ::> functionalSafetyConcern;
            end #derive requirement ::> FunctionalSafetyComplianceRequirement;
        }

        #derivation connection brakeOverrideShrFromConcern {
            end #original requirement ::> torqueArbitrationConcern;
            end #derive requirement ::> BrakeOverrideRequirement;
        }
    } // package EgasArch_Shr_Requirement
    package EgasArch_Shr_Fsr {
        doc
        /* Functional Safety Requirements (FSR-01 through FSR-07) derived from SG-01, specifying ISO 26262-3 Clause 7 safety concept requirements mapped to EGAS v6.0 SReq-01 through SReq-07. Bridges the top-level vehicle Safety Goal (SG-01, ASIL B, FTTI = 1 s) to allocatable system-level Technical Safety Requirements (SYSR/TSR) by partitioning safety responsibilities across sensors, external ECU communication, actuators, central functional monitoring (Level 2), and independent controller monitoring (Level 3). */
        private import RequirementDerivation::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Catalog::RequirementTargets::limpHomeTorqueLimit;
        private import EgasArch_Safety_Goal::*;
        private import EgasArch_Beh_Behavior::*;
        private import EgasArch_Ctx_Context::*;

        @AbstractionScope {
            fidelity = FidelityLevel::quantitativeAnalytical;
            excludedDomains = (
                ExclusionDomainKind::dualPointLatentFaults,
                ExclusionDomainKind::cybersecurityIso21434,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
            role = ToolArtifactRole::requirementSpecification;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::safetyCritical;
            requiresExternalValidation = false;
        }

        // Functional Safety Requirements (ISO 26262-3 Cl.7, #fsr from FunctionalSafetySemanticLibrary)

        #fsr requirement <'FSR-01'> fsr01_PedalSensorPlausibility {
            doc
            /* EGAS SReq-01 — The accelerator pedal sensor assembly shall provide redundant, plausibility-checkable signals to enable fault detection of driver demand. Prevents a single-point accelerator pedal sensor failure from producing an undetected erroneous driver torque demand that could cause unintended acceleration (SG-01). */

            subject pedal :> egasContext.egas.accelerationPedal;
            :>> safetyGoal = sg01;
            :>> asil = safetyGoal.asil;
            :>> ftti = safetyGoal.ftti;

            #derivation connection fsr01FromSg01 {
                end #original requirement ::> sg01;
                end #derive requirement ::> fsr01_PedalSensorPlausibility;
            }

            @GoalData {
                kind = GoalKind::hard;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e95", "EGAS-e105",);
            }
        }

        #fsr requirement <'FSR-02'> fsr02_ThrottleSensorPlausibility {
            doc
            /* EGAS SReq-02 — The throttle valve sensor assembly (gasoline air-measured systems) shall provide redundant, plausibility-checkable position signals to enable fault detection. Ensures that actual throttle opening can be independently verified against commanded air charge, preventing undetected throttle-position drift from causing excess engine torque (SG-01). */

            subject throttle :> egasContext.egas.throttleValve;
            :>> safetyGoal = sg01;
            :>> asil = safetyGoal.asil;
            :>> ftti = safetyGoal.ftti;

            #derivation connection fsr02FromSg01 {
                end #original requirement ::> sg01;
                end #derive requirement ::> fsr02_ThrottleSensorPlausibility;
            }

            @GoalData {
                kind = GoalKind::hard;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e112",);
            }
        }

        #fsr requirement <'FSR-03'> fsr03_SensorSystemFaultDetection {
            doc
            /* EGAS SReq-03 — The engine control unit shall detect faults in torque-affecting sensors (accelerator pedal, throttle position, brake, cruise lever, etc.) via plausibility checks and, once confirmed, enter the applicable limp-home or safe state within the FTTI of SG-01. Guarantees timely containment of faulty sensor inputs by transitioning to a controllable degraded state (bounded by limpHomeTorqueLimit) or full safe state before hazardous vehicle acceleration develops. */

            subject ecu :> egasContext.egas.ecu;
            :>> safetyGoal = sg01;
            :>> asil = safetyGoal.asil;
            :>> ftti = safetyGoal.ftti;
            ref state :>> safeState [1..*] : SafeState;
            attribute torqueLimit : TorqueQuantity = limpHomeTorqueLimit;

            #derivation connection fsr03FromSg01 {
                end #original requirement ::> sg01;
                end #derive requirement ::> fsr03_SensorSystemFaultDetection;
            }

            @GoalData {
                kind = GoalKind::hard;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e107", "EGAS-e445", "EGAS-e446", "EGAS-e447", "EGAS-e448", "EGAS-e449",
                    "EGAS-e450", "EGAS-e451", "EGAS-e452", "EGAS-e453", "EGAS-e454", "EGAS-e455",
                    "EGAS-e456", "EGAS-e457", "EGAS-e458", "EGAS-e459", "EGAS-e460", "EGAS-e461",
                    "EGAS-e462", "EGAS-e463", "EGAS-e464", "EGAS-e465", "EGAS-e468", "EGAS-e469",
                    "EGAS-e470", "EGAS-e471", "EGAS-e472", "EGAS-e473", "EGAS-e474", "EGAS-e475",
                    "EGAS-e476", "EGAS-e477", "EGAS-e478", "EGAS-e479", "EGAS-e480", "EGAS-e481",
                    "EGAS-e482", "EGAS-e483", "EGAS-e484", "EGAS-e485", "EGAS-e486", "EGAS-e487",
                    "EGAS-e504", "EGAS-e505", "EGAS-e506",
                );
            }
        }

        #fsr requirement <'FSR-04'> fsr04_ExternalTorqueRequestProtection {
            doc
            /* EGAS SReq-04 — The engine control unit shall protect torque-affecting requests received from external ECUs (e.g., cruise control, ESP, AC, transmission) in the ECU network by checking transmission path and actuality, and inhibit faulty or missing torque-increasing requests within the FTTI of SG-01. Prevents corrupted, stale, or erroneous torque-increasing commands arriving over vehicle buses from causing unintended acceleration while preserving nominal torque reductions for stability systems. */

            subject ecu :> egasContext.egas.ecu;
            :>> safetyGoal = sg01;
            :>> asil = safetyGoal.asil;
            :>> ftti = safetyGoal.ftti;
            ref state :>> safeState [1] : TorqueLimited;

            #derivation connection fsr04FromSg01 {
                end #original requirement ::> sg01;
                end #derive requirement ::> fsr04_ExternalTorqueRequestProtection;
            }

            @GoalData {
                kind = GoalKind::hard;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e51", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e495", "EGAS-e496",
                    "EGAS-e508", "EGAS-e509",
                );
            }
        }

        #fsr requirement <'FSR-05'> fsr05_ActuatorErrorDetection {
            doc
            /* EGAS SReq-05 — The engine control unit shall detect actuator errors (e.g., throttle-valve regulator/clamping/output-stage faults, fuel quantity faults) via plausibility checks and transition to the safe state (e.g., irreversible ICO and throttle actuator currentless) within the FTTI of SG-01. Contains mechanical or electrical actuator sticking and over-delivery faults where ordinary torque limitation is insufficient, requiring immediate propulsion cut-off (FuelCutOff) to uphold SG-01. */

            subject ecu :> egasContext.egas.ecu;
            :>> safetyGoal = sg01;
            :>> asil = safetyGoal.asil;
            :>> ftti = safetyGoal.ftti;
            ref state :>> safeState [1] : FuelCutOff;

            #derivation connection fsr05FromSg01 {
                end #original requirement ::> sg01;
                end #derive requirement ::> fsr05_ActuatorErrorDetection;
            }

            @GoalData {
                kind = GoalKind::hard;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489", "EGAS-e490", "EGAS-e491",
                    "EGAS-e492", "EGAS-e493",
                );
            }
        }

        #fsr requirement <'FSR-06'> fsr06_TorqueExcessSafeState {
            doc
            /* EGAS SReq-06 — The engine control unit shall implement an independent safety concept (central functional monitoring) that detects and confirms impermissible high driving torque or unintended acceleration, monitors programming and power supply, supports independent safe engine stop on ignition off (T15=off), transitions to a safe state within the FTTI of SG-01, and informs the driver when required. Establishes the core EGAS Level 2 functional monitoring safety barrier so that Level 1 propulsion control errors cannot result in sustained excess torque, uncontrolled ignition-off run-on, or silent degradation without driver indication. */

            subject ecu :> egasContext.egas.ecu;
            :>> safetyGoal = sg01;
            :>> asil = safetyGoal.asil;
            :>> ftti = safetyGoal.ftti;
            ref state :>> safeState [1..*] : SafeState;

            #derivation connection fsr06FromSg01 {
                end #original requirement ::> sg01;
                end #derive requirement ::> fsr06_TorqueExcessSafeState;
            }

            @GoalData {
                kind = GoalKind::hard;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440",
                    "EGAS-e441", "EGAS-e497", "EGAS-e498", "EGAS-e499", "EGAS-e500", "EGAS-e501",
                    "EGAS-e502", "EGAS-e503",
                );
            }
        }

        #fsr requirement <'FSR-07'> fsr07_FunctionControllerMonitoring {
            doc
            /* EGAS SReq-07 — The engine control unit shall independently monitor the function controller (Level 3 controller monitoring) and trigger reset or irreversible power-output-stage shut-off independently of the function controller within the FTTI of SG-01. Protects against systematic or random hardware faults in the main function controller (affecting both Level 1 and Level 2 software) via an independent monitoring module capable of forcing FullCutOff without main-MCU cooperation. */

            subject ecu :> egasContext.egas.ecu;
            :>> safetyGoal = sg01;
            :>> asil = safetyGoal.asil;
            :>> ftti = safetyGoal.ftti;
            ref state :>> safeState [1] : FullCutOff;

            #derivation connection fsr07FromSg01 {
                end #original requirement ::> sg01;
                end #derive requirement ::> fsr07_FunctionControllerMonitoring;
            }

            @GoalData {
                kind = GoalKind::hard;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e111", "EGAS-e117", "EGAS-e118", "EGAS-e119", "EGAS-e120", "EGAS-e121",
                    "EGAS-e122", "EGAS-e123", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127",
                    "EGAS-e128", "EGAS-e333", "EGAS-e334", "EGAS-e335", "EGAS-e336", "EGAS-e337",
                    "EGAS-e338", "EGAS-e339", "EGAS-e340", "EGAS-e341", "EGAS-e342", "EGAS-e343",
                    "EGAS-e344", "EGAS-e345", "EGAS-e346", "EGAS-e347", "EGAS-e348", "EGAS-e349",
                    "EGAS-e350", "EGAS-e351", "EGAS-e352", "EGAS-e353", "EGAS-e354", "EGAS-e355",
                    "EGAS-e356", "EGAS-e357", "EGAS-e358", "EGAS-e359", "EGAS-e360", "EGAS-e361",
                    "EGAS-e362", "EGAS-e363", "EGAS-e364", "EGAS-e365", "EGAS-e366", "EGAS-e367",
                    "EGAS-e368", "EGAS-e369", "EGAS-e370", "EGAS-e371", "EGAS-e372", "EGAS-e373",
                    "EGAS-e374", "EGAS-e375", "EGAS-e376", "EGAS-e377", "EGAS-e378", "EGAS-e379",
                    "EGAS-e380", "EGAS-e381", "EGAS-e382", "EGAS-e383", "EGAS-e384", "EGAS-e385",
                    "EGAS-e386", "EGAS-e387", "EGAS-e388", "EGAS-e389", "EGAS-e390", "EGAS-e391",
                    "EGAS-e392", "EGAS-e393", "EGAS-e394", "EGAS-e395", "EGAS-e396", "EGAS-e397",
                    "EGAS-e398", "EGAS-e399", "EGAS-e400", "EGAS-e401", "EGAS-e402", "EGAS-e403",
                    "EGAS-e404", "EGAS-e405", "EGAS-e406", "EGAS-e407", "EGAS-e408", "EGAS-e409",
                    "EGAS-e410", "EGAS-e411", "EGAS-e412", "EGAS-e413", "EGAS-e414", "EGAS-e415",
                    "EGAS-e416", "EGAS-e417", "EGAS-e418", "EGAS-e419", "EGAS-e420", "EGAS-e421",
                    "EGAS-e422", "EGAS-e423", "EGAS-e424", "EGAS-e425", "EGAS-e426", "EGAS-e427",
                    "EGAS-e428", "EGAS-e429", "EGAS-e430", "EGAS-e558", "EGAS-e559", "EGAS-e560",
                    "EGAS-e561", "EGAS-e562", "EGAS-e563", "EGAS-e564", "EGAS-e565", "EGAS-e566",
                    "EGAS-e567", "EGAS-e568", "EGAS-e569", "EGAS-e570",
                );
            }
        }
    } // package EgasArch_Shr_Fsr
    package EgasArch_Scn_Scenario {
        doc
        /* Black-box operational and safety use cases (UC_Common, UC1 through UC5) defining port-to-port boundary interactions, temporal ordering, and formal Assume/Require timing/state contracts for the EGAS system. Operationalizes Stakeholder Requirements (SHRs) and Functional Safety Requirements (FSRs) into observable boundary scenarios with explicit Preconditions, Invariants, Postconditions, and FDTI/FRTI/FTTI timing budgets before internal decomposition. */
        private import ScalarValues::*;
        private import Occurrences::Occurrence;
        private import Time::TimeOf;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Signals::*;
        private import EgasArch_Common_Catalog::SafetyTargets::*;
        private import EgasArch_Common_Catalog::RequirementTargets::*;
        private import EgasArch_Needs_Stakeholder::Driver;
        private import EgasArch_Ctx_Context::*;
        private import EgasArch_Shr_Requirement::*;
        private import EgasArch_Shr_Fsr::*;
        private import EgasArch_Beh_Behavior::*;
        private import SI::*;

        @AbstractionScope {
            fidelity = FidelityLevel::executableBehavioral;
            excludedDomains = ExclusionDomainKind::continuousPlantPhysics;
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
            role = ToolArtifactRole::faultInjectionScenario;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::simulationBoundary;
            requiresExternalValidation = true;
        }

        // Precondition, Postcondition, Invariant, and #nominalUC are imported from
        // SystemArchitectureSemanticLibrary::ScenariosAndContracts;
        // FDTI/FRTI/FTTI constraints and #safeUC are imported from FunctionalSafetySemanticLibrary.

        // -------------------------------------------------------------------------
        // UC_Common: Safe State Transition & Driver Warning (FRTI Scope)
        // -------------------------------------------------------------------------
        #safeUC use case <UC_Common> transitionToSafeState {
            subject egasSystem :> egasContext.egas {
                event occurrence safeAirSent;
                event occurrence safeFuelSent;
                event occurrence driverWarningSent;
            }
            actor engine :> egasContext.engine {
                event occurrence safeAirReceived;
            }
            actor fuelSystem :> egasContext.fuelSystem {
                event occurrence safeFuelReceived;
            }
            actor dashboard :> egasContext.dashboard {
                event occurrence driverWarningReceived;
            }

            // Boundary trigger & stage parameters from parent #safeUC use case (UC4 / UC5)
            in ref faultConfirmed : Occurrence;
            in attribute ucCutOffRequired : Boolean;

            // Black-box milestone marking completion of transition into the safe state
            event occurrence safeStateReached;

            // FRTI: elapsed time from fault confirmation until safe-state transition completes
            out attribute actualFrti : DurationQuantity =
                TimeOf(safeStateReached) - TimeOf(faultConfirmed);

            // 1. Boundary Messages (Lifeline Event-to-Event)
            message safeAirOutput of IntakeAirFlow
                from egasSystem.safeAirSent to engine.safeAirReceived;
            message safeFuelOutput of FuelIgnitionCommand
                from egasSystem.safeFuelSent to fuelSystem.safeFuelReceived;
            message driverWarningOutput of DashboardWarning
                from egasSystem.driverWarningSent to dashboard.driverWarningReceived;

            // 2. Temporal Ordering (Fault Confirmation -> Safe-State Outputs -> Safe State Reached)
            first faultConfirmed then egasSystem.safeAirSent;
            first faultConfirmed then egasSystem.safeFuelSent;
            first faultConfirmed then egasSystem.driverWarningSent;
            first egasSystem.safeAirSent then safeStateReached;
            first egasSystem.safeFuelSent then safeStateReached;
            first egasSystem.driverWarningSent then safeStateReached;

            // 3. FRTI Completion Bound
            assert constraint frtiCompletionBound {
                TimeOf(safeStateReached) >= TimeOf(egasSystem.behavior.safeState.start)
            }

            objective reachSafeStateObjective {
                doc
                /* Complete transition to the applicable safe state and warn the driver within FRTI. */
                assume constraint inv_systemOperational : Invariant {
                    doc
                    /* EGAS power supply and safety reaction paths remain operational. */
                    isInState(egasSystem.behavior)
                }
                require constraint post_safeStateReached : Postcondition {
                    (ucCutOffRequired implies
                        (isInState(egasSystem.behavior.safeState.fuelCutOff) or
                            isInState(egasSystem.behavior.safeState.fullCutOff))) and
                    (not ucCutOffRequired implies
                        isInState(egasSystem.behavior.safeState.torqueLimited))
                }
                require constraint post_frtiWithinBudget : FrtiConstraint {
                    in :>> measuredFrti = actualFrti;
                    in :>> maxFrti = frtiBudget;
                }
            }
        }

        // -------------------------------------------------------------------------
        // UC1: Deliver Driver Torque (Nominal: normalDriving.driverDemand)
        // -------------------------------------------------------------------------
        #nominalUC use case <UC1> deliverDriverTorque {
            subject egasSystem :> egasContext.egas {
                event occurrence pedalReceived;
                event occurrence engineSensorReceived;
                event occurrence airFlowSent;
                event occurrence fuelCommandSent;

                first pedalReceived then airFlowSent;
                first engineSensorReceived then airFlowSent;
                first pedalReceived then fuelCommandSent;
                first engineSensorReceived then fuelCommandSent;
            }
            actor driver : Driver {
                event occurrence pedalSent;
            }
            actor engine :> egasContext.engine {
                event occurrence sensorSent;
                event occurrence airFlowReceived;

                first sensorSent then airFlowReceived;
            }
            actor fuelSystem :> egasContext.fuelSystem {
                event occurrence fuelCommandReceived;
            }

            // Externally observable steady-state torque tracking error
            attribute steadyStateTrackingError : PercentQuantity;

            // 1. Boundary Messages (Lifeline Event-to-Event)
            message pedalInput of DriverPedalActuation
                from driver.pedalSent to egasSystem.pedalReceived;
            message engineSensorInput of EngineSensorData
                from engine.sensorSent to egasSystem.engineSensorReceived;
            message airFlowOutput of IntakeAirFlow
                from egasSystem.airFlowSent to engine.airFlowReceived;
            message fuelCommandOutput of FuelIgnitionCommand
                from egasSystem.fuelCommandSent to fuelSystem.fuelCommandReceived;

            objective deliverDriverTorqueObjective {
                doc
                /* Nominal black-box capability: respond to the driver's accelerator pedal input by delivering air and fuel/ignition commands accurately and within the pedal response budget (Shr-01, Shr-03). */
                assume constraint pre_drivingMode : Precondition {
                    isInState(egasSystem.behavior.normalDriving.driverDemand)
                }
                require constraint post_nominalDelivery : Postcondition {
                    TimeOf(airFlowOutput) - TimeOf(pedalInput) <= pedalResponseBudget and
                    TimeOf(fuelCommandOutput) - TimeOf(pedalInput) <= pedalResponseBudget and
                    steadyStateTrackingError <= steadyStateTrackingLimit
                }
            }

            dependency uc1RefinesShrs
                from deliverDriverTorque
                to SteadyStatePrecisionRequirement, PedalResponseRequirement;
        }

        // -------------------------------------------------------------------------
        // UC2: Override Torque on Brake (Nominal: normalDriving.brakeOverride)
        // -------------------------------------------------------------------------
        #nominalUC use case <UC2> overrideTorqueOnBrake {
            subject egasSystem :> egasContext.egas {
                event occurrence pedalReceived;
                event occurrence ccRequestReceived;
                event occurrence brakeReceived;
                event occurrence engineSensorReceived;
                event occurrence airFlowSent;
                event occurrence fuelCommandSent;

                first pedalReceived then airFlowSent;
                first ccRequestReceived then airFlowSent;
                first brakeReceived then airFlowSent;
                first engineSensorReceived then airFlowSent;
                first pedalReceived then fuelCommandSent;
                first ccRequestReceived then fuelCommandSent;
                first brakeReceived then fuelCommandSent;
                first engineSensorReceived then fuelCommandSent;
            }
            actor driver : Driver {
                event occurrence pedalSent;
                event occurrence brakePedalPressed;
            }
            actor ccLever :> egasContext.ccLever [0..1] {
                event occurrence ccRequestSent;
            }
            actor brake :> egasContext.brake {
                event occurrence brakePedalReceived;
                event occurrence brakePositionSent;

                first brakePedalReceived then brakePositionSent;
            }
            actor engine :> egasContext.engine {
                event occurrence sensorSent;
                event occurrence airFlowReceived;

                first sensorSent then airFlowReceived;
            }
            actor fuelSystem :> egasContext.fuelSystem {
                event occurrence fuelCommandReceived;
            }

            // 1. Boundary Messages (Lifeline Event-to-Event)
            message pedalInput of DriverPedalActuation
                from driver.pedalSent to egasSystem.pedalReceived;
            message ccRequestInput of CruiseControlRequest
                from ccLever.ccRequestSent to egasSystem.ccRequestReceived;
            message pressBrakePedal of DriverBrakeActuation
                from driver.brakePedalPressed to brake.brakePedalReceived;
            message brakeInput of BrakePedalPosition
                from brake.brakePositionSent to egasSystem.brakeReceived;
            message engineSensorInput of EngineSensorData
                from engine.sensorSent to egasSystem.engineSensorReceived;
            message airFlowOutput of IntakeAirFlow
                from egasSystem.airFlowSent to engine.airFlowReceived;
            message fuelCommandOutput of FuelIgnitionCommand
                from egasSystem.fuelCommandSent to fuelSystem.fuelCommandReceived;

            // 2. Release Ordering
            first egasSystem.airFlowSent then egasSystem.interventionReleased;
            first egasSystem.fuelCommandSent then egasSystem.interventionReleased;

            objective overrideTorqueOnBrakeObjective {
                doc
                /* Nominal arbitration capability: while the driver requests propulsion by accelerator pedal (or cruise control) and operates the service brake, give brake priority, limit propulsion power within the intervention response budget, and return to driver demand on release (Shr-05). */
                assume constraint pre_normalDriving : Precondition {
                    isInState(egasSystem.behavior.normalDriving)
                }
                require constraint post_brakeOverrideResponse : Postcondition {
                    TimeOf(airFlowOutput) - TimeOf(brakeInput) <= interventionResponseBudget and
                    TimeOf(fuelCommandOutput) - TimeOf(brakeInput) <= interventionResponseBudget and
                    isInState(egasSystem.behavior.normalDriving.driverDemand)
                }
            }

            dependency uc2RefinesShr05 from overrideTorqueOnBrake to BrakeOverrideRequirement;
        }

        // -------------------------------------------------------------------------
        // UC3: Handle External Torque Intervention (Nominal: normalDriving.externalIntervention)
        // -------------------------------------------------------------------------
        #nominalUC use case <UC3> handleExternalTorqueIntervention {
            subject egasSystem :> egasContext.egas {
                event occurrence externalRequestReceived;
                event occurrence engineSensorReceived;
                event occurrence airFlowSent;
                event occurrence fuelCommandSent;

                first externalRequestReceived then airFlowSent;
                first engineSensorReceived then airFlowSent;
                first externalRequestReceived then fuelCommandSent;
                first engineSensorReceived then fuelCommandSent;
            }
            actor externalEcu :> egasContext.externalEcu {
                event occurrence externalRequestSent;
            }
            actor engine :> egasContext.engine {
                event occurrence sensorSent;
                event occurrence airFlowReceived;

                first sensorSent then airFlowReceived;
            }
            actor fuelSystem :> egasContext.fuelSystem {
                event occurrence fuelCommandReceived;
            }

            // 1. Boundary Messages (Lifeline Event-to-Event)
            message externalRequestInput of TorqueInterventionRequest
                from externalEcu.externalRequestSent to egasSystem.externalRequestReceived;
            message engineSensorInput of EngineSensorData
                from engine.sensorSent to egasSystem.engineSensorReceived;
            message airFlowOutput of IntakeAirFlow
                from egasSystem.airFlowSent to engine.airFlowReceived;
            message fuelCommandOutput of FuelIgnitionCommand
                from egasSystem.fuelCommandSent to fuelSystem.fuelCommandReceived;

            // 2. Release Ordering
            first egasSystem.airFlowSent then egasSystem.interventionReleased;
            first egasSystem.fuelCommandSent then egasSystem.interventionReleased;

            objective handleExternalTorqueInterventionObjective {
                doc
                /* Nominal arbitration capability: upon a valid torque reduction request from an external ECU (e.g., ESP, TCU, AC), reduce air and fuel/ignition commands within the intervention response budget and return to driver demand once released (Shr-02). */
                assume constraint pre_normalDriving : Precondition {
                    isInState(egasSystem.behavior.normalDriving)
                }
                require constraint post_externalReductionResponse : Postcondition {
                    TimeOf(airFlowOutput) - TimeOf(externalRequestInput) <=
                    interventionResponseBudget and
                    TimeOf(fuelCommandOutput) - TimeOf(externalRequestInput) <=
                    interventionResponseBudget and
                    isInState(egasSystem.behavior.normalDriving.driverDemand)
                }
            }

            dependency uc3RefinesShr02
                from handleExternalTorqueIntervention
                to TorqueInterventionRequirement;
        }

        // -------------------------------------------------------------------------
        // UC4: Protect Against Faulty External Torque Request (Safety: FSR-04)
        // -------------------------------------------------------------------------
        #safeUC use case <UC4> protectExternalTorqueRequest {
            subject egasSystem :> egasContext.egas {
                event occurrence externalRequestReceived;
                event occurrence faultDetected;
                event occurrence safeStateTriggered;

                first externalRequestReceived then faultDetected;
                first faultDetected then safeStateTriggered;
            }
            actor externalEcu :> egasContext.externalEcu {
                event occurrence externalRequestSent;
            }

            :>> ftti = sg01Ftti;
            :>> fdtiBudget = p1Fdti;
            :>> frtiBudget = p1Frti;

            // FDTI measurement: faulty external torque-increasing request arrival -> fault confirmed
            attribute actualFdti : DurationQuantity =
                TimeOf(egasSystem.externalRequestFault) - TimeOf(externalRequestInput);

            // 1. Boundary Message (Lifeline Event-to-Event with Named Payload for Fault Condition)
            message externalRequestInput of faultyRequest : TorqueInterventionRequest
                from externalEcu.externalRequestSent to egasSystem.externalRequestReceived;
            message callTransitionToSafeState
                from egasSystem.faultDetected to egasSystem.safeStateTriggered;

            // 2. Included Safe-State Transition (FRTI Scope -> Stage 1 TorqueLimited)
            include use case enterSafeState :> transitionToSafeState {
                subject :>> egasSystem;
                :>> ftti = protectExternalTorqueRequest.ftti;
                :>> frtiBudget = protectExternalTorqueRequest.frtiBudget;
                in :>> faultConfirmed = egasSystem.externalRequestFault;
                in :>> ucCutOffRequired = false;
            }

            // 3. Temporal Ordering (Faulty External Request -> Fault Detected/Confirmed -> UC_Common)
            first egasSystem.externalRequestReceived then egasSystem.externalRequestFault;
            first egasSystem.externalRequestFault then enterSafeState;

            objective protectExternalTorqueRequestObjective {
                doc
                /* Safety capability (FDTI + Included FRTI -> FTTI): detect a faulty, corrupted, or missing torque-increasing request from an external ECU (transmission path / actuality check) within FDTI, inhibit the request, and transition to safeState.torqueLimited via UC_Common within FTTI (FSR-04). */
                assume constraint inv_systemOperational : Invariant {
                    doc
                    /* The EGAS system remains operational throughout fault detection and transition. */
                    isInState(egasSystem.behavior)
                }
                assume constraint pre_normalDriving : Precondition {
                    isInState(egasSystem.behavior.normalDriving)
                }
                assume constraint pre_faultyTorqueIncreasingRequest : Precondition {
                    doc
                    /* External ECU sends a torque-increasing request (requestedTorqueDelta > 0) with a transmission-path, plausibility, or actuality fault (FSR-04). */
                    externalRequestInput.faultyRequest.requestedTorqueDelta > 0 [N * m]
                }
                require constraint post_externalFaultFdti : FdtiConstraint {
                    in :>> measuredFdti = actualFdti;
                    in :>> maxFdti = fdtiBudget;
                }
                require constraint post_externalFaultFtti : FttiConstraint {
                    in :>> measuredFdti = actualFdti;
                    in :>> measuredFrti = enterSafeState.actualFrti;
                    in :>> maxFtti = ftti;
                }
                require constraint post_torqueLimitedEntered : Postcondition {
                    doc
                    /* Faulty external torque-increasing request is inhibited and EGAS enters Stage 1 safe state (torqueLimited) without delivering unintended torque. */
                    isInState(egasSystem.behavior.safeState.torqueLimited)
                }
            }

            dependency uc4RefinesFsr04
                from protectExternalTorqueRequest
                to fsr04_ExternalTorqueRequestProtection;
        }

        // -------------------------------------------------------------------------
        // UC5: Monitor and Protect Against Unintended Acceleration (Safety: FSR-01~03, 05~07)
        // -------------------------------------------------------------------------
        #safeUC use case <UC5> monitorAndProtectTorque {
            subject egasSystem :> egasContext.egas {
                event occurrence pedalReceived;
                event occurrence brakeReceived;
                event occurrence ccRequestReceived;
                event occurrence engineSensorReceived;
                event occurrence faultDetected;
                event occurrence safeStateTriggered;

                first pedalReceived then faultDetected;
                first brakeReceived then faultDetected;
                first ccRequestReceived then faultDetected;
                first engineSensorReceived then faultDetected;
                first faultDetected then safeStateTriggered;
            }
            actor driver : Driver {
                event occurrence pedalSent;
            }
            actor brake :> egasContext.brake {
                event occurrence brakePositionSent;
            }
            actor ccLever :> egasContext.ccLever [0..1] {
                event occurrence ccRequestSent;
            }
            actor engine :> egasContext.engine {
                event occurrence sensorSent;
            }

            :>> ftti = sg01Ftti;
            :>> fdtiBudget = p1Fdti;
            :>> frtiBudget = p1Frti;

            // Black-box observable fault lifecycle events & severity input for FDTI measurement
            in attribute cutOffRequired : Boolean;
            event occurrence faultOnset;
            event occurrence confirmedFault;

            attribute actualFdti : DurationQuantity = TimeOf(confirmedFault) - TimeOf(faultOnset);

            // 1. Boundary Messages & Safe-State Delegation Trigger
            message pedalInput of DriverPedalActuation
                from driver.pedalSent to egasSystem.pedalReceived;
            message brakeInput of BrakePedalPosition
                from brake.brakePositionSent to egasSystem.brakeReceived;
            message ccRequestInput of CruiseControlRequest
                from ccLever.ccRequestSent to egasSystem.ccRequestReceived;
            message engineSensorInput of EngineSensorData
                from engine.sensorSent to egasSystem.engineSensorReceived;
            message callTransitionToSafeState
                from egasSystem.faultDetected to egasSystem.safeStateTriggered;

            // 2. Included Safe-State Transition (FRTI Scope)
            include use case enterSafeState :> transitionToSafeState {
                subject :>> egasSystem;
                :>> ftti = monitorAndProtectTorque.ftti;
                :>> frtiBudget = monitorAndProtectTorque.frtiBudget;
                in :>> faultConfirmed = monitorAndProtectTorque.confirmedFault;
                in :>> ucCutOffRequired = monitorAndProtectTorque.cutOffRequired;
            }

            // 3. Temporal Ordering (Inputs -> Fault Onset -> Fault Confirmed -> Safe-State Call -> UC_Common)
            first egasSystem.pedalReceived then faultOnset;
            first egasSystem.engineSensorReceived then faultOnset;
            first faultOnset then confirmedFault;
            first confirmedFault then egasSystem.faultDetected;
            first egasSystem.safeStateTriggered then enterSafeState;

            objective protectAgainstUnintendedAccelerationObjective {
                doc
                /* Core safety capability (FDTI + Included FRTI -> FTTI): prevent unintended vehicle acceleration under sensor, actuator, torque-excess, or controller faults by confirming the fault within FDTI and delegating the safe-state transition to UC_Common (FRTI), so that FDTI + FRTI <= FTTI (FSR-01~03, 05~07). */
                assume constraint inv_systemOperational : Invariant {
                    doc
                    /* The EGAS system remains operational with independent monitoring active. */
                    isInState(egasSystem.behavior)
                }
                assume constraint pre_monitoringActive : Precondition {
                    isInState(egasSystem.behavior.normalDriving)
                }
                require constraint post_faultDetectionFdti : FdtiConstraint {
                    in :>> measuredFdti = actualFdti;
                    in :>> maxFdti = fdtiBudget;
                }
                require constraint post_safeStateWithinFtti : FttiConstraint {
                    in :>> measuredFdti = actualFdti;
                    in :>> measuredFrti = enterSafeState.actualFrti;
                    in :>> maxFtti = ftti;
                }
                require constraint post_safeStateEntered : Postcondition {
                    isInState(egasSystem.behavior.safeState)
                }
            }

            dependency uc5RefinesFsrs
                from monitorAndProtectTorque
                to
                    fsr01_PedalSensorPlausibility,
                    fsr02_ThrottleSensorPlausibility,
                    fsr03_SensorSystemFaultDetection,
                    fsr05_ActuatorErrorDetection,
                    fsr06_TorqueExcessSafeState,
                    fsr07_FunctionControllerMonitoring;
        }
    } // package EgasArch_Scn_Scenario
    package EgasArch_Beh_Behavior {
        doc
        /* System-level black-box behavior: observable events, actions, `EgasBehavior` state machine, and SHR/FSR refinements. */
        private import ScalarValues::*;
        private import SI::*;
        private import ModelingMetadata::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Signals::*;
        private import EgasArch_Ctx_Context::*;
        private import EgasArch_Shr_Requirement::*;
        private import EgasArch_Shr_Fsr::*;

        @AbstractionScope {
            fidelity = FidelityLevel::executableBehavioral;
            excludedDomains = ExclusionDomainKind::continuousPlantPhysics;
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::StateflowChart,);
            role = ToolArtifactRole::stateMachine;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::safetyCritical;
            requiresExternalValidation = true;
        }

        // System-Level Observable Events
        occurrence def IgnitionOnEvent {
            doc
            /* Terminal 15 ignition switch-on event. */
        }
        occurrence def IgnitionOffEvent {
            doc
            /* Terminal 15 ignition switch-off event (FSR-06). */
        }
        occurrence def UnintendedAccelerationEvent {
            doc
            /* Impermissible torque or unintended acceleration onset. */
        }
        occurrence def SensorOrActuatorFaultEvent {
            doc
            /* Confirmed pedal, throttle, brake, or actuator fault. */
            attribute cutOffRequired : Boolean;
        }
        occurrence def ExternalRequestFaultEvent {
            doc
            /* Faulty or missing external ECU torque-increase request. */
        }
        occurrence def ControllerFaultEvent {
            doc
            /* Confirmed engine function controller integrity fault. */
        }
        occurrence def InterventionReleasedEvent {
            doc
            /* Release of external torque reduction or brake override. */
        }

        // Externally Observable Black-Box Actions
        action def DeliverRequestedPropulsion {
            doc
            /* Convert pedal and sensor inputs into air/fuel commands. */
            in driverActuation : DriverPedalActuation;
            in engineSensor : EngineSensorData;
            out airFlow : IntakeAirFlow;
            out fuelCommand : FuelIgnitionCommand;
            out trackingError : PercentQuantity;
        }

        action def DetectAndConfirmFault {
            doc
            /* Detect and confirm input or actuator faults (FDTI). */
            in driverActuation : DriverPedalActuation;
            in engineSensor : EngineSensorData;
            in brakePosition : BrakePedalPosition [0..1];
            in ccRequest : CruiseControlRequest [0..1];
            out faultConfirmed : Boolean;
        }

        action def ApplyBrakeOverride {
            doc
            /* Limit propulsion when brake and torque demand overlap. */
            in driverActuation : DriverPedalActuation;
            in ccRequest : CruiseControlRequest [0..1];
            in brakePosition : BrakePedalPosition;
            in engineSensor : EngineSensorData;
            out airFlow : IntakeAirFlow;
            out fuelCommand : FuelIgnitionCommand;
        }

        action def ApplyExternalTorqueReduction {
            doc
            /* Reduce air/fuel for valid external torque reduction. */
            in externalRequest : TorqueInterventionRequest;
            in engineSensor : EngineSensorData;
            out airFlow : IntakeAirFlow;
            out fuelCommand : FuelIgnitionCommand;
        }

        action def RejectFaultyExternalRequest {
            doc
            /* Inhibit faulty or missing external torque request. */
            in externalRequest : TorqueInterventionRequest;
        }

        action def LimitPropulsionPower {
            doc
            /* Stage 1 safe state: cap propulsion to limp-home/idle. */
            in engineSensor : EngineSensorData;
            out airFlow : IntakeAirFlow;
            out fuelCommand : FuelIgnitionCommand;
        }

        action def CutOffPropulsion {
            doc
            /* Stage 2/3 safe state: cut fuel (ICO) or power stages. */
            out airFlow : IntakeAirFlow;
            out fuelCommand : FuelIgnitionCommand;
        }

        action def WarnDriver {
            doc
            /* Issue dashboard optical fault warning (UC_Common). */
            out warning : DashboardWarning;
        }

        // System-Level Black-Box State Machine
        state def EgasBehavior {
            doc
            /* System-level mode and monotonic safe-state machine. */
            entry;
            then off;

            state off : OffState {
                doc
                /* Ignition-off, engine-stopped state. */
            }

            state normalDriving : DrivingState {
                doc
                /* Nominal driving, external reduction, and brake override. */
                entry;
                then driverDemand;

                state driverDemand {
                    do action deliver : DeliverRequestedPropulsion;
                }

                state externalIntervention {
                    do action reduce : ApplyExternalTorqueReduction;
                }

                state brakeOverride {
                    do action overrideOnBrake : ApplyBrakeOverride;
                }

                transition enterInterventionByEcu
                    first driverDemand
                    accept req : TorqueInterventionRequest
                    if req.requestedTorqueDelta < 0 [N * m] then externalIntervention;

                transition enterOverrideByBrakeFromDriver
                    first driverDemand
                    accept brake : BrakePedalPosition
                    if brake.stopLightSwitchActive or brake.brakeTestSwitchActive
                        then brakeOverride;

                transition enterOverrideByBrakeFromIntervention
                    first externalIntervention
                    accept brake : BrakePedalPosition
                    if brake.stopLightSwitchActive or brake.brakeTestSwitchActive
                        then brakeOverride;

                transition returnFromIntervention
                    first externalIntervention
                    accept rel : InterventionReleasedEvent
                    then driverDemand;

                transition returnFromBrakeOverride
                    first brakeOverride accept rel : InterventionReleasedEvent then driverDemand;
            }

            state safeState : SafeState {
                doc
                /* One-way escalation (Stage 1 -> 2 -> 3); clears only after IgnitionOff. */
                state torqueLimited : TorqueLimited {
                    doc
                    /* Stage 1 (Limp-Home): Cap torque <= 50 N*m; low-speed driving allowed. */
                    do action limitPower : LimitPropulsionPower;
                }
                state fuelCutOff : FuelCutOff {
                    doc
                    /* Stage 2 (L2 SW ICO): Cut fuel injection when air-path control fails. */
                    do action cutOffFuel : CutOffPropulsion;
                }
                state fullCutOff : FullCutOff {
                    doc
                    /* Stage 3 (L3 HW): Independent ASIC cuts power stage & latches stop. */
                    do action shutOffPower : CutOffPropulsion;
                }

                transition escalateToFuelCutOff
                    first torqueLimited
                    accept ev : SensorOrActuatorFaultEvent
                    if ev.cutOffRequired then fuelCutOff;

                transition escalateTorqueLimitedToFullCutOff
                    first torqueLimited accept ev : ControllerFaultEvent then fullCutOff;

                transition escalateToFullCutOff
                    first fuelCutOff accept ev : ControllerFaultEvent then fullCutOff;
            }

            // Ignition On / Off transitions
            transition startDriving first off accept ev : IgnitionOnEvent then normalDriving;

            transition stopFromNormalDriving
                first normalDriving accept ev : IgnitionOffEvent then off;

            transition stopFromSafeState first safeState accept ev : IgnitionOffEvent then off;

            // Transitions from normalDriving (covers driverDemand, externalIntervention, and brakeOverride) to SafeState
            transition enterTorqueLimitedByExcess
                first normalDriving
                accept ev : UnintendedAccelerationEvent
                then safeState.torqueLimited;

            transition enterTorqueLimitedByExternalFault
                first normalDriving
                accept ev : ExternalRequestFaultEvent
                do action rejectExternal : RejectFaultyExternalRequest
                then safeState.torqueLimited;

            transition enterTorqueLimitedBySensorFault
                first normalDriving
                accept ev : SensorOrActuatorFaultEvent
                if not ev.cutOffRequired then safeState.torqueLimited;

            transition enterFuelCutOffByActuatorFault
                first normalDriving
                accept ev : SensorOrActuatorFaultEvent
                if ev.cutOffRequired then safeState.fuelCutOff;

            transition enterFullCutOffByControllerFault
                first normalDriving accept ev : ControllerFaultEvent then safeState.fullCutOff;
        }

        state egasBehavior : EgasBehavior;

        // Refinement Traceability: Behavior -> Runtime SHRs & All FSRs
        #refinement dependency behaviorRefinesRuntimeShrs
            from EgasBehavior
            to
                SteadyStatePrecisionRequirement,
                PedalResponseRequirement,
                TorqueInterventionRequirement,
                BrakeOverrideRequirement;

        #refinement dependency behaviorRefinesAllFsrs
            from EgasBehavior
            to
                fsr01_PedalSensorPlausibility,
                fsr02_ThrottleSensorPlausibility,
                fsr03_SensorSystemFaultDetection,
                fsr04_ExternalTorqueRequestProtection,
                fsr05_ActuatorErrorDetection,
                fsr06_TorqueExcessSafeState,
                fsr07_FunctionControllerMonitoring;

        // Action-level fine-grained refinement links
        #refinement dependency deliverRefinesPrecisionShr
            from DeliverRequestedPropulsion
            to SteadyStatePrecisionRequirement;
        #refinement dependency deliverRefinesResponseShr
            from DeliverRequestedPropulsion
            to PedalResponseRequirement;
        #refinement dependency reductionRefinesInterventionShr
            from ApplyExternalTorqueReduction
            to TorqueInterventionRequirement;
        #refinement dependency brakeOverrideRefinesShr05
            from ApplyBrakeOverride
            to BrakeOverrideRequirement;
        #refinement dependency detectFaultRefinesDetectionFsrs
            from DetectAndConfirmFault
            to
                fsr01_PedalSensorPlausibility,
                fsr02_ThrottleSensorPlausibility,
                fsr03_SensorSystemFaultDetection,
                fsr05_ActuatorErrorDetection,
                fsr06_TorqueExcessSafeState,
                fsr07_FunctionControllerMonitoring;
        #refinement dependency rejectExternalRefinesFsr04
            from RejectFaultyExternalRequest
            to fsr04_ExternalTorqueRequestProtection;
        #refinement dependency limitPowerRefinesFsr03AndFsr06
            from LimitPropulsionPower
            to fsr03_SensorSystemFaultDetection, fsr06_TorqueExcessSafeState;
        #refinement dependency cutOffRefinesFsr05Fsr06Fsr07
            from CutOffPropulsion
            to
                fsr05_ActuatorErrorDetection,
                fsr06_TorqueExcessSafeState,
                fsr07_FunctionControllerMonitoring;
        #refinement dependency warnDriverRefinesFsr06
            from WarnDriver
            to fsr06_TorqueExcessSafeState;
    } // package EgasArch_Beh_Behavior
    package EgasArch_Sysr_Requirement {
        doc
        /* Complete system-level Technical Safety Requirements (#tsr: SYSR-01..09, SYSR-16..21) and Nominal/Arbitration System Requirements (#syr: SYSR-10..15) for the EGAS system, with formal assume/require constraints and refinement links from behavior and scenarios. Translates concept-level FSRs and SHRs into verifiable, machine-checkable system requirements bound to quantitative catalog targets (FTTI, response budgets, torque limits, Q&A timing) and EGAS v6.0 normative items. */
        private import RequirementDerivation::*;
        private import ModelingMetadata::*;
        private import ScalarValues::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Catalog::SafetyTargets::*;
        private import EgasArch_Common_Catalog::RequirementTargets::*;
        private import EgasArch_Common_Catalog::EgasStandard::*;
        private import EgasArch_Ctx_Context::*;
        private import EgasArch_Shr_Requirement::*;
        private import EgasArch_Shr_Fsr::*;
        private import EgasArch_Beh_Behavior::*;
        private import EgasArch_Scn_Scenario::*;

        @AbstractionScope {
            fidelity = FidelityLevel::quantitativeAnalytical;
            excludedDomains = (
                ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
            role = ToolArtifactRole::requirementSpecification;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::timingBudget;
            requiresExternalValidation = false;
        }

        // #syr and ResponseTimeRequirementTemplate are imported from SystemArchitectureSemanticLibrary::Requirements
        // #tsr and FttiSafetyReactionRequirementTemplate are imported from FunctionalSafetySemanticLibrary

        // =========================================================================
        // Technical Safety Requirements (TSR Usages) - Derived from FSR-01 ~ FSR-07
        // =========================================================================
        #tsr requirement <'SYSR-01'> sysrTorqueComparison {
            doc
            /* Whenever {estimatedActualTorque} exceeds {permissibleTorque}, the L2 monitor shall set {excessReported} to true. Establishes the fundamental Level 2 continuous torque comparison rule needed to detect impermissible driving torque before unintended acceleration occurs. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
            :>> asil = AsilLevel::B;
            attribute estimatedActualTorque : TorqueQuantity;
            attribute permissibleTorque : TorqueQuantity;
            attribute excessReported : Boolean;

            assume constraint {
                estimatedActualTorque > permissibleTorque
            }
            require constraint {
                excessReported
            }

            #derivation connection sysr01FromFsr06 {
                end #original requirement ::> fsr06_TorqueExcessSafeState;
                end #derive requirement ::> sysrTorqueComparison;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441",);
            }
        }

        #tsr requirement <'SYSR-02'> sysrExcessConfirmation {
            doc
            /* The L2 monitor shall issue {safeStateRequested} only when {excessConfirmed} is true. Prevents spurious safe-state activations from transient torque spikes while ensuring that every safe-state request is backed by a confirmed fault condition. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
            :>> asil = AsilLevel::B;
            attribute excessConfirmed : Boolean;
            attribute safeStateRequested : Boolean;

            assume constraint {
                safeStateRequested
            }
            require constraint {
                excessConfirmed
            }

            #derivation connection sysr02FromFsr06 {
                end #original requirement ::> fsr06_TorqueExcessSafeState;
                end #derive requirement ::> sysrExcessConfirmation;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e110", "EGAS-e439", "EGAS-e440", "EGAS-e441",);
            }
        }

        #tsr requirement <'SYSR-03'> sysrSafeStateEnforcement
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When {faultPresent} holds, the L2 reaction shall achieve {faultDetected} and {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}, while ensuring {opticalWarningIssued} (EGAS-e52) and {independentOfL1}. Guarantees that Level 2 safety reactions override Level 1 propulsion control independently, notify the driver optically, and complete within SG-01 FTTI. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
            :>> asil = AsilLevel::B;
            attribute :>> ftti = sg01Ftti;
            attribute opticalWarningIssued : Boolean;
            attribute independentOfL1 : Boolean;

            require constraint {
                opticalWarningIssued and independentOfL1
            }

            #derivation connection sysr03FromFsr06 {
                end #original requirement ::> fsr06_TorqueExcessSafeState;
                end #derive requirement ::> sysrSafeStateEnforcement;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127",);
            }
        }

        #tsr requirement <'SYSR-04'> sysrControllerMonitoring
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When {faultPresent} holds, Level 3 monitoring shall achieve {faultDetected}, {safeStateEntered} into {safeState} (FullCutOff), and {independentOfL1L2} with {measuredFdti} <= {maxFdti}, {measuredFrti} <= {maxFrti}, {measuredFdti} + {measuredFrti} <= {ftti}, {measuredQnaCycle} <= {maxQnaCycle}, and {configuredQuestionCount} >= {minQuestionCount}. Enforces independent Level 3 supervision of the function controller using EGAS question-and-answer (Q&A) timing and question-pool bounds so main-MCU failures trigger hardware-independent FullCutOff within FTTI. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr07_FunctionControllerMonitoring;
            :>> asil = AsilLevel::B;
            ref state :>> safeState [1] : FullCutOff;
            attribute :>> ftti = sg01Ftti;
            attribute maxFdti : DurationQuantity = l3Fdti;
            attribute maxFrti : DurationQuantity = l3Frti;
            attribute measuredQnaCycle : DurationQuantity;
            attribute maxQnaCycle : DurationQuantity = qnaCycleMax;
            attribute configuredQuestionCount : Integer;
            attribute minQuestionCount : Integer = qnaQuestionCountMin;
            attribute independentOfL1L2 : Boolean;

            require constraint {
                independentOfL1L2 and
                measuredFdti <= maxFdti and
                measuredFrti <= maxFrti and
                measuredQnaCycle <= maxQnaCycle and
                configuredQuestionCount >= minQuestionCount
            }

            #derivation connection sysr04FromFsr07 {
                end #original requirement ::> fsr07_FunctionControllerMonitoring;
                end #derive requirement ::> sysrControllerMonitoring;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e111", "EGAS-e117", "EGAS-e118", "EGAS-e119", "EGAS-e120", "EGAS-e121",
                    "EGAS-e122", "EGAS-e123", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127",
                    "EGAS-e128", "EGAS-e340", "EGAS-e369", "EGAS-e383",
                );
            }
        }

        #tsr requirement <'SYSR-05'> sysrPedalSensorFaultDetection
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a pedal sensor channel fault {faultPresent} occurs on PVS1/PVS2, the ECU shall achieve {faultDetected} via channel plausibility and {safeStateEntered} into {safeState} (TorqueLimited) within {measuredFdti} + {measuredFrti} <= {ftti}. Ensures dual-channel accelerator pedal discrepancies are detected and contained in limp-home mode before erroneous driver demand causes unintended acceleration. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = (
                fsr01_PedalSensorPlausibility, fsr03_SensorSystemFaultDetection,
            );
            :>> asil = AsilLevel::B;
            ref state :>> safeState [1] : TorqueLimited;
            attribute :>> ftti = sg01Ftti;

            #derivation connection sysr05FromFsr01 {
                end #original requirement ::> fsr01_PedalSensorPlausibility;
                end #derive requirement ::> sysrPedalSensorFaultDetection;
            }
            #derivation connection sysr05FromFsr03 {
                end #original requirement ::> fsr03_SensorSystemFaultDetection;
                end #derive requirement ::> sysrPedalSensorFaultDetection;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e95", "EGAS-e105", "EGAS-e107", "EGAS-e445",);
            }
        }

        #tsr requirement <'SYSR-06'> sysrLimpHomeTorqueLimit {
            doc
            /* Under {limitConditionActive} (pedal fault status set and limp-home mode in {safeState}), L1 control shall limit {deliveredTorque} so that {deliveredTorque} <= {maxPermissibleTorque} (EGAS 11.1.1). Bounds vehicle propulsion during degraded pedal operation so the driver retains controllability while moving the vehicle to a safe location. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr03_SensorSystemFaultDetection;
            :>> asil = AsilLevel::B;
            attribute limitConditionActive : Boolean;
            attribute deliveredTorque : TorqueQuantity;
            attribute maxPermissibleTorque : TorqueQuantity = limpHomeTorqueLimit;
            ref state :>> safeState [1] : TorqueLimited;

            assume constraint {
                limitConditionActive
            }
            require constraint {
                deliveredTorque <= maxPermissibleTorque
            }

            #derivation connection sysr06FromFsr03 {
                end #original requirement ::> fsr03_SensorSystemFaultDetection;
                end #derive requirement ::> sysrLimpHomeTorqueLimit;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e445", "EGAS-e446", "EGAS-e447", "EGAS-e448", "EGAS-e449", "EGAS-e450",
                    "EGAS-e451", "EGAS-e452", "EGAS-e453", "EGAS-e454", "EGAS-e455", "EGAS-e456",
                    "EGAS-e457", "EGAS-e458", "EGAS-e459", "EGAS-e460", "EGAS-e461", "EGAS-e462",
                    "EGAS-e463", "EGAS-e464", "EGAS-e465",
                );
            }
        }

        #tsr requirement <'SYSR-07'> sysrThrottleSensorFaultDetection
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a throttle position sensor fault {faultPresent} occurs on TPS1/TPS2, the L2 monitor shall achieve {faultDetected} via engine sensor plausibility and {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}. Ensures loss of trustworthy throttle feedback is detected rapidly so actual air-charge and torque estimation cannot silently diverge from physical engine output. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = (
                fsr02_ThrottleSensorPlausibility, fsr03_SensorSystemFaultDetection,
            );
            :>> asil = AsilLevel::B;
            attribute :>> ftti = sg01Ftti;

            #derivation connection sysr07FromFsr02 {
                end #original requirement ::> fsr02_ThrottleSensorPlausibility;
                end #derive requirement ::> sysrThrottleSensorFaultDetection;
            }
            #derivation connection sysr07FromFsr03 {
                end #original requirement ::> fsr03_SensorSystemFaultDetection;
                end #derive requirement ::> sysrThrottleSensorFaultDetection;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e107", "EGAS-e112", "EGAS-e468",);
            }
        }

        #tsr requirement <'SYSR-08'> sysrExternalTorqueRequestProtection
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a faulty or missing external torque-increasing request {faultPresent} occurs, the ECU shall achieve {faultDetected}, ensure {faultyRequestInhibited}, and reach {safeStateEntered} into {safeState} (TorqueLimited) within {measuredFdti} + {measuredFrti} <= {ftti}. Protects the EGAS torque path from corrupted or stale bus commands originated by external ECUs (ESP, TCU, CC, AC) while preserving safe vehicle controllability. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr04_ExternalTorqueRequestProtection;
            :>> asil = AsilLevel::B;
            ref state :>> safeState [1] : TorqueLimited;
            attribute :>> ftti = sg01Ftti;
            attribute faultyRequestInhibited : Boolean;

            require constraint {
                faultyRequestInhibited
            }

            #derivation connection sysr08FromFsr04 {
                end #original requirement ::> fsr04_ExternalTorqueRequestProtection;
                end #derive requirement ::> sysrExternalTorqueRequestProtection;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e51", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e495", "EGAS-e496",
                    "EGAS-e508", "EGAS-e509",
                );
            }
        }

        #tsr requirement <'SYSR-09'> sysrActuatorErrorDetection
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When an actuator fault {faultPresent} (throttle regulator/clamping/output-stage or fuel quantity error) occurs, the ECU shall achieve {faultDetected}, enforce {irreversibleIcoActive} and {throttleCurrentless}, and reach {safeStateEntered} into {safeState} (FuelCutOff) within {measuredFdti} + {measuredFrti} <= {ftti}. Guarantees immediate propulsion shut-off when mechanical or electrical actuator control is compromised, preventing runaway engine torque. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr05_ActuatorErrorDetection;
            :>> asil = AsilLevel::B;
            ref state :>> safeState [1] : FuelCutOff;
            attribute :>> ftti = sg01Ftti;
            attribute irreversibleIcoActive : Boolean;
            attribute throttleCurrentless : Boolean;

            require constraint {
                irreversibleIcoActive and throttleCurrentless
            }

            #derivation connection sysr09FromFsr05 {
                end #original requirement ::> fsr05_ActuatorErrorDetection;
                end #derive requirement ::> sysrActuatorErrorDetection;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489", "EGAS-e490", "EGAS-e491",
                    "EGAS-e492", "EGAS-e493",
                );
            }
        }

        // =========================================================================
        // Nominal & Arbitration System Requirements (SYSR Usages) - From Shr-01~03, 05
        // (Note: Shr-04 is a process compliance requirement and has no runtime SYSR.)
        // =========================================================================
        #syr requirement <'SYSR-10'> sysrBrakeOverrideTorque : ResponseTimeRequirementTemplate {
            doc
            /* Under {preconditionActive} (moving vehicle with overlapping brake and propulsion demand), torque arbitration shall ensure {brakePriorityOrderIndependent} and {propulsionLimited} with {measuredResponseTime} <= {maxResponseTime} (EGAS 10.1.2.4). Guarantees deterministic brake override regardless of whether brake or accelerator was depressed first, fulfilling nominal drivability-safety arbitration (Shr-05). */
            subject egas :> egasContext.egas;
            attribute :>> maxResponseTime = interventionResponseBudget;
            attribute brakePriorityOrderIndependent : Boolean;
            attribute propulsionLimited : Boolean;

            require constraint {
                brakePriorityOrderIndependent and propulsionLimited
            }

            #derivation connection sysr10FromShr05 {
                end #original requirement ::> BrakeOverrideRequirement;
                end #derive requirement ::> sysrBrakeOverrideTorque;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247",);
            }
        }

        #syr requirement <'SYSR-11'> sysrArbitrationPriority {
            doc
            /* Whenever {safetyOrBrakeActive} holds, torque arbitration shall ensure {driverDemandOverridden} so that safety reactions and brake override take priority over nominal driver torque demand. Resolves conflicting torque requests by establishing a strict priority hierarchy where safety and braking always dominate nominal accelerator input. */
            subject ecu :> egasContext.egas.ecu;
            attribute safetyOrBrakeActive : Boolean;
            attribute driverDemandOverridden : Boolean;

            assume constraint {
                safetyOrBrakeActive
            }
            require constraint {
                driverDemandOverridden
            }

            #derivation connection sysr11FromShr03 {
                end #original requirement ::> PedalResponseRequirement;
                end #derive requirement ::> sysrArbitrationPriority;
            }
            #derivation connection sysr11FromShr05 {
                end #original requirement ::> BrakeOverrideRequirement;
                end #derive requirement ::> sysrArbitrationPriority;
            }

            @SourceRef {
                document = "Legacy SYSR-18";
            }
        }

        #syr requirement <'SYSR-12'> sysrInterventionReduction : ResponseTimeRequirementTemplate {
            doc
            /* Under {preconditionActive} (valid nominal external ECU torque reduction request), the system shall ensure {propulsionCommandsReduced} (air, fuel, ignition) with {measuredResponseTime} <= {maxResponseTime}. Enables chassis and powertrain stability controllers (ESP, TCU, AC) to reduce engine torque rapidly when vehicle dynamics demand it. */
            subject egas :> egasContext.egas;
            attribute :>> maxResponseTime = interventionResponseBudget;
            attribute propulsionCommandsReduced : Boolean;

            require constraint {
                propulsionCommandsReduced
            }

            #derivation connection sysr12FromShr02 {
                end #original requirement ::> TorqueInterventionRequirement;
                end #derive requirement ::> sysrInterventionReduction;
            }

            @SourceRef {
                document = "Legacy SYSR-03";
            }
        }

        #syr requirement <'SYSR-13'> sysrInterventionRelease {
            doc
            /* Whenever {interventionReleased} holds after external intervention or brake override, the system shall ensure {returnedToDriverDemand} to resume normalDriving.driverDemand. Ensures smooth, predictable recovery of normal driver throttle control once temporary nominal interventions conclude. */
            subject ecu :> egasContext.egas.ecu;
            attribute interventionReleased : Boolean;
            attribute returnedToDriverDemand : Boolean;

            assume constraint {
                interventionReleased
            }
            require constraint {
                returnedToDriverDemand
            }

            #derivation connection sysr13FromShr02 {
                end #original requirement ::> TorqueInterventionRequirement;
                end #derive requirement ::> sysrInterventionRelease;
            }
            #derivation connection sysr13FromShr05 {
                end #original requirement ::> BrakeOverrideRequirement;
                end #derive requirement ::> sysrInterventionRelease;
            }

            @SourceRef {
                document = "Legacy SYSR-19";
            }
        }

        #syr requirement <'SYSR-14'> sysrPedalOutputResponse : ResponseTimeRequirementTemplate {
            doc
            /* Under {preconditionActive} (accelerator pedal input in normal driving), the system shall output air and fuel commands within {measuredResponseTime} <= {maxResponseTime} while {safetyReactionsTakePriority} holds. Guarantees crisp nominal drivability response (pedalResponseBudget) without ever compromising the priority of safety reactions. */
            subject egas :> egasContext.egas;
            attribute :>> maxResponseTime = pedalResponseBudget;
            attribute safetyReactionsTakePriority : Boolean;

            require constraint {
                safetyReactionsTakePriority
            }

            #derivation connection sysr14FromShr03 {
                end #original requirement ::> PedalResponseRequirement;
                end #derive requirement ::> sysrPedalOutputResponse;
            }

            @SourceRef {
                document = "Legacy SYSR-13";
            }
        }

        #syr requirement <'SYSR-15'> sysrSteadyStateTracking {
            doc
            /* Under {inSteadyState}, the delivered torque tracking error {measuredError} shall not exceed {maxError}. Ensures accurate steady-state propulsion delivery matching driver intent across operating points (Shr-01). */
            subject egas :> egasContext.egas;
            attribute inSteadyState : Boolean;
            attribute measuredError : PercentQuantity;
            attribute maxError : PercentQuantity = steadyStateTrackingLimit;

            assume constraint {
                inSteadyState
            }
            require constraint {
                measuredError <= maxError
            }

            #derivation connection sysr15FromShr01 {
                end #original requirement ::> SteadyStatePrecisionRequirement;
                end #derive requirement ::> sysrSteadyStateTracking;
            }

            @SourceRef {
                document = "Legacy SHR-02-1";
            }
        }

        // =========================================================================
        // Additional Gap-Closure TSR Usages (Identified from 03_2 FSRs & 03_4 Behavior)
        // =========================================================================
        #tsr requirement <'SYSR-16'> sysrPedalRedundantSignals {
            doc
            /* The accelerator pedal assembly shall ensure {dualChannelPvsProvided} and {plausibilityCheckable} hold for PVS1/PVS2 signals (EGAS SReq-01). Closes the hardware-interface requirement on the pedal assembly itself so ECU plausibility checks (SYSR-05) have independent dual-channel inputs. */
            subject pedal :> egasContext.egas.accelerationPedal;
            :>> functionalSafetyRequirement = fsr01_PedalSensorPlausibility;
            :>> asil = AsilLevel::B;
            attribute dualChannelPvsProvided : Boolean;
            attribute plausibilityCheckable : Boolean;

            require constraint {
                dualChannelPvsProvided and plausibilityCheckable
            }

            #derivation connection sysr16FromFsr01 {
                end #original requirement ::> fsr01_PedalSensorPlausibility;
                end #derive requirement ::> sysrPedalRedundantSignals;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e95", "EGAS-e105",);
            }
        }

        #tsr requirement <'SYSR-17'> sysrThrottleRedundantSignals {
            doc
            /* For gasoline air-measured systems, the throttle valve assembly shall ensure {dualChannelTpsProvided} and {plausibilityCheckable} hold for TPS1/TPS2 position feedback (EGAS SReq-02). Provides the redundant throttle-position signals required by ECU/L2 plausibility monitoring (SYSR-07, SUD-L2-04) to detect throttle sensor drift or failure. */
            subject throttle :> egasContext.egas.throttleValve;
            :>> functionalSafetyRequirement = fsr02_ThrottleSensorPlausibility;
            :>> asil = AsilLevel::B;
            attribute dualChannelTpsProvided : Boolean;
            attribute plausibilityCheckable : Boolean;

            require constraint {
                dualChannelTpsProvided and plausibilityCheckable
            }

            #derivation connection sysr17FromFsr02 {
                end #original requirement ::> fsr02_ThrottleSensorPlausibility;
                end #derive requirement ::> sysrThrottleRedundantSignals;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e112",);
            }
        }

        #tsr requirement <'SYSR-18'> sysrBrakeAndCruiseSensorFaultDetection
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a brake switch or cruise control lever sensor fault {faultPresent} occurs, the ECU shall achieve {faultDetected} via plausibility checks, enforce {cruiseControlSwitchedOff}, and reach {safeStateEntered} into {safeState} (TorqueLimited) within {measuredFdti} + {measuredFrti} <= {ftti} (EGAS SReq-03). Prevents undetected brake-switch failure (which would defeat brake override) or stuck cruise-lever inputs from causing sustained unintended acceleration. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr03_SensorSystemFaultDetection;
            :>> asil = AsilLevel::B;
            ref state :>> safeState [1] : TorqueLimited;
            attribute :>> ftti = sg01Ftti;
            attribute cruiseControlSwitchedOff : Boolean;

            require constraint {
                cruiseControlSwitchedOff
            }

            #derivation connection sysr18FromFsr03 {
                end #original requirement ::> fsr03_SensorSystemFaultDetection;
                end #derive requirement ::> sysrBrakeAndCruiseSensorFaultDetection;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e107", "EGAS-e504", "EGAS-e505", "EGAS-e506",);
            }
        }

        #tsr requirement <'SYSR-19'> sysrIgnitionOffSafeEngineStop {
            doc
            /* Whenever {terminal15Off} occurs, the ECU shall ensure {independentSafeEngineStop} and {offStateEntered} hold independently of L1 control (EGAS SReq-06). Guarantees the driver can always terminate propulsion by switching off ignition (Terminal 15), even if Level 1 software is frozen or malfunctioning. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
            :>> asil = AsilLevel::B;
            attribute terminal15Off : Boolean;
            attribute independentSafeEngineStop : Boolean;
            attribute offStateEntered : Boolean;

            assume constraint {
                terminal15Off
            }
            require constraint {
                independentSafeEngineStop and offStateEntered
            }

            #derivation connection sysr19FromFsr06 {
                end #original requirement ::> fsr06_TorqueExcessSafeState;
                end #derive requirement ::> sysrIgnitionOffSafeEngineStop;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e110", "EGAS-e497", "EGAS-e502", "EGAS-e503",);
            }
        }

        #tsr requirement <'SYSR-20'> sysrPowerAndProgrammingMonitoring
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a programming integrity or power-supply fault {faultPresent} occurs, the ECU safety concept shall achieve {faultDetected}, enforce {bootBlockOrShutoffActive}, and reach {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti} (EGAS SReq-06). Prevents corrupted flash/calibration images or out-of-range supply voltages from producing erratic propulsion control or bypassing Level 2 monitoring. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
            :>> asil = AsilLevel::B;
            attribute :>> ftti = sg01Ftti;
            attribute bootBlockOrShutoffActive : Boolean;

            require constraint {
                bootBlockOrShutoffActive
            }

            #derivation connection sysr20FromFsr06 {
                end #original requirement ::> fsr06_TorqueExcessSafeState;
                end #derive requirement ::> sysrPowerAndProgrammingMonitoring;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e110", "EGAS-e498", "EGAS-e499", "EGAS-e500", "EGAS-e501",);
            }
        }

        #tsr requirement <'SYSR-21'> sysrSafeStateEscalation
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a higher-severity fault {faultPresent} (actuator cut-off fault or controller integrity fault) occurs while already in a lower safe state, the ECU shall achieve {faultDetected}, ensure {monotonicEscalationEnforced}, and reach {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}. Guarantees defense-in-depth under multiple-point or cascading faults so the system always escalates monotonically (TorqueLimited -> FuelCutOff -> FullCutOff) and never relaxes into a less restrictive state during the same driving cycle. */
            subject ecu :> egasContext.egas.ecu;
            :>> functionalSafetyRequirement = (
                fsr05_ActuatorErrorDetection, fsr06_TorqueExcessSafeState,
                fsr07_FunctionControllerMonitoring,
            );
            :>> asil = AsilLevel::B;
            attribute :>> ftti = sg01Ftti;
            attribute monotonicEscalationEnforced : Boolean;

            require constraint {
                monotonicEscalationEnforced
            }

            #derivation connection sysr21FromFsr05 {
                end #original requirement ::> fsr05_ActuatorErrorDetection;
                end #derive requirement ::> sysrSafeStateEscalation;
            }
            #derivation connection sysr21FromFsr06 {
                end #original requirement ::> fsr06_TorqueExcessSafeState;
                end #derive requirement ::> sysrSafeStateEscalation;
            }
            #derivation connection sysr21FromFsr07 {
                end #original requirement ::> fsr07_FunctionControllerMonitoring;
                end #derive requirement ::> sysrSafeStateEscalation;
            }

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e87", "EGAS-e109", "EGAS-e110", "EGAS-e111", "EGAS-e127",);
            }
        }

        // =========================================================================
        // Refinement Traceability: Behavior (03_4) & Scenarios (03_3) -> SYSRs
        // =========================================================================
        #refinement dependency behaviorRefinesSysr
            from egasBehavior
            to
                sysrTorqueComparison,
                sysrExcessConfirmation,
                sysrSafeStateEnforcement,
                sysrControllerMonitoring,
                sysrPedalSensorFaultDetection,
                sysrLimpHomeTorqueLimit,
                sysrThrottleSensorFaultDetection,
                sysrExternalTorqueRequestProtection,
                sysrActuatorErrorDetection,
                sysrBrakeOverrideTorque,
                sysrArbitrationPriority,
                sysrInterventionReduction,
                sysrInterventionRelease,
                sysrPedalOutputResponse,
                sysrSteadyStateTracking,
                sysrPedalRedundantSignals,
                sysrThrottleRedundantSignals,
                sysrBrakeAndCruiseSensorFaultDetection,
                sysrIgnitionOffSafeEngineStop,
                sysrPowerAndProgrammingMonitoring,
                sysrSafeStateEscalation;

        #refinement dependency uc1RefinesNominalDeliverySysrs
            from deliverDriverTorque
            to sysrSteadyStateTracking, sysrPedalOutputResponse;

        #refinement dependency uc2RefinesBrakeOverrideSysrs
            from overrideTorqueOnBrake
            to sysrBrakeOverrideTorque, sysrArbitrationPriority, sysrInterventionRelease;

        #refinement dependency uc3RefinesExternalInterventionSysrs
            from handleExternalTorqueIntervention
            to sysrInterventionReduction, sysrInterventionRelease, sysrArbitrationPriority;

        #refinement dependency uc4RefinesExternalFaultSysrs
            from protectExternalTorqueRequest
            to sysrExternalTorqueRequestProtection, sysrSafeStateEnforcement;

        #refinement dependency uc5RefinesMonitoringSysrs
            from monitorAndProtectTorque
            to
                sysrTorqueComparison,
                sysrExcessConfirmation,
                sysrSafeStateEnforcement,
                sysrPedalRedundantSignals,
                sysrThrottleRedundantSignals,
                sysrPedalSensorFaultDetection,
                sysrLimpHomeTorqueLimit,
                sysrThrottleSensorFaultDetection,
                sysrBrakeAndCruiseSensorFaultDetection,
                sysrActuatorErrorDetection,
                sysrPowerAndProgrammingMonitoring,
                sysrSafeStateEscalation,
                sysrControllerMonitoring;

        #refinement dependency ucCommonRefinesSafeStateEnforcement
            from transitionToSafeState
            to sysrSafeStateEnforcement, sysrSafeStateEscalation;
    } // package EgasArch_Sysr_Requirement
    package EgasArch_Fbb_Function {
        doc
        /* SPES 2020 Functional Viewpoint — Functional Black-Box (FBB) specification defining the complete General User Function hierarchy (`UF-G1` / `egasUf` containing `UF-01` through `UF-15`), boundary parameter bindings, inter-UF signal flows, and refinement traceability to requirements and black-box behavior. Bridges the Requirements Viewpoint (FSR-01..07, SYSR-01..21, EgasBehavior) to architecture-independent user functions before decomposing into atomic white-box functions (FWB) or allocating to logical components (LWB). */
        private import ScalarValues::Boolean;
        private import ModelingMetadata::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Signals::*;
        private import EgasArch_Sysr_Requirement::*;
        private import EgasArch_Shr_Fsr::*;
        private import EgasArch_Beh_Behavior::*;

        @AbstractionScope {
            fidelity = FidelityLevel::logicalDiscrete;
            excludedDomains = (
                ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,);
            role = ToolArtifactRole::architectureStructure;
        }

        // Single-use UF-01 ~ UF-15 and UF-G1 definitions are inlined directly as usages inside
        // `#FunctionalBlackBox action <'UF-G1'> egasUf` (eliminating 16 single-use action defs).
        // `activeStates` strongly references the authoritative operating states of
        // `EgasArch_Beh_Behavior::egasBehavior` (zero String literals -> Reasoner-ready).
        #FunctionalBlackBox action <'UF-G1'> egasUf {
            doc
            /* EGAS Functional Black-Box (UF-01..UF-15). */
            // System Boundary Inputs (7) & Outputs (3) aligned 1:1 with EgasSystem (10 boundary ports)
            in driverPedal : DriverPedalActuation;
            in cruiseControl : CruiseControlRequest;
            in brakePosition : BrakePedalPosition;
            in torqueRequest : TorqueInterventionRequest;
            in engineSensor : EngineSensorData;
            in ignitionInput : IgnitionSignal;
            in vehicleSpeedInput : VehicleSpeedData;
            out airFlow : IntakeAirFlow;
            out fuelCommand : FuelIgnitionCommand;
            out warning : DashboardWarning;
            action <'UF-01'> torqueComparison {
                doc
                /* Compare actual vs. permissible torque (SYSR-01). */
                in pedalPosition : AccelerationPedalPosition;
                in cruiseControl : CruiseControlRequest;
                in brakePosition : BrakePedalPosition;
                in torqueRequest : TorqueInterventionRequest;
                in engineSensor : EngineSensorData;
                out excessFlag : TorqueExcessFlag;
                ref state activeStates [1..*];
            }

            action <'UF-02'> excessConfirmation {
                doc
                /* Debounce torque excess & request safe state (SYSR-02). */
                in excessFlag : TorqueExcessFlag;
                out safeStateRequest : SafeStateRequest;
                ref state activeStates [1..*];
            }

            action <'UF-03'> safeStateEnforcement {
                doc
                /* Enforce safe state, ICO & driver warning (SYSR-03,21). */
                in safeStateRequest : SafeStateRequest;
                in throttleFault : ThrottleFaultStatus;
                in injectionCutOff : InjectionCutOffRequest;
                in demand : TorqueDemand;
                out safeDemand : TorqueDemand;
                out injectionCutOffOut : InjectionCutOffRequest;
                out warning : DashboardWarning;
                ref state activeStates [1..*];
            }

            action <'UF-04'> pedalSensorFaultDetection {
                doc
                /* Check PVS1/PVS2 pedal plausibility (SYSR-05). */
                in pedalPosition : AccelerationPedalPosition;
                out pedalFault : PedalFaultStatus;
                ref state activeStates [1..*];
            }

            action <'UF-05'> limpHomeTorqueLimit {
                doc
                /* Cap torque to limp-home on pedal fault (SYSR-06). */
                in pedalFault : PedalFaultStatus;
                in safeStateRequest : SafeStateRequest;
                in demand : TorqueDemand;
                out limitedDemand : TorqueDemand;
                ref state activeStates [1..*];
            }

            action <'UF-06'> torqueArbitration {
                doc
                /* Arbitrate pedal, CC, brake & ext. torque (SYSR-10..15). */
                in pedalPosition : AccelerationPedalPosition;
                in cruiseControl : CruiseControlRequest;
                in brakePosition : BrakePedalPosition;
                in torqueRequest : TorqueInterventionRequest;
                in vehicleSpeedInput : VehicleSpeedData;
                in pedalFault : PedalFaultStatus;
                in externalRequestFault : ExternalRequestFaultStatus;
                in safeStateRequest : SafeStateRequest;
                out demand : TorqueDemand;
                ref state activeStates [1..*];
            }

            action <'UF-07'> pedalOutputResponse {
                doc
                /* Generate throttle/fuel cmds & L3 shut-off (SYSR-14,19). */
                in demand : TorqueDemand;
                in engineSensor : EngineSensorData;
                in ignitionInput : IgnitionSignal;
                in injectionCutOff : InjectionCutOffRequest;
                in shutOffRequest : ShutOffRequest;
                out throttleCommand : ThrottleControlCommand;
                out fuelCommand : FuelIgnitionCommand;
                attribute shutOffLatched : Boolean = true {
                    @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e403", "EGAS-e404",); }
                }
                ref state activeStates [1..*];
            }

            action <'UF-08'> controllerMonitoring {
                doc
                /* L3 Q&A & controller integrity monitor (SYSR-04,20). */
                in ignitionInput : IgnitionSignal;
                in qnaAnswer : QnaAnswer;
                out qnaQuestion : QnaQuestion;
                out shutOffRequest : ShutOffRequest;
                ref state activeStates [1..*];
            }

            action <'UF-09'> qnaAnswering {
                doc
                /* Answer L3 Q&A challenges in MCU (SYSR-04). */
                in qnaQuestion : QnaQuestion;
                out qnaAnswer : QnaAnswer;
                ref state activeStates [1..*];
            }

            action <'UF-10'> throttleSensorFaultDetection {
                doc
                /* Check TPS1/TPS2 throttle plausibility (SYSR-07). */
                in engineSensor : EngineSensorData;
                in throttleFeedback : ThrottlePositionFeedback;
                out throttleFault : ThrottleFaultStatus;
                out safeStateRequest : SafeStateRequest;
                ref state activeStates [1..*];
            }

            action <'UF-11'> externalTorqueRequestProtection {
                doc
                /* Validate external ECU & CC torque requests (SYSR-08). */
                in torqueRequest : TorqueInterventionRequest;
                in cruiseControl : CruiseControlRequest;
                out externalRequestFault : ExternalRequestFaultStatus;
                out safeStateRequest : SafeStateRequest;
                ref state activeStates [1..*];
            }

            action <'UF-12'> actuatorErrorDetection {
                doc
                /* Detect throttle/fuel actuator errors & ICO (SYSR-09). */
                in throttleCommand : ThrottleControlCommand;
                in throttleFeedback : ThrottlePositionFeedback;
                in engineSensor : EngineSensorData;
                out injectionCutOff : InjectionCutOffRequest;
                out safeStateRequest : SafeStateRequest;
                ref state activeStates [1..*];
            }

            action <'UF-13'> brakeAndCruiseSensorFaultDetection {
                doc
                /* Check brake & CC lever sensor plausibility (SYSR-18). */
                in brakePosition : BrakePedalPosition;
                in cruiseControl : CruiseControlRequest;
                out safeStateRequest : SafeStateRequest;
                ref state activeStates [1..*];
            }

            action <'UF-14'> pedalSensing {
                doc
                /* Transduce pedal travel to PVS1/PVS2 (SYSR-16). */
                in driverPedal : DriverPedalActuation;
                out pedalPosition : AccelerationPedalPosition;
                ref state activeStates [1..*];
            }

            action <'UF-15'> throttleActuationAndSensing {
                doc
                /* Actuate throttle & return TPS1/TPS2 (SYSR-17). */
                in throttleCommand : ThrottleControlCommand;
                out airFlow : IntakeAirFlow;
                out throttleFeedback : ThrottlePositionFeedback;
                ref state activeStates [1..*];
            }

            // System Boundary Parameter Bindings (zero dangling pins across UF-01 ~ UF-15)
            bind driverPedal = pedalSensing.driverPedal;

            bind cruiseControl = torqueComparison.cruiseControl;
            bind cruiseControl = torqueArbitration.cruiseControl;
            bind cruiseControl = externalTorqueRequestProtection.cruiseControl;
            bind cruiseControl = brakeAndCruiseSensorFaultDetection.cruiseControl;

            bind brakePosition = torqueComparison.brakePosition;
            bind brakePosition = torqueArbitration.brakePosition;
            bind brakePosition = brakeAndCruiseSensorFaultDetection.brakePosition;

            bind torqueRequest = torqueComparison.torqueRequest;
            bind torqueRequest = torqueArbitration.torqueRequest;
            bind torqueRequest = externalTorqueRequestProtection.torqueRequest;

            bind engineSensor = torqueComparison.engineSensor;
            bind engineSensor = pedalOutputResponse.engineSensor;
            bind engineSensor = throttleSensorFaultDetection.engineSensor;
            bind engineSensor = actuatorErrorDetection.engineSensor;

            bind ignitionInput = pedalOutputResponse.ignitionInput;
            bind ignitionInput = controllerMonitoring.ignitionInput;
            bind vehicleSpeedInput = torqueArbitration.vehicleSpeedInput;

            bind throttleActuationAndSensing.airFlow = airFlow;
            bind pedalOutputResponse.fuelCommand = fuelCommand;
            bind safeStateEnforcement.warning = warning;

            // Pedal sensing (boundary DriverPedalActuation -> redundant PVS1/PVS2)
            flow pedalSensing.pedalPosition to torqueComparison.pedalPosition;
            flow pedalSensing.pedalPosition to pedalSensorFaultDetection.pedalPosition;
            flow pedalSensing.pedalPosition to torqueArbitration.pedalPosition;

            // Torque monitoring & safe-state request chain (L2)
            flow torqueComparison.excessFlag to excessConfirmation.excessFlag;
            flow excessConfirmation.safeStateRequest to safeStateEnforcement.safeStateRequest;
            flow excessConfirmation.safeStateRequest to torqueArbitration.safeStateRequest;
            flow excessConfirmation.safeStateRequest to limpHomeTorqueLimit.safeStateRequest;

            // External torque request protection chain (L2, FSR-04 / SYSR-08)
            flow
                externalTorqueRequestProtection.externalRequestFault
                to torqueArbitration.externalRequestFault;
            flow
                externalTorqueRequestProtection.safeStateRequest
                to safeStateEnforcement.safeStateRequest;
            flow
                externalTorqueRequestProtection.safeStateRequest
                to torqueArbitration.safeStateRequest;
            flow
                externalTorqueRequestProtection.safeStateRequest
                to limpHomeTorqueLimit.safeStateRequest;

            // Throttle sensor & actuator fault monitoring chains (L2, FSR-02 / FSR-05)
            flow
                throttleActuationAndSensing.throttleFeedback
                to throttleSensorFaultDetection.throttleFeedback;
            flow
                throttleActuationAndSensing.throttleFeedback
                to actuatorErrorDetection.throttleFeedback;
            flow throttleSensorFaultDetection.throttleFault to safeStateEnforcement.throttleFault;
            flow
                throttleSensorFaultDetection.safeStateRequest
                to safeStateEnforcement.safeStateRequest;
            flow
                throttleSensorFaultDetection.safeStateRequest to torqueArbitration.safeStateRequest;
            flow
                throttleSensorFaultDetection.safeStateRequest
                to limpHomeTorqueLimit.safeStateRequest;
            flow actuatorErrorDetection.injectionCutOff to safeStateEnforcement.injectionCutOff;
            flow actuatorErrorDetection.safeStateRequest to safeStateEnforcement.safeStateRequest;
            flow actuatorErrorDetection.safeStateRequest to torqueArbitration.safeStateRequest;
            flow actuatorErrorDetection.safeStateRequest to limpHomeTorqueLimit.safeStateRequest;

            // Pedal, brake, and cruise sensor fault chains (L1, FSR-01 / FSR-03)
            flow pedalSensorFaultDetection.pedalFault to limpHomeTorqueLimit.pedalFault;
            flow pedalSensorFaultDetection.pedalFault to torqueArbitration.pedalFault;
            flow
                brakeAndCruiseSensorFaultDetection.safeStateRequest
                to safeStateEnforcement.safeStateRequest;
            flow
                brakeAndCruiseSensorFaultDetection.safeStateRequest
                to torqueArbitration.safeStateRequest;
            flow
                brakeAndCruiseSensorFaultDetection.safeStateRequest
                to limpHomeTorqueLimit.safeStateRequest;

            // Arbitrated demand -> safe-state enforcement -> output response -> throttle actuation
            flow torqueArbitration.demand to safeStateEnforcement.demand;
            flow torqueArbitration.demand to limpHomeTorqueLimit.demand;
            flow limpHomeTorqueLimit.limitedDemand to safeStateEnforcement.demand;
            flow safeStateEnforcement.safeDemand to pedalOutputResponse.demand;
            flow safeStateEnforcement.injectionCutOffOut to pedalOutputResponse.injectionCutOff;
            flow pedalOutputResponse.throttleCommand to throttleActuationAndSensing.throttleCommand;
            flow pedalOutputResponse.throttleCommand to actuatorErrorDetection.throttleCommand;

            // Independent L3 controller monitoring & shut-off path (bypasses L1 arbitration & L2 reaction)
            flow controllerMonitoring.shutOffRequest to pedalOutputResponse.shutOffRequest;
            flow controllerMonitoring.qnaQuestion to qnaAnswering.qnaQuestion;
            flow qnaAnswering.qnaAnswer to controllerMonitoring.qnaAnswer;
        }

        // =========================================================================
        // Refinement Traceability: User Functions -> FSR-01 ~ FSR-07 (7/7)
        //                          & SYSR-01 ~ SYSR-21 (21/21)
        // In SysML v2, `satisfy ... by ...` binds to a requirement's structural
        // `subject` (Part in 03_Logical); functional Actions trace via
        // `#refinement dependency` (consistent with 03_4_EgasArch_Beh_Behavior).
        // =========================================================================
        #refinement dependency uf01RefinesReqs
            from egasUf::torqueComparison
            to fsr06_TorqueExcessSafeState, sysrTorqueComparison;

        #refinement dependency uf02RefinesReqs
            from egasUf::excessConfirmation
            to fsr06_TorqueExcessSafeState, sysrExcessConfirmation;

        #refinement dependency uf03RefinesReqs
            from egasUf::safeStateEnforcement
            to
                fsr02_ThrottleSensorPlausibility,
                fsr04_ExternalTorqueRequestProtection,
                fsr05_ActuatorErrorDetection,
                fsr06_TorqueExcessSafeState,
                sysrSafeStateEnforcement,
                sysrIgnitionOffSafeEngineStop,
                sysrSafeStateEscalation;

        #refinement dependency uf04RefinesReqs
            from egasUf::pedalSensorFaultDetection
            to
                fsr01_PedalSensorPlausibility,
                fsr03_SensorSystemFaultDetection,
                sysrPedalSensorFaultDetection;

        #refinement dependency uf05RefinesReqs
            from egasUf::limpHomeTorqueLimit
            to fsr01_PedalSensorPlausibility, sysrLimpHomeTorqueLimit;

        #refinement dependency uf06RefinesReqs
            from egasUf::torqueArbitration
            to
                fsr04_ExternalTorqueRequestProtection,
                sysrBrakeOverrideTorque,
                sysrArbitrationPriority,
                sysrInterventionReduction,
                sysrInterventionRelease,
                sysrSteadyStateTracking;

        #refinement dependency uf07RefinesReqs
            from egasUf::pedalOutputResponse
            to
                fsr05_ActuatorErrorDetection,
                fsr06_TorqueExcessSafeState,
                fsr07_FunctionControllerMonitoring,
                sysrControllerMonitoring,
                sysrPedalOutputResponse,
                sysrSteadyStateTracking,
                sysrIgnitionOffSafeEngineStop,
                sysrPowerAndProgrammingMonitoring,
                sysrSafeStateEscalation;

        #refinement dependency uf08RefinesReqs
            from egasUf::controllerMonitoring
            to
                fsr07_FunctionControllerMonitoring,
                sysrControllerMonitoring,
                sysrPowerAndProgrammingMonitoring;

        #refinement dependency uf09RefinesReqs
            from egasUf::qnaAnswering
            to fsr07_FunctionControllerMonitoring, sysrControllerMonitoring;

        #refinement dependency uf10RefinesReqs
            from egasUf::throttleSensorFaultDetection
            to
                fsr02_ThrottleSensorPlausibility,
                fsr03_SensorSystemFaultDetection,
                sysrThrottleSensorFaultDetection;

        #refinement dependency uf11RefinesReqs
            from egasUf::externalTorqueRequestProtection
            to fsr04_ExternalTorqueRequestProtection, sysrExternalTorqueRequestProtection;

        #refinement dependency uf12RefinesReqs
            from egasUf::actuatorErrorDetection
            to fsr05_ActuatorErrorDetection, sysrActuatorErrorDetection;

        #refinement dependency uf13RefinesReqs
            from egasUf::brakeAndCruiseSensorFaultDetection
            to fsr03_SensorSystemFaultDetection, sysrBrakeAndCruiseSensorFaultDetection;

        #refinement dependency uf14RefinesReqs
            from egasUf::pedalSensing
            to fsr01_PedalSensorPlausibility, sysrPedalRedundantSignals;

        #refinement dependency uf15RefinesReqs
            from egasUf::throttleActuationAndSensing
            to fsr02_ThrottleSensorPlausibility, sysrThrottleRedundantSignals;

        // =========================================================================
        // Direct Behavior Refinement Traceability: UFs -> EgasArch_Beh_Behavior (8 Actions)
        // =========================================================================
        #refinement dependency ufsRefineDeliverPropulsion
            from
                egasUf::pedalSensing,
                egasUf::torqueArbitration,
                egasUf::pedalOutputResponse,
                egasUf::throttleActuationAndSensing
            to DeliverRequestedPropulsion;

        #refinement dependency ufsRefineExternalReduction
            from egasUf::torqueArbitration, egasUf::pedalOutputResponse
            to ApplyExternalTorqueReduction;

        #refinement dependency ufsRefineBrakeOverride
            from egasUf::torqueArbitration, egasUf::pedalOutputResponse
            to ApplyBrakeOverride;

        #refinement dependency ufsRefineRejectExternal
            from egasUf::externalTorqueRequestProtection, egasUf::torqueArbitration
            to RejectFaultyExternalRequest;

        #refinement dependency ufsRefineLimitPower
            from
                egasUf::limpHomeTorqueLimit,
                egasUf::safeStateEnforcement,
                egasUf::pedalOutputResponse
            to LimitPropulsionPower;

        #refinement dependency ufsRefineCutOffPropulsion
            from
                egasUf::safeStateEnforcement,
                egasUf::controllerMonitoring,
                egasUf::pedalOutputResponse
            to CutOffPropulsion;

        #refinement dependency ufsRefineDetectAndConfirmFault
            from
                egasUf::torqueComparison,
                egasUf::excessConfirmation,
                egasUf::pedalSensorFaultDetection,
                egasUf::controllerMonitoring,
                egasUf::qnaAnswering,
                egasUf::throttleSensorFaultDetection,
                egasUf::externalTorqueRequestProtection,
                egasUf::actuatorErrorDetection,
                egasUf::brakeAndCruiseSensorFaultDetection
            to DetectAndConfirmFault;

        #refinement dependency uf03RefinesWarnDriver
            from egasUf::safeStateEnforcement
            to WarnDriver;
    } // package EgasArch_Fbb_Function

    package EgasArch_Fwb_Function {
        doc
        /* SPES 2020 Functional Viewpoint — Functional White-Box (FWB) refinement (`UF-G1-WB` / `egasUfWb`) decomposing all 15 user functions (`UF-01`..`UF-15`) into 26 atomic white-box functions (`FN-01`..`FN-26`) with internal parameter bindings and dataflows. Exposes the fine-grained computational steps needed to allocate distinct safety and control responsibilities unambiguously to Layer-0 logical components and Layer-1 `l2Monitor` SUD units without duplicating inter-UF interfaces. */
        private import ScalarValues::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Signals::*;
        private import EgasArch_Fbb_Function::*;

        @AbstractionScope {
            fidelity = FidelityLevel::logicalDiscrete;
            excludedDomains = (
                ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,);
            role = ToolArtifactRole::architectureStructure;
        }

        // Subsets `egasUf` directly via usage-to-usage subsetting (`:>`) without a redundant
        // single-use `action def EgasUserFunctionsWb`.
        #FunctionalWhiteBox action <'UF-G1-WB'> egasUfWb :> egasUf {
            doc
            /* EGAS Functional White-Box (FN-01..FN-26). */
            // UF-01 White-Box Decomposition (GP-A)
            action :>> torqueComparison {
                action <'FN-01'> derivePermissibleTorque {
                    doc
                    /* Derive permissible torque from driver/ext inputs. */
                    in pedalPosition : AccelerationPedalPosition;
                    in cruiseControl : CruiseControlRequest;
                    in brakePosition : BrakePedalPosition;
                    in torqueRequest : TorqueInterventionRequest;
                    out permissibleTorque : TorqueQuantity;
                }

                action <'FN-02'> estimateActualTorque {
                    doc
                    /* Estimate actual torque from engine sensors. */
                    in engineSensor : EngineSensorData;
                    out actualTorque : TorqueQuantity;
                }

                action <'FN-03'> compareTorque {
                    doc
                    /* Compare actual vs. permissible torque; set flag. */
                    in permissibleTorque : TorqueQuantity;
                    in actualTorque : TorqueQuantity;
                    out excessFlag : TorqueExcessFlag;
                }

                bind pedalPosition = derivePermissibleTorque.pedalPosition;
                bind cruiseControl = derivePermissibleTorque.cruiseControl;
                bind brakePosition = derivePermissibleTorque.brakePosition;
                bind torqueRequest = derivePermissibleTorque.torqueRequest;
                bind engineSensor = estimateActualTorque.engineSensor;
                flow derivePermissibleTorque.permissibleTorque to compareTorque.permissibleTorque;
                flow estimateActualTorque.actualTorque to compareTorque.actualTorque;
                bind compareTorque.excessFlag = excessFlag;
            }

            // UF-02 White-Box Decomposition (GP-A)
            action :>> excessConfirmation {
                action <'FN-04'> confirmExcessPersistence {
                    doc
                    /* Debounce torque excess over confirmation time. */
                    in excessFlag : TorqueExcessFlag;
                    out confirmedExcess : Boolean;
                }

                action <'FN-05'> issueSafeStateRequest {
                    doc
                    /* Convert confirmed excess to SafeStateRequest. */
                    in confirmedExcess : Boolean;
                    out safeStateRequest : SafeStateRequest;
                }

                bind excessFlag = confirmExcessPersistence.excessFlag;
                flow
                    confirmExcessPersistence.confirmedExcess
                    to issueSafeStateRequest.confirmedExcess;
                bind issueSafeStateRequest.safeStateRequest = safeStateRequest;
            }

            // UF-03 White-Box Decomposition (GP-A)
            action :>> safeStateEnforcement {
                action <'FN-06'> forceSafeStateDemand {
                    doc
                    /* Force safe-state torque demand & ICO escalation. */
                    in safeStateRequest : SafeStateRequest;
                    in throttleFault : ThrottleFaultStatus;
                    in injectionCutOff : InjectionCutOffRequest;
                    in demand : TorqueDemand;
                    out safeDemand : TorqueDemand;
                    out injectionCutOffOut : InjectionCutOffRequest;
                }

                action <'FN-07'> raiseDriverWarning {
                    doc
                    /* Raise optical dashboard warning on safe state. */
                    in safeStateRequest : SafeStateRequest;
                    out warning : DashboardWarning;
                }

                bind safeStateRequest = forceSafeStateDemand.safeStateRequest;
                bind safeStateRequest = raiseDriverWarning.safeStateRequest;
                bind throttleFault = forceSafeStateDemand.throttleFault;
                bind injectionCutOff = forceSafeStateDemand.injectionCutOff;
                bind demand = forceSafeStateDemand.demand;
                bind forceSafeStateDemand.safeDemand = safeDemand;
                bind forceSafeStateDemand.injectionCutOffOut = injectionCutOffOut;
                bind raiseDriverWarning.warning = warning;
            }

            // UF-04 White-Box Decomposition (GP-B)
            action :>> pedalSensorFaultDetection {
                action <'FN-08'> comparePedalChannels {
                    doc
                    /* Compare redundant PVS1/PVS2 pedal channels. */
                    in pedalPosition : AccelerationPedalPosition;
                    out channelDeviated : Boolean;
                }

                action <'FN-09'> confirmPedalFault {
                    doc
                    /* Confirm persistent pedal deviation fault. */
                    in channelDeviated : Boolean;
                    out pedalFault : PedalFaultStatus;
                }

                bind pedalPosition = comparePedalChannels.pedalPosition;
                flow comparePedalChannels.channelDeviated to confirmPedalFault.channelDeviated;
                bind confirmPedalFault.pedalFault = pedalFault;
            }

            // UF-05 White-Box Decomposition (GP-B)
            action :>> limpHomeTorqueLimit {
                action <'FN-10'> evaluateLimpHomeCondition {
                    doc
                    /* Decide limp-home limiting from fault & requests. */
                    in pedalFault : PedalFaultStatus;
                    in safeStateRequest : SafeStateRequest;
                    out limpHomeActive : Boolean;
                }

                action <'FN-11'> limitTorqueDemand {
                    doc
                    /* Clamp torque demand to limpHomeTorqueLimit. */
                    in limpHomeActive : Boolean;
                    in demand : TorqueDemand;
                    out limitedDemand : TorqueDemand;
                }

                bind pedalFault = evaluateLimpHomeCondition.pedalFault;
                bind safeStateRequest = evaluateLimpHomeCondition.safeStateRequest;
                flow evaluateLimpHomeCondition.limpHomeActive to limitTorqueDemand.limpHomeActive;
                bind demand = limitTorqueDemand.demand;
                bind limitTorqueDemand.limitedDemand = limitedDemand;
            }

            // UF-06 White-Box Decomposition (L1 Torque Arbitration)
            action :>> torqueArbitration {
                action <'FN-15'> interpretDriverAndCruiseRequest {
                    doc
                    /* Convert pedal & CC inputs to torque demand. */
                    in pedalPosition : AccelerationPedalPosition;
                    in cruiseControl : CruiseControlRequest;
                    in pedalFault : PedalFaultStatus;
                    out propulsionDemand : TorqueDemand;
                }

                action <'FN-16'> filterExternalIntervention {
                    doc
                    /* Filter faulty external ECU requests (SYSR-12,13). */
                    in torqueRequest : TorqueInterventionRequest;
                    in externalRequestFault : ExternalRequestFaultStatus;
                    out validatedIntervention : TorqueInterventionRequest;
                }

                action <'FN-17'> arbitrateTorquePriority {
                    doc
                    /* Arbitrate torque with safety priority (SYSR-10,11). */
                    in propulsionDemand : TorqueDemand;
                    in validatedIntervention : TorqueInterventionRequest;
                    in brakePosition : BrakePedalPosition;
                    in vehicleSpeedInput : VehicleSpeedData;
                    in safeStateRequest : SafeStateRequest;
                    out demand : TorqueDemand;
                }

                bind pedalPosition = interpretDriverAndCruiseRequest.pedalPosition;
                bind cruiseControl = interpretDriverAndCruiseRequest.cruiseControl;
                bind pedalFault = interpretDriverAndCruiseRequest.pedalFault;
                bind torqueRequest = filterExternalIntervention.torqueRequest;
                bind externalRequestFault = filterExternalIntervention.externalRequestFault;
                bind brakePosition = arbitrateTorquePriority.brakePosition;
                bind vehicleSpeedInput = arbitrateTorquePriority.vehicleSpeedInput;
                bind safeStateRequest = arbitrateTorquePriority.safeStateRequest;
                flow
                    interpretDriverAndCruiseRequest.propulsionDemand
                    to arbitrateTorquePriority.propulsionDemand;
                flow
                    filterExternalIntervention.validatedIntervention
                    to arbitrateTorquePriority.validatedIntervention;
                bind arbitrateTorquePriority.demand = demand;
            }

            // UF-07 White-Box Decomposition (L2 Output & Shut-Off Actuation)
            action :>> pedalOutputResponse {
                action <'FN-18'> controlThrottleCommandPath {
                    doc
                    /* Compute throttle cmd & L3 disable (SYSR-14,15). */
                    in demand : TorqueDemand;
                    in engineSensor : EngineSensorData;
                    in shutOffRequest : ShutOffRequest;
                    out throttleCommand : ThrottleControlCommand;
                }

                action <'FN-19'> controlFuelAndShutOffPath {
                    doc
                    /* Compute fuel/ign cmd, ICO & shut-off (SYSR-19,21). */
                    in demand : TorqueDemand;
                    in engineSensor : EngineSensorData;
                    in ignitionInput : IgnitionSignal;
                    in injectionCutOff : InjectionCutOffRequest;
                    in shutOffRequest : ShutOffRequest;
                    out fuelCommand : FuelIgnitionCommand;
                }

                bind demand = controlThrottleCommandPath.demand;
                bind engineSensor = controlThrottleCommandPath.engineSensor;
                bind shutOffRequest = controlThrottleCommandPath.shutOffRequest;
                bind demand = controlFuelAndShutOffPath.demand;
                bind engineSensor = controlFuelAndShutOffPath.engineSensor;
                bind ignitionInput = controlFuelAndShutOffPath.ignitionInput;
                bind injectionCutOff = controlFuelAndShutOffPath.injectionCutOff;
                bind shutOffRequest = controlFuelAndShutOffPath.shutOffRequest;
                bind controlThrottleCommandPath.throttleCommand = throttleCommand;
                bind controlFuelAndShutOffPath.fuelCommand = fuelCommand;
            }

            // UF-08 White-Box Decomposition (L3 Independent Controller Monitoring)
            action :>> controllerMonitoring {
                action <'FN-12'> checkQnaAnswer {
                    doc
                    /* Issue cyclic L3 Q&A & check answers (SYSR-04). */
                    in qnaAnswer : QnaAnswer;
                    out qnaQuestion : QnaQuestion;
                    out answerWrong : Boolean;
                }

                action <'FN-24'> monitorPowerAndProgramIntegrity {
                    doc
                    /* Monitor ECU power & program integrity (SYSR-20). */
                    in ignitionInput : IgnitionSignal;
                    out integrityFault : Boolean;
                }

                action <'FN-13'> requestShutOff {
                    doc
                    /* Trigger latched L3 shut-off on fault (SYSR-04,20). */
                    in answerWrong : Boolean;
                    in integrityFault : Boolean;
                    out shutOffRequest : ShutOffRequest;
                }

                bind ignitionInput = monitorPowerAndProgramIntegrity.ignitionInput;
                bind qnaAnswer = checkQnaAnswer.qnaAnswer;
                bind checkQnaAnswer.qnaQuestion = qnaQuestion;
                flow checkQnaAnswer.answerWrong to requestShutOff.answerWrong;
                flow
                    monitorPowerAndProgramIntegrity.integrityFault to requestShutOff.integrityFault;
                bind requestShutOff.shutOffRequest = shutOffRequest;
            }

            // UF-09 White-Box Decomposition (L3_SW Q&A Responder)
            action :>> qnaAnswering {
                action <'FN-20'> computeQnaResponse {
                    doc
                    /* Compute L3_SW diagnostic answer for UF-08 Q&A. */
                    in qnaQuestion : QnaQuestion;
                    out qnaAnswer : QnaAnswer;
                }

                bind qnaQuestion = computeQnaResponse.qnaQuestion;
                bind computeQnaResponse.qnaAnswer = qnaAnswer;
            }

            // UF-10 White-Box Decomposition (Throttle Sensor Plausibility)
            action :>> throttleSensorFaultDetection {
                action <'FN-14'> checkThrottleSensor {
                    doc
                    /* Check TPS1/TPS2 plausibility vs. engine (SYSR-07). */
                    in engineSensor : EngineSensorData;
                    in throttleFeedback : ThrottlePositionFeedback;
                    out throttleFault : ThrottleFaultStatus;
                    out safeStateRequest : SafeStateRequest;
                }

                bind engineSensor = checkThrottleSensor.engineSensor;
                bind throttleFeedback = checkThrottleSensor.throttleFeedback;
                bind checkThrottleSensor.throttleFault = throttleFault;
                bind checkThrottleSensor.safeStateRequest = safeStateRequest;
            }

            // UF-11 White-Box Decomposition (External Torque Request Protection)
            action :>> externalTorqueRequestProtection {
                action <'FN-21'> validateExternalTorqueRequest {
                    doc
                    /* Check external/CC integrity & actuality (SYSR-08). */
                    in torqueRequest : TorqueInterventionRequest;
                    in cruiseControl : CruiseControlRequest;
                    out externalRequestFault : ExternalRequestFaultStatus;
                    out safeStateRequest : SafeStateRequest;
                }

                bind torqueRequest = validateExternalTorqueRequest.torqueRequest;
                bind cruiseControl = validateExternalTorqueRequest.cruiseControl;
                bind validateExternalTorqueRequest.externalRequestFault = externalRequestFault;
                bind validateExternalTorqueRequest.safeStateRequest = safeStateRequest;
            }

            // UF-12 White-Box Decomposition (Actuator Error Detection & ICO)
            action :>> actuatorErrorDetection {
                action <'FN-22'> detectThrottleAndFuelActuatorError {
                    doc
                    /* Detect throttle/fuel actuator faults & ICO (SYSR-09). */
                    in throttleCommand : ThrottleControlCommand;
                    in throttleFeedback : ThrottlePositionFeedback;
                    in engineSensor : EngineSensorData;
                    out injectionCutOff : InjectionCutOffRequest;
                    out safeStateRequest : SafeStateRequest;
                }

                bind throttleCommand = detectThrottleAndFuelActuatorError.throttleCommand;
                bind throttleFeedback = detectThrottleAndFuelActuatorError.throttleFeedback;
                bind engineSensor = detectThrottleAndFuelActuatorError.engineSensor;
                bind detectThrottleAndFuelActuatorError.injectionCutOff = injectionCutOff;
                bind detectThrottleAndFuelActuatorError.safeStateRequest = safeStateRequest;
            }

            // UF-13 White-Box Decomposition (Brake & Cruise Sensor Fault Detection)
            action :>> brakeAndCruiseSensorFaultDetection {
                action <'FN-23'> checkBrakeAndCruisePlausibility {
                    doc
                    /* Check brake & CC lever plausibility (SYSR-18). */
                    in brakePosition : BrakePedalPosition;
                    in cruiseControl : CruiseControlRequest;
                    out safeStateRequest : SafeStateRequest;
                }

                bind brakePosition = checkBrakeAndCruisePlausibility.brakePosition;
                bind cruiseControl = checkBrakeAndCruisePlausibility.cruiseControl;
                bind checkBrakeAndCruisePlausibility.safeStateRequest = safeStateRequest;
            }

            // UF-14 White-Box Decomposition (Pedal Sensing Subsystem)
            action :>> pedalSensing {
                action <'FN-25'> acquireDualPedalChannels {
                    doc
                    /* Convert pedal travel to dual PVS1/PVS2 (SYSR-16). */
                    in driverPedal : DriverPedalActuation;
                    out pedalPosition : AccelerationPedalPosition;
                }

                bind driverPedal = acquireDualPedalChannels.driverPedal;
                bind acquireDualPedalChannels.pedalPosition = pedalPosition;
            }

            // UF-15 White-Box Decomposition (Throttle Actuation & Sensing Subsystem)
            action :>> throttleActuationAndSensing {
                action <'FN-26'> actuateThrottleAndAcquireFeedback {
                    doc
                    /* Actuate throttle & measure TPS1/TPS2 (SYSR-17). */
                    in throttleCommand : ThrottleControlCommand;
                    out airFlow : IntakeAirFlow;
                    out throttleFeedback : ThrottlePositionFeedback;
                }

                bind throttleCommand = actuateThrottleAndAcquireFeedback.throttleCommand;
                bind actuateThrottleAndAcquireFeedback.airFlow = airFlow;
                bind actuateThrottleAndAcquireFeedback.throttleFeedback = throttleFeedback;
            }
        }
    } // package EgasArch_Fwb_Function

    package EgasArch_Lbb_Logical {
        doc
        /* SPES 2020 Logical Viewpoint — Logical Black-Box (LBB, Abstraction Layer 0) defining `logicalEgasBb` (`LBB-EGAS`) and its three top-level subsystem boundaries (`LBB-PED`, `LBB-ECU`, `LBB-THR`) per EGAS v6.0 Figure 1. Establishes the structural black-box baseline before internal ECU logical decomposition, guaranteeing exact port and boundary continuity between the Requirements Context (`egasContext.egas`) and Logical White-Box (`logicalEgasWb`). */
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Ctx_Context::egasContext;

        @AbstractionScope {
            fidelity = FidelityLevel::logicalDiscrete;
            excludedDomains = (
                ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,);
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
    package EgasArch_Lwb_Logical {
        doc
        /* SPES 2020 Logical Viewpoint — Logical White-Box (LWB, Abstraction Layer 0) decomposing `logicalEgasBb` into 8 logical components (`LC-PED`, `LC-THR`, and 6 ECU components `LC-01`..`LC-06`), 9 internal logical port definitions, 15 named channels, 100% UF/FN function allocations, 100% SYSR satisfactions, 5 end-to-end Logical Safety Mechanisms (`LSM-01`..`LSM-05`), and Dependent Failure Analysis (4 CCFs and 2 FFI requirements). Realizes the EGAS v6.0 3-level monitoring concept (Level 1 function, Level 2 functional monitoring/reaction, Level 3 independent controller monitoring) in a hardware-independent logical architecture prior to physical ECU/task deployment. */
        private import Allocations::*;
        private import ModelingMetadata::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Signals::*;
        private import EgasArch_Common_Faults::*;
        private import EgasArch_Common_Catalog::EgasStandard::*;
        private import EgasArch_Common_Catalog::SafetyTargets::sg01Asil;
        private import EgasArch_Common_Catalog::SafetyTargets::sg01Ftti;
        private import EgasArch_Common_Catalog::SafetyTargets::p1Fdti;
        private import EgasArch_Common_Catalog::SafetyTargets::p1Frti;
        private import EgasArch_Common_Catalog::SafetyTargets::l3Fdti;
        private import EgasArch_Common_Catalog::SafetyTargets::l3Frti;
        private import EgasArch_Lwb_Behavior::*;
        private import EgasArch_Ctx_Context::*;
        private import EgasArch_Shr_Fsr::*;
        private import EgasArch_Sysr_Requirement::*;
        private import EgasArch_Fbb_Function::*;
        private import EgasArch_Fwb_Function::*;
        private import EgasArch_Lbb_Logical::*;

        @AbstractionScope {
            fidelity = FidelityLevel::logicalDiscrete;
            excludedDomains = (
                ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,
                ToolTargetKind::FormalReasoner,
            );
            role = ToolArtifactRole::architectureStructure;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::independenceFfi;
            requiresExternalValidation = false;
        }

        // =========================================================================
        // Internal Logical Channel Port Definitions (Reused 2+ times; receiver uses '~')
        // Note: Q&A channel uses `QnaCommunicationPort` from `EgasSemanticLibrary::ControllerMonitoring`.
        // =========================================================================
        port def PedalFaultPort {
            doc
            /* Internal port carrying confirmed accelerator pedal fault status (`PVS1`/`PVS2`). Contract: Outbound `PedalFaultStatus` from `LC-01` (`l1InputDiagnostics`) to conjugated `~PedalFaultPort` on `LC-02` (`l1Control`). */
            out item pedalFault : PedalFaultStatus;
        }

        port def ThrottleFaultPort {
            doc
            /* Internal port carrying confirmed throttle position sensor fault status (`TPS1`/`TPS2`). Contract: Outbound `ThrottleFaultStatus` from `LC-03` (`l2Monitor`) to conjugated `~ThrottleFaultPort` on `LC-04` (`l2Reaction`). */
            out item throttleFault : ThrottleFaultStatus;
        }

        port def ExternalRequestFaultPort {
            doc
            /* Internal port carrying faulty/corrupted/missing external ECU torque-request status (`FSR-04`). Contract: Outbound `ExternalRequestFaultStatus` from `LC-03` (`l2Monitor`) to conjugated `~ExternalRequestFaultPort` on `LC-02` (`l1Control`). */
            out item externalFault : ExternalRequestFaultStatus;
        }

        port def SafeStateRequestPort {
            doc
            /* Internal port carrying a request to enter or hold a safe state (Stage 1 `TorqueLimited` or higher). Contract: Outbound `SafeStateRequest` from `LC-01`/`LC-03` to `LC-02`/`LC-04` (conjugated `~`). */
            out item safeStateRequest : SafeStateRequest;
        }

        port def InjectionCutOffPort {
            doc
            /* Internal port carrying Stage 2 Safe State (`FuelCutOff`) irreversible ICO request (`EGAS_e34`, `FSR-05`). Contract: Outbound `InjectionCutOffRequest` from `LC-03` -> `LC-04` -> `LC-05` (`l2Output`). */
            out item icoRequest : InjectionCutOffRequest;
        }

        port def ShutOffPort {
            doc
            /* Internal port carrying Stage 3 Safe State (`FullCutOff`) independent shut-off request (`FSR-07`). Contract: Outbound `ShutOffRequest` directly from `LC-06` (`l3Monitor`) to `LC-05` (`l2Output`), bypassing Level 1 and Level 2 components. */
            out item shutOffRequest : ShutOffRequest;
        }

        port def TorqueDemandPort {
            doc
            /* Internal ECU channel carrying absolute torque demand (`TorqueDemand`). Contract: Connects `LC-02` (`l1Control`) -> `LC-04` (`l2Reaction`) -> `LC-05` (`l2Output`). */
            out item demand : TorqueDemand;
        }

        port def ThrottleFeedbackTapPort {
            doc
            /* Internal tap forwarding raw `TPS1`/`TPS2` feedback from `LC-05` (`l2Output`) to `LC-03` (`l2Monitor`). Contract: Outbound `ThrottlePositionFeedback` consumed by `~ThrottleFeedbackTapPort` in `l2Monitor`. */
            out item feedback : ThrottlePositionFeedback;
        }

        port def ThrottleCommandTapPort {
            doc
            /* Internal tap forwarding commanded `ThrottleControlCommand` from `LC-05` to `LC-03` actuator diagnostics (`UF-12`). Contract: Outbound `ThrottleControlCommand` consumed by `~ThrottleCommandTapPort` in `l2Monitor`. */
            out item command : ThrottleControlCommand;
        }

        // =========================================================================
        // Root Logical White Box Instance (Preserving 3-Subsystem Structure)
        // All single-use LC `part def`s are inlined directly as usages inside `logicalEgasWb`,
        // reusing `AsilAllocatedComponent` (FSL) and EGAS role types (EgasSemanticLibrary).
        // =========================================================================
        part logicalEgasWb :> logicalEgasBb {
            doc
            /* EGAS Logical White-Box (LC-PED, LC-THR, LC-ECU). */
            part <'LC-PED'> accelerationPedal :>> accelerationPedal : AsilAllocatedComponent {
                doc
                /* Pedal subsystem: dual PVS1/PVS2 sensing (ASIL B). */
                :>> asil = sg01Asil;
                @SafetyRelevant {
                    asil = AsilLevel::B;
                    monitoringLevel = MonitoringLevel::L1;
                    relatedLsmIds = "LSM-01";
                    rationale = "Dual-channel PVS1/PVS2 driver demand source";
                }
            }

            part <'LC-THR'> throttleValve :>> throttleValve : AsilAllocatedComponent {
                doc
                /* Throttle valve: air flow & TPS1/TPS2 (ASIL B). */
                :>> asil = sg01Asil;
                @SafetyRelevant {
                    asil = AsilLevel::B;
                    monitoringLevel = MonitoringLevel::L2;
                    relatedLsmIds = "LSM-03";
                    rationale = "Dual TPS1/TPS2 feedback and fail-safe spring return";
                }
            }

            part <'LC-ECU'> ecu :>> ecu {
                doc
                /* EGAS ECU: 3-level monitoring LC-01..LC-06. */
                part <'LC-01'> l1InputDiagnostics : Level1FunctionUnit {
                    doc
                    /* L1 input diag: PVS, brake & CC checks (UF-04,13). */
                    :>> asil = sg01Asil;
                    @SafetyRelevant {
                        asil = AsilLevel::B;
                        relatedLsmIds = ("LSM-01", "LSM-04",);
                        monitoringLevel = MonitoringLevel::L1;
                        rationale = "Pedal/brake/cruise input plausibility diagnostics";
                    }
                    port accelerationInput : AccelerationInputPort;
                    port brakeInput : BrakeInputPort;
                    port cruiseControlInput : CruiseControlPort;
                    port pedalFaultOut : PedalFaultPort;
                    port safeStateRequestOut : SafeStateRequestPort;
                    exhibit state pvsDiagBehavior : PvsDiagnosticsStateMachine;
                }

                part <'LC-02'> l1Control : Level1FunctionUnit {
                    doc
                    /* L1 torque arbitration, limp-home & L3_SW Q&A. */
                    :>> asil = sg01Asil;
                    @SafetyRelevant {
                        asil = AsilLevel::B;
                        monitoringLevel = MonitoringLevel::L1;
                        relatedLsmIds = ("LSM-01", "LSM-04", "LSM-05",);
                        rationale = "Torque arbitration and limp-home torque limitation";
                    }
                    port accelerationInput : AccelerationInputPort;
                    port cruiseControlInput : CruiseControlPort;
                    port brakeInput : BrakeInputPort;
                    port torqueIntervention : TorqueInterventionPort;
                    port vehicleSpeedInput : VehicleSpeedPort;
                    port pedalFaultIn : ~PedalFaultPort;
                    port externalFaultIn : ~ExternalRequestFaultPort;
                    port l1DiagSafeReqIn : ~SafeStateRequestPort;
                    port l2MonitorSafeReqIn : ~SafeStateRequestPort;
                    port demandOut : TorqueDemandPort;
                    port qnaPartnerPort : ~QnaCommunicationPort;
                }

                part <'LC-03'> l2Monitor : Level2MonitorUnit {
                    doc
                    /* L2 monitor: torque, TPS, ext & actuator checks. */
                    :>> asil = sg01Asil;
                    @SafetyRelevant {
                        asil = AsilLevel::B;
                        monitoringLevel = MonitoringLevel::L2;
                        relatedLsmIds = ("LSM-02", "LSM-03", "LSM-04",);
                        rationale = "Continuous torque, TPS, and external CAN monitoring";
                    }
                    port accelerationInput : AccelerationInputPort {
                        @EgasRawSignal;
                    }
                    port cruiseControlInput : CruiseControlPort;
                    port brakeInput : BrakeInputPort {
                        @EgasRawSignal;
                    }
                    port torqueIntervention : TorqueInterventionPort;
                    port sensorInput : SensorInputPort {
                        @EgasRawSignal;
                    }
                    port tpsFeedbackIn : ~ThrottleFeedbackTapPort {
                        @EgasRawSignal;
                    }
                    port throttleCmdIn : ~ThrottleCommandTapPort;
                    port torqueMonitor {
                        out item monitorStatus : TorqueMonitorStatus;
                    }
                    port safeStateRequestOut : SafeStateRequestPort;
                    port externalFaultOut : ExternalRequestFaultPort;
                    port throttleFaultOut : ThrottleFaultPort;
                    port icoRequestOut : InjectionCutOffPort;
                }

                part <'LC-04'> l2Reaction : Level2MonitorUnit {
                    doc
                    /* L2 reaction: safe demand, ICO & driver warning. */
                    :>> asil = sg01Asil;
                    @SafetyRelevant {
                        asil = AsilLevel::B;
                        monitoringLevel = MonitoringLevel::L2;
                        relatedLsmIds = ("LSM-02", "LSM-03", "LSM-04",);
                        rationale = "Independent L2 safe-state override and ICO escalation";
                    }
                    port dashboardOutput : DashboardPort;
                    port ignitionInput : IgnitionInputPort;
                    port l1DiagSafeReqIn : ~SafeStateRequestPort;
                    port l2MonitorSafeReqIn : ~SafeStateRequestPort;
                    port throttleFaultIn : ~ThrottleFaultPort;
                    port icoRequestIn : ~InjectionCutOffPort;
                    port demandIn : ~TorqueDemandPort;
                    port safeDemandOut : TorqueDemandPort;
                    port icoRequestOut : InjectionCutOffPort;
                    exhibit state reactionBehavior : L2ReactionStateMachine;
                }

                part <'LC-05'> l2Output : PowerOutputStage {
                    doc
                    /* Output stage: throttle/fuel cmds & L3 shut-off. */
                    :>> asil = sg01Asil;
                    @SafetyRelevant {
                        asil = AsilLevel::B;
                        monitoringLevel = MonitoringLevel::L2;
                        relatedLsmIds = ("LSM-02", "LSM-03", "LSM-05",);
                        rationale = "Safe throttle/fuel output gating and shut-off interface";
                    }
                    port sensorInput : SensorInputPort;
                    port throttleControl : ThrottleControlPort;
                    port tpsFeedbackOut : ThrottleFeedbackTapPort;
                    port throttleCmdTapOut : ThrottleCommandTapPort;
                    port fuelCommand : FuelCommandPort;
                    port demandIn : ~TorqueDemandPort;
                    port ignitionInput : IgnitionInputPort;
                    port icoRequestIn : ~InjectionCutOffPort;
                    port shutOffIn : ~ShutOffPort;
                    exhibit state outputBehavior : L2OutputStateMachine;
                }

                part <'LC-06'> l3Monitor : MonitoringModule {
                    doc
                    /* L3 monitor: cyclic Q&A, power/prog & shut-off. */
                    :>> asil = sg01Asil;
                    attribute :>> qnaConfig {
                        :>> maxIterationPeriod = qnaCycleMax;
                        :>> minQuestionCount = qnaQuestionCountMin;
                    }
                    @EgasDiagnosticTestPolicy {
                        executionPhase = (
                            EgasTestExecutionPhase::initialization,
                            EgasTestExecutionPhase::cyclicRuntime,
                        );
                        blocksEngineStartOnFailure = engineStartRequiresSuccessfulShutdownPathTest;
                        intervalDriveCycles = shutdownPathTestIntervalDriveCycles;
                    }
                    @SafetyRelevant {
                        asil = AsilLevel::B;
                        monitoringLevel = MonitoringLevel::L3;
                        relatedLsmIds = "LSM-05";
                        rationale = "Independent Q&A MCU supervision and hardwired shut-off";
                    }
                    port ignitionInput : IgnitionInputPort;
                    port qnaPort : QnaCommunicationPort;
                    port shutOffOut : ShutOffPort;
                    exhibit state l3MonitorBehavior : L3MonitorStateMachine;
                }

                // 1. ECU Boundary Port Delegations (using 'bind' to preserve port directions)
                bind accelerationInput = l1InputDiagnostics.accelerationInput;
                bind accelerationInput = l1Control.accelerationInput;
                bind accelerationInput = l2Monitor.accelerationInput;

                bind cruiseControlInput = l1InputDiagnostics.cruiseControlInput;
                bind cruiseControlInput = l1Control.cruiseControlInput;
                bind cruiseControlInput = l2Monitor.cruiseControlInput;

                bind brakeInput = l1InputDiagnostics.brakeInput;
                bind brakeInput = l1Control.brakeInput;
                bind brakeInput = l2Monitor.brakeInput;

                bind torqueIntervention = l1Control.torqueIntervention;
                bind torqueIntervention = l2Monitor.torqueIntervention;

                bind sensorInput = l2Output.sensorInput;
                bind sensorInput = l2Monitor.sensorInput;

                bind torqueMonitor = l2Monitor.torqueMonitor;

                bind throttleControl = l2Output.throttleControl;
                bind fuelCommand = l2Output.fuelCommand;
                bind dashboardOutput = l2Reaction.dashboardOutput;
                bind vehicleSpeedInput = l1Control.vehicleSpeedInput;
                bind ignitionInput = l2Reaction.ignitionInput;
                bind ignitionInput = l2Output.ignitionInput;
                bind ignitionInput = l3Monitor.ignitionInput;

                // 2. Named Internal Logical Channels between ECU LCs (referenced by LSM-01 ~ LSM-05)
                connection pedalFaultChannel
                    connect l1InputDiagnostics.pedalFaultOut to l1Control.pedalFaultIn;
                connection l1DiagSafeReqToCtrlChannel
                    connect l1InputDiagnostics.safeStateRequestOut to l1Control.l1DiagSafeReqIn;
                connection l1DiagSafeReqToReactChannel
                    connect l1InputDiagnostics.safeStateRequestOut to l2Reaction.l1DiagSafeReqIn;

                connection tpsFeedbackTapChannel
                    connect l2Output.tpsFeedbackOut to l2Monitor.tpsFeedbackIn {
                    @EgasRawSignal;
                }
                connection throttleCmdTapChannel
                    connect l2Output.throttleCmdTapOut to l2Monitor.throttleCmdIn;

                connection l2SafeReqToCtrlChannel
                    connect l2Monitor.safeStateRequestOut to l1Control.l2MonitorSafeReqIn;
                connection l2SafeReqToReactChannel
                    connect l2Monitor.safeStateRequestOut to l2Reaction.l2MonitorSafeReqIn;
                connection externalFaultChannel
                    connect l2Monitor.externalFaultOut to l1Control.externalFaultIn;
                connection throttleFaultChannel
                    connect l2Monitor.throttleFaultOut to l2Reaction.throttleFaultIn;
                connection l2IcoToReactChannel
                    connect l2Monitor.icoRequestOut to l2Reaction.icoRequestIn;

                connection l1DemandToReactChannel
                    connect l1Control.demandOut to l2Reaction.demandIn;
                connection safeDemandToOutChannel
                    connect l2Reaction.safeDemandOut to l2Output.demandIn;
                #egasShutoffPath connection reactIcoToOutChannel
                    connect l2Reaction.icoRequestOut to l2Output.icoRequestIn {
                    :>> asil = sg01Asil;
                    :>> sourceLevel = MonitoringLevel::L2;
                }

                #egasShutoffPath connection l3ShutOffChannel
                    connect l3Monitor.shutOffOut to l2Output.shutOffIn {
                    :>> asil = sg01Asil;
                    :>> sourceLevel = MonitoringLevel::L3;
                }
                connection l3QnaChannel connect l3Monitor.qnaPort to l1Control.qnaPartnerPort;
            }

            // Boundary Ports (Redefined on logicalEgasWb for VW-04-1 Boundary Rendering)
            port :>> driverPedalInput;
            port :>> cruiseControlInput;
            port :>> brakeInput;
            port :>> sensorInput;
            port :>> torqueIntervention;
            port :>> airIntake;
            port :>> fuelCommand;
            port :>> dashboardOutput;
            port :>> ignitionInput;
            port :>> vehicleSpeedInput;

            // Boundary Port Delegations (Outer EGAS Boundary <-> LC-PED / LC-ECU / LC-THR)
            bind driverPedalInput = accelerationPedal.driverInput;
            bind cruiseControlInput = ecu.cruiseControlInput;
            bind brakeInput = ecu.brakeInput;
            bind sensorInput = ecu.sensorInput;
            bind torqueIntervention = ecu.torqueIntervention;
            bind airIntake = throttleValve.airIntake;
            bind fuelCommand = ecu.fuelCommand;
            bind dashboardOutput = ecu.dashboardOutput;
            bind ignitionInput = ecu.ignitionInput;
            bind vehicleSpeedInput = ecu.vehicleSpeedInput;

            // Internal Subsystem Interconnections (LC-PED -> LC-ECU <-> LC-THR)
            flow of AccelerationPedalPosition
                from accelerationPedal.pedalOutput.pedalPosition
                to ecu.accelerationInput.pedalPosition;
            flow of ThrottleControlCommand
                from ecu.throttleControl.command to throttleValve.throttleControl.command;
            flow of ThrottlePositionFeedback
                from throttleValve.throttleControl.feedback to ecu.throttleControl.feedback;
        }

        // =========================================================================
        // Functional-to-Logical Allocations: FV Black Box (UF-01 ~ UF-15, 15/15)
        // =========================================================================
        allocation uf01 : Allocation
            allocate egasUf.torqueComparison to logicalEgasWb.ecu.l2Monitor;
        allocation uf02 : Allocation
            allocate egasUf.excessConfirmation to logicalEgasWb.ecu.l2Monitor;
        allocation uf03 : Allocation
            allocate egasUf.safeStateEnforcement to logicalEgasWb.ecu.l2Reaction;
        allocation uf04 : Allocation
            allocate egasUf.pedalSensorFaultDetection to logicalEgasWb.ecu.l1InputDiagnostics;
        allocation uf05 : Allocation
            allocate egasUf.limpHomeTorqueLimit to logicalEgasWb.ecu.l1Control;
        allocation uf06 : Allocation
            allocate egasUf.torqueArbitration to logicalEgasWb.ecu.l1Control;
        allocation uf07 : Allocation
            allocate egasUf.pedalOutputResponse to logicalEgasWb.ecu.l2Output;
        allocation uf08 : Allocation
            allocate egasUf.controllerMonitoring to logicalEgasWb.ecu.l3Monitor;
        allocation uf09 : Allocation allocate egasUf.qnaAnswering to logicalEgasWb.ecu.l1Control;
        allocation uf10 : Allocation
            allocate egasUf.throttleSensorFaultDetection to logicalEgasWb.ecu.l2Monitor;
        allocation uf11 : Allocation
            allocate egasUf.externalTorqueRequestProtection to logicalEgasWb.ecu.l2Monitor;
        allocation uf12 : Allocation
            allocate egasUf.actuatorErrorDetection to logicalEgasWb.ecu.l2Monitor;
        allocation uf13 : Allocation
            allocate egasUf.brakeAndCruiseSensorFaultDetection
            to logicalEgasWb.ecu.l1InputDiagnostics;
        allocation uf14 : Allocation
            allocate egasUf.pedalSensing to logicalEgasWb.accelerationPedal;
        allocation uf15 : Allocation
            allocate egasUf.throttleActuationAndSensing to logicalEgasWb.throttleValve;

        // =========================================================================
        // Functional-to-Logical Allocations: FV White Box (FN-01 ~ FN-26, 26/26)
        // =========================================================================
        allocation fn01 : Allocation
            allocate egasUfWb.torqueComparison.derivePermissibleTorque
            to logicalEgasWb.ecu.l2Monitor;
        allocation fn02 : Allocation
            allocate egasUfWb.torqueComparison.estimateActualTorque to logicalEgasWb.ecu.l2Monitor;
        allocation fn03 : Allocation
            allocate egasUfWb.torqueComparison.compareTorque to logicalEgasWb.ecu.l2Monitor;
        allocation fn04 : Allocation
            allocate egasUfWb.excessConfirmation.confirmExcessPersistence
            to logicalEgasWb.ecu.l2Monitor;
        allocation fn05 : Allocation
            allocate egasUfWb.excessConfirmation.issueSafeStateRequest
            to logicalEgasWb.ecu.l2Monitor;
        allocation fn06 : Allocation
            allocate egasUfWb.safeStateEnforcement.forceSafeStateDemand
            to logicalEgasWb.ecu.l2Reaction;
        allocation fn07 : Allocation
            allocate egasUfWb.safeStateEnforcement.raiseDriverWarning
            to logicalEgasWb.ecu.l2Reaction;
        allocation fn08 : Allocation
            allocate egasUfWb.pedalSensorFaultDetection.comparePedalChannels
            to logicalEgasWb.ecu.l1InputDiagnostics;
        allocation fn09 : Allocation
            allocate egasUfWb.pedalSensorFaultDetection.confirmPedalFault
            to logicalEgasWb.ecu.l1InputDiagnostics;
        allocation fn10 : Allocation
            allocate egasUfWb.limpHomeTorqueLimit.evaluateLimpHomeCondition
            to logicalEgasWb.ecu.l1Control;
        allocation fn11 : Allocation
            allocate egasUfWb.limpHomeTorqueLimit.limitTorqueDemand to logicalEgasWb.ecu.l1Control;
        allocation fn12 : Allocation
            allocate egasUfWb.controllerMonitoring.checkQnaAnswer to logicalEgasWb.ecu.l3Monitor;
        allocation fn13 : Allocation
            allocate egasUfWb.controllerMonitoring.requestShutOff to logicalEgasWb.ecu.l3Monitor;
        allocation fn14 : Allocation
            allocate egasUfWb.throttleSensorFaultDetection.checkThrottleSensor
            to logicalEgasWb.ecu.l2Monitor;
        allocation fn15 : Allocation
            allocate egasUfWb.torqueArbitration.interpretDriverAndCruiseRequest
            to logicalEgasWb.ecu.l1Control;
        allocation fn16 : Allocation
            allocate egasUfWb.torqueArbitration.filterExternalIntervention
            to logicalEgasWb.ecu.l1Control;
        allocation fn17 : Allocation
            allocate egasUfWb.torqueArbitration.arbitrateTorquePriority
            to logicalEgasWb.ecu.l1Control;
        allocation fn18 : Allocation
            allocate egasUfWb.pedalOutputResponse.controlThrottleCommandPath
            to logicalEgasWb.ecu.l2Output;
        allocation fn19 : Allocation
            allocate egasUfWb.pedalOutputResponse.controlFuelAndShutOffPath
            to logicalEgasWb.ecu.l2Output;
        allocation fn20 : Allocation
            allocate egasUfWb.qnaAnswering.computeQnaResponse to logicalEgasWb.ecu.l1Control;
        allocation fn21 : Allocation
            allocate egasUfWb.externalTorqueRequestProtection.validateExternalTorqueRequest
            to logicalEgasWb.ecu.l2Monitor;
        allocation fn22 : Allocation
            allocate egasUfWb.actuatorErrorDetection.detectThrottleAndFuelActuatorError
            to logicalEgasWb.ecu.l2Monitor;
        allocation fn23 : Allocation
            allocate egasUfWb.brakeAndCruiseSensorFaultDetection.checkBrakeAndCruisePlausibility
            to logicalEgasWb.ecu.l1InputDiagnostics;
        allocation fn24 : Allocation
            allocate egasUfWb.controllerMonitoring.monitorPowerAndProgramIntegrity
            to logicalEgasWb.ecu.l3Monitor;
        allocation fn25 : Allocation
            allocate egasUfWb.pedalSensing.acquireDualPedalChannels
            to logicalEgasWb.accelerationPedal;
        allocation fn26 : Allocation
            allocate egasUfWb.throttleActuationAndSensing.actuateThrottleAndAcquireFeedback
            to logicalEgasWb.throttleValve;

        // =========================================================================
        // Requirement Satisfaction (Subject-Type-Safe: 100% Coverage SYSR-01 ~ SYSR-21)
        // =========================================================================
        // Subject = egasContext.egas.ecu
        satisfy sysrTorqueComparison by logicalEgasWb.ecu;
        satisfy sysrExcessConfirmation by logicalEgasWb.ecu;
        satisfy sysrSafeStateEnforcement by logicalEgasWb.ecu;
        satisfy sysrControllerMonitoring by logicalEgasWb.ecu;
        satisfy sysrPedalSensorFaultDetection by logicalEgasWb.ecu;
        satisfy sysrLimpHomeTorqueLimit by logicalEgasWb.ecu;
        satisfy sysrThrottleSensorFaultDetection by logicalEgasWb.ecu;
        satisfy sysrExternalTorqueRequestProtection by logicalEgasWb.ecu;
        satisfy sysrActuatorErrorDetection by logicalEgasWb.ecu;
        satisfy sysrBrakeAndCruiseSensorFaultDetection by logicalEgasWb.ecu;
        satisfy sysrIgnitionOffSafeEngineStop by logicalEgasWb.ecu;
        satisfy sysrPowerAndProgrammingMonitoring by logicalEgasWb.ecu;
        satisfy sysrSafeStateEscalation by logicalEgasWb.ecu;
        satisfy sysrArbitrationPriority by logicalEgasWb.ecu;
        satisfy sysrInterventionRelease by logicalEgasWb.ecu;

        // Subject = egasContext.egas
        satisfy sysrBrakeOverrideTorque by logicalEgasWb;
        satisfy sysrInterventionReduction by logicalEgasWb;
        satisfy sysrPedalOutputResponse by logicalEgasWb;
        satisfy sysrSteadyStateTracking by logicalEgasWb;

        // Subject = egasContext.egas.accelerationPedal / throttleValve
        satisfy sysrPedalRedundantSignals by logicalEgasWb.accelerationPedal;
        satisfy sysrThrottleRedundantSignals by logicalEgasWb.throttleValve;

        // =========================================================================
        // Fine-Grained Sub-Component Responsibility Traceability (#refinement dependency)
        // Uses QualifiedName (`::`) per OMG SysML v2 BNF.
        // =========================================================================
        #refinement dependency lc01RefinesSysrs
            from logicalEgasWb::ecu::l1InputDiagnostics
            to sysrPedalSensorFaultDetection, sysrBrakeAndCruiseSensorFaultDetection;

        #refinement dependency lc02RefinesSysrs
            from logicalEgasWb::ecu::l1Control
            to
                sysrLimpHomeTorqueLimit,
                sysrControllerMonitoring,
                sysrBrakeOverrideTorque,
                sysrArbitrationPriority,
                sysrInterventionReduction,
                sysrInterventionRelease,
                sysrSteadyStateTracking;

        #refinement dependency lc03RefinesSysrs
            from logicalEgasWb::ecu::l2Monitor
            to
                sysrTorqueComparison,
                sysrExcessConfirmation,
                sysrThrottleSensorFaultDetection,
                sysrExternalTorqueRequestProtection,
                sysrActuatorErrorDetection;

        #refinement dependency lc04RefinesSysrs
            from logicalEgasWb::ecu::l2Reaction
            to
                sysrSafeStateEnforcement,
                sysrExternalTorqueRequestProtection,
                sysrActuatorErrorDetection,
                sysrSafeStateEscalation;

        #refinement dependency lc05RefinesSysrs
            from logicalEgasWb::ecu::l2Output
            to
                sysrSafeStateEnforcement,
                sysrControllerMonitoring,
                sysrActuatorErrorDetection,
                sysrPedalOutputResponse,
                sysrSteadyStateTracking,
                sysrIgnitionOffSafeEngineStop,
                sysrSafeStateEscalation;

        #refinement dependency lc06RefinesSysrs
            from logicalEgasWb::ecu::l3Monitor
            to
                sysrControllerMonitoring,
                sysrIgnitionOffSafeEngineStop,
                sysrPowerAndProgrammingMonitoring,
                sysrSafeStateEscalation;

        // =========================================================================
        // End-to-End Logical Safety Mechanisms (LSM-01 ~ LSM-05)
        // Reuses `LogicalSafetyMechanism` from `FunctionalSafetySemanticLibrary`,
        // `@EgasItemSafetyMechanism` from `EgasArch_Common_Foundation`, and external
        // `#MitigatesFault dependency` links to `EgasArch_Common_Faults`.
        // =========================================================================
        occurrence <'LSM-01'> lsm01_PedalPlausibilityLimpHome : LogicalSafetyMechanism {
            doc
            /* End-to-end Level 1 Logical Safety Mechanism (`LSM-01`) detecting `PVS1`/`PVS2` pedal channel deviation and enforcing Stage 1 `TorqueLimited` limp-home within `sg01Ftti`. Contains accelerator pedal sensor faults at the input stage so erroneous driver demand cannot cause unintended acceleration. */
            :>> lsmId = "LSM-01";
            ref part :>> detectionComponents = (
                logicalEgasWb.accelerationPedal, logicalEgasWb.ecu.l1InputDiagnostics,
            );
            ref part :>> reactionComponents = logicalEgasWb.ecu.l1Control;
            ref :>> channels = logicalEgasWb.ecu.pedalFaultChannel;
            ref state :>> targetSafeState [1] : TorqueLimited;
            :>> fttiLimit = sg01Ftti;
            @EgasItemSafetyMechanism {
                smId = "LSM-01";
                kind = MechanismKind::plausibility;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::logicalChain;
                abstractionLevel = SmAbstractionLevel::logical;
                targetFaultModes = "pvsChannelDeviation";
                monitoringLevel = MonitoringLevel::L1;
                egasCategory = EgasMechanismCategory::redundantSensorPlausibility;
                reversibility = EgasReactionReversibility::reversible;
                driverWarning = EgasDriverWarningKind::drivingBehaviorModification;
                targetFaults = FaultModeKind::pvsChannelDeviation;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e75", "EGAS-e105", "EGAS-e120", "EGAS-e168",);
            }
        }

        occurrence <'LSM-02'> lsm02_TorqueMonitoringSafeState : LogicalSafetyMechanism {
            doc
            /* End-to-end Level 2 Logical Safety Mechanism (`LSM-02`) continuously comparing actual vs. permissible torque and forcing Stage 1 `TorqueLimited` within `p1Fdti` + `p1Frti` <= `sg01Ftti`. Provides the primary EGAS Level 2 functional monitoring barrier against excessive driving torque caused by Level 1 software or calculation faults. */
            :>> lsmId = "LSM-02";
            ref part :>> detectionComponents = logicalEgasWb.ecu.l2Monitor;
            ref part :>> reactionComponents = (
                logicalEgasWb.ecu.l2Reaction, logicalEgasWb.ecu.l2Output,
            );
            ref :>> channels = (
                logicalEgasWb.ecu.l2SafeReqToReactChannel, logicalEgasWb.ecu.l2SafeReqToCtrlChannel,
                logicalEgasWb.ecu.l1DemandToReactChannel, logicalEgasWb.ecu.safeDemandToOutChannel,
            );
            ref state :>> targetSafeState [1] : TorqueLimited;
            :>> fdtiBudget = p1Fdti;
            :>> frtiBudget = p1Frti;
            :>> fttiLimit = sg01Ftti;
            @EgasItemSafetyMechanism {
                smId = "LSM-02";
                kind = MechanismKind::monitor;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::logicalChain;
                abstractionLevel = SmAbstractionLevel::logical;
                targetFaultModes = "torqueExcess";
                monitoringLevel = MonitoringLevel::L2;
                egasCategory = EgasMechanismCategory::continuousFunctionalMonitoring;
                l2Principle = L2MonitoringPrinciple::torqueComparison;
                reversibility = EgasReactionReversibility::reversible;
                driverWarning = EgasDriverWarningKind::drivingBehaviorModification;
                targetFaults = FaultModeKind::torqueExcess;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e52", "EGAS-e108", "EGAS-e121", "EGAS-e122", "EGAS-e127",);
            }
        }

        occurrence <'LSM-03'> lsm03_ThrottleActuatorIcoEscalation : LogicalSafetyMechanism {
            doc
            /* End-to-end Level 2 Logical Safety Mechanism (`LSM-03`) detecting `TPS1`/`TPS2` drift and stuck/faulty throttle actuators and escalating to Stage 2 `FuelCutOff` (ICO) within `p1Fdti` + `p1Frti` <= `sg01Ftti`. Guarantees immediate fuel cut-off when air-path throttle control or feedback is lost and Stage 1 torque limitation is no longer sufficient. */
            :>> lsmId = "LSM-03";
            ref part :>> detectionComponents = (
                logicalEgasWb.throttleValve, logicalEgasWb.ecu.l2Output, logicalEgasWb.ecu.l2Monitor,
            );
            ref part :>> reactionComponents = (
                logicalEgasWb.ecu.l2Reaction, logicalEgasWb.ecu.l2Output,
            );
            ref :>> channels = (
                logicalEgasWb.ecu.tpsFeedbackTapChannel, logicalEgasWb.ecu.throttleCmdTapChannel,
                logicalEgasWb.ecu.throttleFaultChannel, logicalEgasWb.ecu.l2IcoToReactChannel,
                logicalEgasWb.ecu.reactIcoToOutChannel,
            );
            ref state :>> targetSafeState [1] : FuelCutOff;
            :>> fdtiBudget = p1Fdti;
            :>> frtiBudget = p1Frti;
            :>> fttiLimit = sg01Ftti;
            @EgasItemSafetyMechanism {
                smId = "LSM-03";
                kind = MechanismKind::monitor;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::logicalChain;
                abstractionLevel = SmAbstractionLevel::logical;
                targetFaultModes = ("tpsPlausibilityDrift", "throttleActuatorStuck",);
                monitoringLevel = MonitoringLevel::L2;
                egasCategory = EgasMechanismCategory::actuatorPlausibility;
                reversibility = EgasReactionReversibility::irreversible;
                driverWarning = EgasDriverWarningKind::opticalWarning;
                targetFaults = (
                    FaultModeKind::tpsPlausibilityDrift, FaultModeKind::throttleActuatorStuck,
                );
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e77", "EGAS-e106", "EGAS-e109", "EGAS-e123", "EGAS-e154",);
            }
        }

        occurrence <'LSM-04'> lsm04_ExternalAndInputProtection : LogicalSafetyMechanism {
            doc
            /* End-to-end Level 2/L1 Logical Safety Mechanism (`LSM-04`) validating external ECU torque-increasing requests and brake/cruise inputs, inhibiting faulty requests and entering Stage 1 `TorqueLimited` within `p1Fdti` + `p1Frti` <= `sg01Ftti`. Prevents corrupted bus frames or faulty brake/cruise switches from injecting unintended torque or disabling brake override. */
            :>> lsmId = "LSM-04";
            ref part :>> detectionComponents = (
                logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l1InputDiagnostics,
            );
            ref part :>> reactionComponents = (
                logicalEgasWb.ecu.l1Control, logicalEgasWb.ecu.l2Reaction,
            );
            ref :>> channels = (
                logicalEgasWb.ecu.externalFaultChannel, logicalEgasWb.ecu.l2SafeReqToReactChannel,
                logicalEgasWb.ecu.l1DiagSafeReqToCtrlChannel,
                logicalEgasWb.ecu.l1DiagSafeReqToReactChannel,
            );
            ref state :>> targetSafeState [1] : TorqueLimited;
            :>> fdtiBudget = p1Fdti;
            :>> frtiBudget = p1Frti;
            :>> fttiLimit = sg01Ftti;
            @EgasItemSafetyMechanism {
                smId = "LSM-04";
                kind = MechanismKind::monitor;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::logicalChain;
                abstractionLevel = SmAbstractionLevel::logical;
                targetFaultModes = "externalCanFault";
                monitoringLevel = MonitoringLevel::L2;
                egasCategory = EgasMechanismCategory::externalRequestProtection;
                reversibility = EgasReactionReversibility::reversible;
                driverWarning = EgasDriverWarningKind::drivingBehaviorModification;
                targetFaults = FaultModeKind::externalCanFault;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e107", "EGAS-e110", "EGAS-e204", "EGAS-e205", "EGAS-e504",);
            }
        }

        occurrence <'LSM-05'> lsm05_L3ControllerMonitoringShutOff : LogicalSafetyMechanism {
            doc
            /* End-to-end Level 3 Logical Safety Mechanism (`LSM-05`) executing cyclic Q&A supervision between `l3Monitor` and `l1Control` and forcing Stage 3 `FullCutOff` at `l2Output` within `l3Fdti` + `l3Frti` <= `sg01Ftti`. Provides an independent hardware-level safety net when the main function controller suffers systematic, clock, power, or memory corruption affecting L1 and L2. */
            :>> lsmId = "LSM-05";
            ref part :>> detectionComponents = (
                logicalEgasWb.ecu.l3Monitor, logicalEgasWb.ecu.l1Control,
            );
            ref part :>> reactionComponents = logicalEgasWb.ecu.l2Output;
            ref :>> channels = (
                logicalEgasWb.ecu.l3QnaChannel, logicalEgasWb.ecu.l3ShutOffChannel,
            );
            ref state :>> targetSafeState [1] : FullCutOff;
            :>> fdtiBudget = l3Fdti;
            :>> frtiBudget = l3Frti;
            :>> fttiLimit = sg01Ftti;
            @EgasItemSafetyMechanism {
                smId = "LSM-05";
                kind = MechanismKind::watchdog;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::logicalChain;
                abstractionLevel = SmAbstractionLevel::logical;
                targetFaultModes = "controllerIntegrityFault";
                monitoringLevel = MonitoringLevel::L3;
                egasCategory = EgasMechanismCategory::qnaControllerMonitoring;
                reversibility = EgasReactionReversibility::irreversible;
                driverWarning = EgasDriverWarningKind::opticalWarning;
                targetFaults = FaultModeKind::controllerIntegrityFault;
            }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e111", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127", "EGAS-e339",
                    "EGAS-e403", "EGAS-e404",
                );
            }
        }

        // =========================================================================
        // Fault Coverage Traceability (#MitigatesFault dependency: LSM-01~05 -> FLT-01~06)
        // =========================================================================
        #MitigatesFault dependency lsm01MitigatesFault
            from lsm01_PedalPlausibilityLimpHome
            to faultPvsDeviation;
        #MitigatesFault dependency lsm02MitigatesFault
            from lsm02_TorqueMonitoringSafeState
            to faultTorqueExcess;
        #MitigatesFault dependency lsm03MitigatesFault
            from lsm03_ThrottleActuatorIcoEscalation
            to faultTpsPlausibility, faultThrottleActuatorStuck;
        #MitigatesFault dependency lsm04MitigatesFault
            from lsm04_ExternalAndInputProtection
            to faultExternalCan;
        #MitigatesFault dependency lsm05MitigatesFault
            from lsm05_L3ControllerMonitoringShutOff
            to faultControllerIntegrity;

        // =========================================================================
        // Safety Mechanism -> Requirement Traceability (#refinement dependency)
        // =========================================================================
        #refinement dependency lsm01RefinesReqs
            from lsm01_PedalPlausibilityLimpHome
            to
                fsr01_PedalSensorPlausibility,
                sysrPedalSensorFaultDetection,
                sysrLimpHomeTorqueLimit,
                sysrPedalRedundantSignals;

        #refinement dependency lsm02RefinesReqs
            from lsm02_TorqueMonitoringSafeState
            to
                fsr06_TorqueExcessSafeState,
                sysrTorqueComparison,
                sysrExcessConfirmation,
                sysrSafeStateEnforcement;

        #refinement dependency lsm03RefinesReqs
            from lsm03_ThrottleActuatorIcoEscalation
            to
                fsr02_ThrottleSensorPlausibility,
                fsr05_ActuatorErrorDetection,
                sysrThrottleSensorFaultDetection,
                sysrActuatorErrorDetection,
                sysrThrottleRedundantSignals,
                sysrSafeStateEscalation;

        #refinement dependency lsm04RefinesReqs
            from lsm04_ExternalAndInputProtection
            to
                fsr03_SensorSystemFaultDetection,
                fsr04_ExternalTorqueRequestProtection,
                sysrExternalTorqueRequestProtection,
                sysrBrakeAndCruiseSensorFaultDetection;

        #refinement dependency lsm05RefinesReqs
            from lsm05_L3ControllerMonitoringShutOff
            to
                fsr07_FunctionControllerMonitoring,
                sysrControllerMonitoring,
                sysrIgnitionOffSafeEngineStop,
                sysrPowerAndProgrammingMonitoring;

        // =========================================================================
        // Dependent Failure Analysis (DFA): Common-Cause Failures & FFI Requirements
        // Reuses `<CCF> CommonCauseFailure` and `<FFI> FreedomFromInterference`
        // directly from `FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis`.
        // =========================================================================
        occurrence ccfSharedAccelerationInput : CommonCauseFailure {
            doc
            /* Common-cause failure on the shared `ecu.accelerationInput` (`PVS1`/`PVS2`) path. */
            :>> mode = "Common-cause corruption on shared ecu.accelerationInput (PVS1/PVS2)";
            :>> effect =
                "L1 diagnostics, L1 control, and L2 monitor act on the same corrupted pedal value";
            ref part :>> affectedComponents = (
                logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
                logicalEgasWb.ecu.l2Monitor,
            );
            ref part :>> detectedByComponents = (
                logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l2Monitor,
            );
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e168",); }
        }

        occurrence ccfSharedSensorInput : CommonCauseFailure {
            doc
            /* Common-cause failure on the shared `ecu.sensorInput` (engine speed / air mass flow). */
            :>> mode = "Corrupted value on shared ecu.sensorInput (engine speed / air mass flow)";
            :>> effect =
                "L2 actual-torque estimate and L2 output stage use the same wrong sensor data";
            ref part :>> affectedComponents = (
                logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Output,
            );
            ref part :>> detectedByComponents = logicalEgasWb.ecu.l2Monitor;
            @SourceRef { document = "EGAS v6.0"; itemId = "EGAS-e101"; }
        }

        occurrence ccfSharedThrottleFeedbackPath : CommonCauseFailure {
            doc
            /* Common-cause failure in the `l2Output` TPS feedback/command tap forwarded to `l2Monitor`. */
            :>> mode =
                "Fault in l2Output TPS feedback/command tap corrupting signals forwarded to l2Monitor";
            :>> effect =
                "L2 actuator/TPS monitoring receives altered or stale throttle feedback or command";
            ref part :>> affectedComponents = (
                logicalEgasWb.ecu.l2Output, logicalEgasWb.ecu.l2Monitor,
            );
            ref part :>> detectedByComponents = logicalEgasWb.ecu.l2Monitor;
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e109",); }
        }

        occurrence ccfSharedEcu : CommonCauseFailure {
            doc
            /* Common-cause failure of shared ECU hardware resources (power supply, clock, memory). */
            :>> mode = "Failure of shared ECU hardware (power supply, clock, memory)";
            :>> effect = "All ECU logical components fail simultaneously";
            ref part :>> affectedComponents = (
                logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
                logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction,
                logicalEgasWb.ecu.l2Output, logicalEgasWb.ecu.l3Monitor,
            );
            ref part :>> detectedByComponents = logicalEgasWb.ecu.l3Monitor;
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e101", "EGAS-e102", "EGAS-e339",);
            }
        }

        requirement indepL2FromL1 : FreedomFromInterference {
            doc
            /* Freedom-From-Interference (FFI) requirement isolating Level 2 (`l2Monitor`, `l2Reaction`) from Level 1 (`l1InputDiagnostics`, `l1Control`) on the shared ECU. */
            ref part :>> protectedPath = (
                logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction,
            );
            ref part :>> isolatedFrom = (
                logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
            );
            ref part :>> sharedResources = logicalEgasWb.ecu;
            ref :>> ffiChannels = (
                logicalEgasWb.ecu.l1DiagSafeReqToReactChannel,
                logicalEgasWb.ecu.l2SafeReqToCtrlChannel, logicalEgasWb.ecu.externalFaultChannel,
                logicalEgasWb.ecu.l1DemandToReactChannel,
            );
            :>> demonstrated = false;
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e127",); }
        }

        requirement indepL3FromL1L2 : FreedomFromInterference {
            doc
            /* Freedom-From-Interference (FFI) requirement isolating Level 3 (`l3Monitor`) physically from Level 1 and Level 2 components across `l3QnaChannel` and `l3ShutOffChannel`. */
            ref part :>> protectedPath = logicalEgasWb.ecu.l3Monitor;
            ref part :>> isolatedFrom = (
                logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
                logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction,
            );
            ref part :>> sharedResources = (logicalEgasWb.ecu, logicalEgasWb.ecu.l2Output,);
            ref :>> ffiChannels = (
                logicalEgasWb.ecu.l3QnaChannel, logicalEgasWb.ecu.l3ShutOffChannel,
            );
            :>> demonstrated = false;
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e101", "EGAS-e111", "EGAS-e126", "EGAS-e127", "EGAS-e339",);
            }
        }
    } // package EgasArch_Lwb_Logical
    package EgasArch_Sysr_L2Monitor {
        doc
        /* SPES 2020 Abstraction Layer 1 Technical Safety Requirements (SUD-L2-01 through SUD-L2-06) allocated specifically to the Level 2 Functional Monitoring subsystem (logicalEgasWb.ecu.l2Monitor) as the System Under Development (SUD). Demonstrates SPES 2020 vertical granularity refinement from Layer-0 ECU requirements (SYSR-01..03, SYSR-07..09) down to Layer-1 subsystem requirements for the independent Level 2 monitor, isolating its safety contract before internal L2 logical design. */
        private import RequirementDerivation::*;
        private import ScalarValues::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Catalog::SafetyTargets::sg01Ftti;
        private import EgasArch_Lwb_Logical::logicalEgasWb;
        private import EgasArch_Ctx_Context::TorqueLimited;
        private import EgasArch_Ctx_Context::FuelCutOff;
        private import EgasArch_Shr_Fsr::*;
        private import EgasArch_Sysr_Requirement::*;

        @AbstractionScope {
            fidelity = FidelityLevel::quantitativeAnalytical;
            excludedDomains = ExclusionDomainKind::softwareCodeLevel;
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
            role = ToolArtifactRole::requirementSpecification;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::timingBudget;
            requiresExternalValidation = false;
        }

        // =========================================================================
        // SPES 2020 Abstraction Layer 1 (SUD: l2Monitor inside EngineControlUnit)
        // Uses #tsr & FttiSafetyReactionRequirementTemplate from
        // FunctionalSafetySemanticLibrary and declares named #derivation
        // connections inside each SUD requirement usage.
        // =========================================================================
        #tsr requirement <'SUD-L2-01'> sudTorqueComparison {
            doc
            /* Whenever {estimatedActualTorque} exceeds {permissibleTorque} derived from pedal position, the L2 monitor shall set {excessJudged} to true. Refines SYSR-01 onto the l2Monitor SUD boundary, isolating continuous torque-excess judgment from downstream debounce and reaction logic. */
            subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
            :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
            :>> asil = AsilLevel::B;
            attribute estimatedActualTorque : TorqueQuantity;
            attribute permissibleTorque : TorqueQuantity;
            attribute excessJudged : Boolean;

            assume constraint {
                estimatedActualTorque > permissibleTorque
            }
            require constraint {
                excessJudged
            }

            #derivation connection sudL201FromSysr01 {
                end #original requirement ::> sysrTorqueComparison;
                end #derive requirement ::> sudTorqueComparison;
            }

            @AbstractionLayer { layer = 1; }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441",);
            }
        }

        #tsr requirement <'SUD-L2-02'> sudExcessConfirmation {
            doc
            /* Whenever {excessJudged} holds, the L2 monitor shall assert {excessConfirmed} when {elapsedExcessDuration} >= {confirmationTime} (catalog candidate sudConfirmationTime, part of p1Fdti), and {safeStateRequested} shall only be issued when {excessConfirmed} is true. Refines SYSR-02 by adding the explicit debounce duration constraint on l2Monitor, balancing immunity to transient spikes against the FDTI detection budget. */
            subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
            :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
            :>> asil = AsilLevel::B;
            attribute excessJudged : Boolean;
            attribute elapsedExcessDuration : DurationQuantity;
            attribute confirmationTime : DurationQuantity;
            attribute excessConfirmed : Boolean;
            attribute safeStateRequested : Boolean;

            assume constraint {
                excessJudged
            }
            require constraint {
                (elapsedExcessDuration >= confirmationTime implies excessConfirmed) and
                (safeStateRequested implies excessConfirmed)
            }

            #derivation connection sudL202FromSysr02 {
                end #original requirement ::> sysrExcessConfirmation;
                end #derive requirement ::> sudExcessConfirmation;
            }

            @AbstractionLayer { layer = 1; }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e110", "EGAS-e439", "EGAS-e440", "EGAS-e441",);
            }
        }

        #tsr requirement <'SUD-L2-03'> sudSafeStateEnforcement
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a confirmed L2 fault {faultPresent} occurs, the L2 reaction path shall achieve {faultDetected} and {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}, while ensuring {opticalWarningIssued} (EGAS-e52) and {independentOfL1}. Refines SYSR-03 onto l2Monitor, guaranteeing that Level 2 reaction commands override Level 1, issue optical driver warning, and complete within SG-01 FTTI. */
            subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
            :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
            :>> asil = AsilLevel::B;
            attribute :>> ftti = sg01Ftti;
            attribute opticalWarningIssued : Boolean;
            attribute independentOfL1 : Boolean;

            require constraint {
                opticalWarningIssued and independentOfL1
            }

            #derivation connection sudL203FromSysr03 {
                end #original requirement ::> sysrSafeStateEnforcement;
                end #derive requirement ::> sudSafeStateEnforcement;
            }

            @AbstractionLayer { layer = 1; }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127",);
            }
        }

        #tsr requirement <'SUD-L2-04'> sudThrottleSensorFaultDetection
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a TPS1/TPS2 fault {faultPresent} occurs, the L2 monitor shall ensure {tpsChannelsPlausibilityChecked}, achieve {faultDetected}, and reach {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}. Refines SYSR-07 onto l2Monitor, making explicit that Level 2 independently performs dual-channel throttle-sensor plausibility verification within the SG-01 FTTI. */
            subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
            :>> functionalSafetyRequirement = (
                fsr02_ThrottleSensorPlausibility, fsr03_SensorSystemFaultDetection,
            );
            :>> asil = AsilLevel::B;
            attribute :>> ftti = sg01Ftti;
            attribute tpsChannelsPlausibilityChecked : Boolean;

            require constraint {
                tpsChannelsPlausibilityChecked
            }

            #derivation connection sudL204FromSysr07 {
                end #original requirement ::> sysrThrottleSensorFaultDetection;
                end #derive requirement ::> sudThrottleSensorFaultDetection;
            }

            @AbstractionLayer { layer = 1; }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e107", "EGAS-e112", "EGAS-e468",);
            }
        }

        #tsr requirement <'SUD-L2-05'> sudExternalTorqueRequestProtection
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a faulty or missing external ECU torque-increasing request {faultPresent} occurs, the L2 monitor shall ensure {transmissionPathAndActualityChecked} and {faultyRequestInhibited}, achieve {faultDetected}, and reach {safeStateEntered} into {safeState} (TorqueLimited) within {measuredFdti} + {measuredFrti} <= {ftti}. Refines SYSR-08 onto l2Monitor, explicitly assigning transmission-path/actuality checking and request inhibition to the independent Level 2 monitor. */
            subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
            :>> functionalSafetyRequirement = fsr04_ExternalTorqueRequestProtection;
            :>> asil = AsilLevel::B;
            ref state :>> safeState [1] : TorqueLimited;
            attribute :>> ftti = sg01Ftti;
            attribute transmissionPathAndActualityChecked : Boolean;
            attribute faultyRequestInhibited : Boolean;

            require constraint {
                transmissionPathAndActualityChecked and faultyRequestInhibited
            }

            #derivation connection sudL205FromSysr08 {
                end #original requirement ::> sysrExternalTorqueRequestProtection;
                end #derive requirement ::> sudExternalTorqueRequestProtection;
            }

            @AbstractionLayer { layer = 1; }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e51", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e495", "EGAS-e496",
                    "EGAS-e508", "EGAS-e509",
                );
            }
        }

        #tsr requirement <'SUD-L2-06'> sudActuatorErrorDetection
            : FttiSafetyReactionRequirementTemplate {
            doc
            /* When a throttle-valve or fuel-quantity actuator fault {faultPresent} occurs, the L2 monitor shall achieve {faultDetected}, enforce {irreversibleIcoActive} and {throttleCurrentless}, and reach {safeStateEntered} into {safeState} (FuelCutOff) within {measuredFdti} + {measuredFrti} <= {ftti}. Refines SYSR-09 onto l2Monitor, binding independent actuator fault detection and Stage 2 propulsion cut-off enforcement to the Level 2 SUD boundary. */
            subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
            :>> functionalSafetyRequirement = fsr05_ActuatorErrorDetection;
            :>> asil = AsilLevel::B;
            ref state :>> safeState [1] : FuelCutOff;
            attribute :>> ftti = sg01Ftti;
            attribute irreversibleIcoActive : Boolean;
            attribute throttleCurrentless : Boolean;

            require constraint {
                irreversibleIcoActive and throttleCurrentless
            }

            #derivation connection sudL206FromSysr09 {
                end #original requirement ::> sysrActuatorErrorDetection;
                end #derive requirement ::> sudActuatorErrorDetection;
            }

            @AbstractionLayer { layer = 1; }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489", "EGAS-e490", "EGAS-e491",
                    "EGAS-e492", "EGAS-e493",
                );
            }
        }
    } // package EgasArch_Sysr_L2Monitor
    package EgasArch_Lwb_L2Monitor {
        doc
        /* SPES 2020 Logical Viewpoint — Abstraction Layer 1 decomposition of the `l2Monitor` System Under Development (`SUD-L2` / `l2MonitorSud`) into 6 cohesive internal units, with full Layer-1 function allocations (`FN-01`..`05`, `FN-14`, `FN-21`, `FN-22`), `SUD-L2-01`..`06` requirement satisfactions, and refinement links to `LSM-02`..`04`. Demonstrates SPES 2020 vertical granularity refinement inside the Level 2 Functional Monitor, separating torque calculation, debounce confirmation, external request guarding, throttle/actuator diagnostics, and safe-state coordination. */
        private import Allocations::*;
        private import ModelingMetadata::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Signals::TorqueMonitorStatus;
        private import EgasArch_Common_Catalog::SafetyTargets::sg01Asil;
        private import EgasArch_Lwb_Behavior::ExcessJudgeStateMachine;
        private import EgasArch_Lwb_Behavior::ExternalRequestGuardStateMachine;
        private import EgasArch_Lwb_Behavior::ThrottleActuatorDiagStateMachine;
        private import EgasArch_Ctx_Context::*;
        private import EgasArch_Sysr_L2Monitor::*;
        private import EgasArch_Fwb_Function::*;
        private import EgasArch_Lwb_Logical::SafeStateRequestPort;
        private import EgasArch_Lwb_Logical::ExternalRequestFaultPort;
        private import EgasArch_Lwb_Logical::ThrottleFaultPort;
        private import EgasArch_Lwb_Logical::InjectionCutOffPort;
        private import EgasArch_Lwb_Logical::ThrottleFeedbackTapPort;
        private import EgasArch_Lwb_Logical::ThrottleCommandTapPort;
        private import EgasArch_Lwb_Logical::logicalEgasWb;
        private import EgasArch_Lwb_Logical::lsm02_TorqueMonitoringSafeState;
        private import EgasArch_Lwb_Logical::lsm03_ThrottleActuatorIcoEscalation;
        private import EgasArch_Lwb_Logical::lsm04_ExternalAndInputProtection;

        @AbstractionScope {
            fidelity = FidelityLevel::logicalDiscrete;
            excludedDomains = ExclusionDomainKind::softwareCodeLevel;
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,);
            role = ToolArtifactRole::architectureStructure;
        }

        // Internal value channel reused across permissibleTorqueUnit, actualTorqueUnit, and excessJudgeUnit.
        port def TorqueValuePort {
            doc
            /* Internal Layer-1 value port transferring a scalar `TorqueQuantity`. Contract: Connects `permissibleTorqueUnit` and `actualTorqueUnit` outputs to conjugated `~TorqueValuePort` inputs on `excessJudgeUnit`. */
            out attribute torque : TorqueQuantity;
        }

        // Reused 6 times across the Layer-1 SUD units inside `l2MonitorSud`.
        part def L2MonitorUnitComponent :> Level2MonitorUnit {
            doc
            /* Reusable Layer-1 logical unit base type (`ASIL B`, `@AbstractionLayer 1`) instantiated by all 6 internal units of `l2MonitorSud`. */
            :>> asil = sg01Asil;
            @AbstractionLayer { layer = 1; }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e121", "EGAS-e122", "EGAS-e123", "EGAS-e204", "EGAS-e205",);
            }
        }

        // Layer-1 SUD usage directly subsetting `logicalEgasWb.ecu.l2Monitor` (eliminating single-use `L2MonitorSudComponent`).
        part <'SUD-L2'> l2MonitorSud :> logicalEgasWb.ecu.l2Monitor {
            doc
            /* Layer-1 L2 Monitor SUD (6 internal units). */
            @AbstractionLayer { layer = 1; }
            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e108", "EGAS-e109", "EGAS-e110", "EGAS-e121", "EGAS-e123", "EGAS-e127",
                );
            }

            // 1. Torque Monitoring Units (SUD-L2-01, SUD-L2-02; FN-01 ~ FN-05)
            part <'SUD-L2-1'> permissibleTorqueUnit : L2MonitorUnitComponent {
                doc
                /* Compute permissible torque from raw inputs (FN-01). */
                port accelerationInput : AccelerationInputPort {
                    @EgasRawSignal;
                }
                port cruiseControlInput : CruiseControlPort;
                port brakeInput : BrakeInputPort {
                    @EgasRawSignal;
                }
                port torqueIntervention : TorqueInterventionPort;
                port permissibleOut : TorqueValuePort;
            }

            part <'SUD-L2-2'> actualTorqueUnit : L2MonitorUnitComponent {
                doc
                /* Estimate actual torque from engine sensors (FN-02). */
                port sensorInput : SensorInputPort {
                    @EgasRawSignal;
                }
                port actualOut : TorqueValuePort;
            }

            part <'SUD-L2-3'> excessJudgeUnit : L2MonitorUnitComponent {
                doc
                /* Compare torque, debounce & flag excess (FN-03..05). */
                port permissibleIn : ~TorqueValuePort;
                port actualIn : ~TorqueValuePort;
                port torqueMonitor {
                    out item monitorStatus : TorqueMonitorStatus;
                }
                port excessSafeStateOut : SafeStateRequestPort;
                exhibit state excessJudgeBehavior : ExcessJudgeStateMachine;
            }

            // 2. External Torque Request Protection Unit (SUD-L2-05; FN-21)
            part <'SUD-L2-4'> externalRequestGuardUnit : L2MonitorUnitComponent {
                doc
                /* Check ext ECU & CC checksum/alive counter (FN-21). */
                port torqueIntervention : TorqueInterventionPort;
                port cruiseControlInput : CruiseControlPort;
                port externalFaultOut : ExternalRequestFaultPort;
                port extSafeStateOut : SafeStateRequestPort;
                exhibit state extGuardBehavior : ExternalRequestGuardStateMachine;
            }

            // 3. Throttle Sensor & Actuator Diagnostics Unit (SUD-L2-04, SUD-L2-06; FN-14, FN-22)
            part <'SUD-L2-5'> throttleActuatorDiagUnit : L2MonitorUnitComponent {
                doc
                /* Check TPS1/TPS2 & throttle actuator/ICO (FN-14,22). */
                port sensorInput : SensorInputPort {
                    @EgasRawSignal;
                }
                port tpsFeedbackIn : ~ThrottleFeedbackTapPort {
                    @EgasRawSignal;
                }
                port throttleCmdIn : ~ThrottleCommandTapPort;
                port throttleFaultOut : ThrottleFaultPort;
                port icoRequestOut : InjectionCutOffPort;
                port tpsSafeStateOut : SafeStateRequestPort;
                exhibit state throttleDiagBehavior : ThrottleActuatorDiagStateMachine;
            }

            // 4. L2 Safe-State Reaction Coordinator Unit (SUD-L2-03)
            part <'SUD-L2-6'> safeStateCoordinatorUnit : L2MonitorUnitComponent {
                port excessReqIn : ~SafeStateRequestPort;
                doc
                /* Merge L2 faults into safeStateRequestOut (SUD-L2-03). */
                port extReqIn : ~SafeStateRequestPort;
                port tpsReqIn : ~SafeStateRequestPort;
                port safeStateRequestOut : SafeStateRequestPort;
            }

            // Boundary Port Delegations (Parent l2Monitor -> Child Units)
            bind accelerationInput = permissibleTorqueUnit.accelerationInput;
            bind cruiseControlInput = permissibleTorqueUnit.cruiseControlInput;
            bind cruiseControlInput = externalRequestGuardUnit.cruiseControlInput;
            bind brakeInput = permissibleTorqueUnit.brakeInput;
            bind torqueIntervention = permissibleTorqueUnit.torqueIntervention;
            bind torqueIntervention = externalRequestGuardUnit.torqueIntervention;
            bind sensorInput = actualTorqueUnit.sensorInput;
            bind sensorInput = throttleActuatorDiagUnit.sensorInput;
            bind tpsFeedbackIn = throttleActuatorDiagUnit.tpsFeedbackIn;
            bind throttleCmdIn = throttleActuatorDiagUnit.throttleCmdIn;

            bind torqueMonitor = excessJudgeUnit.torqueMonitor;
            bind externalFaultOut = externalRequestGuardUnit.externalFaultOut;
            bind throttleFaultOut = throttleActuatorDiagUnit.throttleFaultOut;
            bind icoRequestOut = throttleActuatorDiagUnit.icoRequestOut;
            bind safeStateRequestOut = safeStateCoordinatorUnit.safeStateRequestOut;

            // Internal Unit Interconnections
            connect permissibleTorqueUnit.permissibleOut to excessJudgeUnit.permissibleIn;
            connect actualTorqueUnit.actualOut to excessJudgeUnit.actualIn;
            connect excessJudgeUnit.excessSafeStateOut to safeStateCoordinatorUnit.excessReqIn;
            connect externalRequestGuardUnit.extSafeStateOut to safeStateCoordinatorUnit.extReqIn;
            connect throttleActuatorDiagUnit.tpsSafeStateOut to safeStateCoordinatorUnit.tpsReqIn;
        }

        // =========================================================================
        // Layer-1 Function Allocations (FN-01~05, FN-14, FN-21, FN-22 -> SUD Units)
        // =========================================================================
        allocation sudFn01 : Allocation
            allocate egasUfWb.torqueComparison.derivePermissibleTorque
            to l2MonitorSud.permissibleTorqueUnit;
        allocation sudFn02 : Allocation
            allocate egasUfWb.torqueComparison.estimateActualTorque
            to l2MonitorSud.actualTorqueUnit;
        allocation sudFn03 : Allocation
            allocate egasUfWb.torqueComparison.compareTorque to l2MonitorSud.excessJudgeUnit;
        allocation sudFn04 : Allocation
            allocate egasUfWb.excessConfirmation.confirmExcessPersistence
            to l2MonitorSud.excessJudgeUnit;
        allocation sudFn05 : Allocation
            allocate egasUfWb.excessConfirmation.issueSafeStateRequest
            to l2MonitorSud.excessJudgeUnit;
        allocation sudFn14 : Allocation
            allocate egasUfWb.throttleSensorFaultDetection.checkThrottleSensor
            to l2MonitorSud.throttleActuatorDiagUnit;
        allocation sudFn21 : Allocation
            allocate egasUfWb.externalTorqueRequestProtection.validateExternalTorqueRequest
            to l2MonitorSud.externalRequestGuardUnit;
        allocation sudFn22 : Allocation
            allocate egasUfWb.actuatorErrorDetection.detectThrottleAndFuelActuatorError
            to l2MonitorSud.throttleActuatorDiagUnit;

        // =========================================================================
        // Layer-1 Requirement Satisfaction (Subject-Type-Safe) & Unit Traceability
        // =========================================================================
        satisfy sudTorqueComparison by l2MonitorSud;
        satisfy sudExcessConfirmation by l2MonitorSud;
        satisfy sudSafeStateEnforcement by l2MonitorSud;
        satisfy sudThrottleSensorFaultDetection by l2MonitorSud;
        satisfy sudExternalTorqueRequestProtection by l2MonitorSud;
        satisfy sudActuatorErrorDetection by l2MonitorSud;

        #refinement dependency sudTorqueUnitsRefineSud01
            from
                l2MonitorSud::permissibleTorqueUnit,
                l2MonitorSud::actualTorqueUnit,
                l2MonitorSud::excessJudgeUnit
            to sudTorqueComparison;

        #refinement dependency sudExcessJudgeRefinesSud02
            from l2MonitorSud::excessJudgeUnit
            to sudExcessConfirmation;

        #refinement dependency sudCoordinatorRefinesSud03
            from l2MonitorSud::safeStateCoordinatorUnit
            to sudSafeStateEnforcement;

        #refinement dependency sudThrottleDiagRefinesSud04And06
            from l2MonitorSud::throttleActuatorDiagUnit
            to sudThrottleSensorFaultDetection, sudActuatorErrorDetection;

        #refinement dependency sudExternalGuardRefinesSud05
            from l2MonitorSud::externalRequestGuardUnit
            to sudExternalTorqueRequestProtection;

        // =========================================================================
        // Layer-1 Safety Mechanism Refinement (SUD Units -> Layer-0 LSM-02 / LSM-03 / LSM-04)
        // =========================================================================
        #refinement dependency sudUnitsRefineSm02
            from
                l2MonitorSud::permissibleTorqueUnit,
                l2MonitorSud::actualTorqueUnit,
                l2MonitorSud::excessJudgeUnit,
                l2MonitorSud::safeStateCoordinatorUnit
            to lsm02_TorqueMonitoringSafeState;

        #refinement dependency sudUnitsRefineSm03
            from l2MonitorSud::throttleActuatorDiagUnit, l2MonitorSud::safeStateCoordinatorUnit
            to lsm03_ThrottleActuatorIcoEscalation;

        #refinement dependency sudUnitsRefineSm04
            from l2MonitorSud::externalRequestGuardUnit, l2MonitorSud::safeStateCoordinatorUnit
            to lsm04_ExternalAndInputProtection;
    } // package EgasArch_Lwb_L2Monitor
    package EgasArch_Lwb_Behavior {
        doc
        /* SPES 2020 Logical Viewpoint — Leaf Component State Machines (Section 6.6 Step 4),
         * defining total behavioral state machines across all 5 Safety Mechanisms:
         * `LC-01` (`SM-LC01`, PSM-01), `LC-04` (`SM-LC04`), `LC-05` (`SM-LC05`),
         * `LC-06` (`SM-LC06`, PSM-05), and Layer-1 SUD units `excessJudgeUnit` (`SM-SUD02`, PSM-02),
         * `externalRequestGuardUnit` (`SM-SUD04`, PSM-04), and `throttleActuatorDiagUnit`
         * (`SM-SUD05`, PSM-03). Parameterized for revision-specific calibration binding and
         * augmented with explicit state-entry output contracts for MathWorks Stateflow generation.
         */
        private import ScalarValues::Boolean;
        private import ScalarValues::Integer;
        private import SI::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Signals::AccelerationPedalPosition;
        private import EgasArch_Common_Signals::ThrottleControlCommand;
        private import EgasArch_Common_Signals::ThrottlePositionFeedback;
        private import EgasArch_Common_Signals::TorqueInterventionRequest;
        private import EgasArch_Common_Signals::SafeStateRequest;
        private import EgasArch_Common_Signals::ThrottleFaultStatus;
        private import EgasArch_Common_Signals::InjectionCutOffRequest;
        private import EgasArch_Common_Signals::ShutOffRequest;
        private import EgasArch_Common_Signals::TorqueExcessFlag;
        private import EgasArch_Beh_Behavior::IgnitionOnEvent;
        private import EgasArch_Beh_Behavior::IgnitionOffEvent;
        private import EgasArch_Beh_Behavior::ControllerFaultEvent;

        @AbstractionScope {
            fidelity = FidelityLevel::executableBehavioral;
            excludedDomains = (
                ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::StateflowChart,);
            role = ToolArtifactRole::stateMachine;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::safetyCritical;
            requiresExternalValidation = true;
        }

        state def <'SM-LC04'> L2ReactionStateMachine {
            doc
            /* Monotonic safe-state escalation state machine for `LC-04` (`l2Reaction`):
             * `normalPassThrough` -> `stage1TorqueLimited` -> `stage2FuelCutOff` (ICO),
             * with explicit state-entry output contracts for Stateflow generation.
             */
            out attribute torqueLimitActive : Boolean = false;
            out attribute icoLatched : Boolean = false;
            out attribute opticalWarningActive : Boolean = false;

            entry;
            then normalPassThrough;

            state normalPassThrough {
                entry action setNominalOutputs {
                    assign torqueLimitActive := false;
                    then assign icoLatched := false;
                    then assign opticalWarningActive := false;
                }
            }

            state stage1TorqueLimited {
                entry action setStage1Outputs {
                    assign torqueLimitActive := true;
                    then assign icoLatched := false;
                    then assign opticalWarningActive := true;
                }
            }

            state stage2FuelCutOff {
                entry action setStage2Outputs {
                    assign torqueLimitActive := true;
                    then assign icoLatched := true;
                    then assign opticalWarningActive := true;
                }
            }

            transition enterStage1OnSafeReq
                first normalPassThrough
                accept req : SafeStateRequest
                if req.requested then stage1TorqueLimited;

            transition enterStage1OnThrottleFault
                first normalPassThrough
                accept tf : ThrottleFaultStatus
                if tf.faultConfirmed then stage1TorqueLimited;

            transition enterStage2Directly
                first normalPassThrough
                accept ico : InjectionCutOffRequest
                if ico.icoRequested then stage2FuelCutOff;

            transition escalateStage1ToStage2
                first stage1TorqueLimited
                accept ico : InjectionCutOffRequest
                if ico.icoRequested then stage2FuelCutOff;

            transition resetStage1OnNextCycle
                first stage1TorqueLimited accept ev : IgnitionOnEvent then normalPassThrough;

            transition resetStage2OnNextCycle
                first stage2FuelCutOff accept ev : IgnitionOnEvent then normalPassThrough;
        }

        state def <'SM-LC05'> L2OutputStateMachine {
            doc
            /* Output-stage actuation and latched shut-off state machine for `LC-05` (`l2Output`),
             * spanning `activeOutput`, `injectionCutOff`, `latchedShutOff`, and `ignitionOffStopped`.
             */
            out attribute throttlePowerStageEnabled : Boolean = true;
            out attribute fuelInjectionEnabled : Boolean = true;
            out attribute shutOffLatched : Boolean = false;

            entry;
            then activeOutput;

            state activeOutput {
                entry action enableOutputs {
                    assign throttlePowerStageEnabled := true;
                    then assign fuelInjectionEnabled := true;
                    then assign shutOffLatched := false;
                }
            }

            state injectionCutOff {
                entry action enforceIcoOutputs {
                    assign throttlePowerStageEnabled := false;
                    then assign fuelInjectionEnabled := false;
                    then assign shutOffLatched := false;
                }
            }

            state latchedShutOff {
                entry action enforceFullShutOff {
                    assign throttlePowerStageEnabled := false;
                    then assign fuelInjectionEnabled := false;
                    then assign shutOffLatched := true;
                }
            }

            state ignitionOffStopped {
                entry action stopEngineOutputs {
                    assign throttlePowerStageEnabled := false;
                    then assign fuelInjectionEnabled := false;
                    then assign shutOffLatched := false;
                }
            }

            transition enterIcoFromActive
                first activeOutput
                accept ico : InjectionCutOffRequest
                if ico.icoRequested then injectionCutOff;

            transition latchShutOffFromActive
                first activeOutput accept so : ShutOffRequest if so.requested then latchedShutOff;

            transition escalateIcoToShutOff
                first injectionCutOff
                accept so : ShutOffRequest
                if so.requested then latchedShutOff;

            transition stopOnIgnitionOff
                first activeOutput accept ev : IgnitionOffEvent then ignitionOffStopped;

            transition stopFromIcoOnIgnitionOff
                first injectionCutOff accept ev : IgnitionOffEvent then ignitionOffStopped;

            transition stopFromLatchOnIgnitionOff
                first latchedShutOff accept ev : IgnitionOffEvent then ignitionOffStopped;

            transition resetIcoOnNextCycle
                first injectionCutOff accept ev : IgnitionOnEvent then activeOutput;

            transition releaseLatchOnNextCycle
                first latchedShutOff accept ev : IgnitionOnEvent then activeOutput;

            transition restartFromIgnitionOff
                first ignitionOffStopped accept ev : IgnitionOnEvent then activeOutput;
        }

        state def <'SM-LC06'> L3MonitorStateMachine {
            doc
            /* Independent Level 3 controller monitoring state machine for `LC-06` (`l3Monitor`),
             * parameterized by `wrongAnswerThreshold` and `qnaCycleTimeout` (bound from active
             * `EgasDesignRevision`) and latching `shutOffRequested` on wrong-answer burst,
             * MCU hang timeout (`ERR-06`), or `ControllerFaultEvent`.
             */
            attribute wrongAnswerThreshold : Integer;
            attribute qnaCycleTimeout : DurationQuantity;
            attribute wrongAnswerCount : Integer = 0;
            out attribute shutOffRequested : Boolean = false;

            entry;
            then monitoringNominal;

            state monitoringNominal {
                entry action clearShutOff {
                    assign shutOffRequested := false;
                }
            }

            state faultCounting;

            state shutOffLatched {
                entry action assertShutOff {
                    assign shutOffRequested := true;
                }
            }

            transition detectWrongAnswer
                first monitoringNominal
                accept ans : QnaAnswer
                if not ans.isValid do assign wrongAnswerCount := wrongAnswerCount + 1
                then faultCounting;

            transition incrementWrongAnswer
                first faultCounting
                accept ans : QnaAnswer
                if not ans.isValid and wrongAnswerCount + 1 < wrongAnswerThreshold
                    do assign wrongAnswerCount := wrongAnswerCount + 1
                then faultCounting;

            transition recoverOnValidAnswer
                first faultCounting
                accept ans : QnaAnswer
                if ans.isValid do assign wrongAnswerCount := 0
                then monitoringNominal;

            transition triggerShutOffOnThreshold
                first faultCounting
                accept ans : QnaAnswer
                if not ans.isValid and wrongAnswerCount + 1 >= wrongAnswerThreshold
                    do assign wrongAnswerCount := wrongAnswerCount + 1
                then shutOffLatched;

            transition detectQnaTimeout
                first monitoringNominal
                accept after qnaCycleTimeout
                do assign wrongAnswerCount := wrongAnswerCount + 1
                then faultCounting;

            transition incrementOnQnaTimeout
                first faultCounting
                accept after qnaCycleTimeout
                if wrongAnswerCount + 1 < wrongAnswerThreshold
                    do assign wrongAnswerCount := wrongAnswerCount + 1
                then faultCounting;

            transition triggerShutOffOnQnaTimeout
                first faultCounting
                accept after qnaCycleTimeout
                if wrongAnswerCount + 1 >= wrongAnswerThreshold
                    do assign wrongAnswerCount := wrongAnswerCount + 1
                then shutOffLatched;

            transition triggerShutOffOnControllerFault
                first monitoringNominal accept ev : ControllerFaultEvent then shutOffLatched;

            transition escalateCountingOnControllerFault
                first faultCounting accept ev : ControllerFaultEvent then shutOffLatched;

            transition resetL3OnNextCycle
                first shutOffLatched
                accept ev : IgnitionOnEvent
                do assign wrongAnswerCount := 0
                then monitoringNominal;
        }

        state def <'SM-SUD02'> ExcessJudgeStateMachine {
            doc
            /* Debounce confirmation state machine for Layer-1 SUD `excessJudgeUnit` (`SUD-L2-02`, `FN-04`),
             * parameterized by `confirmationTime` (bound from active `EgasDesignRevision.calibration`)
             * and asserting `excessConfirmedFlag` only after continuous persistence.
             */
            attribute confirmationTime : DurationQuantity;
            out attribute excessConfirmedFlag : Boolean = false;

            entry;
            then normalMonitoring;

            state normalMonitoring {
                entry action clearConfirmation {
                    assign excessConfirmedFlag := false;
                }
            }

            state excessPending;

            state excessConfirmed {
                entry action assertConfirmation {
                    assign excessConfirmedFlag := true;
                }
            }

            transition detectInitialExcess
                first normalMonitoring
                accept flag : TorqueExcessFlag
                if flag.excessDetected then excessPending;

            transition clearTransientExcess
                first excessPending
                accept flag : TorqueExcessFlag
                if not flag.excessDetected then normalMonitoring;

            transition confirmPersistentExcess
                first excessPending accept after confirmationTime then excessConfirmed;

            transition resetExcessJudgeOnNextCycle
                first excessConfirmed accept ev : IgnitionOnEvent then normalMonitoring;
        }

        state def <'SM-LC01'> PvsDiagnosticsStateMachine {
            doc
            /* Dual-channel accelerator pedal plausibility debounce state machine for `LC-01`
             * (`l1InputDiagnostics`, PSM-01 / `SYSR-05`), parameterized by `pvsDeviationLimit`
             * and `pvsConfirmationTime` from `EgasDesignRevision.calibration`.
             */
            attribute pvsDeviationLimit : PercentQuantity;
            attribute pvsConfirmationTime : DurationQuantity;
            out attribute pedalFaultConfirmed : Boolean = false;
            out attribute safeStateRequested : Boolean = false;

            entry;
            then pvsHealthy;

            state pvsHealthy {
                entry action clearPvsFault {
                    assign pedalFaultConfirmed := false;
                    then assign safeStateRequested := false;
                }
            }

            state pvsDeviationPending;

            state pvsFaultConfirmed {
                entry action assertPvsFault {
                    assign pedalFaultConfirmed := true;
                    then assign safeStateRequested := true;
                }
            }

            transition detectPvsDeviation
                first pvsHealthy
                accept pvs : AccelerationPedalPosition
                if (
                    pvs.pvs1Percentage - pvs.pvs2Percentage > pvsDeviationLimit or
                    pvs.pvs2Percentage - pvs.pvs1Percentage > pvsDeviationLimit
                )
                    then pvsDeviationPending;

            transition clearTransientPvsDeviation
                first pvsDeviationPending
                accept pvs : AccelerationPedalPosition
                if (
                    pvs.pvs1Percentage - pvs.pvs2Percentage <= pvsDeviationLimit and
                    pvs.pvs2Percentage - pvs.pvs1Percentage <= pvsDeviationLimit
                )
                    then pvsHealthy;

            transition confirmPersistentPvsFault
                first pvsDeviationPending accept after pvsConfirmationTime then pvsFaultConfirmed;

            transition resetPvsDiagOnNextCycle
                first pvsFaultConfirmed accept ev : IgnitionOnEvent then pvsHealthy;
        }

        state def <'SM-SUD04'> ExternalRequestGuardStateMachine {
            doc
            /* External CAN torque-request E2E/timeout protection state machine for Layer-1 SUD
             * `externalRequestGuardUnit` (`SUD-L2-4`, PSM-04 / `SYSR-08`), parameterized by
             * `extRequestTimeout` from `EgasDesignRevision.calibration`.
             */
            attribute extRequestTimeout : DurationQuantity;
            attribute lastAliveCounter : Integer = -1;
            out attribute externalFaultConfirmed : Boolean = false;
            out attribute safeStateRequested : Boolean = false;

            entry;
            then externalMonitoringNominal;

            state externalMonitoringNominal {
                entry action clearExternalFault {
                    assign externalFaultConfirmed := false;
                    then assign safeStateRequested := false;
                }
            }

            state externalFaultLatched {
                entry action assertExternalFault {
                    assign externalFaultConfirmed := true;
                    then assign safeStateRequested := true;
                }
            }

            transition refreshValidExternalFrame
                first externalMonitoringNominal
                accept req : TorqueInterventionRequest
                if req.checksum != 0 and req.aliveCounter != lastAliveCounter
                    do assign lastAliveCounter := req.aliveCounter
                then externalMonitoringNominal;

            transition detectCorruptedTorqueIncrease
                first externalMonitoringNominal
                accept req : TorqueInterventionRequest
                if (
                    req.requestedTorqueDelta > 0 [N * m] and
                    (req.checksum == 0 or req.aliveCounter == lastAliveCounter)
                )
                    then externalFaultLatched;

            transition detectExternalCanTimeout
                first externalMonitoringNominal
                accept after extRequestTimeout
                then externalFaultLatched;

            transition resetExternalGuardOnNextCycle
                first externalFaultLatched
                accept ev : IgnitionOnEvent
                do assign lastAliveCounter := -1
                then externalMonitoringNominal;
        }

        state def <'SM-SUD05'> ThrottleActuatorDiagStateMachine {
            doc
            /* Dual-channel TPS plausibility (`FLT-03`) and throttle actuator tracking error
             * (`FLT-04`) debounce state machine for Layer-1 SUD `throttleActuatorDiagUnit`
             * (`SUD-L2-5`, PSM-03 / `SYSR-07`, `SYSR-09`), parameterized by `tpsDeviationLimit`,
             * `throttleTrackingErrorLimit`, and `tpsConfirmationTime`.
             */
            attribute tpsDeviationLimit : PercentQuantity;
            attribute throttleTrackingErrorLimit : PercentQuantity;
            attribute tpsConfirmationTime : DurationQuantity;
            attribute lastCommandedAngle : PercentQuantity = 0.0 as PercentQuantity;
            out attribute throttleFaultConfirmed : Boolean = false;
            out attribute icoRequested : Boolean = false;
            out attribute safeStateRequested : Boolean = false;

            entry;
            then throttleHealthy;

            state throttleHealthy {
                entry action clearThrottleFault {
                    assign throttleFaultConfirmed := false;
                    then assign icoRequested := false;
                    then assign safeStateRequested := false;
                }
            }

            state tpsOrTrackingPending;

            state icoFaultConfirmed {
                entry action assertThrottleIcoFault {
                    assign throttleFaultConfirmed := true;
                    then assign icoRequested := true;
                    then assign safeStateRequested := true;
                }
            }

            transition trackThrottleCommand
                first throttleHealthy
                accept cmd : ThrottleControlCommand
                do assign lastCommandedAngle := cmd.targetAngle
                then throttleHealthy;

            transition detectTpsOrTrackingFault
                first throttleHealthy
                accept fb : ThrottlePositionFeedback
                if (
                    fb.tps1Percentage - fb.tps2Percentage > tpsDeviationLimit or
                    fb.tps2Percentage - fb.tps1Percentage > tpsDeviationLimit or
                    fb.tps1Percentage - lastCommandedAngle > throttleTrackingErrorLimit or
                    lastCommandedAngle - fb.tps1Percentage > throttleTrackingErrorLimit
                )
                    then tpsOrTrackingPending;

            transition clearTransientThrottleFault
                first tpsOrTrackingPending
                accept fb : ThrottlePositionFeedback
                if (
                    fb.tps1Percentage - fb.tps2Percentage <= tpsDeviationLimit and
                    fb.tps2Percentage - fb.tps1Percentage <= tpsDeviationLimit and
                    fb.tps1Percentage - lastCommandedAngle <= throttleTrackingErrorLimit and
                    lastCommandedAngle - fb.tps1Percentage <= throttleTrackingErrorLimit
                )
                    then throttleHealthy;

            transition confirmPersistentThrottleIco
                first tpsOrTrackingPending accept after tpsConfirmationTime then icoFaultConfirmed;

            transition resetThrottleDiagOnNextCycle
                first icoFaultConfirmed accept ev : IgnitionOnEvent then throttleHealthy;
        }
    } // package EgasArch_Lwb_Behavior
    package EgasArch_Tv_Hardware {
        doc
        /* SPES 2020 Technical Viewpoint — Physical Hardware Topology & Communication Resources (Sections 7.2.1, 7.2.3–7.2.5), defining strongly-typed power/clock domains, reusable physical ports and communication channels (`BUS-ADC`, `BUS-SO`, `BUS-DRV`), and the integrated `technicalEgasPlatform` (`TV-PLAT`) with 5 hardware nodes (`HW-PED`, `HW-MCU`, `HW-L3`, `HW-PWR`, `HW-THR`) and 10 typed physical connections. Realizes the hardware platform needed to prove physical independence (power/clock separation of L3 ASIC, MPU partitioning on MCU, hardwired shut-off paths to the actuator power stage) and quantify physical transport and switching delays. */
        private import ScalarValues::*;
        private import EgasArch_Common_Foundation::*;

        @AbstractionScope {
            fidelity = FidelityLevel::physicalHardware;
            excludedDomains = (
                ExclusionDomainKind::electricalCircuitLevel,
                ExclusionDomainKind::quantitativeFitPmhf,
            );
        }
        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,
                ToolTargetKind::FormalReasoner,
            );
            role = ToolArtifactRole::architectureStructure;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::independenceFfi;
            requiresExternalValidation = true;
        }

        // =========================================================================
        // 1. Strongly-Typed Hardware Domain Enums & Reusable Base Resources
        // =========================================================================
        enum def PowerDomainKind {
            doc
            /* Enumeration of electrically isolated ECU power-supply domains (`vddMcu`, `vddL3Independent`, `vddPowerStage`). */
            enum vddMcu;
            enum vddL3Independent;
            enum vddPowerStage;
        }

        enum def ClockDomainKind {
            doc
            /* Enumeration of independent hardware clock domains (`clkMcu`, `clkL3Independent`). */
            enum clkMcu;
            enum clkL3Independent;
        }

        // Reused across `mcu`, `l3Asic`, and `Scheduler.hostNode` (in EgasArch_Tv_Tasks)
        part def EgasComputingResource :> ComputingResource {
            doc
            /* Physical computing node specializing SPES 2020 `ComputingResource` with typed `powerDomain`, `clockDomain`, and `asilCapability`. */
            attribute powerDomain : PowerDomainKind;
            attribute clockDomain : ClockDomainKind;
            attribute asilCapability : AsilLevel;
        }

        // Physical Hardware Interface Ports (Reused 4+ times across hardware nodes)
        port def PhysicalBusPort {
            doc
            /* Bidirectional serial bus port (`txFrame`, `rxFrame`) for CAN and SPI links. Contract: Reused across `vehicleCanIn`, `mcu.canInterface`, `mcu.spiQnaPort`, and `l3Asic.spiQnaPort`. */
            out item txFrame;
            in item rxFrame;
        }
        port def AnalogLinePort {
            doc
            /* Unidirectional analog voltage/signal port (`analogSignal : Real`). Contract: Connects pedal, throttle, and engine sensors to conjugated `~AnalogLinePort` ADC inputs. */
            out attribute analogSignal : Real;
        }
        port def PowerDrivePort {
            doc
            /* Unidirectional electrical power/PWM drive port (`driveSignal : Real`). Contract: Connects MCU control outputs and `powerStage` drivers to throttle motor and injectors. */
            out attribute driveSignal : Real;
        }
        port def DiscreteShutOffPort {
            doc
            /* Unidirectional discrete digital shut-off port (`shutOffActive : Boolean`). Contract: Drives hardwired L2 ICO (`mcu.l2IcoOut`) and L3 shut-off (`l3Asic.hardwiredShutOffOut`) into `powerStage` hardware AND-gate inputs. */
            out attribute shutOffActive : Boolean;
        }
        port def DiscreteSignalPort {
            doc
            /* Unidirectional discrete digital status/HMI port (`signalActive : Boolean`) for Terminal 15 ignition and optical dashboard warning. */
            out attribute signalActive : Boolean;
        }
        port def MechanicalLinkPort {
            doc
            /* Unidirectional physical/mechanical boundary port (`physicalValue : Real`) for driver pedal travel input and throttle intake air mass flow output. */
            out attribute physicalValue : Real;
        }

        // =========================================================================
        // 2. Reusable Physical Communication Channel Definitions (Reused 2+ times)
        // =========================================================================
        abstract connection def PhysicalCommunicationChannel {
            doc
            /* Abstract physical bus or hardwired channel carrying frames or analog/discrete signals with `transportDelay` and `hasEndToEndProtection`. */
            attribute transportDelay : DurationQuantity;
            attribute hasEndToEndProtection : Boolean;
        }

        connection def <'BUS-ADC'> AnalogSensorChannel :> PhysicalCommunicationChannel {
            doc
            /* Dual-channel analog wiring and ADC conversion channel (`transportDelay = 1 ms`, no E2E protection) for `PVS1`/`PVS2`, `TPS1`/`TPS2`, and engine sensors. */
            :>> hasEndToEndProtection = false;
            end sensorEnd;
            end mcuEnd : ~AnalogLinePort;
        }

        connection def <'BUS-SO'> HardwiredShutOffLine :> PhysicalCommunicationChannel {
            doc
            /* Dedicated discrete hardware shut-off line (`transportDelay = 1 ms`) routing L2 ICO or L3 independent shut-off directly to `powerStage`. */
            :>> hasEndToEndProtection = false;
            end sourceEnd : DiscreteShutOffPort;
            end targetEnd : ~DiscreteShutOffPort;
        }

        connection def <'BUS-DRV'> PowerDriveChannel :> PhysicalCommunicationChannel {
            doc
            /* Electrical power/PWM drive channel (`transportDelay = 1 ms`) linking `mcu`, `powerStage`, `throttleHw`, and external fuel injectors. */
            :>> hasEndToEndProtection = false;
            end driverEnd : PowerDrivePort;
            end loadEnd;
        }

        // =========================================================================
        // 3. Integrated Technical Hardware Platform Topology
        // Single-use hardware node `part def`s (5) and single-use bus `connection def`s (2)
        // are inlined directly as usages inside `technicalEgasPlatform`.
        // =========================================================================
        part <'TV-PLAT'> technicalEgasPlatform {
            doc
            /* Physical EGAS HW platform (5 nodes, 8 external physical boundary ports, 13 buses/lines). */
            port driverPedalIn : ~MechanicalLinkPort;
            port brakeIn : ~AnalogLinePort;
            port vehicleCanIn : PhysicalBusPort;
            port engineSensorIn : ~AnalogLinePort;
            port ignitionT15In : ~DiscreteSignalPort;
            port airIntakeOut : MechanicalLinkPort;
            port fuelInjectorOut : PowerDrivePort;
            port dashboardWarningOut : DiscreteSignalPort;

            part <'HW-PED'> pedalHw {
                doc
                /* Dual-channel PVS1/PVS2 pedal sensor HW (ASIL B). */
                attribute asilCapability : AsilLevel = AsilLevel::B;
                attribute channelCount : Integer = 2;

                port driverPedalIn : ~MechanicalLinkPort;
                port pvsAnalogOut : AnalogLinePort;
            }

            #egasFc part <'HW-MCU'> mcu : EgasComputingResource {
                doc
                /* Main MCU: L1/L2 tasks, MPU, dual ADC & L2 ICO. */
                :>> asil = AsilLevel::B;
                :>> isLockstepCore = false;
                :>> powerDomain = PowerDomainKind::vddMcu;
                :>> clockDomain = ClockDomainKind::clkMcu;
                :>> asilCapability = AsilLevel::B;
                attribute hasMpuProtection : Boolean;
                attribute hasDualAdcChannels : Boolean = true;

                port pvsAnalogIn : ~AnalogLinePort;
                port brakeAnalogIn : ~AnalogLinePort;
                port tpsAnalogIn : ~AnalogLinePort;
                port engineSensorIn : ~AnalogLinePort;
                port ignitionT15In : ~DiscreteSignalPort;
                port canInterface : PhysicalBusPort;
                port spiQnaPort : PhysicalBusPort;
                port powerStageCtrlOut : PowerDrivePort;
                port dashboardWarningOut : DiscreteSignalPort;
                port l2IcoOut : DiscreteShutOffPort {
                    @SafetyMechanismElement {
                        smeId = "SME-PT-01";
                        elementKind = SmeElementKind::physicalPort;
                        role = SmScopeKind::reaction;
                        monitoringLevel = MonitoringLevel::L2;
                        asil = AsilLevel::B;
                        realizedPsmIds = "PSM-03";
                    }
                }
            }

            #egasL3Mm part <'HW-L3'> l3Asic : EgasComputingResource {
                doc
                /* Independent L3 ASIC: Q&A & hardwired shut-off. */
                :>> asil = AsilLevel::B;
                :>> powerDomain = PowerDomainKind::vddL3Independent;
                :>> clockDomain = ClockDomainKind::clkL3Independent;
                :>> asilCapability = AsilLevel::B;
                attribute monitorsMcuPowerAndReset : Boolean = true;

                port ignitionT15In : ~DiscreteSignalPort;
                port spiQnaPort : ~PhysicalBusPort;
                port hardwiredShutOffOut : DiscreteShutOffPort {
                    @SafetyMechanismElement {
                        smeId = "SME-PT-02";
                        elementKind = SmeElementKind::physicalPort;
                        role = SmScopeKind::reaction;
                        monitoringLevel = MonitoringLevel::L3;
                        asil = AsilLevel::B;
                        realizedPsmIds = "PSM-05";
                    }
                }

                @SafetyMechanismElement {
                    smeId = "SME-HW-01";
                    elementKind = SmeElementKind::hwElement;
                    role = SmScopeKind::endToEnd;
                    monitoringLevel = MonitoringLevel::L3;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-05";
                }
            }

            #egasOutputStage part <'HW-PWR'> powerStage {
                doc
                /* Power stage: throttle/fuel drive & HW AND-gate. */
                :>> asil = AsilLevel::B;
                attribute powerDomain : PowerDomainKind = PowerDomainKind::vddPowerStage;
                attribute asilCapability : AsilLevel = AsilLevel::B;
                attribute hasIndependentHardwareShutOff : Boolean = true;
                attribute shutOffSwitchingTime : DurationQuantity;

                port mcuCtrlIn : ~PowerDrivePort;
                port ignitionT15In : ~DiscreteSignalPort;
                port l2IcoIn : ~DiscreteShutOffPort;
                port l3ShutOffIn : ~DiscreteShutOffPort;
                port throttleDriveOut : PowerDrivePort;
                port fuelInjectorOut : PowerDrivePort;

                @SafetyMechanismElement {
                    smeId = "SME-HW-02";
                    elementKind = SmeElementKind::hwElement;
                    role = SmScopeKind::reaction;
                    monitoringLevel = MonitoringLevel::L2;
                    asil = AsilLevel::B;
                    realizedPsmIds = ("PSM-02", "PSM-03", "PSM-04", "PSM-05",);
                }
            }

            part <'HW-THR'> throttleHw {
                doc
                /* Throttle body HW: DC motor, spring & TPS1/TPS2. */
                attribute asilCapability : AsilLevel = AsilLevel::B;
                attribute channelCount : Integer = 2;
                attribute defaultMechanicalSpringReturn : Boolean = true;

                port throttleDriveIn : ~PowerDrivePort;
                port tpsAnalogOut : AnalogLinePort;
                port airIntakeOut : MechanicalLinkPort;
            }

            // Typed Physical Communication Connections (referenced by 03_EgasArch_Tv_Deployment)
            connection pvsAnalogBus : AnalogSensorChannel
                connect pedalHw.pvsAnalogOut to mcu.pvsAnalogIn {
                @SafetyMechanismElement {
                    smeId = "SME-CH-03";
                    elementKind = SmeElementKind::physicalChannel;
                    role = SmScopeKind::detection;
                    monitoringLevel = MonitoringLevel::L1;
                    asil = AsilLevel::B;
                    realizedPsmIds = ("PSM-01", "PSM-02",);
                }
            }
            connection tpsAnalogBus : AnalogSensorChannel
                connect throttleHw.tpsAnalogOut to mcu.tpsAnalogIn {
                @SafetyMechanismElement {
                    smeId = "SME-CH-04";
                    elementKind = SmeElementKind::physicalChannel;
                    role = SmScopeKind::detection;
                    monitoringLevel = MonitoringLevel::L2;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-03";
                }
            }
            connection engineSensorBus : AnalogSensorChannel
                connect engineSensorIn to mcu.engineSensorIn {
                @SafetyMechanismElement {
                    smeId = "SME-CH-05";
                    elementKind = SmeElementKind::physicalChannel;
                    role = SmScopeKind::detection;
                    monitoringLevel = MonitoringLevel::L2;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-02";
                }
            }

            connection <'BUS-CAN'> vehicleCanBus : PhysicalCommunicationChannel
                connect vehicleCanIn to mcu.canInterface {
                doc
                /* E2E-protected CAN bus for external torque requests. */
                :>> hasEndToEndProtection = true;
                attribute frameCycleTime : DurationQuantity;

                @SafetyMechanismElement {
                    smeId = "SME-CH-01";
                    elementKind = SmeElementKind::physicalChannel;
                    role = SmScopeKind::detection;
                    monitoringLevel = MonitoringLevel::L2;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-04";
                }
            }

            connection <'BUS-SPI'> spiQnaBus : PhysicalCommunicationChannel
                connect mcu.spiQnaPort to l3Asic.spiQnaPort {
                doc
                /* Dedicated SPI link for L3 cyclic Q&A monitoring. */
                :>> hasEndToEndProtection = false;

                @SafetyMechanismElement {
                    smeId = "SME-CH-02";
                    elementKind = SmeElementKind::physicalChannel;
                    role = SmScopeKind::detection;
                    monitoringLevel = MonitoringLevel::L3;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-05";
                }
            }

            connection mcuToPowerStageCtrl : PowerDriveChannel
                connect mcu.powerStageCtrlOut to powerStage.mcuCtrlIn {
                @SafetyMechanismElement {
                    smeId = "SME-CH-06";
                    elementKind = SmeElementKind::physicalChannel;
                    role = SmScopeKind::reaction;
                    monitoringLevel = MonitoringLevel::L2;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-02";
                }
            }
            #egasShutoffPath connection l2IcoLine : HardwiredShutOffLine
                connect mcu.l2IcoOut to powerStage.l2IcoIn {
                :>> asil = AsilLevel::B;
                :>> sourceLevel = MonitoringLevel::L2;
                @SafetyMechanismElement {
                    smeId = "SME-CH-07";
                    elementKind = SmeElementKind::physicalChannel;
                    role = SmScopeKind::reaction;
                    monitoringLevel = MonitoringLevel::L2;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-03";
                }
            }
            #egasShutoffPath connection l3ShutOffLine : HardwiredShutOffLine
                connect l3Asic.hardwiredShutOffOut to powerStage.l3ShutOffIn {
                :>> asil = AsilLevel::B;
                :>> sourceLevel = MonitoringLevel::L3;
                @SafetyMechanismElement {
                    smeId = "SME-CH-08";
                    elementKind = SmeElementKind::physicalChannel;
                    role = SmScopeKind::reaction;
                    monitoringLevel = MonitoringLevel::L3;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-05";
                }
            }
            connection brakeSensorBus : AnalogSensorChannel connect brakeIn to mcu.brakeAnalogIn;
            connection ignitionT15McuLine : PhysicalCommunicationChannel
                connect ignitionT15In to mcu.ignitionT15In {
                :>> hasEndToEndProtection = false;
            }
            connection ignitionT15L3Line : PhysicalCommunicationChannel
                connect ignitionT15In to l3Asic.ignitionT15In {
                :>> hasEndToEndProtection = false;
            }
            connection ignitionT15PwrLine : PhysicalCommunicationChannel
                connect ignitionT15In to powerStage.ignitionT15In {
                :>> hasEndToEndProtection = false;
            }
            connection dashboardWarningLine : PhysicalCommunicationChannel
                connect mcu.dashboardWarningOut to dashboardWarningOut {
                :>> hasEndToEndProtection = false;
            }
            connection powerStageToThrottle : PowerDriveChannel
                connect powerStage.throttleDriveOut to throttleHw.throttleDriveIn;
            connection fuelInjectorDrive : PowerDriveChannel
                connect powerStage.fuelInjectorOut to fuelInjectorOut;

            // Mechanical boundary delegations
            bind driverPedalIn = pedalHw.driverPedalIn;
            bind airIntakeOut = throttleHw.airIntakeOut;
        }
    } // package EgasArch_Tv_Hardware
    package EgasArch_Tv_Tasks {
        doc
        /* SPES 2020 Technical Viewpoint — Execution Schedulers & Periodic Software/ASIC Tasks (Sections 7.2.2, 7.2.6), defining `mcuScheduler` (`SCH-MCU`), `l3AsicScheduler` (`SCH-L3`), and 4 periodic execution tasks (`TASK-L1`, `TASK-L2M`, `TASK-L2R`, `TASK-L3`) with explicit `period`, `wcet`, `deadline`, `priority`, and `@EgasItemSafetyMechanism` tags. Establishes the temporal execution model required to verify harmonic MCU schedulability, enforce strict priority ordering (`L2R > L2M > L1`), bound L3 Q&A cycle times, and anchor discrete sample times (`Ts`) for Simulink / System Composer simulation. */
        private import ScalarValues::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Catalog::EgasStandard::*;
        private import EgasArch_Common_Catalog::SafetyTargets::sg01Asil;
        private import EgasArch_Tv_Hardware::*;

        @AbstractionScope {
            fidelity = FidelityLevel::physicalHardware;
            excludedDomains = ExclusionDomainKind::softwareCodeLevel;
        }
        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::SimulinkPlant,
                ToolTargetKind::FormalReasoner,
            );
            role = ToolArtifactRole::periodicTask;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::timingBudget;
            requiresExternalValidation = true;
        }

        // =========================================================================
        // 1. Reusable Scheduler & Task Definitions (Reused 2+ times)
        // =========================================================================
        part def Scheduler {
            doc
            /* Execution scheduler bound to a single physical `EgasComputingResource` with a typed `SchedulingPolicyKind`. */
            attribute policy : SchedulingPolicyKind;
            ref part hostNode : EgasComputingResource [1];
        }

        action def ExecutionTask :> SoftwareTask {
            doc
            /* Periodic software or ASIC execution task specializing SPES 2020 `SoftwareTask` with inherited `period`, `deadline`, `wcet`, `priority`, plus `asil` and `scheduler`. */
            attribute asil : AsilLevel = sg01Asil;
            ref part scheduler : Scheduler [1];
        }

        // =========================================================================
        // 2. Platform Schedulers (Main MCU & Independent L3 ASIC)
        // =========================================================================
        part <'SCH-MCU'> mcuScheduler : Scheduler {
            doc
            /* Fixed-priority preemptive RTOS scheduler hosted on `technicalEgasPlatform.mcu`. */
            :>> policy = SchedulingPolicyKind::fixedPriorityPreemptive;
            ref part :>> hostNode = technicalEgasPlatform.mcu;
        }

        part <'SCH-L3'> l3AsicScheduler : Scheduler {
            doc
            /* Independent time-triggered hardware scheduler hosted on `technicalEgasPlatform.l3Asic`. */
            :>> policy = SchedulingPolicyKind::timeTriggered;
            ref part :>> hostNode = technicalEgasPlatform.l3Asic;
        }

        // =========================================================================
        // 3. Periodic Execution Tasks (Simulink Sample Time & Timing Budget Anchors)
        // =========================================================================
        action <'TASK-L1'> l1ControlTask : ExecutionTask {
            doc
            /* Periodic Level 1 control and input-diagnostics task (`period = 10 ms`, `wcet = 2 ms`, `deadline = 10 ms`, `priority = 2`) scheduled on `mcuScheduler`. Executes `LC-01` (`l1InputDiagnostics`) and `LC-02` (`l1Control`) at a 10 ms control cadence while yielding CPU priority to Level 2 monitoring and reaction. */
            ref part :>> scheduler = mcuScheduler;
            @SafetyMechanismElement {
                smeId = "SME-TK-01";
                elementKind = SmeElementKind::swTask;
                role = SmScopeKind::endToEnd;
                monitoringLevel = MonitoringLevel::L1;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-01";
            }
        }

        action <'TASK-L2M'> l2MonitorTask : ExecutionTask {
            doc
            /* Periodic Level 2 functional monitoring task (`period = 10 ms`, `wcet = 2 ms`, `deadline = 10 ms`, `priority = 3`) scheduled on `mcuScheduler`. Executes `LC-03` / `SUD-L2` (`l2MonitorSud`) at higher priority than `l1ControlTask` to guarantee timely torque-excess, TPS/actuator, and external-CAN fault detection. */
            ref part :>> scheduler = mcuScheduler;
            @SafetyMechanismElement {
                smeId = "SME-TK-02";
                elementKind = SmeElementKind::swTask;
                role = SmScopeKind::detection;
                monitoringLevel = MonitoringLevel::L2;
                asil = AsilLevel::B;
                realizedPsmIds = ("PSM-02", "PSM-03", "PSM-04",);
            }
        }

        action <'TASK-L2R'> l2ReactionOutputTask : ExecutionTask {
            doc
            /* Highest-priority MCU task (`period = 10 ms`, `wcet = 1 ms`, `deadline = 10 ms`, `priority = 4`) scheduled on `mcuScheduler`. Executes `LC-04` (`l2Reaction`) and `LC-05` (`l2Output`) with top MCU priority so safe-state demand override, ICO assertion, and driver warning cannot be delayed by lower-priority tasks within `p1Frti`. */
            ref part :>> scheduler = mcuScheduler;
            @SafetyMechanismElement {
                smeId = "SME-TK-03";
                elementKind = SmeElementKind::swTask;
                role = SmScopeKind::reaction;
                monitoringLevel = MonitoringLevel::L2;
                asil = AsilLevel::B;
                realizedPsmIds = ("PSM-02", "PSM-03", "PSM-04",);
            }
        }

        action <'TASK-L3'> l3QnaTask : ExecutionTask {
            doc
            /* Independent Level 3 Q&A controller-monitoring task (`period = 40 ms <= qnaCycleMax 80 ms`, `wcet = 1 ms`, `deadline = 40 ms`, `priority = 1`) scheduled on `l3AsicScheduler`. Executes `LC-06` (`l3Monitor`) on the physically separate `l3Asic` to detect main-MCU integrity faults within `l3WrongAnswerThreshold * 40 ms` and assert hardwired shut-off. */
            ref part :>> scheduler = l3AsicScheduler;
            attribute qnaConfig : QnaProtocolConfig {
                :>> maxIterationPeriod = qnaCycleMax;
                :>> minQuestionCount = qnaQuestionCountMin;
            }
            @EgasDiagnosticTestPolicy {
                executionPhase = (
                    EgasTestExecutionPhase::initialization, EgasTestExecutionPhase::cyclicRuntime,
                );
                blocksEngineStartOnFailure = engineStartRequiresSuccessfulShutdownPathTest;
                intervalDriveCycles = shutdownPathTestIntervalDriveCycles;
            }
            @SafetyMechanismElement {
                smeId = "SME-TK-04";
                elementKind = SmeElementKind::swTask;
                role = SmScopeKind::detection;
                monitoringLevel = MonitoringLevel::L3;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-05";
            }
        }
    } // package EgasArch_Tv_Tasks
    package EgasArch_Tv_Deployment {
        doc
        /* SPES 2020 Technical Viewpoint — Viewpoint Mapping & Physical Safety Mechanism Deployment (Section 7.3), allocating logical components and channels onto execution tasks, hardware nodes, and physical buses, deploying `PSM-01` through `PSM-05`, closing `indepL2FromL1` / `indepL3FromL1L2` FFI satisfactions, and linking `PSM-01`..`05` to `FLT-01`..`06` via `#MitigatesFault`. Bridges the hardware-independent Logical Viewpoint (`03_Logical`) to the concrete Technical Platform (`04_Physical`), isolating exclusively active Detection -> Reaction -> SafeState physical elements per safety mechanism chain for ISO 26262 auditability. */
        private import Allocations::*;
        private import ModelingMetadata::*;
        private import Parts::Part;
        private import Ports::Port;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Faults::*;
        private import EgasArch_Lwb_Logical::*;
        private import EgasArch_Lwb_L2Monitor::l2MonitorSud;
        private import EgasArch_Tv_Hardware::*;
        private import EgasArch_Tv_Tasks::*;

        @AbstractionScope {
            fidelity = FidelityLevel::physicalHardware;
            excludedDomains = (
                ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
            role = ToolArtifactRole::staticInvariant;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::independenceFfi;
            requiresExternalValidation = false;
        }

        // =========================================================================
        // 1. Logical Component -> Execution Task Allocations
        // =========================================================================
        allocation deployLc01ToTask : Allocation
            allocate logicalEgasWb.ecu.l1InputDiagnostics to l1ControlTask;
        allocation deployLc02ToTask : Allocation
            allocate logicalEgasWb.ecu.l1Control to l1ControlTask;
        allocation deployLc03ToTask : Allocation
            allocate logicalEgasWb.ecu.l2Monitor to l2MonitorTask;
        allocation deploySudL2ToTask : Allocation allocate l2MonitorSud to l2MonitorTask;
        allocation deployLc04ToTask : Allocation
            allocate logicalEgasWb.ecu.l2Reaction to l2ReactionOutputTask;
        allocation deployLc05ToTask : Allocation
            allocate logicalEgasWb.ecu.l2Output to l2ReactionOutputTask;
        allocation deployLc06ToTask : Allocation allocate logicalEgasWb.ecu.l3Monitor to l3QnaTask;

        // =========================================================================
        // 2. Execution Task & Subsystem LC -> Physical Hardware Allocations
        // =========================================================================
        allocation deployL1TaskToMcu : Allocation
            allocate l1ControlTask to technicalEgasPlatform.mcu;
        allocation deployL2MTaskToMcu : Allocation
            allocate l2MonitorTask to technicalEgasPlatform.mcu;
        allocation deployL2RTaskToMcu : Allocation
            allocate l2ReactionOutputTask to technicalEgasPlatform.mcu;
        allocation deployL3TaskToAsic : Allocation
            allocate l3QnaTask to technicalEgasPlatform.l3Asic;

        allocation deployOutputStageToHw : Allocation
            allocate logicalEgasWb.ecu.l2Output to technicalEgasPlatform.powerStage;
        allocation deployPedalLcToHw : Allocation
            allocate logicalEgasWb.accelerationPedal to technicalEgasPlatform.pedalHw;
        allocation deployThrottleLcToHw : Allocation
            allocate logicalEgasWb.throttleValve to technicalEgasPlatform.throttleHw;

        // =========================================================================
        // 3. Logical Channel -> Physical Communication Resource Allocations
        // =========================================================================
        allocation mapL3QnaToSpi : Allocation
            allocate logicalEgasWb.ecu.l3QnaChannel to technicalEgasPlatform.spiQnaBus;
        allocation mapL3ShutOffToHardwired : Allocation
            allocate logicalEgasWb.ecu.l3ShutOffChannel to technicalEgasPlatform.l3ShutOffLine;
        allocation mapL2IcoToHardwired : Allocation
            allocate logicalEgasWb.ecu.reactIcoToOutChannel to technicalEgasPlatform.l2IcoLine;
        allocation mapTpsFeedbackToAdc : Allocation
            allocate logicalEgasWb.ecu.tpsFeedbackTapChannel to technicalEgasPlatform.tpsAnalogBus;
        allocation mapExternalRequestToCan : Allocation
            allocate logicalEgasWb.ecu.torqueIntervention to technicalEgasPlatform.vehicleCanBus;

        allocation deployMcuSchedulerToMcu : Allocation
            allocate mcuScheduler to technicalEgasPlatform.mcu;
        allocation deployL3SchedulerToAsic : Allocation
            allocate l3AsicScheduler to technicalEgasPlatform.l3Asic;

        // =========================================================================
        // 4. Physical-Level Safety Mechanism Deployment (ISO 26262: PSM-01 ~ PSM-05)
        // Reused 5 times across PSM-01 ~ PSM-05; includes ONLY active Detection /
        // Reaction / Safe-State elements per SM chain.
        // =========================================================================
        occurrence def PhysicalSafetyMechanismDeployment {
            doc
            /* Reusable physical deployment record binding a `LogicalSafetyMechanism` to its active physical `detectionTasks`, `reactionTasks`, `safetyHwMechanisms`, `safetyPorts`, and `safetyChannels`. */
            ref logicalSm : LogicalSafetyMechanism [1];
            ref action detectionTasks : ExecutionTask [1..*];
            ref action reactionTasks : ExecutionTask [0..*];
            ref part safetyHwMechanisms : Part [0..*];
            ref safetyPorts : Port [0..*];
            ref safetyChannels : PhysicalCommunicationChannel [1..*];
        }

        occurrence <'PSM-01'> psm01_PedalPlausibilityLimpHome : PhysicalSafetyMechanismDeployment {
            doc
            /* Physical deployment of `LSM-01` (`PSM-01`): `PVS1`/`PVS2` plausibility detection and limp-home torque limitation executed by `l1ControlTask` over `pvsAnalogBus`. Maps Level 1 pedal-fault containment onto concrete physical software and ADC resources while excluding the generic host `mcu` and fault-originating `pedalHw`. */
            ref :>> logicalSm = lsm01_PedalPlausibilityLimpHome;
            ref action :>> detectionTasks = l1ControlTask;
            ref action :>> reactionTasks = l1ControlTask;
            ref :>> safetyChannels = technicalEgasPlatform.pvsAnalogBus;

            @EgasItemSafetyMechanism {
                smId = "PSM-01";
                kind = MechanismKind::plausibility;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::deploymentChain;
                abstractionLevel = SmAbstractionLevel::deployment;
                targetFaultModes = "pvsChannelDeviation";
                monitoringLevel = MonitoringLevel::L1;
                egasCategory = EgasMechanismCategory::redundantSensorPlausibility;
                reversibility = EgasReactionReversibility::reversible;
                driverWarning = EgasDriverWarningKind::drivingBehaviorModification;
                targetFaults = FaultModeKind::pvsChannelDeviation;
            }

            #refinement dependency PSM01RefinesLSM01
                from psm01_PedalPlausibilityLimpHome
                to lsm01_PedalPlausibilityLimpHome;
        }

        occurrence <'PSM-02'> psm02_TorqueMonitoringSafeState : PhysicalSafetyMechanismDeployment {
            doc
            /* Physical deployment of `LSM-02` (`PSM-02`): Level 2 torque-excess detection (`l2MonitorTask`) and safe-state reaction (`l2ReactionOutputTask` -> `powerStage`) over `pvsAnalogBus`, `engineSensorBus`, and `mcuToPowerStageCtrl`. Realizes continuous Level 2 functional monitoring and safe-state actuation across higher-priority MCU tasks and the actuator power stage while excluding generic `mcu`. */
            ref :>> logicalSm = lsm02_TorqueMonitoringSafeState;
            ref action :>> detectionTasks = l2MonitorTask;
            ref action :>> reactionTasks = l2ReactionOutputTask;
            ref part :>> safetyHwMechanisms = technicalEgasPlatform.powerStage;
            ref :>> safetyChannels = (
                technicalEgasPlatform.pvsAnalogBus, technicalEgasPlatform.engineSensorBus,
                technicalEgasPlatform.mcuToPowerStageCtrl,
            );

            @EgasItemSafetyMechanism {
                smId = "PSM-02";
                kind = MechanismKind::monitor;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::deploymentChain;
                abstractionLevel = SmAbstractionLevel::deployment;
                targetFaultModes = "torqueExcess";
                monitoringLevel = MonitoringLevel::L2;
                egasCategory = EgasMechanismCategory::continuousFunctionalMonitoring;
                l2Principle = L2MonitoringPrinciple::torqueComparison;
                reversibility = EgasReactionReversibility::reversible;
                driverWarning = EgasDriverWarningKind::drivingBehaviorModification;
                targetFaults = FaultModeKind::torqueExcess;
            }

            #refinement dependency PSM02RefinesLSM02
                from psm02_TorqueMonitoringSafeState
                to lsm02_TorqueMonitoringSafeState;
        }

        occurrence <'PSM-03'> psm03_ThrottleActuatorIcoEscalation
            : PhysicalSafetyMechanismDeployment {
            doc
            /* Physical deployment of `LSM-03` (`PSM-03`): TPS/actuator fault detection (`l2MonitorTask` via `tpsAnalogBus`) and irreversible ICO reaction (`l2ReactionOutputTask` -> `mcu.l2IcoOut` -> `l2IcoLine` -> `powerStage`). Establishes a dedicated hardwired Stage 2 ICO path from Level 2 reaction to the power stage, excluding generic `mcu` and fault-originating `throttleHw`. */
            ref :>> logicalSm = lsm03_ThrottleActuatorIcoEscalation;
            ref action :>> detectionTasks = l2MonitorTask;
            ref action :>> reactionTasks = l2ReactionOutputTask;
            ref part :>> safetyHwMechanisms = technicalEgasPlatform.powerStage;
            ref :>> safetyPorts = technicalEgasPlatform.mcu.l2IcoOut;
            ref :>> safetyChannels = (
                technicalEgasPlatform.tpsAnalogBus, technicalEgasPlatform.l2IcoLine,
            );

            @EgasItemSafetyMechanism {
                smId = "PSM-03";
                kind = MechanismKind::monitor;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::deploymentChain;
                abstractionLevel = SmAbstractionLevel::deployment;
                targetFaultModes = ("tpsPlausibilityDrift", "throttleActuatorStuck",);
                monitoringLevel = MonitoringLevel::L2;
                egasCategory = EgasMechanismCategory::actuatorPlausibility;
                reversibility = EgasReactionReversibility::irreversible;
                driverWarning = EgasDriverWarningKind::opticalWarning;
                targetFaults = (
                    FaultModeKind::tpsPlausibilityDrift, FaultModeKind::throttleActuatorStuck,
                );
            }

            #refinement dependency PSM03RefinesLSM03
                from psm03_ThrottleActuatorIcoEscalation
                to lsm03_ThrottleActuatorIcoEscalation;
        }

        occurrence <'PSM-04'> psm04_ExternalAndInputProtection : PhysicalSafetyMechanismDeployment {
            doc
            /* Physical deployment of `LSM-04` (`PSM-04`): external CAN torque-request CRC/alive/timeout validation (`vehicleCanBus` + `l2MonitorTask`) and inhibition/ safe-state reaction (`l2ReactionOutputTask` -> `powerStage`). Maps external ECU bus-fault detection and containment onto concrete CAN and Level 2 task resources while excluding the generic `mcu` host. */
            ref :>> logicalSm = lsm04_ExternalAndInputProtection;
            ref action :>> detectionTasks = l2MonitorTask;
            ref action :>> reactionTasks = l2ReactionOutputTask;
            ref part :>> safetyHwMechanisms = technicalEgasPlatform.powerStage;
            ref :>> safetyChannels = technicalEgasPlatform.vehicleCanBus;

            @EgasItemSafetyMechanism {
                smId = "PSM-04";
                kind = MechanismKind::monitor;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::deploymentChain;
                abstractionLevel = SmAbstractionLevel::deployment;
                targetFaultModes = "externalCanFault";
                monitoringLevel = MonitoringLevel::L2;
                egasCategory = EgasMechanismCategory::externalRequestProtection;
                reversibility = EgasReactionReversibility::reversible;
                driverWarning = EgasDriverWarningKind::drivingBehaviorModification;
                targetFaults = FaultModeKind::externalCanFault;
            }

            #refinement dependency PSM04RefinesLSM04
                from psm04_ExternalAndInputProtection
                to lsm04_ExternalAndInputProtection;
        }

        occurrence <'PSM-05'> psm05_L3ControllerMonitoringShutOff
            : PhysicalSafetyMechanismDeployment {
            doc
            /* Physical deployment of `LSM-05` (`PSM-05`): independent Level 3 Q&A monitoring (`l3Asic` + `l3QnaTask` over `spiQnaBus`) and pure hardware shut-off reaction (`l3Asic.hardwiredShutOffOut` -> `l3ShutOffLine` -> `powerStage`). Bypasses the main MCU completely on controller integrity failure, delivering hardware-independent Stage 3 `FullCutOff` (`reactionTasks` intentionally empty). */
            ref :>> logicalSm = lsm05_L3ControllerMonitoringShutOff;
            ref action :>> detectionTasks = l3QnaTask;
            ref part :>> safetyHwMechanisms = (
                technicalEgasPlatform.l3Asic, technicalEgasPlatform.powerStage,
            );
            ref :>> safetyPorts = technicalEgasPlatform.l3Asic.hardwiredShutOffOut;
            ref :>> safetyChannels = (
                technicalEgasPlatform.spiQnaBus, technicalEgasPlatform.l3ShutOffLine,
            );

            @EgasItemSafetyMechanism {
                smId = "PSM-05";
                kind = MechanismKind::watchdog;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::deploymentChain;
                abstractionLevel = SmAbstractionLevel::deployment;
                targetFaultModes = "controllerIntegrityFault";
                monitoringLevel = MonitoringLevel::L3;
                egasCategory = EgasMechanismCategory::qnaControllerMonitoring;
                reversibility = EgasReactionReversibility::irreversible;
                driverWarning = EgasDriverWarningKind::opticalWarning;
                targetFaults = FaultModeKind::controllerIntegrityFault;
            }

            #refinement dependency PSM05RefinesLSM05
                from psm05_L3ControllerMonitoringShutOff
                to lsm05_L3ControllerMonitoringShutOff;
        }

        // =========================================================================
        // 5. FFI Requirement Satisfaction & CCF Mitigation Traceability
        //    (Formal independence checks are executed in VER-ARCH-02 rather than asserted as axioms.)
        // =========================================================================
        satisfy indepL2FromL1 by technicalEgasPlatform.mcu;
        satisfy indepL3FromL1L2 by technicalEgasPlatform;

        #refinement dependency l3PhysicalSeparationMitigatesCcf
            from technicalEgasPlatform::l3Asic, l3QnaTask
            to ccfSharedEcu;

        // =========================================================================
        // First-Class Fault Mitigation Traceability (PSM-01 ~ PSM-05 -> FLT-01 ~ FLT-06)
        // =========================================================================
        #MitigatesFault dependency psm01MitigatesPvsFault
            from psm01_PedalPlausibilityLimpHome
            to faultPvsDeviation;
        #MitigatesFault dependency psm02MitigatesTorqueExcess
            from psm02_TorqueMonitoringSafeState
            to faultTorqueExcess;
        #MitigatesFault dependency psm03MitigatesThrottleFaults
            from psm03_ThrottleActuatorIcoEscalation
            to faultTpsPlausibility, faultThrottleActuatorStuck;
        #MitigatesFault dependency psm04MitigatesExternalCanFault
            from psm04_ExternalAndInputProtection
            to faultExternalCan;
        #MitigatesFault dependency psm05MitigatesControllerFault
            from psm05_L3ControllerMonitoringShutOff
            to faultControllerIntegrity;
    } // package EgasArch_Tv_Deployment
    package EgasArch_Tv_Scenarios {
        doc
        /* SPES 2020 Technical Viewpoint — Dynamic Simulation Stimulus and Observation Contracts
         * (`SCN-SM01`..`SCN-SM05`, `SCN-NOM01`) for MathWorks Simulink Test. All observed outputs
         * and event timestamps are unbound `out` attributes populated strictly by simulation runs
         * (zero hardcoded pass values and zero static worst-case timing formulas, which are isolated
         * in `VER-ARCH01-DEF`). Depends strictly downward on `00_Common`, `01_Requirements`, and
         * `04_Techincal` to preserve unidirectional folder layering.
         */
        private import ScalarValues::*;
        private import SI::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Catalog::DesignParameterContracts::*;
        private import EgasArch_Common_Faults::*;
        private import EgasArch_Ctx_Context::TorqueLimited;
        private import EgasArch_Ctx_Context::FuelCutOff;
        private import EgasArch_Ctx_Context::FullCutOff;
        private import EgasArch_Tv_Deployment::*;
        private import EgasArch_Common_Signals::*;
        private import EgasArch_Common_Catalog::SafetyTargets::*;
        private import EgasArch_Tv_Hardware::technicalEgasPlatform;
        private import EgasArch_Tv_Tasks::*;

        @AbstractionScope {
            fidelity = FidelityLevel::executableBehavioral;
            excludedDomains = ExclusionDomainKind::continuousPlantPhysics;
        }
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
            role = ToolArtifactRole::faultInjectionScenario;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::simulationBoundary;
            requiresExternalValidation = true;
        }

        // =========================================================================
        // Base Dynamic Fault-Injection Scenario Contract
        // =========================================================================
        action def SafetyMechanismScenario {
            doc
            /* Reusable dynamic fault-injection scenario contract shared by `SCN-SM01`..`SCN-SM05`.
             * Receives revision-specific calibration & plant stub contracts as inputs and exposes
             * unbound simulation-logged outputs plus timestamp-derived `measuredFdti/Frti/Ftti`.
             */
            in ref calibration : EgasCalibrationProfile [1];
            in ref plantContract : SimPlantParameterContract [1];

            ref deployedSm : PhysicalSafetyMechanismDeployment [1];
            ref injectedFault : SafetyFault [1..*];
            ref state targetSafeState : SafeState [1];

            // Dynamic Stimulus Timing Parameters
            in attribute nominalPedalCmd : PercentQuantity = 40.0 as PercentQuantity;
            in attribute tFaultInject : DurationQuantity = 1.0 [s];
            in attribute faultDuration : DurationQuantity = 1.5 [s];
            in attribute simStopTime : DurationQuantity = plantContract.simStopTime;

            // Dynamic Simulation Observations (populated from Simulink logged signals)
            out attribute faultConfirmed : Boolean;
            out attribute safeStateEntered : Boolean;
            out attribute opticalWarningObserved : Boolean;
            out attribute tFaultConfirmed : DurationQuantity;
            // Electrical/command safe-state timestamp at `powerStage` output gating
            out attribute tSafeStateCmdReached : DurationQuantity;
            // Physical safe-state timestamp when plant torque settles within safe threshold
            out attribute tPhysicalTorqueSafe : DurationQuantity;
            // Primary ECU-level safe-state endpoint (aligned with `p1Frti` / `l3Frti` budgets)
            out attribute tSafeStateReached : DurationQuantity = tSafeStateCmdReached;

            // Derived Dynamic Timing Measurements (Electrical FRTI + Physical Plant FTTI)
            out attribute measuredFdti : DurationQuantity = tFaultConfirmed - tFaultInject;
            out attribute measuredFrti : DurationQuantity = tSafeStateReached - tFaultConfirmed;
            out attribute measuredFrtiPhysical : DurationQuantity =
                tPhysicalTorqueSafe - tFaultConfirmed;
            out attribute measuredFtti : DurationQuantity = measuredFdti + measuredFrti;
            out attribute measuredFttiPhysical : DurationQuantity =
                measuredFdti + measuredFrtiPhysical;
        }

        // =========================================================================
        // SCN-SM01: Pedal Sensor (PVS1/PVS2) Plausibility Fault -> TorqueLimited
        // =========================================================================
        action def <'SCN-SM01'> Sm01PedalFaultScenario :> SafetyMechanismScenario {
            doc
            /* PSM-01 (L1): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> TorqueLimited.
             * Legend: [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Confirmed -> Safe State)  |  Total = FTTI
             */
            ref :>> deployedSm = psm01_PedalPlausibilityLimpHome;
            ref :>> injectedFault = faultPvsDeviation;
            ref state :>> targetSafeState [1] : TorqueLimited;

            attribute injectedPvs1 : PercentQuantity = 60.0 as PercentQuantity;
            attribute injectedPvs2 : PercentQuantity = 45.0 as PercentQuantity;

            attribute observedDeliveredTorque : TorqueQuantity;

            // Physical Lifelines (Pedal HW -> L1 Control Task -> L2 Reaction/Output Task -> Power Stage)
            part pedalHw :> technicalEgasPlatform.pedalHw {
                event occurrence t0_faultOnset;
            }

            action l1Control :> l1ControlTask {
                event occurrence recvPvsAnalog;
                then event occurrence startFdtiCheck;
                then event occurrence t1_faultConfirmed;
                then event occurrence sendLimitedDemand;
            }

            action l2Reaction :> l2ReactionOutputTask {
                event occurrence recvLimitedDemand;
                then event occurrence sendLimpHomeCmd;
            }

            part powerStage :> technicalEgasPlatform.powerStage {
                event occurrence recvLimpHomeCmd;
                then event occurrence applyTorqueCap;
                then event occurrence t2_torqueLimitedReached;
            }

            // FDTI Phase (PVS1/PVS2 15% Split -> Plausibility Fault Confirmed)
            message faultOnsetPvsChannelSplit of AccelerationPedalPosition
                from pedalHw.t0_faultOnset to l1Control.recvPvsAnalog {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            message confirmPvsPlausibilityFault
                from l1Control.startFdtiCheck to l1Control.t1_faultConfirmed {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            // FRTI Phase (L1 Limp-Home Demand -> L2 Reaction/Output -> Power Stage -> TorqueLimited)
            message forwardLimitedTorqueDemand of TorqueDemand
                from l1Control.sendLimitedDemand to l2Reaction.recvLimitedDemand {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            message applyLimpHomeTorqueLimit of ThrottleControlCommand
                from l2Reaction.sendLimpHomeCmd to powerStage.recvLimpHomeCmd {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            message enterTorqueLimited
                from powerStage.applyTorqueCap to powerStage.t2_torqueLimitedReached {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            // Timing Budget Constraints
            constraint fdtiBudget { measuredFdti <= p1Fdti }
            constraint frtiBudget { measuredFrti <= p1Frti }
            constraint fttiBudget { measuredFtti <= sg01Ftti }
        }

        // =========================================================================
        // SCN-SM02: L2 Torque Excess -> TorqueLimited + Optical Warning (Vertical Slice Target)
        // =========================================================================
        action def <'SCN-SM02'> Sm02TorqueExcessScenario :> SafetyMechanismScenario {
            doc
            /* PSM-02 (L2): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> TorqueLimited.
             * Legend: [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Confirmed -> Safe State)  |  Total = FTTI
             */
            ref :>> deployedSm = psm02_TorqueMonitoringSafeState;
            ref :>> injectedFault = faultTorqueExcess;
            ref state :>> targetSafeState [1] : TorqueLimited;

            attribute injectedTorqueExcessOffset : TorqueQuantity = 60 [N * m];

            attribute observedPermissibleTorque : TorqueQuantity;
            attribute observedActualTorque : TorqueQuantity;

            // Physical Lifelines (Tasks & Power Stage)
            action l1Control :> l1ControlTask {
                event occurrence t0_faultOnset;
            }

            action l2Monitor :> l2MonitorTask {
                event occurrence recvTorqueExcess;
                then event occurrence startFdtiDebounce;
                then event occurrence t1_faultConfirmed;
                then event occurrence sendSafeStateReq;
            }

            action l2Reaction :> l2ReactionOutputTask {
                event occurrence recvSafeStateReq;
                then event occurrence sendTorqueLimitCmd;
            }

            part powerStage :> technicalEgasPlatform.powerStage {
                event occurrence recvTorqueLimitCmd;
                then event occurrence applyTorqueCap;
                then event occurrence t2_torqueLimitedReached;
            }

            // FDTI Phase (Fault Onset -> Fault Confirmed, <= p1Fdti)
            message faultOnsetTorqueExcess of EngineSensorData
                from l1Control.t0_faultOnset to l2Monitor.recvTorqueExcess {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            message debounceConfirmTorqueExcess
                from l2Monitor.startFdtiDebounce to l2Monitor.t1_faultConfirmed {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            // FRTI Phase (Fault Confirmed -> Safe State Reached, <= p1Frti; Total = FTTI <= sg01Ftti)
            message requestStage1SafeState of SafeStateRequest
                from l2Monitor.sendSafeStateReq to l2Reaction.recvSafeStateReq {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            message applyLimpHomeTorqueLimit of ThrottleControlCommand
                from l2Reaction.sendTorqueLimitCmd to powerStage.recvTorqueLimitCmd {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            message enterTorqueLimited
                from powerStage.applyTorqueCap to powerStage.t2_torqueLimitedReached {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            // Timing Budget Constraints (Bound to SafetyMechanismScenario & SafetyTargets)
            constraint fdtiBudget { measuredFdti <= p1Fdti }
            constraint frtiBudget { measuredFrti <= p1Frti }
            constraint fttiBudget { measuredFtti <= sg01Ftti }
        }

        // =========================================================================
        // SCN-SM03a: Throttle Position Sensor (TPS1/TPS2) Drift Fault -> FuelCutOff (ICO)
        // =========================================================================
        action def <'SCN-SM03a'> Sm03aTpsDriftFaultScenario :> SafetyMechanismScenario {
            doc
            /* PSM-03a (L2 ICO, FLT-03 TPS1/TPS2 Drift): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> FuelCutOff. */
            ref :>> deployedSm = psm03_ThrottleActuatorIcoEscalation;
            ref :>> injectedFault = faultTpsPlausibility;
            ref state :>> targetSafeState [1] : FuelCutOff;

            attribute injectedTps1 : PercentQuantity = 35.0 as PercentQuantity;
            attribute injectedTps2 : PercentQuantity = 20.0 as PercentQuantity;

            attribute observedIcoActive : Boolean;
            attribute observedThrottlePowerEnabled : Boolean;

            part throttleHw :> technicalEgasPlatform.throttleHw {
                event occurrence t0_faultOnsetTpsDrift;
            }

            action l2Monitor :> l2MonitorTask {
                event occurrence recvTpsDrift;
                then event occurrence startFdtiCheck;
                then event occurrence t1_faultConfirmed;
                then event occurrence sendIcoReq;
            }

            action l2Reaction :> l2ReactionOutputTask {
                event occurrence recvIcoReq;
                then event occurrence assertIcoOut;
            }

            part powerStage :> technicalEgasPlatform.powerStage {
                event occurrence recvL2IcoLine;
                then event occurrence cutFuelAndThrottlePower;
                then event occurrence t2_fuelCutOffReached;
            }

            message faultOnsetTpsChannelDrift of ThrottlePositionFeedback
                from throttleHw.t0_faultOnsetTpsDrift to l2Monitor.recvTpsDrift {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }
            message confirmTpsPlausibilityFault
                from l2Monitor.startFdtiCheck to l2Monitor.t1_faultConfirmed {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }
            message requestIrreversibleIco of InjectionCutOffRequest
                from l2Monitor.sendIcoReq to l2Reaction.recvIcoReq {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }
            message assertL2IcoLine of InjectionCutOffRequest
                from l2Reaction.assertIcoOut to powerStage.recvL2IcoLine {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }
            message enterFuelCutOff
                from powerStage.cutFuelAndThrottlePower to powerStage.t2_fuelCutOffReached {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            constraint fdtiBudget { measuredFdti <= p1Fdti }
            constraint frtiBudget { measuredFrti <= p1Frti }
            constraint fttiBudget { measuredFtti <= sg01Ftti }
        }

        // =========================================================================
        // SCN-SM03: Throttle Actuator Stuck Fault (FLT-04) -> FuelCutOff (ICO)
        // =========================================================================
        action def <'SCN-SM03'> Sm03ThrottleActuatorFaultScenario :> SafetyMechanismScenario {
            doc
            /* PSM-03 (L2 ICO, FLT-04 Throttle Stuck): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> FuelCutOff.
             * Legend: [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Confirmed -> ICO Safe State)  |  Total = FTTI
             */
            ref :>> deployedSm = psm03_ThrottleActuatorIcoEscalation;
            ref :>> injectedFault = faultThrottleActuatorStuck;
            ref state :>> targetSafeState [1] : FuelCutOff;

            attribute commandedThrottleAngle : PercentQuantity = 20.0 as PercentQuantity;
            attribute stuckThrottleAngle : PercentQuantity = 45.0 as PercentQuantity;

            attribute observedIcoActive : Boolean;
            attribute observedThrottlePowerEnabled : Boolean;

            // Physical Lifelines (Throttle HW -> L2 Monitor -> L2 Reaction -> Power Stage)
            part throttleHw :> technicalEgasPlatform.throttleHw {
                event occurrence t0_faultOnset;
            }

            action l2Monitor :> l2MonitorTask {
                event occurrence recvTpsFeedback;
                then event occurrence startFdtiCheck;
                then event occurrence t1_faultConfirmed;
                then event occurrence sendIcoReq;
            }

            action l2Reaction :> l2ReactionOutputTask {
                event occurrence recvIcoReq;
                then event occurrence assertIcoOut;
            }

            part powerStage :> technicalEgasPlatform.powerStage {
                event occurrence recvL2IcoLine;
                then event occurrence cutFuelAndThrottlePower;
                then event occurrence t2_fuelCutOffReached;
            }

            // FDTI Phase (Throttle Stuck 45% vs 20% -> TPS/Actuator Fault Confirmed)
            message faultOnsetThrottleStuck of ThrottlePositionFeedback
                from throttleHw.t0_faultOnset to l2Monitor.recvTpsFeedback {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            message confirmActuatorStuckFault
                from l2Monitor.startFdtiCheck to l2Monitor.t1_faultConfirmed {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            // FRTI Phase (Irreversible L2 ICO via l2IcoLine -> FuelCutOff Reached)
            message requestIrreversibleIco of InjectionCutOffRequest
                from l2Monitor.sendIcoReq to l2Reaction.recvIcoReq {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            message assertL2IcoLine of InjectionCutOffRequest
                from l2Reaction.assertIcoOut to powerStage.recvL2IcoLine {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            message enterFuelCutOff
                from powerStage.cutFuelAndThrottlePower to powerStage.t2_fuelCutOffReached {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            // Timing Budget Constraints
            constraint fdtiBudget { measuredFdti <= p1Fdti }
            constraint frtiBudget { measuredFrti <= p1Frti }
            constraint fttiBudget { measuredFtti <= sg01Ftti }
        }

        // =========================================================================
        // SCN-SM04: External CAN Torque-Increase Request Fault -> TorqueLimited
        // =========================================================================
        action def <'SCN-SM04'> Sm04ExternalRequestFaultScenario :> SafetyMechanismScenario {
            doc
            /* PSM-04 (L2 CAN): FTTI = FDTI (<= p1Fdti 500 ms) + FRTI (<= p1Frti 300 ms) <= sg01Ftti (1000 ms) -> TorqueLimited.
             * Legend: [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Inhibit -> Safe State)  |  Total = FTTI
             */
            ref :>> deployedSm = psm04_ExternalAndInputProtection;
            ref :>> injectedFault = faultExternalCan;
            ref state :>> targetSafeState [1] : TorqueLimited;

            attribute injectedTorqueIncreaseDelta : TorqueQuantity = 40 [N * m];
            attribute injectedCanSilenceDuration : DurationQuantity = 120 [milli * s];

            attribute observedRequestInhibited : Boolean;

            // Physical Lifelines (MCU CAN Rx -> L2 Monitor -> L2 Reaction -> Power Stage)
            part mcu :> technicalEgasPlatform.mcu {
                event occurrence t0_faultOnsetCanRx;
            }

            action l2Monitor :> l2MonitorTask {
                event occurrence recvExternalCanReq;
                then event occurrence startFdtiCheck;
                then event occurrence t1_faultConfirmed;
                then event occurrence sendSafeStateReq;
            }

            action l2Reaction :> l2ReactionOutputTask {
                event occurrence recvSafeStateReq;
                then event occurrence sendTorqueLimitCmd;
            }

            part powerStage :> technicalEgasPlatform.powerStage {
                event occurrence recvTorqueLimitCmd;
                then event occurrence applyTorqueCap;
                then event occurrence t2_torqueLimitedReached;
            }

            // FDTI Phase (Corrupted/Silent CAN Torque Request -> Fault Confirmed)
            message faultOnsetCorruptedCanRequest of TorqueInterventionRequest
                from mcu.t0_faultOnsetCanRx to l2Monitor.recvExternalCanReq {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            message confirmCanTimeoutOrCrcFault
                from l2Monitor.startFdtiCheck to l2Monitor.t1_faultConfirmed {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            // FRTI Phase (Inhibit Request & Apply Torque Limit -> TorqueLimited Reached)
            message inhibitRequestAndEscalate of SafeStateRequest
                from l2Monitor.sendSafeStateReq to l2Reaction.recvSafeStateReq {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            message applyLimpHomeTorqueLimit of ThrottleControlCommand
                from l2Reaction.sendTorqueLimitCmd to powerStage.recvTorqueLimitCmd {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            message enterTorqueLimited
                from powerStage.applyTorqueCap to powerStage.t2_torqueLimitedReached {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            // Timing Budget Constraints
            constraint fdtiBudget { measuredFdti <= p1Fdti }
            constraint frtiBudget { measuredFrti <= p1Frti }
            constraint fttiBudget { measuredFtti <= sg01Ftti }
        }

        // =========================================================================
        // SCN-SM05: L3 Independent Controller Monitoring -> Hardwired FullCutOff
        // =========================================================================
        action def <'SCN-SM05'> Sm05L3ShutOffScenario :> SafetyMechanismScenario {
            doc
            /* PSM-05 (L3 HW): FTTI = FDTI (<= l3Fdti 240 ms) + FRTI (<= l3Frti 300 ms) <= sg01Ftti (1000 ms) -> FullCutOff.
             * Legend: [Blue] Nominal Q&A  |  [Orange] FDTI (Fault -> Confirmed)  |  [Green] FRTI (Hardwired Shut-Off)  |  Total = FTTI
             */
            ref :>> deployedSm = psm05_L3ControllerMonitoringShutOff;
            ref :>> injectedFault = faultControllerIntegrity;
            ref state :>> targetSafeState [1] : FullCutOff;

            attribute injectedWrongAnswerBurst : Integer = 3;

            attribute observedShutOffLatched : Boolean;
            attribute observedPowerStageDisabled : Boolean;

            // Physical Lifelines (MCU -> Independent L3 ASIC -> Power Stage)
            part mcu :> technicalEgasPlatform.mcu {
                event occurrence recvQnaQuestion;
                then event occurrence t0_faultOnsetSendWrongAns;
            }

            part l3Asic :> technicalEgasPlatform.l3Asic {
                event occurrence sendQnaQuestion;
                then event occurrence recvWrongQnaAnswer;
                then event occurrence startFdtiCount;
                then event occurrence t1_faultConfirmed;
                then event occurrence assertL3ShutOffLine;
            }

            part powerStage :> technicalEgasPlatform.powerStage {
                event occurrence recvL3ShutOffLine;
                then event occurrence cutPowerStage;
                then event occurrence t2_fullCutOffLatched;
            }

            // Pre-fault Cyclic SPI Q&A Challenge (default blue)
            message spiQnaChallenge of QnaQuestion
                from l3Asic.sendQnaQuestion to mcu.recvQnaQuestion;

            // FDTI Phase (Fault Onset -> Fault Confirmed, <= l3Fdti)
            message faultOnsetInvalidQnaAnswer of QnaAnswer
                from mcu.t0_faultOnsetSendWrongAns to l3Asic.recvWrongQnaAnswer {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            message countWrongQnaAnswers from l3Asic.startFdtiCount to l3Asic.t1_faultConfirmed {
                @TimingPhase { phase = TimingPhaseKind::fdti; }
            }

            // FRTI Phase (Fault Confirmed -> Safe State Reached, <= l3Frti; Total = FTTI <= sg01Ftti)
            message assertHardwiredShutOff of ShutOffRequest
                from l3Asic.assertL3ShutOffLine to powerStage.recvL3ShutOffLine {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            message latchFullCutOff
                from powerStage.cutPowerStage to powerStage.t2_fullCutOffLatched {
                @TimingPhase { phase = TimingPhaseKind::frti; }
            }

            // Timing Budget Constraints (Bound to SafetyMechanismScenario & SafetyTargets)
            constraint fdtiBudget { measuredFdti <= l3Fdti }
            constraint frtiBudget { measuredFrti <= l3Frti }
            constraint fttiBudget { measuredFtti <= sg01Ftti }
        }

        // =========================================================================
        // SCN-NOM01: Fault-Free Nominal Driving Cycle (Zero False-Positive Baseline)
        // =========================================================================
        action def <'SCN-NOM01'> NominalDrivingScenario {
            doc
            /* Multi-phase fault-free nominal driving stimulus and observation contract verifying
             * pedal step tracking, overshoot, external torque reduction/release, brake override,
             * and zero spurious safety reactions (`VER-NOM01`).
             */
            in ref calibration : EgasCalibrationProfile [1];
            in ref plantContract : SimPlantParameterContract [1];

            in attribute tPedalStep : DurationQuantity = 0.5 [s];
            in attribute pedalStepTarget : PercentQuantity = 50.0 as PercentQuantity;
            in attribute tExtReductionStart : DurationQuantity = 1.2 [s];
            in attribute extReductionDelta : TorqueQuantity = -30 [N * m];
            in attribute tExtReductionRelease : DurationQuantity = 1.7 [s];
            in attribute tBrakeOverrideStart : DurationQuantity = 2.1 [s];
            in attribute tBrakeOverrideRelease : DurationQuantity = 2.6 [s];
            in attribute simStopTime : DurationQuantity = plantContract.simStopTime;

            out attribute measuredTrackingError : PercentQuantity;
            out attribute measuredOvershoot : PercentQuantity;
            out attribute measuredPedalLatency : DurationQuantity;
            out attribute measuredInterventionLatency : DurationQuantity;
            out attribute brakePriorityHeld : Boolean;
            out attribute driverDemandRestored : Boolean;
            out attribute falsePositiveFaultTriggered : Boolean;
            out attribute spuriousSafeStateEntered : Boolean;
        }
    } // package EgasArch_Tv_Scenarios
    package EgasArch_Val_Validation {
        doc
        /* Reusable ISO 26262-4 Clause 8 / SPES 2020 Validation templates (`verification def`)
         * validating `SG-01` and `Shr-01`..`05` independently of concrete design revisions.
         * Each runtime validation template accepts `designRev : EgasDesignRevision` and evaluates
         * simulation-observed outputs against fixed catalog criteria. Concrete execution cases
         * for `SampleRevA` (and future `RevB`/`RevC`) are instantiated in `EgasArch_RevA_Campaign`.
         */
        private import VerificationCases::*;
        private import ScalarValues::*;
        private import SI::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Faults::*;
        private import EgasArch_Common_Catalog::SafetyTargets::*;
        private import EgasArch_Common_Catalog::RequirementTargets::*;
        private import EgasArch_Ctx_Context::*;
        private import EgasArch_Safety_Goal::*;
        private import EgasArch_Shr_Requirement::*;
        private import EgasArch_Design_Revision::EgasDesignRevision;

        @AbstractionScope {
            fidelity = FidelityLevel::executableBehavioral;
            excludedDomains = ExclusionDomainKind::continuousPlantPhysics;
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::safetyCritical;
            requiresExternalValidation = true;
        }

        // =========================================================================
        // 1. Safety Goal Validation Template (Parameterized for 6-Fault Iteration Matrix)
        // =========================================================================
        verification def <'VAL-SG01-DEF'> UnintendedAccelerationGoalValidation {
            doc
            /* Reusable vehicle/HILS safety-goal validation template (`VAL-SG01-DEF`) instantiated
             * once per root fault (`FLT-01`..`06`) with its expected safe state (`TorqueLimited`,
             * `FuelCutOff`, or `FullCutOff`). Evaluates sustained unintended acceleration
             * quantitatively against fixed `SafetyTargets` thresholds.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify sg01;
            }

            in ref designRev : EgasDesignRevision [1];
            in ref injectedFault : SafetyFault [1];
            ref state expectedSafeState : SafeState [1];
            in attribute tFaultInject : DurationQuantity = 1.0 [s];

            action runVehicleFaultIteration {
                doc
                /* Execute vehicle/MIL fault injection for `injectedFault` at `tFaultInject`
                 * and log FTTI, safe-state entry, optical warning, and peak excess torque.
                 */
                @VerificationMethod {
                    kind = (VerificationMethodKind::test, VerificationMethodKind::analyze,);
                }
                out measuredFtti : DurationQuantity;
                out safeStateEntered : Boolean;
                out opticalWarningIssued : Boolean;
                out peakExcessTorque : TorqueQuantity;
                out excessTorqueDuration : DurationQuantity;
            }

            attribute noSustainedUnintendedAccel : Boolean =
                runVehicleFaultIteration.peakExcessTorque <= unintendedAccelTorqueThreshold or
                runVehicleFaultIteration.excessTorqueDuration <= unintendedAccelDurationThreshold;

            return verdict : VerdictKind = PassIf(
                noSustainedUnintendedAccel and
                runVehicleFaultIteration.safeStateEntered and
                runVehicleFaultIteration.opticalWarningIssued and
                runVehicleFaultIteration.measuredFtti <= sg01Ftti
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e83", "EGAS-e87",);
            }
        }

        // =========================================================================
        // 2. Nominal & Process Stakeholder Requirement Validation Templates (Shr-01 ~ Shr-05)
        // =========================================================================
        verification def <'VAL-SHR01-DEF'> SteadyStatePrecisionValidation {
            doc
            /* Reusable dynamometer demonstration template (`VAL-SHR01-DEF`) validating steady-state
             * torque tracking error (`<= steadyStateTrackingLimit`) and transient overshoot
             * (`<= maxOvershootLimit`).
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify SteadyStatePrecisionRequirement;
            }

            in ref designRev : EgasDesignRevision [1];
            in attribute pedalStepTarget : PercentQuantity = 50.0 as PercentQuantity;
            in attribute steadyStateWindowStart : DurationQuantity = 1.5 [s];

            action runDynamometerStep {
                @VerificationMethod {
                    kind = VerificationMethodKind::demo;
                }
                out measuredTrackingError : PercentQuantity;
                out measuredOvershoot : PercentQuantity;
            }

            return verdict : VerdictKind = PassIf(
                runDynamometerStep.measuredTrackingError <= steadyStateTrackingLimit and
                runDynamometerStep.measuredOvershoot <= maxOvershootLimit
            );

            @SourceRef { document = "Legacy DemonstrateSteadyStatePrecision"; }
        }

        verification def <'VAL-SHR02-DEF'> TorqueInterventionValidation {
            doc
            /* Reusable vehicle/MIL test template (`VAL-SHR02-DEF`) injecting and releasing a valid
             * external ECU torque-reduction request and verifying latency `<= interventionResponseBudget`
             * plus clean restoration of driver demand.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify TorqueInterventionRequirement;
            }

            in ref designRev : EgasDesignRevision [1];
            in attribute reductionTorqueDelta : TorqueQuantity = -40 [N * m];
            in attribute tRequestStart : DurationQuantity = 1.0 [s];
            in attribute tRequestRelease : DurationQuantity = 1.6 [s];

            action runInterventionCycle {
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
                out commandsReduced : Boolean;
                out measuredResponseTime : DurationQuantity;
                out driverDemandRestored : Boolean;
            }

            return verdict : VerdictKind = PassIf(
                runInterventionCycle.commandsReduced and
                runInterventionCycle.measuredResponseTime <= interventionResponseBudget and
                runInterventionCycle.driverDemandRestored
            );

            @SourceRef {
                document = "Legacy TestInterventionViaAirflow, TestInterventionViaFuelIgnition";
            }
        }

        verification def <'VAL-SHR03-DEF'> PedalResponseValidation {
            doc
            /* Reusable vehicle/MIL test template (`VAL-SHR03-DEF`) applying step pedal input and
             * verifying air/fuel command latency `<= pedalResponseBudget` while preserving safety priority.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify PedalResponseRequirement;
            }

            in ref designRev : EgasDesignRevision [1];
            in attribute pedalStepInput : PercentQuantity = 60.0 as PercentQuantity;
            in attribute tStepApply : DurationQuantity = 0.5 [s];

            action runPedalStepTest {
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
                out measuredResponseTime : DurationQuantity;
                out safetyPriorityPreserved : Boolean;
            }

            return verdict : VerdictKind = PassIf(
                runPedalStepTest.measuredResponseTime <= pedalResponseBudget and
                runPedalStepTest.safetyPriorityPreserved
            );

            @SourceRef { document = "Legacy TestDriverPedalResponsiveness"; }
        }

        verification def <'VAL-SHR04-DEF'> FunctionalSafetyComplianceValidation {
            doc
            /* Process inspection/audit template (`VAL-SHR04-DEF`) checking ISO 26262 ASIL B work
             * products (`Shr-04`, `EGAS-e90`). Explicitly excluded from `SimulinkTest` binding.
             */
            @ToolingBinding {
                targets = ToolTargetKind::SysIDE;
                role = ToolArtifactRole::auditView;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify FunctionalSafetyComplianceRequirement;
            }

            action auditWorkProducts {
                @VerificationMethod {
                    kind = VerificationMethodKind::inspect;
                }
                out allWorkProductsPresent : Boolean;
                out allWorkProductsReviewed : Boolean;
            }

            return verdict : VerdictKind = PassIf(
                auditWorkProducts.allWorkProductsPresent and
                auditWorkProducts.allWorkProductsReviewed
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = "EGAS-e90";
            }
        }

        verification def <'VAL-SHR05-DEF'> BrakeOverrideValidation {
            doc
            /* Reusable vehicle/MIL test template (`VAL-SHR05-DEF`) verifying order-independent
             * brake priority while moving (`testVehicleSpeed`), torque limiting `<= brakeOverrideTorqueLimit`,
             * response latency `<= interventionResponseBudget`, and recovery (`Shr-05`, EGAS 10.1.2.4).
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify BrakeOverrideRequirement;
            }

            in ref designRev : EgasDesignRevision [1];
            in attribute testVehicleSpeed : SpeedQuantity =
                designRev.plantContract.nominalTestVehicleSpeed;
            in attribute pedalDemand : PercentQuantity = 50.0 as PercentQuantity;

            action runBothOrderOverrideSequence {
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
                out brakePriorityPedalThenBrake : Boolean;
                out brakePriorityBrakeThenPedal : Boolean;
                out observedLimitedTorque : TorqueQuantity;
                out measuredResponseTime : DurationQuantity;
                out driverDemandRestored : Boolean;
            }

            return verdict : VerdictKind = PassIf(
                runBothOrderOverrideSequence.brakePriorityPedalThenBrake and
                runBothOrderOverrideSequence.brakePriorityBrakeThenPedal and
                runBothOrderOverrideSequence.observedLimitedTorque <= brakeOverrideTorqueLimit and
                runBothOrderOverrideSequence.measuredResponseTime <= interventionResponseBudget and
                runBothOrderOverrideSequence.driverDemandRestored
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247",);
            }
        }
    } // package EgasArch_Val_Validation
    package EgasArch_Ver_Verification {
        doc
        /* Reusable ISO 26262-4/6 & SPES 2020 Verification templates (`verification def`) across 3 layers:
         * - Layer A (`VER-SM01-DEF`..`VER-SM05-DEF`): Dynamic fault-injection tests bound 1:1 to `SCN-SM01`..`05` (Simulink Test).
         * - Layer B (`VER-ARCH01-DEF`, `VER-ARCH02-DEF`): Static formal reasoning templates verifying revision timing/schedulability budgets and CCF/FFI/fault-coverage invariants (SysML v2 Reasoner / System Composer Analysis).
         * - Layer C (`VER-NOM01-DEF`): Dynamic fault-free nominal driving baseline regression test.
         * Parameterized on `designRev : EgasDesignRevision` for zero-edit reuse across `SampleRevA`, `SampleRevB`, and `SampleRevC`.
         */
        private import VerificationCases::*;
        private import ScalarValues::*;
        private import SequenceFunctions::size;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Faults::*;
        private import EgasArch_Common_Catalog::EgasStandard::qnaCycleMax;
        private import EgasArch_Common_Catalog::EgasStandard::qnaQuestionCountMin;
        private import EgasArch_Common_Catalog::RequirementTargets::*;
        private import EgasArch_Common_Catalog::SafetyTargets::*;
        private import EgasArch_Ctx_Context::*;
        private import EgasArch_Shr_Fsr::*;
        private import EgasArch_Sysr_Requirement::*;
        private import EgasArch_Sysr_L2Monitor::*;
        private import EgasArch_Lwb_Logical::indepL2FromL1;
        private import EgasArch_Lwb_Logical::indepL3FromL1L2;
        private import EgasArch_Tv_Hardware::*;
        private import EgasArch_Tv_Deployment::*;
        private import EgasArch_Tv_Scenarios::*;
        private import EgasArch_Design_Revision::EgasDesignRevision;

        @AbstractionScope {
            fidelity = FidelityLevel::quantitativeAnalytical;
            excludedDomains = (
                ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ModelingAssumption {
            impact = AssumptionImpactKind::timingBudget;
            requiresExternalValidation = true;
        }

        // =========================================================================
        // Layer A: Dynamic Safety Mechanism Verification Templates (Simulink Test)
        // =========================================================================
        verification def <'VER-SM01-DEF'> Sm01PedalFaultVerification {
            doc
            /* Reusable MIL/SIL fault-injection verification template (`VER-SM01-DEF`) executing
             * `Sm01PedalFaultScenario` (`SCN-SM01`) and checking confirmation, `TorqueLimited` entry,
             * `observedDeliveredTorque <= limpHomeTorqueLimit`, and FDTI/FRTI/FTTI budgets.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify fsr01_PedalSensorPlausibility;
                verify sysrPedalRedundantSignals;
                verify sysrPedalSensorFaultDetection;
                verify sysrLimpHomeTorqueLimit;
            }

            in ref designRev : EgasDesignRevision [1];
            ref deployedSm : PhysicalSafetyMechanismDeployment [1] =
                psm01_PedalPlausibilityLimpHome;
            ref targetFault : SafetyFault [1] = faultPvsDeviation;
            ref state expectedSafeState : TorqueLimited [1];

            action runScenario : Sm01PedalFaultScenario {
                in :>> calibration = designRev.calibration;
                in :>> plantContract = designRev.plantContract;
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
            }

            return verdict : VerdictKind = PassIf(
                runScenario.faultConfirmed and
                runScenario.safeStateEntered and
                runScenario.observedDeliveredTorque <= limpHomeTorqueLimit and
                runScenario.measuredFdti <= p1Fdti and
                runScenario.measuredFrti <= p1Frti and
                runScenario.measuredFtti <= sg01Ftti and
                runScenario.measuredFttiPhysical <= sg01Ftti
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e75", "EGAS-e95", "EGAS-e105", "EGAS-e168",);
            }
        }

        verification def <'VER-SM02-DEF'> Sm02TorqueExcessVerification {
            doc
            /* Reusable MIL/SIL fault-injection verification template (`VER-SM02-DEF`) executing
             * `Sm02TorqueExcessScenario` (`SCN-SM02`) and verifying L2 torque-excess confirmation,
             * `TorqueLimited` entry, optical dashboard warning, and Path P1/SG-01 timing compliance.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject ecu :> egasContext.egas.ecu;
            objective {
                verify fsr06_TorqueExcessSafeState;
                verify sysrTorqueComparison;
                verify sysrExcessConfirmation;
                verify sysrSafeStateEnforcement;
                verify sudTorqueComparison;
                verify sudExcessConfirmation;
                verify sudSafeStateEnforcement;
            }

            in ref designRev : EgasDesignRevision [1];
            ref deployedSm : PhysicalSafetyMechanismDeployment [1] =
                psm02_TorqueMonitoringSafeState;
            ref targetFault : SafetyFault [1] = faultTorqueExcess;
            ref state expectedSafeState : TorqueLimited [1];

            action runScenario : Sm02TorqueExcessScenario {
                in :>> calibration = designRev.calibration;
                in :>> plantContract = designRev.plantContract;
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
            }

            return verdict : VerdictKind = PassIf(
                runScenario.faultConfirmed and
                runScenario.safeStateEntered and
                runScenario.opticalWarningObserved and
                runScenario.measuredFdti <= p1Fdti and
                runScenario.measuredFrti <= p1Frti and
                runScenario.measuredFtti <= sg01Ftti and
                runScenario.measuredFttiPhysical <= sg01Ftti
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e52", "EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441",
                );
            }
        }

        verification def <'VER-SM03A-DEF'> Sm03aTpsDriftVerification {
            doc
            /* Reusable MIL/SIL fault-injection verification template (`VER-SM03A-DEF`) executing
             * `Sm03aTpsDriftFaultScenario` (`SCN-SM03a`, `FLT-03`) and verifying TPS1/TPS2
             * plausibility detection, irreversible ICO (`FuelCutOff`), and timing budgets.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify fsr02_ThrottleSensorPlausibility;
                verify sysrThrottleRedundantSignals;
                verify sysrThrottleSensorFaultDetection;
                verify sudThrottleSensorFaultDetection;
            }

            in ref designRev : EgasDesignRevision [1];
            ref deployedSm : PhysicalSafetyMechanismDeployment [1] =
                psm03_ThrottleActuatorIcoEscalation;
            ref targetFault : SafetyFault [1] = faultTpsPlausibility;
            ref state expectedSafeState : FuelCutOff [1];

            action runScenario : Sm03aTpsDriftFaultScenario {
                in :>> calibration = designRev.calibration;
                in :>> plantContract = designRev.plantContract;
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
            }

            return verdict : VerdictKind = PassIf(
                runScenario.faultConfirmed and
                runScenario.safeStateEntered and
                runScenario.observedIcoActive and
                not runScenario.observedThrottlePowerEnabled and
                runScenario.measuredFdti <= p1Fdti and
                runScenario.measuredFrti <= p1Frti and
                runScenario.measuredFtti <= sg01Ftti and
                runScenario.measuredFttiPhysical <= sg01Ftti
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e112", "EGAS-e468",);
            }
        }

        verification def <'VER-SM03-DEF'> Sm03ThrottleActuatorVerification {
            doc
            /* Reusable MIL/SIL fault-injection verification template (`VER-SM03-DEF`) executing
             * `Sm03ThrottleActuatorFaultScenario` (`SCN-SM03`, `FLT-04`) and verifying irreversible
             * ICO (`FuelCutOff`), de-energized throttle power stage, and timing budgets.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify fsr05_ActuatorErrorDetection;
                verify sysrActuatorErrorDetection;
                verify sysrSafeStateEscalation;
                verify sudActuatorErrorDetection;
            }

            in ref designRev : EgasDesignRevision [1];
            ref deployedSm : PhysicalSafetyMechanismDeployment [1] =
                psm03_ThrottleActuatorIcoEscalation;
            ref targetFault : SafetyFault [1] = faultThrottleActuatorStuck;
            ref state expectedSafeState : FuelCutOff [1];

            action runScenario : Sm03ThrottleActuatorFaultScenario {
                in :>> calibration = designRev.calibration;
                in :>> plantContract = designRev.plantContract;
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
            }

            return verdict : VerdictKind = PassIf(
                runScenario.faultConfirmed and
                runScenario.safeStateEntered and
                runScenario.observedIcoActive and
                not runScenario.observedThrottlePowerEnabled and
                runScenario.measuredFdti <= p1Fdti and
                runScenario.measuredFrti <= p1Frti and
                runScenario.measuredFtti <= sg01Ftti and
                runScenario.measuredFttiPhysical <= sg01Ftti
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e96", "EGAS-e106", "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489",
                );
            }
        }

        verification def <'VER-SM04-DEF'> Sm04ExternalRequestVerification {
            doc
            /* Reusable MIL/SIL fault-injection verification template (`VER-SM04-DEF`) executing
             * `Sm04ExternalRequestFaultScenario` (`SCN-SM04`) and verifying request inhibition,
             * `TorqueLimited` entry, and Path P1/SG-01 timing budgets.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject ecu :> egasContext.egas.ecu;
            objective {
                verify fsr03_SensorSystemFaultDetection;
                verify fsr04_ExternalTorqueRequestProtection;
                verify sysrExternalTorqueRequestProtection;
                verify sysrBrakeAndCruiseSensorFaultDetection;
                verify sudExternalTorqueRequestProtection;
            }

            in ref designRev : EgasDesignRevision [1];
            ref deployedSm : PhysicalSafetyMechanismDeployment [1] =
                psm04_ExternalAndInputProtection;
            ref targetFault : SafetyFault [1] = faultExternalCan;
            ref state expectedSafeState : TorqueLimited [1];

            action runScenario : Sm04ExternalRequestFaultScenario {
                in :>> calibration = designRev.calibration;
                in :>> plantContract = designRev.plantContract;
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
            }

            return verdict : VerdictKind = PassIf(
                runScenario.faultConfirmed and
                runScenario.safeStateEntered and
                runScenario.observedRequestInhibited and
                runScenario.measuredFdti <= p1Fdti and
                runScenario.measuredFrti <= p1Frti and
                runScenario.measuredFtti <= sg01Ftti and
                runScenario.measuredFttiPhysical <= sg01Ftti
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = (
                    "EGAS-e51", "EGAS-e107", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e508",
                );
            }
        }

        verification def <'VER-SM05-DEF'> Sm05L3ShutOffVerification {
            doc
            /* Reusable MIL/SIL fault-injection verification template (`VER-SM05-DEF`) executing
             * `Sm05L3ShutOffScenario` (`SCN-SM05`) and verifying independent latched `FullCutOff`,
             * power-stage disablement, and Path P3/SG-01 timing budgets.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject ecu :> egasContext.egas.ecu;
            objective {
                verify fsr07_FunctionControllerMonitoring;
                verify sysrControllerMonitoring;
                verify sysrIgnitionOffSafeEngineStop;
                verify sysrPowerAndProgrammingMonitoring;
            }

            in ref designRev : EgasDesignRevision [1];
            ref deployedSm : PhysicalSafetyMechanismDeployment [1] =
                psm05_L3ControllerMonitoringShutOff;
            ref targetFault : SafetyFault [1] = faultControllerIntegrity;
            ref state expectedSafeState : FullCutOff [1];

            action runScenario : Sm05L3ShutOffScenario {
                in :>> calibration = designRev.calibration;
                in :>> plantContract = designRev.plantContract;
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
            }

            return verdict : VerdictKind = PassIf(
                runScenario.faultConfirmed and
                runScenario.safeStateEntered and
                runScenario.observedShutOffLatched and
                runScenario.observedPowerStageDisabled and
                runScenario.measuredFdti <= l3Fdti and
                runScenario.measuredFrti <= l3Frti and
                runScenario.measuredFtti <= sg01Ftti and
                runScenario.measuredFttiPhysical <= sg01Ftti
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e111", "EGAS-e339", "EGAS-e340", "EGAS-e369", "EGAS-e497",);
            }
        }

        // =========================================================================
        // Layer B: Static Formal Analysis Templates (Reasoner / System Composer Analysis)
        // =========================================================================
        verification def <'VER-ARCH01-DEF'> TimingAndSchedulabilityAnalysis {
            doc
            /* Reusable static formal analysis template (`VER-ARCH01-DEF`) checking revision
             * calibration bounds, harmonic MCU task schedulability and strict priority ordering
             * (`L2R > L2M > L1`), L3 Q&A cycle/question-count compliance, and analytical worst-case
             * FDTI/FRTI across all 5 deployed safety mechanisms.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
                role = ToolArtifactRole::staticInvariant;
            }
            subject platform :> technicalEgasPlatform;
            objective {
                verify sysrSafeStateEnforcement;
                verify sysrControllerMonitoring;
                verify sudExcessConfirmation;
            }

            in ref designRev : EgasDesignRevision [1];

            action evaluateTimingInvariants {
                @VerificationMethod {
                    kind = VerificationMethodKind::analyze;
                }
                out calibrationWithinBudgets : Boolean =
                    p1Fdti + p1Frti <= sg01Ftti and
                    l3Fdti + l3Frti <= sg01Ftti and
                    designRev.calibration.derivedL3MaxWindow <= l3Fdti and
                    designRev.calibration.l3ConfiguredQuestionCount >= qnaQuestionCountMin and
                    designRev.calibration.sudConfirmationTime <= p1Fdti and
                    designRev.calibration.pvsConfirmationTime <= p1Fdti and
                    designRev.calibration.tpsConfirmationTime <= p1Fdti and
                    designRev.calibration.extRequestTimeout <= p1Fdti;

                out mcuSchedulable : Boolean =
                    designRev.l1ControlTask.wcet +
                    designRev.l2MonitorTask.wcet +
                    designRev.l2ReactionOutputTask.wcet <=
                    designRev.l1ControlTask.deadline and
                    designRev.l2ReactionOutputTask.priority > designRev.l2MonitorTask.priority and
                    designRev.l2MonitorTask.priority > designRev.l1ControlTask.priority;

                out l3CycleCompliant : Boolean = designRev.l3QnaTask.period <= qnaCycleMax;

                out allSmFdtiWithinBudget : Boolean =
                    designRev.platform.pvsAnalogBus.transportDelay +
                    designRev.l1ControlTask.period +
                    designRev.calibration.pvsConfirmationTime <=
                    p1Fdti and
                    designRev.platform.pvsAnalogBus.transportDelay +
                    designRev.l2MonitorTask.period +
                    designRev.calibration.sudConfirmationTime <=
                    p1Fdti and
                    designRev.platform.tpsAnalogBus.transportDelay +
                    designRev.l2MonitorTask.period +
                    designRev.calibration.tpsConfirmationTime <=
                    p1Fdti and
                    designRev.platform.vehicleCanBus.transportDelay +
                    designRev.l2MonitorTask.period +
                    designRev.calibration.extRequestTimeout <=
                    p1Fdti and
                    designRev.calibration.l3WrongAnswerThreshold * designRev.l3QnaTask.period +
                    designRev.platform.spiQnaBus.transportDelay <=
                    l3Fdti;

                out allSmFrtiWithinBudget : Boolean =
                    designRev.l2ReactionOutputTask.period +
                    designRev.platform.mcuToPowerStageCtrl.transportDelay +
                    designRev.platform.powerStage.shutOffSwitchingTime <=
                    p1Frti and
                    designRev.l2ReactionOutputTask.period +
                    designRev.platform.l2IcoLine.transportDelay +
                    designRev.platform.powerStage.shutOffSwitchingTime <=
                    p1Frti and
                    designRev.platform.l3ShutOffLine.transportDelay +
                    designRev.platform.powerStage.shutOffSwitchingTime <=
                    l3Frti;
            }

            return verdict : VerdictKind = PassIf(
                evaluateTimingInvariants.calibrationWithinBudgets and
                evaluateTimingInvariants.mcuSchedulable and
                evaluateTimingInvariants.l3CycleCompliant and
                evaluateTimingInvariants.allSmFdtiWithinBudget and
                evaluateTimingInvariants.allSmFrtiWithinBudget
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e87", "EGAS-e340", "EGAS-e369",);
            }
        }

        verification def <'VER-ARCH02-DEF'> IndependenceAndFaultCoverageAnalysis {
            doc
            /* Reusable static formal analysis template (`VER-ARCH02-DEF`) verifying physical
             * power/clock/node independence of `l3Asic`, MPU protection for shared MCU tasks,
             * unconditional hardware shut-off in `powerStage`, and complete 6-fault / 5-PSM coverage.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
                role = ToolArtifactRole::staticInvariant;
            }
            subject platform :> technicalEgasPlatform;
            objective {
                verify indepL2FromL1;
                verify indepL3FromL1L2;
            }

            in ref designRev : EgasDesignRevision [1];

            ref coveredFaults : SafetyFault [1..*] = (
                faultPvsDeviation, faultTorqueExcess, faultTpsPlausibility,
                faultThrottleActuatorStuck, faultExternalCan, faultControllerIntegrity,
            );
            ref deployedMechanisms : PhysicalSafetyMechanismDeployment [1..*] = (
                psm01_PedalPlausibilityLimpHome, psm02_TorqueMonitoringSafeState,
                psm03_ThrottleActuatorIcoEscalation, psm04_ExternalAndInputProtection,
                psm05_L3ControllerMonitoringShutOff,
            );

            action evaluateIndependenceInvariants {
                @VerificationMethod {
                    kind = VerificationMethodKind::analyze;
                }
                out l3PowerClockIndependent : Boolean =
                    designRev.platform.l3Asic.powerDomain != designRev.platform.mcu.powerDomain and
                    designRev.platform.l3Asic.clockDomain != designRev.platform.mcu.clockDomain;
                out l3NodeIndependent : Boolean =
                    designRev.l3QnaTask.scheduler.hostNode !=
                    designRev.l1ControlTask.scheduler.hostNode and
                    designRev.l3QnaTask.scheduler.hostNode !=
                    designRev.l2MonitorTask.scheduler.hostNode;
                out l1L2MpuProtected : Boolean =
                    designRev.l1ControlTask.scheduler.hostNode ==
                    designRev.l2MonitorTask.scheduler.hostNode implies
                    designRev.platform.mcu.hasMpuProtection;
                out independentHwShutOff : Boolean =
                    designRev.platform.powerStage.hasIndependentHardwareShutOff;
                out completeFaultMechanismCoverage : Boolean =
                    size(coveredFaults) == 6 and size(deployedMechanisms) == 5;
            }

            return verdict : VerdictKind = PassIf(
                evaluateIndependenceInvariants.l3PowerClockIndependent and
                evaluateIndependenceInvariants.l3NodeIndependent and
                evaluateIndependenceInvariants.l1L2MpuProtected and
                evaluateIndependenceInvariants.independentHwShutOff and
                evaluateIndependenceInvariants.completeFaultMechanismCoverage
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e101", "EGAS-e111", "EGAS-e127", "EGAS-e339", "EGAS-e343",);
            }
        }

        // =========================================================================
        // Layer C: Dynamic Nominal Driving Baseline Verification (Simulink Test)
        // =========================================================================
        verification def <'VER-NOM01-DEF'> NominalDrivingBaselineVerification {
            doc
            /* Reusable fault-free nominal driving baseline verification template (`VER-NOM01-DEF`)
             * executing `NominalDrivingScenario` (`SCN-NOM01`) and checking tracking error, overshoot,
             * pedal/intervention latencies, brake priority, recovery, and zero spurious fault trips.
             */
            @ToolingBinding {
                targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest,);
                role = ToolArtifactRole::faultInjectionScenario;
            }
            subject egasSystem :> egasContext.egas;
            objective {
                verify sysrBrakeOverrideTorque;
                verify sysrArbitrationPriority;
                verify sysrInterventionReduction;
                verify sysrInterventionRelease;
                verify sysrPedalOutputResponse;
                verify sysrSteadyStateTracking;
            }

            in ref designRev : EgasDesignRevision [1];
            ref state expectedOperatingState : DrivingState [1];

            action runNominal : NominalDrivingScenario {
                in :>> calibration = designRev.calibration;
                in :>> plantContract = designRev.plantContract;
                @VerificationMethod {
                    kind = VerificationMethodKind::test;
                }
            }

            return verdict : VerdictKind = PassIf(
                runNominal.measuredTrackingError <= steadyStateTrackingLimit and
                runNominal.measuredOvershoot <= maxOvershootLimit and
                runNominal.measuredPedalLatency <= pedalResponseBudget and
                runNominal.measuredInterventionLatency <= interventionResponseBudget and
                runNominal.brakePriorityHeld and
                runNominal.driverDemandRestored and
                not runNominal.falsePositiveFaultTriggered and
                not runNominal.spuriousSafeStateEntered
            );

            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199",);
            }
        }
    } // package EgasArch_Ver_Verification
    package EgasArch_Project_Objectives {
        doc
        /* ISO/IEC/IEEE 42010 Architecture Governance package defining the 5 strategic Project & Methodology Objectives (`OBJ-PRJ-01`–`05`) governing how the EGAS SysML v2 architecture model is structured, verified, simulated, and audited. Aligns top-level modeling and methodology intent (SPES 2020, ISO 26262 & EGAS v6.0, Domain-Separated Semantic Libraries, Simulink/Stateflow Integration, Reasoner Formal Audit) cleanly apart from the EGAS product's operational mission objectives in `01_Requirements`. */
        private import EgasArch_Common_Foundation::*;

        @AbstractionScope {
            fidelity = FidelityLevel::conceptual;
            excludedDomains = (
                ExclusionDomainKind::sotifIso21448, ExclusionDomainKind::cybersecurityIso21434,
            );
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
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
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
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::FormalReasoner,);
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

    package EgasArch_Views {
        doc
        /* Human-reviewable SysML v2 views (`VW-01` through `VW-11`) realizing 
         * `VP-01` (SPES Architecture & State Machines: `VW-01`–`05`, `VW-10a`/`10b`), 
         * `VP-02` (Safety Traceability, Fault Ontology & V&V Catalog: `VW-06a`–`06c`, `VW-07`, `VW-11`), and 
         * `VP-03` (3-Tier Safety Mechanisms & Deployment Matrices: `VW-08a`–`08c`, `VW-09a`–`09c`). 
         * Non-visual viewpoints (`VP-04`–`06`) are consumed directly by simulation exporters and formal reasoners without diagrams.
         */
        private import StandardViewDefinitions::*;
        private import EgasArch_Viewpoints::*;
        private import SysideViews::*;
        private import EgasArch_Common_Foundation::*;

        @AbstractionScope {
            fidelity = FidelityLevel::conceptual;
        }
        @ToolingBinding {
            targets = ToolTargetKind::SysIDE;
            role = ToolArtifactRole::auditView;
        }

        package DiagramViews {
            // =========================================================================
            // Views Satisfying VP-01: SPES 2020 4-Viewpoint Architecture Consistency
            // =========================================================================
            view <'VW-01'> egasContextBoundaryView : InterconnectionView {
                doc
                /* System context interconnection view showing the EGAS boundary, stakeholders, and external actor port connections (`EGAS Fig 1`). */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Ctx_Context::egasContext;
                expose EgasArch_Ctx_Context::egasContext::*;
            }

            view <'VW-02'> operationalScenarioView : GeneralView {
                doc
                /* Overview of all 6 black-box operational and safety use cases (`UC1`..`UC5`, `UC_Common`). */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Scn_Scenario::deliverDriverTorque;
                expose EgasArch_Scn_Scenario::overrideTorqueOnBrake;
                expose EgasArch_Scn_Scenario::handleExternalTorqueIntervention;
                expose EgasArch_Scn_Scenario::protectExternalTorqueRequest;
                expose EgasArch_Scn_Scenario::monitorAndProtectTorque;
                expose EgasArch_Scn_Scenario::transitionToSafeState;
                filter not (hastype SysML::FlowUsage);
            }

            // Individual Use Case Sequence Diagrams
            view <'VW-02a'> uc1SequenceView : SequenceView {
                doc
                /* Sequence view of `UC1` (`deliverDriverTorque`) boundary message exchanges. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Scn_Scenario::deliverDriverTorque;
                expose EgasArch_Scn_Scenario::deliverDriverTorque::*;
                filter not (hastype SysML::PortUsage);
            }

            view <'VW-02b'> uc2SequenceView : SequenceView {
                doc
                /* Sequence view of `UC2` (`overrideTorqueOnBrake`) boundary message exchanges. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Scn_Scenario::overrideTorqueOnBrake;
                expose EgasArch_Scn_Scenario::overrideTorqueOnBrake::*;
                filter not (hastype SysML::PortUsage);
            }

            view <'VW-02c'> uc3SequenceView : SequenceView {
                doc
                /* Sequence view of `UC3` (`handleExternalTorqueIntervention`) boundary exchanges. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Scn_Scenario::handleExternalTorqueIntervention;
                expose EgasArch_Scn_Scenario::handleExternalTorqueIntervention::*;
                filter not (hastype SysML::PortUsage);
            }

            view <'VW-02d'> uc4SequenceView : SequenceView {
                doc
                /* Sequence view of `UC4` (`protectExternalTorqueRequest`) fault detection and `UC_Common` call. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Scn_Scenario::protectExternalTorqueRequest;
                expose EgasArch_Scn_Scenario::protectExternalTorqueRequest::*;
                // expose EgasArch_Scn_Scenario::protectExternalTorqueRequest::enterSafeState::*;
                filter not (hastype SysML::PortUsage);
            }

            view <'VW-02e'> uc5SequenceView : SequenceView {
                doc
                /* Sequence view of `UC5` (`monitorAndProtectTorque`) fault onset, confirmation, and `UC_Common`. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Scn_Scenario::monitorAndProtectTorque;
                expose EgasArch_Scn_Scenario::monitorAndProtectTorque::*;
                filter not (hastype SysML::PortUsage);
            }

            view <'VW-02f'> ucCommonSequenceView : SequenceView {
                doc
                /* Sequence view of `UC_Common` (`transitionToSafeState`) FRTI safe-output broadcast. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Scn_Scenario::transitionToSafeState;
                expose EgasArch_Scn_Scenario::transitionToSafeState::*;
                filter not (hastype SysML::PortUsage);
            }
            view <'VW-03-1'> FbbDecompositionView : ActionFlowView {
                doc
                /* Functional Black-Box (`UF-01`..`15`) action-flow diagram with boundary bindings. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Fbb_Function::egasUf;
                expose EgasArch_Fbb_Function::egasUf::*;
                filter not (hastype SysML::ItemUsage);
            }

            view <'VW-03-2'> FwbDecompositionView : ActionFlowView {
                doc
                /* Functional White-Box (`FN-01`..`26`) recursive action-flow diagram. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Fwb_Function::egasUfWb::**;
                filter not (hastype SysML::ItemUsage);
            }

            // 1) Layer-0 System Level: Pedal <-> ECU <-> ThrottleValve + 8 system boundary ports
            view <'VW-04-1'> logicalSystemView : InterconnectionView {
                doc
                /* Layer-0 Logical System Architecture showing `AccelerationPedal <-> ECU <-> ThrottleValve` and all 8 external system boundary ports. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Lwb_Logical::logicalEgasWb;
                expose EgasArch_Lwb_Logical::logicalEgasWb::*;
                filter not (hastype SysML::ItemUsage);
            }

            // 2) Layer-0 ECU Internal: EGAS 3-Level Architecture (LC-01 ~ LC-06 + 15 internal channels)
            view <'VW-04-2'> logicalEcuInternalView : InterconnectionView {
                doc
                /* Layer-0 ECU internal interconnection view showing the EGAS 3-level monitoring architecture (`LC-01`..`LC-06`) and all 15 named internal logical channels (`EGAS Fig 3`). */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Lwb_Logical::logicalEgasWb::ecu;
                expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::*;
                filter not (hastype SysML::ItemUsage);
            }

            // 3) Layer-1 SUD-L2 Internal: 6 detailed L2 Monitor unit interconnections
            view <'VW-04-3'> l2MonitorSudView : InterconnectionView {
                doc
                /* Layer-1 `SUD-L2` interconnection view exposing the 6 internal `l2MonitorSud` monitoring units realizing `SUD-L2-01`..`06`. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Lwb_L2Monitor::l2MonitorSud;
                expose EgasArch_Lwb_L2Monitor::l2MonitorSud::*;
                filter not (hastype SysML::ItemUsage);
                filter not (hastype SysML::AttributeUsage);
            }

            view <'VW-05'> hardwareTopologyView : InterconnectionView {
                doc
                /* Physical hardware topology view exposing all 5 hardware nodes (`HW-PED`, `HW-MCU`, `HW-L3`, `HW-PWR`, `HW-THR`) and 10 typed physical buses in `technicalEgasPlatform`. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Tv_Hardware::technicalEgasPlatform;
                expose EgasArch_Tv_Hardware::technicalEgasPlatform::*;
                filter not (hastype SysML::ItemUsage);
                filter not (hastype SysML::AttributeUsage);
            }

            view <'VW-07'> faultPropagationOntologyView : GeneralView {
                doc
                /* ISO 26262-1 causal fault ontology view: `FLT-01..06 -> ERR-01..06 -> FAIL-01..03 -> SZ-01`. */
                satisfy vp02_functionalSafetyConcept;
                expose EgasArch_Common_Faults::*;
                expose EgasArch_Safety_Goal::*;
                filter (
                    not (@ EgasArch_Common_Foundation::hara) and
                    not (@ RequirementDerivation::derivation)
                );
            }

            view <'VW-09d1'> psm01FttiSequenceView : SequenceView {
                doc
                /* PSM-01 (L1) physical FTTI sequence (`SCN-SM01`): `HW-PED` -> `TASK-L1` (FDTI) -> `HW-PWR` (FRTI/FTTI -> `TorqueLimited`). */
                satisfy vp03_safetyMechanismChain;
                expose EgasArch_Tv_Scenarios::Sm01PedalFaultScenario::**;
                filter not (hastype SysML::ItemUsage);
                filter not (hastype SysML::AttributeUsage);
                filter not (hastype SysML::PortUsage);
                filter not (hastype SysML::OccurrenceUsage);
                filter not (hastype SysML::StateUsage);
            }

            view <'VW-09d2'> psm02FttiSequenceView : SequenceView {
                doc
                /* PSM-02 (L2) physical FTTI sequence (`SCN-SM02`): `TASK-L1` -> `TASK-L2M` (FDTI) -> `TASK-L2R` -> `HW-PWR` (FRTI/FTTI -> `TorqueLimited`). */
                satisfy vp03_safetyMechanismChain;
                expose EgasArch_Tv_Scenarios::Sm02TorqueExcessScenario::**;
                filter not (hastype SysML::ItemUsage);
                filter not (hastype SysML::AttributeUsage);
                filter not (hastype SysML::PortUsage);
                filter not (hastype SysML::OccurrenceUsage);
                filter not (hastype SysML::StateUsage);
            }

            view <'VW-09d3a'> psm03aFttiSequenceView : SequenceView {
                doc
                /* PSM-03a (L2 ICO, FLT-03 TPS Drift) physical FTTI sequence (`SCN-SM03a`): `HW-THR` -> `TASK-L2M` (FDTI) -> `TASK-L2R` -> `HW-PWR` via `l2IcoLine` (FRTI/FTTI -> `FuelCutOff`). */
                satisfy vp03_safetyMechanismChain;
                expose EgasArch_Tv_Scenarios::Sm03aTpsDriftFaultScenario::**;
                filter not (hastype SysML::ItemUsage);
                filter not (hastype SysML::AttributeUsage);
                filter not (hastype SysML::PortUsage);
                filter not (hastype SysML::OccurrenceUsage);
                filter not (hastype SysML::StateUsage);
            }

            view <'VW-09d3'> psm03FttiSequenceView : SequenceView {
                doc
                /* PSM-03 (L2 ICO) physical FTTI sequence (`SCN-SM03`): `HW-THR` -> `TASK-L2M` (FDTI) -> `TASK-L2R` -> `HW-PWR` via `l2IcoLine` (FRTI/FTTI -> `FuelCutOff`). */
                satisfy vp03_safetyMechanismChain;
                expose EgasArch_Tv_Scenarios::Sm03ThrottleActuatorFaultScenario::**;
                filter not (hastype SysML::ItemUsage);
                filter not (hastype SysML::AttributeUsage);
                filter not (hastype SysML::PortUsage);
                filter not (hastype SysML::OccurrenceUsage);
                filter not (hastype SysML::StateUsage);
            }

            view <'VW-09d4'> psm04FttiSequenceView : SequenceView {
                doc
                /* PSM-04 (L2 CAN) physical FTTI sequence (`SCN-SM04`): `HW-MCU` CAN Rx -> `TASK-L2M` (FDTI) -> `TASK-L2R` -> `HW-PWR` (FRTI/FTTI -> `TorqueLimited`). */
                satisfy vp03_safetyMechanismChain;
                expose EgasArch_Tv_Scenarios::Sm04ExternalRequestFaultScenario::**;
                filter not (hastype SysML::ItemUsage);
                filter not (hastype SysML::AttributeUsage);
                filter not (hastype SysML::PortUsage);
                filter not (hastype SysML::OccurrenceUsage);
                filter not (hastype SysML::StateUsage);
            }

            view <'VW-09d5'> psm05FttiSequenceView : SequenceView {
                doc
                /* PSM-05 (L3 HW) physical FTTI sequence (`SCN-SM05`): `HW-MCU` -> `HW-L3` (FDTI) -> `HW-PWR` via `l3ShutOffLine` (FRTI/FTTI -> `FullCutOff`). */
                satisfy vp03_safetyMechanismChain;
                expose EgasArch_Tv_Scenarios::Sm05L3ShutOffScenario::**;
                filter not (hastype SysML::ItemUsage);
                filter not (hastype SysML::AttributeUsage);
                filter not (hastype SysML::PortUsage);
                filter not (hastype SysML::OccurrenceUsage);
                filter not (hastype SysML::StateUsage);
            }

            view <'VW-10a'> systemBehaviorStateView : StateTransitionView {
                doc
                /* System-level black-box state machine (`EgasBehavior`) showing nominal propulsion modes and monotonic safe-state escalation. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Beh_Behavior::EgasBehavior::*;
                // expose EgasArch_Beh_Behavior::EgasBehavior::normalDriving::*;
                expose EgasArch_Beh_Behavior::EgasBehavior::safeState::*;
            }

            view <'VW-10b'> leafComponentStateView : StateTransitionView {
                doc
                /* All 7 leaf-component state machines (`SM-LC01`, `SM-LC04`, `SM-LC05`, `SM-LC06`, `SM-SUD02`, `SM-SUD04`, `SM-SUD05`) realizing L1/L2/L3 safety monitoring and reaction. */
                satisfy vp01_spesArchitecture;
                expose EgasArch_Lwb_Behavior::*;
                expose EgasArch_Lwb_Behavior::L2ReactionStateMachine::*;
                expose EgasArch_Lwb_Behavior::L2OutputStateMachine::*;
                expose EgasArch_Lwb_Behavior::L3MonitorStateMachine::*;
                expose EgasArch_Lwb_Behavior::ExcessJudgeStateMachine::*;
                expose EgasArch_Lwb_Behavior::PvsDiagnosticsStateMachine::*;
                expose EgasArch_Lwb_Behavior::ExternalRequestGuardStateMachine::*;
                expose EgasArch_Lwb_Behavior::ThrottleActuatorDiagStateMachine::*;
            }
        } // package DiagramViews

        package GridViews {
            view <'VW-06a'> fsrToTsrTraceMatrix : MVD::MatrixView {
                doc
                /* Safety requirement derivation matrix tracing `FSR-01..07 -> SYSR-01..21 -> SUD-L2-01..06` (excluding single `SG-01`). */
                satisfy vp02_functionalSafetyConcept;

                view :>> rowView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    expose EgasArch_Shr_Requirement::*;
                    expose EgasArch_Shr_Fsr::*;
                    filter @ SysML::RequirementUsage;
                }

                view :>> columnView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    attribute :>> verticalColumnNames = true;
                    expose EgasArch_Sysr_Requirement::*;
                    filter @ SysML::RequirementUsage;
                }

                view :>> cellView {
                    expose EgasArch_Sysr_Requirement::**;
                    expose EgasArch_Sysr_L2Monitor::**;
                    attribute :>> direction = Dir::row2col;
                }
            }

            view <'VW-06b'> sysrToSudL2TraceMatrix : MVD::MatrixView {
                doc
                /* Layer-0 to Layer-1 requirement derivation matrix tracing `SYSR-01..21` -> `SUD-L2-01..06`. */
                satisfy vp02_functionalSafetyConcept;

                view :>> rowView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    expose EgasArch_Sysr_Requirement::*;
                    filter @ SysML::RequirementUsage;
                }

                view :>> columnView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    attribute :>> verticalColumnNames = true;
                    expose EgasArch_Sysr_L2Monitor::*;
                    filter @ SysML::RequirementUsage;
                }

                view :>> cellView {
                    expose EgasArch_Sysr_L2Monitor::**;
                    attribute :>> direction = Dir::row2col;
                }
            }

            view <'VW-06c'> tsrToLogicalSatisfactionTable : TVD::TableView {
                doc
                /* Tabular view of functional-safety TSRs (`#tsr`: `SYSR-01..09, 16..21` and `SUD-L2-01..06`) with ASIL and target subject. */
                satisfy vp02_functionalSafetyConcept;
                attribute :>> includeReferenceElements = true;

                expose EgasArch_Sysr_Requirement::*;
                expose EgasArch_Sysr_L2Monitor::*;
                filter @ EgasArch_Common_Foundation::tsr;

                view TSR :> columnViews {
                    attribute :>> featureRepresentation :> ColRep::combinedName;
                }

                view ASIL :> columnViews {
                    :>> columnFeature = SV::NS::NamedUsage(
                        baseViewElement,
                        "asil",
                        SV::NS::NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }

                view TargetSubjectId :> columnViews {
                    :>> columnFeature = SV::NS::Subject(baseViewElement);
                    attribute :>> featureRepresentation :> ColRep::shortName;
                }

                view TargetSubject :> columnViews {
                    :>> columnFeature = SV::NS::Subject(baseViewElement);
                    attribute :>> featureRepresentation :> ColRep::name;
                }

                view Description :> columnViews {
                    attribute :>> featureRepresentation :> ColRep::documentation;
                }
                :>> TableViewDefinitions::TableView::columnOrder = (
                    TSR, ASIL, Description, TargetSubjectId, TargetSubject,
                );
            }

            // =========================================================================
            // Views Satisfying VP-03: Safety Mechanism Catalog & Logical -> Physical Deployment
            // =========================================================================
            view <'VW-08a'> safetyMechanismCatalogTable : TVD::TableView {
                doc
                /* End-to-end Safety Mechanism catalog (`LSM-01..05` and `PSM-01..05`). */
                satisfy vp03_safetyMechanismChain;
                attribute :>> includeReferenceElements = true;
                expose EgasArch_Lwb_Logical::*;
                expose EgasArch_Tv_Deployment::*;
                filter @ EgasArch_Common_Foundation::EgasItemSafetyMechanism;

                view Element :> columnViews {
                    attribute :>> featureRepresentation :> ColRep::name;
                }
                view 'Owning Package' :> columnViews {
                    :>> columnFeature = Owner(baseViewElement);
                    attribute :>> featureRepresentation :> ColRep::name;
                }
                view SmId :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(
                            baseViewElement,
                            "EgasItemSafetyMechanism",
                            NameType::name
                        ),
                        "smId",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view Level :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(
                            baseViewElement,
                            "EgasItemSafetyMechanism",
                            NameType::name
                        ),
                        "monitoringLevel",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view Kind :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(
                            baseViewElement,
                            "EgasItemSafetyMechanism",
                            NameType::name
                        ),
                        "kind",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view Category :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(
                            baseViewElement,
                            "EgasItemSafetyMechanism",
                            NameType::name
                        ),
                        "egasCategory",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
            }

            view <'VW-08b'> safetyMechanismElementTable : TVD::TableView {
                doc
                /* Technical Safety Mechanism Elements (`SME-HW`, `SME-PT`, `SME-CH`, `SME-TK`) realizing `PSM-01..05`. */
                satisfy vp03_safetyMechanismChain;
                attribute :>> includeReferenceElements = true;
                expose EgasArch_Tv_Hardware::**;
                expose EgasArch_Tv_Tasks::*;
                filter @ EgasArch_Common_Foundation::SafetyMechanismElement;

                view Element :> columnViews {
                    attribute :>> featureRepresentation :> ColRep::name;
                }
                view 'Owning Element' :> columnViews {
                    :>> columnFeature = Owner(baseViewElement);
                    attribute :>> featureRepresentation :> ColRep::name;
                }
                view SmeId :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyMechanismElement", NameType::name),
                        "smeId",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view ElementKind :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyMechanismElement", NameType::name),
                        "elementKind",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view Role :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyMechanismElement", NameType::name),
                        "role",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view Level :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyMechanismElement", NameType::name),
                        "monitoringLevel",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view ASIL :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyMechanismElement", NameType::name),
                        "asil",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view RealizedPsms :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyMechanismElement", NameType::name),
                        "realizedPsmIds",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
            }

            view <'VW-08c'> logicalSafetyRelevantTable : TVD::TableView {
                doc
                /* Safety-relevant Logical Components marked with `@SafetyRelevant`. */
                satisfy vp03_safetyMechanismChain;
                attribute :>> includeReferenceElements = true;
                expose EgasArch_Lwb_Logical::**;
                filter @ EgasArch_Common_Foundation::SafetyRelevant;

                view Element :> columnViews {
                    attribute :>> featureRepresentation :> ColRep::name;
                }
                view ASIL :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyRelevant", NameType::name),
                        "asil",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view Level :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyRelevant", NameType::name),
                        "monitoringLevel",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view RelatedLsms :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyRelevant", NameType::name),
                        "relatedLsmIds",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
                view Rationale :> columnViews {
                    :>> columnFeature = NamedUsage(
                        MetadataUsageTag(baseViewElement, "SafetyRelevant", NameType::name),
                        "rationale",
                        NameType::name
                    );
                    attribute :>> featureRepresentation :> ColRep::featureValue;
                }
            }

            // =========================================================================
            // VW-09a: Logical Components (LC-01..06, SUD-L2) -> RTOS Tasks (7 x 4)
            // =========================================================================
            view <'VW-09a'> logicalToTaskDeploymentMatrix : MVD::MatrixView {
                doc
                /* Allocation matrix tracing ECU Logical Components (`LC-01..06`, `SUD-L2`) to RTOS Tasks (`TASK-L1..L3`). */
                satisfy vp03_safetyMechanismChain;

                view :>> rowView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::*;
                    expose EgasArch_Lwb_L2Monitor::l2MonitorSud;
                    filter @ SysML::PartUsage;
                    filter @ SysML::PartUsage and not (@ SysML::ConnectionUsage);
                }

                view :>> columnView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    attribute :>> verticalColumnNames = true;
                    expose EgasArch_Tv_Tasks::*;
                    filter @ SysML::ActionUsage;
                }

                view :>> cellView {
                    expose EgasArch_Tv_Deployment::*;
                    filter @ SysML::AllocationUsage;
                    attribute :>> direction = Dir::row2col;
                }
            }

            // =========================================================================
            // VW-09b: RTOS Tasks & HW-Mapped Logical Parts -> Physical Hardware Nodes (7 x 5)
            // =========================================================================
            // =========================================================================
            // VW-09b: RTOS Tasks & HW-Mapped Logical Parts -> Physical Hardware Nodes (7 x 5)
            // =========================================================================
            view <'VW-09b'> taskAndLogicalToHardwareMatrix : MVD::MatrixView {
                doc
                /* Allocation matrix tracing RTOS Tasks and directly mapped Logical Parts (`LC-PED`, `LC-THR`, `LC-05`) to Physical Hardware (`HW-*`). */
                satisfy vp03_safetyMechanismChain;

                view :>> rowView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    expose EgasArch_Tv_Tasks::*;
                    expose EgasArch_Lwb_Logical::logicalEgasWb::accelerationPedal;
                    expose EgasArch_Lwb_Logical::logicalEgasWb::throttleValve;
                    expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::l2Output;
                    filter (
                        @ SysML::ActionUsage or
                        (@ SysML::PartUsage and
                            not (@ SysML::ConnectionUsage) and
                            not (@ EgasArch_Tv_Tasks::Scheduler))
                    );
                }

                view :>> columnView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    attribute :>> verticalColumnNames = true;
                    expose EgasArch_Tv_Hardware::technicalEgasPlatform::*;
                    filter @ SysML::PartUsage and not (@ SysML::ConnectionUsage);
                }

                view :>> cellView {
                    expose EgasArch_Tv_Deployment::*;
                    filter @ SysML::AllocationUsage;
                    attribute :>> direction = Dir::row2col;
                }
            }

            // =========================================================================
            // VW-09c: Logical Channels / Ports -> Physical Buses & Hardwired Lines
            // =========================================================================
            // =========================================================================
            // VW-09c: Logical Channels / Ports -> Physical Buses & Hardwired Lines
            // =========================================================================
            view <'VW-09c'> logicalToPhysicalBusMatrix : MVD::MatrixView {
                doc
                /* Allocation matrix tracing Logical Channels and Ports to Physical Buses and Hardwired Shut-Off Lines. */
                satisfy vp03_safetyMechanismChain;

                view :>> rowView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::l3QnaChannel;
                    expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::l3ShutOffChannel;
                    expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::reactIcoToOutChannel;
                    expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::tpsFeedbackTapChannel;
                    expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::torqueIntervention;
                }

                view :>> columnView {
                    attribute :>> includeReferenceElements = true;
                    attribute :>> representation = Rep::combinedName;
                    attribute :>> verticalColumnNames = true;
                    expose EgasArch_Tv_Hardware::technicalEgasPlatform::*;
                    filter @ SysML::ConnectionUsage;
                }

                view :>> cellView {
                    expose EgasArch_Tv_Deployment::*;
                    filter @ SysML::AllocationUsage;
                    attribute :>> direction = Dir::row2col;
                }
            }

            // =========================================================================
            // Views Satisfying VP-02: Safety Requirement Traceability (FSR -> TSR -> Logical)
            // =========================================================================

            view <'VW-11'> vModelVandVCatalogTable : TVD::TableView {
                doc
                /* ISO 26262 V-Model V&V catalog summarizing all 6 Validation templates (`VAL-*`, Clause 8) and 8 Verification templates (`VER-*`, Clause 7) with verified requirements and execution tool targets. */
                satisfy vp02_functionalSafetyConcept;
                attribute :>> includeReferenceElements = true;

                expose EgasArch_Val_Validation::*;
                expose EgasArch_Ver_Verification::*;
                filter @ SysML::VerificationCaseDefinition;

                view Case :> columnViews {
                    :>> columnFeature = baseViewElement;
                    :>> featureRepresentation = TVD::ColRep::combinedName;
                    attribute :>> TableViewDefinitions::TableView::columnViews::columnWidth = 187;
                }

                view 'V&V Layer' :> columnViews {
                    :>> columnFeature = SV::NS::Owner(baseViewElement);
                    :>> featureRepresentation = TVD::ColRep::name;
                }

                view 'Target Subject' :> columnViews {
                    :>> columnFeature = SV::NS::Subject(baseViewElement);
                    :>> featureRepresentation = TVD::ColRep::combinedName;
                }

                view 'Verified Requirements' :> columnViews {
                    :>> columnFeature = SV::NS::UsageList(
                        SV::NS::Objective(baseViewElement),
                        SV::NS::UsageKind::requirementUsage
                    );
                    :>> featureRepresentation = TVD::ColRep::combinedName;
                    attribute :>> TableViewDefinitions::TableView::columnViews::columnWidth = 673;
                }

                view 'Tool Targets' :> columnViews {
                    :>> columnFeature = SV::NS::NamedUsage(
                        SV::NS::MetadataUsageTag(
                            baseViewElement,
                            "ToolingBinding",
                            SV::NS::NameType::name
                        ),
                        "targets",
                        SV::NS::NameType::name
                    );
                    :>> featureRepresentation = TVD::ColRep::featureValue;
                }

                view Description :> columnViews {
                    :>> columnFeature = baseViewElement;
                    :>> featureRepresentation = TVD::ColRep::documentation;
                }
            }
        } // package GridViews
    } // package EgasArch_Views
    package EgasArch_Design_Revision {
        doc
        /* Thin revision contract binding the revision-independent Technical Viewpoint baseline
         * (`technicalEgasPlatform`, `ExecutionTask` usages) with revision-variable calibration
         * and Simulink plant stub parameters (`DesignParameterContracts`). Enables deriving
         * `SampleRevB`, `SampleRevC`, etc. via `:>` subsetting and `:>>` redefinition without
         * modifying `01_~04_` architecture viewpoints.
         */
        private import ScalarValues::String;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Catalog::DesignParameterContracts::*;
        private import EgasArch_Lwb_Logical::logicalEgasWb;
        private import EgasArch_Lwb_L2Monitor::l2MonitorSud;
        private import EgasArch_Tv_Hardware::*;
        private import EgasArch_Tv_Tasks::*;

        @AbstractionScope {
            fidelity = FidelityLevel::physicalHardware;
            excludedDomains = (
                ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,
                ToolTargetKind::SimulinkPlant, ToolTargetKind::FormalReasoner,
            );
            role = ToolArtifactRole::parameterCatalog;
        }

        part def EgasDesignRevision {
            doc
            /* Revision container bundling concrete calibration thresholds, Simulink plant stub
             * parameters, physical hardware platform delays/flags, and periodic execution task
             * timings for a specific design candidate (`SampleRev.A`, `SampleRev.B`, ...).
             */
            attribute revisionId : String;

            part calibration : EgasCalibrationProfile;
            part plantContract : SimPlantParameterContract;

            // Unified LV + SUD-L2 + TV subsetting (zero structural duplication)
            part logicalArch :> logicalEgasWb {
                part :>> ecu {
                    part :>> l1InputDiagnostics {
                        state :>> pvsDiagBehavior {
                            :>> pvsDeviationLimit = calibration.pvsDeviationLimit;
                            :>> pvsConfirmationTime = calibration.pvsConfirmationTime;
                        }
                    }
                    part :>> l3Monitor {
                        state :>> l3MonitorBehavior {
                            :>> wrongAnswerThreshold = calibration.l3WrongAnswerThreshold;
                            :>> qnaCycleTimeout = l3QnaTask.period;
                        }
                    }
                }
            }

            part l2MonitorArch :> l2MonitorSud {
                part :>> excessJudgeUnit {
                    state :>> excessJudgeBehavior {
                        :>> confirmationTime = calibration.sudConfirmationTime;
                    }
                }
                part :>> externalRequestGuardUnit {
                    state :>> extGuardBehavior {
                        :>> extRequestTimeout = calibration.extRequestTimeout;
                    }
                }
                part :>> throttleActuatorDiagUnit {
                    state :>> throttleDiagBehavior {
                        :>> tpsDeviationLimit = calibration.tpsDeviationLimit;
                        :>> throttleTrackingErrorLimit = calibration.throttleTrackingErrorLimit;
                        :>> tpsConfirmationTime = calibration.tpsConfirmationTime;
                    }
                }
            }

            part platform :> technicalEgasPlatform;

            action l1ControlTask :> EgasArch_Tv_Tasks::l1ControlTask;
            action l2MonitorTask :> EgasArch_Tv_Tasks::l2MonitorTask;
            action l2ReactionOutputTask :> EgasArch_Tv_Tasks::l2ReactionOutputTask;
            action l3QnaTask :> EgasArch_Tv_Tasks::l3QnaTask;
        }
    } // package EgasArch_Design_Revision
    package EgasArch_RevA_Campaign {
        doc
        /* Concrete V&V execution campaign binding `sampleRevA` into all reusable validation
         * (`EgasArch_Val_Validation`) and verification (`EgasArch_Ver_Verification`) templates.
         * To evaluate a future `SampleRev.B` or `SampleRev.C`, duplicate this campaign and
         * rebind `designRev = sampleRevB` without modifying any template in `05_1` or `05_2`.
         */
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Faults::*;
        private import EgasArch_Ctx_Context::TorqueLimited;
        private import EgasArch_Ctx_Context::FuelCutOff;
        private import EgasArch_Ctx_Context::FullCutOff;
        private import EgasArch_SampleRevA::sampleRevA;
        private import EgasArch_Val_Validation::*;
        private import EgasArch_Ver_Verification::*;

        @AbstractionScope {
            fidelity = FidelityLevel::executableBehavioral;
            excludedDomains = ExclusionDomainKind::continuousPlantPhysics;
        }
        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest, ToolTargetKind::FormalReasoner,
            );
            role = ToolArtifactRole::faultInjectionScenario;
        }

        // =========================================================================
        // Layer A: Dynamic Fault-Injection Verification (Simulink Test)
        // =========================================================================
        verification <'VER-SM01-RevA'> verSm01RevA : Sm01PedalFaultVerification {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
        }
        verification <'VER-SM02-RevA'> verSm02RevA : Sm02TorqueExcessVerification {
            subject :>> ecu;
            in :>> designRev = sampleRevA;
        }
        verification <'VER-SM03a-RevA'> verSm03aRevA : Sm03aTpsDriftVerification {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
        }
        verification <'VER-SM03-RevA'> verSm03RevA : Sm03ThrottleActuatorVerification {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
        }
        verification <'VER-SM04-RevA'> verSm04RevA : Sm04ExternalRequestVerification {
            subject :>> ecu;
            in :>> designRev = sampleRevA;
        }
        verification <'VER-SM05-RevA'> verSm05RevA : Sm05L3ShutOffVerification {
            subject :>> ecu;
            in :>> designRev = sampleRevA;
        }

        // =========================================================================
        // Layer B: Static Formal Reasoning (Reasoner / System Composer Analysis)
        // =========================================================================
        verification <'VER-ARCH01-RevA'> verArch01RevA : TimingAndSchedulabilityAnalysis {
            subject :>> platform;
            in :>> designRev = sampleRevA;
        }
        verification <'VER-ARCH02-RevA'> verArch02RevA : IndependenceAndFaultCoverageAnalysis {
            subject :>> platform;
            in :>> designRev = sampleRevA;
        }

        // =========================================================================
        // Layer C: Dynamic Nominal Driving Baseline (Simulink Test)
        // =========================================================================
        verification <'VER-NOM01-RevA'> verNom01RevA : NominalDrivingBaselineVerification {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
        }

        // =========================================================================
        // Validation: SG-01 6-Fault Iteration Matrix
        // =========================================================================
        verification <'VAL-SG01-F1-RevA'> valSg01Flt01RevA : UnintendedAccelerationGoalValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
            in :>> injectedFault = faultPvsDeviation;
            ref state :>> expectedSafeState [1] : TorqueLimited;
        }
        verification <'VAL-SG01-F2-RevA'> valSg01Flt02RevA : UnintendedAccelerationGoalValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
            in :>> injectedFault = faultTorqueExcess;
            ref state :>> expectedSafeState [1] : TorqueLimited;
        }
        verification <'VAL-SG01-F3-RevA'> valSg01Flt03RevA : UnintendedAccelerationGoalValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
            in :>> injectedFault = faultTpsPlausibility;
            ref state :>> expectedSafeState [1] : FuelCutOff;
        }
        verification <'VAL-SG01-F4-RevA'> valSg01Flt04RevA : UnintendedAccelerationGoalValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
            in :>> injectedFault = faultThrottleActuatorStuck;
            ref state :>> expectedSafeState [1] : FuelCutOff;
        }
        verification <'VAL-SG01-F5-RevA'> valSg01Flt05RevA : UnintendedAccelerationGoalValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
            in :>> injectedFault = faultExternalCan;
            ref state :>> expectedSafeState [1] : TorqueLimited;
        }
        verification <'VAL-SG01-F6-RevA'> valSg01Flt06RevA : UnintendedAccelerationGoalValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
            in :>> injectedFault = faultControllerIntegrity;
            ref state :>> expectedSafeState [1] : FullCutOff;
        }

        // =========================================================================
        // Validation: Stakeholder Requirements (Shr-01 ~ Shr-05)
        // =========================================================================
        verification <'VAL-SHR01-RevA'> valShr01RevA : SteadyStatePrecisionValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
        }
        verification <'VAL-SHR02-RevA'> valShr02RevA : TorqueInterventionValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
        }
        verification <'VAL-SHR03-RevA'> valShr03RevA : PedalResponseValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
        }
        verification <'VAL-SHR04-RevA'> valShr04RevA : FunctionalSafetyComplianceValidation {
            subject :>> egasSystem;
        }
        verification <'VAL-SHR05-RevA'> valShr05RevA : BrakeOverrideValidation {
            subject :>> egasSystem;
            in :>> designRev = sampleRevA;
        }
    } // package EgasArch_RevA_Campaign
    package EgasArch_SampleRevA {
        doc
        /* Concrete initial design realization (`SampleRev.A`) redefining all revision-variable
         * SM calibration thresholds, periodic task timings, physical bus/switching delays, and
         * Simulink plant stub parameters. Subsequent iterations (`SampleRevB`, `SampleRevC`)
         * derive directly from `sampleRevA` via `:>` overriding only parameters adjusted after
         * Reasoner or Simulink V&V failure.
         */
        private import ScalarValues::*;
        private import SI::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Design_Revision::*;

        @AbstractionScope {
            fidelity = FidelityLevel::physicalHardware;
            excludedDomains = (
                ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,
                ToolTargetKind::SimulinkPlant, ToolTargetKind::FormalReasoner,
            );
            role = ToolArtifactRole::parameterCatalog;
        }

        part <'REV-A'> sampleRevA : EgasDesignRevision {
            doc
            /* Baseline design instance (`SampleRev.A`) configured with EGAS v6.0 nominal timing
             * parameters (`10 ms` MCU harmonic tasks, `40 ms` L3 Q&A cycle, `100 ms` SUD debounce)
             * and lightweight Simulink plant stub parameters (`1 ms` fixed step, `3 s` stop time).
             */
            :>> revisionId = "SampleRev.A";

            part :>> calibration {
                :>> sudConfirmationTime = 100 [milli * s];
                :>> pvsDeviationLimit = 5.0 as PercentQuantity;
                :>> pvsConfirmationTime = 50 [milli * s];
                :>> tpsDeviationLimit = 5.0 as PercentQuantity;
                :>> throttleTrackingErrorLimit = 7.0 as PercentQuantity;
                :>> tpsConfirmationTime = 50 [milli * s];
                :>> extRequestTimeout = 100 [milli * s];
                :>> l3WrongAnswerThreshold = 3;
                :>> l3ConfiguredQuestionCount = 12;
            }

            part :>> plantContract {
                :>> maxEngineTorque = 250 [N * m];
                :>> idleTorque = 15 [N * m];
                :>> defaultThrottleAngle = 8.0 as PercentQuantity;
                :>> tauThrottle = 30 [milli * s];
                :>> tauEngine = 80 [milli * s];
                // 16.7 m/s (~60 km/h) using strict base SI units (`m / s`)
                :>> nominalTestVehicleSpeed = 16.7 [m / s];
                :>> simStepSize = 1 [milli * s];
                :>> simStopTime = 3 [s];
            }

            part :>> platform {
                part :>> mcu {
                    :>> hasMpuProtection = true;
                }
                part :>> powerStage {
                    :>> shutOffSwitchingTime = 5 [milli * s];
                }
                connection :>> pvsAnalogBus { :>> transportDelay = 1 [milli * s]; }
                connection :>> tpsAnalogBus { :>> transportDelay = 1 [milli * s]; }
                connection :>> engineSensorBus { :>> transportDelay = 1 [milli * s]; }
                connection :>> vehicleCanBus {
                    :>> transportDelay = 2 [milli * s];
                    :>> frameCycleTime = 10 [milli * s];
                }
                connection :>> spiQnaBus { :>> transportDelay = 1 [milli * s]; }
                connection :>> mcuToPowerStageCtrl { :>> transportDelay = 1 [milli * s]; }
                connection :>> l2IcoLine { :>> transportDelay = 1 [milli * s]; }
                connection :>> l3ShutOffLine { :>> transportDelay = 1 [milli * s]; }
                connection :>> brakeSensorBus { :>> transportDelay = 1 [milli * s]; }
                connection :>> ignitionT15McuLine { :>> transportDelay = 1 [milli * s]; }
                connection :>> ignitionT15L3Line { :>> transportDelay = 1 [milli * s]; }
                connection :>> ignitionT15PwrLine { :>> transportDelay = 1 [milli * s]; }
                connection :>> dashboardWarningLine { :>> transportDelay = 1 [milli * s]; }
                connection :>> powerStageToThrottle { :>> transportDelay = 1 [milli * s]; }
                connection :>> fuelInjectorDrive { :>> transportDelay = 1 [milli * s]; }
            }

            action :>> l1ControlTask {
                :>> period = 10 [milli * s];
                :>> wcet = 2 [milli * s];
                :>> deadline = 10 [milli * s];
                :>> priority = 2;
            }
            action :>> l2MonitorTask {
                :>> period = 10 [milli * s];
                :>> wcet = 2 [milli * s];
                :>> deadline = 10 [milli * s];
                :>> priority = 3;
            }
            action :>> l2ReactionOutputTask {
                :>> period = 10 [milli * s];
                :>> wcet = 1 [milli * s];
                :>> deadline = 10 [milli * s];
                :>> priority = 4;
            }
            action :>> l3QnaTask {
                :>> period = 40 [milli * s];
                :>> wcet = 1 [milli * s];
                :>> deadline = 40 [milli * s];
                :>> priority = 1;
            }
        }

        /* Example revision derivation after Reasoner / Simulink V&V failure:
         * part <'REV-B'> sampleRevB :> sampleRevA {
         *     :>> revisionId = "SampleRev.B";
         *     part :>> calibration { :>> sudConfirmationTime = 80 [milli * s]; }
         *     action :>> l2MonitorTask { :>> period = 5 [milli * s]; }
         * }
         */
    } // package EgasArch_SampleRevA
    package EgasArch_RevA_MathWorksBinding {
        doc
        /* Executable MathWorks MCP binding layer for `SampleRev.A` (`07_Revisions`),
         * bridging the vendor-neutral EGAS v6.0 SysML v2 architecture (`01_`..`04_Techincal`,
         * `07_Revisions/02_EgasArch_SampleRevA.sysml`, `05_VandV`) to MathWorks System
         * Composer, Simulink, Stateflow, Simulink Fault Analyzer, and Simulink Test via
         * `MathWorksSemanticLibrary`. Preserves `OBJ-PRJ-03` by keeping all tool-specific
         * metadata isolated in this binding package.
         */
        private import ScalarValues::*;
        private import EgasArch_Common_Foundation::*;
        private import EgasArch_Common_Catalog::RequirementTargets::limpHomeTorqueLimit;
        private import EgasArch_Common_Catalog::SafetyTargets::*;
        private import EgasArch_SampleRevA::sampleRevA;
        private import EgasArch_RevA_Campaign::*;
        private import MathWorksSemanticLibrary::*;

        @AbstractionScope {
            fidelity = FidelityLevel::executableBehavioral;
            excludedDomains = (
                ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::softwareCodeLevel,
            );
        }
        @ToolingBinding {
            targets = (
                ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,
                ToolTargetKind::SimulinkPlant, ToolTargetKind::StateflowChart,
                ToolTargetKind::SimulinkTest, ToolTargetKind::RequirementsToolbox,
            );
            role = ToolArtifactRole::architectureStructure;
        }

        // =========================================================================
        // 1. SampleRev.A MathWorks Executable Architecture Binding
        // =========================================================================
        part <'REV-A-MW'> sampleRevA_MathWorks :> sampleRevA {
            doc
            /* MathWorks-bound specialization of `sampleRevA` carrying complete System Composer
             * model structure, Simulink fixed-step solver (`ode3`, 1 ms), Data Dictionary
             * parameter bindings (`EGAS_RevA_Dict.sldd`), 7 Stateflow Chart bindings, bus
             * transport delays, multi-rate transitions, and SW-to-HW allocation metadata.
             */

            @ScArchitectureModel {
                modelName = "EGAS_RevA_Arch";
                domain = ScArchitectureDomainKind::systemArchitecture;
                dataDictionary = "EGAS_RevA_Dict.sldd";
                profileName = "EGAS_Safety_Profile";
                rootComponent = "EGAS_RevA_System";
            }

            @SlReqSetBinding {
                reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                linkSetFileName = "EGAS_RevA_TraceLinks.slmx";
                reqSetName = "EGAS_v6_Safety_And_System_Reqs";
                sourceSysmlPackages = (
                    "EgasArch_Safety_Goal", "EgasArch_Shr_Requirement", "EgasArch_Shr_Fsr",
                    "EgasArch_Sysr_Requirement", "EgasArch_Sysr_L2Monitor",
                );
                syncDirection = SlReqSyncDirectionKind::sysmlToSlreqx;
                generateRtmReport = true;
            }

            @SlSolverConfig {
                solverType = SlSolverTypeKind::fixedStepContinuous;
                solverName = SlSolverNameKind::ode3;
                fundamentalSampleTimeSec = 0.001;
                stopTimeSec = 3.0;
                startTimeSec = 0.0;
                enableMultiTasking = true;
            }

            // System Composer Allocation Set (`EGAS_RevA_Alloc.mldatx`)
            @ScAllocationBinding {
                allocationSetName = "EGAS_RevA_Alloc.mldatx";
                allocationKind = ScAllocationKind::swToHw;
                sourceElement = "EGAS_ECU_SW/LC01_L1InputDiagnostics";
                targetElement = "EGAS_HW_Platform/HW_MCU";
            }
            @ScAllocationBinding {
                allocationSetName = "EGAS_RevA_Alloc.mldatx";
                allocationKind = ScAllocationKind::swToHw;
                sourceElement = "EGAS_ECU_SW/LC02_L1Control";
                targetElement = "EGAS_HW_Platform/HW_MCU";
            }
            @ScAllocationBinding {
                allocationSetName = "EGAS_RevA_Alloc.mldatx";
                allocationKind = ScAllocationKind::swToHw;
                sourceElement = "EGAS_ECU_SW/LC03_L2Monitor_SUD";
                targetElement = "EGAS_HW_Platform/HW_MCU";
            }
            @ScAllocationBinding {
                allocationSetName = "EGAS_RevA_Alloc.mldatx";
                allocationKind = ScAllocationKind::swToHw;
                sourceElement = "EGAS_ECU_SW/LC04_L2Reaction";
                targetElement = "EGAS_HW_Platform/HW_MCU";
            }
            @ScAllocationBinding {
                allocationSetName = "EGAS_RevA_Alloc.mldatx";
                allocationKind = ScAllocationKind::swToHw;
                sourceElement = "EGAS_ECU_SW/LC05_L2OutputStage";
                targetElement = "EGAS_HW_Platform/HW_PowerStage";
            }
            @ScAllocationBinding {
                allocationSetName = "EGAS_RevA_Alloc.mldatx";
                allocationKind = ScAllocationKind::swToHw;
                sourceElement = "EGAS_ECU_SW/LC06_L3Monitor";
                targetElement = "EGAS_HW_Platform/HW_L3_ASIC";
            }

            // ---------------------------------------------------------------------
            // 1.1 Simulink Data Dictionary Calibration Parameter Bindings
            // ---------------------------------------------------------------------
            part :>> calibration {
                attribute :>> sudConfirmationTime {
                    @SlParameterBinding {
                        paramName = "K_SUD_ConfirmTime_s";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "double";
                        unit = "s";
                        isTunable = true;
                    }
                }
                attribute :>> pvsDeviationLimit {
                    @SlParameterBinding {
                        paramName = "K_PVS_DevLimit_pct";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "double";
                        unit = "%";
                        isTunable = true;
                    }
                }
                attribute :>> pvsConfirmationTime {
                    @SlParameterBinding {
                        paramName = "K_PVS_ConfirmTime_s";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "double";
                        unit = "s";
                        isTunable = true;
                    }
                }
                attribute :>> tpsDeviationLimit {
                    @SlParameterBinding {
                        paramName = "K_TPS_DevLimit_pct";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "double";
                        unit = "%";
                        isTunable = true;
                    }
                }
                attribute :>> throttleTrackingErrorLimit {
                    @SlParameterBinding {
                        paramName = "K_THR_TrackErrLimit_pct";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "double";
                        unit = "%";
                        isTunable = true;
                    }
                }
                attribute :>> tpsConfirmationTime {
                    @SlParameterBinding {
                        paramName = "K_TPS_ConfirmTime_s";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "double";
                        unit = "s";
                        isTunable = true;
                    }
                }
                attribute :>> extRequestTimeout {
                    @SlParameterBinding {
                        paramName = "K_EXT_ReqTimeout_s";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "double";
                        unit = "s";
                        isTunable = true;
                    }
                }
                attribute :>> l3WrongAnswerThreshold {
                    @SlParameterBinding {
                        paramName = "K_L3_WrongAnsMax_cnt";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "int32";
                        isTunable = true;
                    }
                }
                attribute :>> l3ConfiguredQuestionCount {
                    @SlParameterBinding {
                        paramName = "K_L3_QuestionCount_cnt";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "int32";
                        isTunable = false;
                    }
                }
            }

            // ---------------------------------------------------------------------
            // 1.1b Fixed Normative Safety & Requirement Budget Bindings (.sldd)
            // ---------------------------------------------------------------------
            attribute boundLimpHomeTorqueLimit : TorqueQuantity = limpHomeTorqueLimit {
                @SlParameterBinding {
                    paramName = "K_LimpHomeTorqueLimit_Nm";
                    storageKind = SlParameterStorageKind::dataDictionaryEntry;
                    dataDictionary = "EGAS_RevA_Dict.sldd";
                    dataType = "double";
                    unit = "N*m";
                    isTunable = false;
                }
            }
            attribute boundSg01Ftti : DurationQuantity = sg01Ftti {
                @SlParameterBinding {
                    paramName = "sg01Ftti";
                    storageKind = SlParameterStorageKind::dataDictionaryEntry;
                    dataDictionary = "EGAS_RevA_Dict.sldd";
                    dataType = "double";
                    unit = "s";
                    isTunable = false;
                }
            }
            attribute boundP1Fdti : DurationQuantity = p1Fdti {
                @SlParameterBinding {
                    paramName = "p1Fdti";
                    storageKind = SlParameterStorageKind::dataDictionaryEntry;
                    dataDictionary = "EGAS_RevA_Dict.sldd";
                    dataType = "double";
                    unit = "s";
                    isTunable = false;
                }
            }
            attribute boundP1Frti : DurationQuantity = p1Frti {
                @SlParameterBinding {
                    paramName = "p1Frti";
                    storageKind = SlParameterStorageKind::dataDictionaryEntry;
                    dataDictionary = "EGAS_RevA_Dict.sldd";
                    dataType = "double";
                    unit = "s";
                    isTunable = false;
                }
            }
            attribute boundL3Fdti : DurationQuantity = l3Fdti {
                @SlParameterBinding {
                    paramName = "l3Fdti";
                    storageKind = SlParameterStorageKind::dataDictionaryEntry;
                    dataDictionary = "EGAS_RevA_Dict.sldd";
                    dataType = "double";
                    unit = "s";
                    isTunable = false;
                }
            }
            attribute boundL3Frti : DurationQuantity = l3Frti {
                @SlParameterBinding {
                    paramName = "l3Frti";
                    storageKind = SlParameterStorageKind::dataDictionaryEntry;
                    dataDictionary = "EGAS_RevA_Dict.sldd";
                    dataType = "double";
                    unit = "s";
                    isTunable = false;
                }
            }

            // ---------------------------------------------------------------------
            // 1.2 Continuous Plant Stub & Parameter Contract Bindings
            // ---------------------------------------------------------------------
            part :>> plantContract {
                @SlPlantStubBinding {
                    plantName = "Plant_ThrottleActuator";
                    dynamicsKind = SlPlantDynamicsKind::firstOrderLag;
                    timeConstantSec = 0.03;
                    inputSignals = ("throttleDriveCmd", "throttlePowerEnabled",);
                    outputSignals = ("actualThrottleAngle", "tps1Signal", "tps2Signal",);
                    modelReferenceName = "EGAS_Plant_Throttle.slx";
                }
                @SlPlantStubBinding {
                    plantName = "Plant_EngineTorque";
                    dynamicsKind = SlPlantDynamicsKind::lookupMapTorque;
                    timeConstantSec = 0.08;
                    inputSignals = (
                        "actualThrottleAngle", "fuelInjectorDriveCmd", "ignitionEnabled",
                    );
                    outputSignals = ("actualEngineTorque", "engineRpm", "vehicleSpeed",);
                    modelReferenceName = "EGAS_Plant_Engine.slx";
                }

                attribute :>> maxEngineTorque {
                    @SlParameterBinding {
                        paramName = "P_ENG_MaxTorque_Nm";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        unit = "N*m";
                    }
                }
                attribute :>> idleTorque {
                    @SlParameterBinding {
                        paramName = "P_ENG_IdleTorque_Nm";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        unit = "N*m";
                    }
                }
                attribute :>> defaultThrottleAngle {
                    @SlParameterBinding {
                        paramName = "P_THR_LimpHomeAngle_pct";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        unit = "%";
                    }
                }
                attribute :>> tauThrottle {
                    @SlParameterBinding {
                        paramName = "P_THR_Tau_s";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        unit = "s";
                    }
                }
                attribute :>> tauEngine {
                    @SlParameterBinding {
                        paramName = "P_ENG_Tau_s";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        unit = "s";
                    }
                }
                attribute :>> nominalTestVehicleSpeed {
                    @SlParameterBinding {
                        paramName = "P_VEH_NominalSpeed_mps";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        unit = "m/s";
                    }
                }
            }

            // ---------------------------------------------------------------------
            // 1.3 System Composer Logical/SW Architecture & Stateflow Chart Bindings
            // ---------------------------------------------------------------------
            part :>> logicalArch {
                @ScComponentBinding {
                    componentName = "EGAS_Logical_SW_Arch";
                    implKind = ScComponentImplKind::architectureComponent;
                    stereotype = "EGAS_Profile.LogicalSystem";
                }

                part :>> ecu {
                    @ScComponentBinding {
                        componentName = "EGAS_ECU_SW";
                        implKind = ScComponentImplKind::architectureComponent;
                        stereotype = "EGAS_Profile.ECU";
                    }

                    part :>> l1InputDiagnostics {
                        @ScComponentBinding {
                            componentName = "LC01_L1InputDiagnostics";
                            implKind = ScComponentImplKind::stateflowBehavior;
                            stereotype = "EGAS_Profile.Level1";
                            behaviorModelRef = "SW_LC01_PvsDiag.slx";
                        }
                        @SlReqLinkBinding {
                            reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                            linkKind = SlReqLinkKind::implements;
                            requirementIds = ("FSR-01", "SYSR-05",);
                            sourceArtifact = "EGAS_ECU_SW/LC01_L1InputDiagnostics";
                        }
                        state :>> pvsDiagBehavior {
                            @SfChartBinding {
                                chartName = "SM_LC01_PvsDiagnostics";
                                actionLanguage = SfActionLanguageKind::MATLAB;
                                updateMethod = SfChartUpdateMethod::inherited;
                                sampleTimeSec = 0.01;
                                latchResetPolicy = SfLatchResetPolicy::selfHealingAfterDebounce;
                            }
                            @SfTransitionBinding {
                                transitionName = "t_confirmPvsFault";
                                executionOrder = 1;
                                guardCondition = "abs(pvs1 - pvs2) > K_PVS_DevLimit_pct";
                                temporalOperator = SfTemporalOperatorKind::afterSec;
                                temporalParamName = "K_PVS_ConfirmTime_s";
                            }
                        }
                    }

                    part :>> l1Control {
                        @ScComponentBinding {
                            componentName = "LC02_L1Control";
                            implKind = ScComponentImplKind::simulinkBehavior;
                            stereotype = "EGAS_Profile.Level1";
                            behaviorModelRef = "SW_LC02_L1Control.slx";
                            description =
                                "Nominal torque demand calculation, brake override, and L3 Q&A responder.";
                        }
                    }

                    part :>> l2Monitor {
                        @ScComponentBinding {
                            componentName = "LC03_L2Monitor_SUD";
                            implKind = ScComponentImplKind::architectureComponent;
                            stereotype = "EGAS_Profile.Level2";
                            description =
                                "Decomposed into Layer-1 SUD units (SUD-L2-1..6) via l2MonitorArch.";
                        }
                    }

                    part :>> l2Reaction {
                        @ScComponentBinding {
                            componentName = "LC04_L2Reaction";
                            implKind = ScComponentImplKind::stateflowBehavior;
                            stereotype = "EGAS_Profile.Level2";
                            behaviorModelRef = "SW_LC04_L2Reaction.slx";
                        }
                        @SlReqLinkBinding {
                            reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                            linkKind = SlReqLinkKind::implements;
                            requirementIds = ("FSR-03", "SYSR-03", "SYSR-21",);
                            sourceArtifact = "EGAS_ECU_SW/LC04_L2Reaction";
                        }
                        state :>> reactionBehavior {
                            @SfChartBinding {
                                chartName = "SM_LC04_L2Reaction";
                                actionLanguage = SfActionLanguageKind::MATLAB;
                                updateMethod = SfChartUpdateMethod::inherited;
                                sampleTimeSec = 0.01;
                                latchResetPolicy = SfLatchResetPolicy::powerCycleOnly;
                            }
                            @SfTransitionBinding {
                                transitionName = "t_escalateToIco";
                                executionOrder = 1;
                                guardCondition = "icoRequestIn == true";
                                temporalOperator = SfTemporalOperatorKind::none;
                            }
                            @SfTransitionBinding {
                                transitionName = "t_enterTorqueLimitation";
                                executionOrder = 2;
                                guardCondition = "safeStateRequestIn == true";
                                temporalOperator = SfTemporalOperatorKind::none;
                            }
                        }
                    }

                    part :>> l2Output {
                        @ScComponentBinding {
                            componentName = "LC05_L2OutputStage";
                            implKind = ScComponentImplKind::stateflowBehavior;
                            stereotype = "EGAS_Profile.PowerOutputStage";
                            behaviorModelRef = "HW_LC05_OutputStage.slx";
                        }
                        @SlReqLinkBinding {
                            reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                            linkKind = SlReqLinkKind::implements;
                            requirementIds = ("FSR-03", "SYSR-03", "SYSR-21",);
                            sourceArtifact = "EGAS_ECU_SW/LC05_L2OutputStage";
                        }
                        state :>> outputBehavior {
                            @SfChartBinding {
                                chartName = "SM_LC05_L2OutputStage";
                                actionLanguage = SfActionLanguageKind::MATLAB;
                                updateMethod = SfChartUpdateMethod::discrete;
                                sampleTimeSec = 0.001;
                                latchResetPolicy = SfLatchResetPolicy::powerCycleOnly;
                            }
                            @SfTransitionBinding {
                                transitionName = "t_l3HardwiredShutOff";
                                executionOrder = 1;
                                guardCondition = "l3ShutOffIn == true";
                                temporalOperator = SfTemporalOperatorKind::none;
                                actionHint =
                                    "throttlePowerEnabled = false; fuelInjectorEnabled = false;";
                            }
                            @SfTransitionBinding {
                                transitionName = "t_l2IcoCutOff";
                                executionOrder = 2;
                                guardCondition = "l2IcoIn == true";
                                temporalOperator = SfTemporalOperatorKind::none;
                                actionHint =
                                    "throttlePowerEnabled = false; fuelInjectorEnabled = false;";
                            }
                            @SfTransitionBinding {
                                transitionName = "t_powerCycleReset";
                                executionOrder = 3;
                                guardCondition = "ignitionT15 == false";
                                temporalOperator = SfTemporalOperatorKind::none;
                                eventTrigger = "PowerCycleResetEvent";
                            }
                        }
                    }

                    part :>> l3Monitor {
                        @ScComponentBinding {
                            componentName = "LC06_L3Monitor";
                            implKind = ScComponentImplKind::stateflowBehavior;
                            stereotype = "EGAS_Profile.Level3ASIC";
                            behaviorModelRef = "HW_LC06_L3Monitor.slx";
                        }
                        @SlReqLinkBinding {
                            reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                            linkKind = SlReqLinkKind::implements;
                            requirementIds = ("SG-01", "FSR-07", "SYSR-04",);
                            sourceArtifact = "EGAS_ECU_SW/LC06_L3Monitor";
                        }
                        state :>> l3MonitorBehavior {
                            @SfChartBinding {
                                chartName = "SM_LC06_L3Monitor";
                                actionLanguage = SfActionLanguageKind::MATLAB;
                                updateMethod = SfChartUpdateMethod::discrete;
                                sampleTimeSec = 0.04;
                                latchResetPolicy = SfLatchResetPolicy::powerCycleOnly;
                            }
                            @SfTransitionBinding {
                                transitionName = "t_wrongAnswerBurst";
                                executionOrder = 1;
                                guardCondition = "wrongAnswerCount >= K_L3_WrongAnsMax_cnt";
                                temporalOperator = SfTemporalOperatorKind::none;
                            }
                            @SfTransitionBinding {
                                transitionName = "t_mcuHangTimeout";
                                executionOrder = 2;
                                guardCondition = "qnaAnswerReceived == false";
                                temporalOperator = SfTemporalOperatorKind::afterSec;
                                temporalParamName = "T_L3_QnaCycle_s";
                            }
                        }
                    }
                }
            }

            // ---------------------------------------------------------------------
            // 1.4 Layer-1 SUD-L2 Decomposition & Detection Stateflow Chart Bindings
            // ---------------------------------------------------------------------
            part :>> l2MonitorArch {
                part :>> permissibleTorqueUnit {
                    @ScComponentBinding {
                        componentName = "SUD_L2_1_PermissibleTorque";
                        implKind = ScComponentImplKind::simulinkBehavior;
                        stereotype = "EGAS_Profile.Level2";
                        behaviorModelRef = "SW_SUD_L2_1_PermTorque.slx";
                    }
                }
                part :>> actualTorqueUnit {
                    @ScComponentBinding {
                        componentName = "SUD_L2_2_ActualTorque";
                        implKind = ScComponentImplKind::simulinkBehavior;
                        stereotype = "EGAS_Profile.Level2";
                        behaviorModelRef = "SW_SUD_L2_2_ActTorque.slx";
                    }
                }
                part :>> excessJudgeUnit {
                    @ScComponentBinding {
                        componentName = "SUD_L2_3_ExcessJudge";
                        implKind = ScComponentImplKind::stateflowBehavior;
                        stereotype = "EGAS_Profile.Level2";
                        behaviorModelRef = "SW_SUD_L2_3_ExcessJudge.slx";
                    }
                    @SlReqLinkBinding {
                        reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                        linkKind = SlReqLinkKind::implements;
                        requirementIds = ("FSR-06", "SYSR-02",);
                        sourceArtifact = "EGAS_ECU_SW/LC03_L2Monitor_SUD/SUD_L2_3_ExcessJudge";
                    }
                    state :>> excessJudgeBehavior {
                        // Maps SysML leaf state machine <'SM-SUD02'> hosted on part SUD-L2-3
                        @SfChartBinding {
                            chartName = "SM_SUD03_ExcessJudge";
                            actionLanguage = SfActionLanguageKind::MATLAB;
                            updateMethod = SfChartUpdateMethod::inherited;
                            sampleTimeSec = 0.01;
                            latchResetPolicy = SfLatchResetPolicy::selfHealingAfterDebounce;
                        }
                        @SfTransitionBinding {
                            transitionName = "t_confirmTorqueExcess";
                            executionOrder = 1;
                            guardCondition = "actualTorque > permissibleTorque";
                            temporalOperator = SfTemporalOperatorKind::afterSec;
                            temporalParamName = "K_SUD_ConfirmTime_s";
                        }
                    }
                }
                part :>> externalRequestGuardUnit {
                    @ScComponentBinding {
                        componentName = "SUD_L2_4_ExternalRequestGuard";
                        implKind = ScComponentImplKind::stateflowBehavior;
                        stereotype = "EGAS_Profile.Level2";
                        behaviorModelRef = "SW_SUD_L2_4_ExtGuard.slx";
                    }
                    @SlReqLinkBinding {
                        reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                        linkKind = SlReqLinkKind::implements;
                        requirementIds = ("FSR-04", "SYSR-08",);
                        sourceArtifact =
                            "EGAS_ECU_SW/LC03_L2Monitor_SUD/SUD_L2_4_ExternalRequestGuard";
                    }
                    state :>> extGuardBehavior {
                        @SfChartBinding {
                            chartName = "SM_SUD04_ExternalRequestGuard";
                            actionLanguage = SfActionLanguageKind::MATLAB;
                            updateMethod = SfChartUpdateMethod::inherited;
                            sampleTimeSec = 0.01;
                            latchResetPolicy = SfLatchResetPolicy::selfHealingAfterDebounce;
                        }
                        @SfTransitionBinding {
                            transitionName = "t_confirmExtCanTimeout";
                            executionOrder = 1;
                            guardCondition = "e2eCrcInvalid || aliveCounterFrozen";
                            temporalOperator = SfTemporalOperatorKind::afterSec;
                            temporalParamName = "K_EXT_ReqTimeout_s";
                        }
                    }
                }
                part :>> throttleActuatorDiagUnit {
                    @ScComponentBinding {
                        componentName = "SUD_L2_5_ThrottleActuatorDiag";
                        implKind = ScComponentImplKind::stateflowBehavior;
                        stereotype = "EGAS_Profile.Level2";
                        behaviorModelRef = "SW_SUD_L2_5_ThrottleDiag.slx";
                    }
                    @SlReqLinkBinding {
                        reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                        linkKind = SlReqLinkKind::implements;
                        requirementIds = ("FSR-02", "FSR-05", "SYSR-07", "SYSR-09",);
                        sourceArtifact =
                            "EGAS_ECU_SW/LC03_L2Monitor_SUD/SUD_L2_5_ThrottleActuatorDiag";
                    }
                    state :>> throttleDiagBehavior {
                        @SfChartBinding {
                            chartName = "SM_SUD05_ThrottleActuatorDiag";
                            actionLanguage = SfActionLanguageKind::MATLAB;
                            updateMethod = SfChartUpdateMethod::inherited;
                            sampleTimeSec = 0.01;
                            latchResetPolicy = SfLatchResetPolicy::powerCycleOnly;
                        }
                        @SfTransitionBinding {
                            transitionName = "t_confirmTpsOrStuckFault";
                            executionOrder = 1;
                            guardCondition =
                                "(abs(tps1 - tps2) > K_TPS_DevLimit_pct) || (abs(cmdAngle - actualAngle) > K_THR_TrackErrLimit_pct)";
                            temporalOperator = SfTemporalOperatorKind::afterSec;
                            temporalParamName = "K_TPS_ConfirmTime_s";
                        }
                    }
                }
                part :>> safeStateCoordinatorUnit {
                    @ScComponentBinding {
                        componentName = "SUD_L2_6_SafeStateCoordinator";
                        implKind = ScComponentImplKind::simulinkBehavior;
                        stereotype = "EGAS_Profile.Level2";
                        behaviorModelRef = "SW_SUD_L2_6_Coordinator.slx";
                    }
                }
            }

            // ---------------------------------------------------------------------
            // 1.5 Technical Hardware Platform, Bus Transport Delays & Rate Transitions
            // ---------------------------------------------------------------------
            part :>> platform {
                @ScComponentBinding {
                    componentName = "EGAS_HW_Platform";
                    implKind = ScComponentImplKind::architectureComponent;
                    stereotype = "EGAS_Profile.HardwarePlatform";
                }

                part :>> pedalHw {
                    @ScComponentBinding {
                        componentName = "HW_PedalSensor";
                        implKind = ScComponentImplKind::simulinkBehavior;
                        stereotype = "EGAS_Profile.SensorHW";
                    }
                }
                part :>> mcu {
                    @ScComponentBinding {
                        componentName = "HW_MCU";
                        implKind = ScComponentImplKind::architectureComponent;
                        stereotype = "EGAS_Profile.MCU";
                    }
                }
                part :>> l3Asic {
                    @ScComponentBinding {
                        componentName = "HW_L3_ASIC";
                        implKind = ScComponentImplKind::stateflowBehavior;
                        stereotype = "EGAS_Profile.Level3ASIC";
                    }
                }
                part :>> powerStage {
                    @ScComponentBinding {
                        componentName = "HW_PowerStage";
                        implKind = ScComponentImplKind::stateflowBehavior;
                        stereotype = "EGAS_Profile.PowerOutputStage";
                    }
                }
                part :>> throttleHw {
                    @ScComponentBinding {
                        componentName = "HW_ThrottleActuator";
                        implKind = ScComponentImplKind::simscapePlantStub;
                        stereotype = "EGAS_Profile.ActuatorHW";
                        behaviorModelRef = "EGAS_Plant_Throttle.slx";
                    }
                }

                connection :>> pvsAnalogBus {
                    @ScConnectorBinding {
                        connectorName = "Conn_PVS_ADC";
                        busChannelName = "BUS-ADC-PVS";
                        transportDelaySec = 0.001;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.001; modelsPhysicalBus = true; }
                }
                connection :>> tpsAnalogBus {
                    @ScConnectorBinding {
                        connectorName = "Conn_TPS_ADC";
                        busChannelName = "BUS-ADC-TPS";
                        transportDelaySec = 0.001;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.001; modelsPhysicalBus = true; }
                }
                connection :>> engineSensorBus {
                    @ScConnectorBinding {
                        connectorName = "Conn_ENG_ADC";
                        busChannelName = "BUS-ADC-ENG";
                        transportDelaySec = 0.001;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.001; modelsPhysicalBus = true; }
                }
                connection :>> vehicleCanBus {
                    @ScConnectorBinding {
                        connectorName = "Conn_Vehicle_CAN";
                        busChannelName = "BUS-CAN";
                        transportDelaySec = 0.002;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.002; modelsPhysicalBus = true; }
                }
                connection :>> spiQnaBus {
                    @ScConnectorBinding {
                        connectorName = "Conn_SPI_QnA";
                        busChannelName = "BUS-SPI";
                        transportDelaySec = 0.001;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.001; modelsPhysicalBus = true; }
                    @SlRateTransitionBinding {
                        mode = SlRateTransitionMode::deterministicDataTransfer;
                        sourceSampleTimeSec = 0.01;
                        targetSampleTimeSec = 0.04;
                        introducesUnitDelay = false;
                    }
                }
                connection :>> mcuToPowerStageCtrl {
                    @ScConnectorBinding {
                        connectorName = "Conn_MCU_to_PwrStage";
                        busChannelName = "BUS-DRV-CTRL";
                        transportDelaySec = 0.001;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.001; modelsPhysicalBus = true; }
                }
                connection :>> l2IcoLine {
                    @ScConnectorBinding {
                        connectorName = "Conn_L2_ICO_Hardwired";
                        busChannelName = "BUS-SO-L2";
                        transportDelaySec = 0.001;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.001; modelsPhysicalBus = true; }
                }
                connection :>> l3ShutOffLine {
                    @ScConnectorBinding {
                        connectorName = "Conn_L3_ShutOff_Hardwired";
                        busChannelName = "BUS-SO-L3";
                        transportDelaySec = 0.001;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.001; modelsPhysicalBus = true; }
                }
                connection :>> powerStageToThrottle {
                    @ScConnectorBinding {
                        connectorName = "Conn_PwrStage_to_Throttle";
                        busChannelName = "BUS-DRV-THR";
                        transportDelaySec = 0.001;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.001; modelsPhysicalBus = true; }
                }
                connection :>> fuelInjectorDrive {
                    @ScConnectorBinding {
                        connectorName = "Conn_PwrStage_to_FuelInj";
                        busChannelName = "BUS-DRV-FUEL";
                        transportDelaySec = 0.001;
                    }
                    @SlTransportDelayBinding { delayTimeSec = 0.001; modelsPhysicalBus = true; }
                }
            }

            // ---------------------------------------------------------------------
            // 1.6 Simulink Periodic Task Rate Bindings
            // ---------------------------------------------------------------------
            action :>> l1ControlTask {
                @SlPeriodicTaskBinding {
                    sampleTimeSec = 0.01;
                    offsetTimeSec = 0.0;
                    priority = 2;
                    wcetSec = 0.002;
                    taskGroupName = "MCU_10ms_L1";
                }
            }
            action :>> l2MonitorTask {
                @SlPeriodicTaskBinding {
                    sampleTimeSec = 0.01;
                    offsetTimeSec = 0.0;
                    priority = 3;
                    wcetSec = 0.002;
                    taskGroupName = "MCU_10ms_L2";
                }
            }
            action :>> l2ReactionOutputTask {
                @SlPeriodicTaskBinding {
                    sampleTimeSec = 0.01;
                    offsetTimeSec = 0.0;
                    priority = 4;
                    wcetSec = 0.001;
                    taskGroupName = "MCU_10ms_L2React";
                }
            }
            action :>> l3QnaTask {
                @SlPeriodicTaskBinding {
                    sampleTimeSec = 0.04;
                    offsetTimeSec = 0.0;
                    priority = 1;
                    wcetSec = 0.001;
                    taskGroupName = "L3_ASIC_40ms";
                }
                attribute :>> period {
                    @SlParameterBinding {
                        paramName = "T_L3_QnaCycle_s";
                        storageKind = SlParameterStorageKind::dataDictionaryEntry;
                        dataDictionary = "EGAS_RevA_Dict.sldd";
                        dataType = "double";
                        unit = "s";
                        isTunable = false;
                    }
                }
            }
        }

        // =========================================================================
        // 2. Simulink Test & Fault Analyzer Campaign Bindings (PSM-01 ~ PSM-05 + NOM)
        // =========================================================================

        // PSM-01: Pedal Sensor (PVS1/PVS2) Deviation Fault -> TorqueLimited
        verification <'VER-SM01-RevA-MW'> verSm01RevA_MW :> verSm01RevA {
            @SltTestHarnessBinding {
                harnessName = "EGAS_RevA_FTTI_Harness";
                ownerModel = "EGAS_RevA_Arch";
                testFileName = "EGAS_RevA_FTTI_Tests.mldatx";
                testSuiteName = "PSM_FTTI_Verification";
                testCaseName = "TC_PSM01_PVS_Deviation";
                testCaseKind = SltTestCaseKind::faultInjectionFttiTest;
                stopTimeSec = 3.0;
                activeFaultSet = "FS_FLT01_PvsDeviation";
            }
            @FaFaultInjectionBinding {
                faultId = "FLT-01";
                faultName = "Fault_PVS1_Bias";
                targetModelElement = "EGAS_HW_Platform/HW_PedalSensor";
                targetPortOrSignal = "pvs1Signal";
                faultBehavior = FaFaultBehaviorKind::bias;
                triggerKind = FaTriggerKind::timed;
                onsetTimeSec = 1.0;
                injectedValue = 15.0;
                description =
                    "Injects +15% PVS1 offset at t=1.0 s (SCN-SM01), exceeding K_PVS_DevLimit_pct (5%).";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFdti";
                startSignalExpr = "FLT01_Active == 1";
                endSignalExpr = "LC01_pedalFaultConfirmed == 1";
                budgetParamName = "p1Fdti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-05";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFrti";
                startSignalExpr = "LC01_pedalFaultConfirmed == 1";
                endSignalExpr = "ECU_SafeState == TorqueLimited";
                budgetParamName = "p1Frti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-03";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFtti";
                startSignalExpr = "FLT01_Active == 1";
                endSignalExpr = "ECU_SafeState == TorqueLimited";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = false;
                requirementId = "SG-01";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFttiPhysical";
                startSignalExpr = "FLT01_Active == 1";
                endSignalExpr = "Plant_actualEngineTorque <= K_LimpHomeTorqueLimit_Nm";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = true;
                requirementId = "SG-01";
            }
            @SltSafeStateAssertionBinding {
                assertionName = "Assert_PSM01_TorqueLimited";
                safeStateSignalExpr = "ECU_SafeState";
                expectedValue = "TorqueLimited";
                mustRemainLatched = true;
                requirementId = "FSR-01";
            }
            @SlReqLinkBinding {
                reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                linkKind = SlReqLinkKind::verifies;
                requirementIds = ("SG-01", "FSR-01", "SYSR-05", "SYSR-03",);
                sourceArtifact = "EGAS_RevA_FTTI_Tests.mldatx::TC_PSM01_PVS_Deviation";
            }
        }

        // PSM-02: L2 Torque Excess Monitoring -> TorqueLimited
        verification <'VER-SM02-RevA-MW'> verSm02RevA_MW :> verSm02RevA {
            @SltTestHarnessBinding {
                harnessName = "EGAS_RevA_FTTI_Harness";
                ownerModel = "EGAS_RevA_Arch";
                testFileName = "EGAS_RevA_FTTI_Tests.mldatx";
                testSuiteName = "PSM_FTTI_Verification";
                testCaseName = "TC_PSM02_TorqueExcess";
                testCaseKind = SltTestCaseKind::faultInjectionFttiTest;
                stopTimeSec = 3.0;
                activeFaultSet = "FS_FLT02_TorqueExcess";
            }
            @FaFaultInjectionBinding {
                faultId = "FLT-02";
                faultName = "Fault_L1_TorqueDemandBias";
                targetModelElement = "EGAS_ECU_SW/LC02_L1Control";
                targetPortOrSignal = "torqueDemandOut";
                faultBehavior = FaFaultBehaviorKind::bias;
                triggerKind = FaTriggerKind::timed;
                onsetTimeSec = 1.0;
                injectedValue = 60.0;
                description =
                    "Injects +60 Nm unintended torque demand bias in L1 Control at t=1.0 s (SCN-SM02).";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFdti";
                startSignalExpr = "FLT02_Active == 1";
                endSignalExpr = "SUD_L2_3_excessConfirmedFlag == 1";
                budgetParamName = "p1Fdti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-02";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFrti";
                startSignalExpr = "SUD_L2_3_excessConfirmedFlag == 1";
                endSignalExpr = "ECU_SafeState == TorqueLimited";
                budgetParamName = "p1Frti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-03";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFtti";
                startSignalExpr = "FLT02_Active == 1";
                endSignalExpr = "ECU_SafeState == TorqueLimited";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = false;
                requirementId = "SG-01";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFttiPhysical";
                startSignalExpr = "FLT02_Active == 1";
                endSignalExpr = "Plant_actualEngineTorque <= SUD_L2_1_permissibleTorque";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = true;
                requirementId = "SG-01";
            }
            @SltSafeStateAssertionBinding {
                assertionName = "Assert_PSM02_TorqueLimited";
                safeStateSignalExpr = "ECU_SafeState";
                expectedValue = "TorqueLimited";
                mustRemainLatched = true;
                requirementId = "FSR-06";
            }
            @SlReqLinkBinding {
                reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                linkKind = SlReqLinkKind::verifies;
                requirementIds = ("SG-01", "FSR-06", "SYSR-02", "SYSR-03",);
                sourceArtifact = "EGAS_RevA_FTTI_Tests.mldatx::TC_PSM02_TorqueExcess";
            }
        }

        // PSM-03a: TPS1/TPS2 Drift Fault (FLT-03) -> FuelCutOff (ICO)
        verification <'VER-SM03a-RevA-MW'> verSm03aRevA_MW :> verSm03aRevA {
            @SltTestHarnessBinding {
                harnessName = "EGAS_RevA_FTTI_Harness";
                ownerModel = "EGAS_RevA_Arch";
                testFileName = "EGAS_RevA_FTTI_Tests.mldatx";
                testSuiteName = "PSM_FTTI_Verification";
                testCaseName = "TC_PSM03a_TPS_Drift";
                testCaseKind = SltTestCaseKind::faultInjectionFttiTest;
                stopTimeSec = 3.0;
                activeFaultSet = "FS_FLT03_TpsDrift";
            }
            @FaFaultInjectionBinding {
                faultId = "FLT-03";
                faultName = "Fault_TPS1_Drift";
                targetModelElement = "EGAS_HW_Platform/HW_ThrottleActuator";
                targetPortOrSignal = "tps1Signal";
                faultBehavior = FaFaultBehaviorKind::gainDrift;
                triggerKind = FaTriggerKind::timed;
                onsetTimeSec = 1.0;
                injectedValue = 15.0;
                description =
                    "Injects 15% TPS1/TPS2 plausibility drift at t=1.0 s (SCN-SM03a), exceeding K_TPS_DevLimit_pct (5%).";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFdti";
                startSignalExpr = "FLT03_Active == 1";
                endSignalExpr = "SUD_L2_5_throttleFaultConfirmed == 1";
                budgetParamName = "p1Fdti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-07";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFrti";
                startSignalExpr = "SUD_L2_5_throttleFaultConfirmed == 1";
                endSignalExpr =
                    "ECU_SafeState == FuelCutOff && HW_PowerStage_fuelInjectorEnabled == 0";
                budgetParamName = "p1Frti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-21";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFtti";
                startSignalExpr = "FLT03_Active == 1";
                endSignalExpr =
                    "ECU_SafeState == FuelCutOff && HW_PowerStage_fuelInjectorEnabled == 0";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = false;
                requirementId = "SG-01";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFttiPhysical";
                startSignalExpr = "FLT03_Active == 1";
                endSignalExpr =
                    "HW_PowerStage_fuelInjectorEnabled == 0 && Plant_actualEngineTorque <= P_ENG_IdleTorque_Nm";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = true;
                requirementId = "SG-01";
            }
            @SltSafeStateAssertionBinding {
                assertionName = "Assert_PSM03a_FuelCutOff";
                safeStateSignalExpr = "ECU_SafeState";
                expectedValue = "FuelCutOff";
                mustRemainLatched = true;
                requirementId = "FSR-02";
            }
            @SlReqLinkBinding {
                reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                linkKind = SlReqLinkKind::verifies;
                requirementIds = ("SG-01", "FSR-02", "SYSR-07", "SYSR-21",);
                sourceArtifact = "EGAS_RevA_FTTI_Tests.mldatx::TC_PSM03a_TPS_Drift";
            }
        }

        // PSM-03: Throttle Actuator Stuck Fault (FLT-04) -> FuelCutOff (ICO)
        verification <'VER-SM03-RevA-MW'> verSm03RevA_MW :> verSm03RevA {
            @SltTestHarnessBinding {
                harnessName = "EGAS_RevA_FTTI_Harness";
                ownerModel = "EGAS_RevA_Arch";
                testFileName = "EGAS_RevA_FTTI_Tests.mldatx";
                testSuiteName = "PSM_FTTI_Verification";
                testCaseName = "TC_PSM03_ThrottleStuck";
                testCaseKind = SltTestCaseKind::faultInjectionFttiTest;
                stopTimeSec = 3.0;
                activeFaultSet = "FS_FLT04_ThrottleStuck";
            }
            @FaFaultInjectionBinding {
                faultId = "FLT-04";
                faultName = "Fault_Throttle_StuckOpen";
                targetModelElement = "EGAS_HW_Platform/HW_ThrottleActuator";
                targetPortOrSignal = "actualThrottleAngle";
                faultBehavior = FaFaultBehaviorKind::stuckAtValue;
                triggerKind = FaTriggerKind::timed;
                onsetTimeSec = 1.0;
                injectedValue = 45.0;
                description =
                    "Locks throttle valve at 45% open at t=1.0 s (SCN-SM03) regardless of commanded angle.";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFdti";
                startSignalExpr = "FLT04_Active == 1";
                endSignalExpr = "SUD_L2_5_icoRequested == 1";
                budgetParamName = "p1Fdti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-09";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFrti";
                startSignalExpr = "SUD_L2_5_icoRequested == 1";
                endSignalExpr =
                    "ECU_SafeState == FuelCutOff && HW_PowerStage_fuelInjectorEnabled == 0";
                budgetParamName = "p1Frti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-21";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFtti";
                startSignalExpr = "FLT04_Active == 1";
                endSignalExpr =
                    "ECU_SafeState == FuelCutOff && HW_PowerStage_fuelInjectorEnabled == 0";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = false;
                requirementId = "SG-01";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFttiPhysical";
                startSignalExpr = "FLT04_Active == 1";
                endSignalExpr =
                    "HW_PowerStage_fuelInjectorEnabled == 0 && Plant_actualEngineTorque <= P_ENG_IdleTorque_Nm";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = true;
                requirementId = "SG-01";
            }
            @SltSafeStateAssertionBinding {
                assertionName = "Assert_PSM03_FuelCutOff";
                safeStateSignalExpr = "ECU_SafeState";
                expectedValue = "FuelCutOff";
                mustRemainLatched = true;
                requirementId = "FSR-05";
            }
            @SlReqLinkBinding {
                reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                linkKind = SlReqLinkKind::verifies;
                requirementIds = ("SG-01", "FSR-05", "SYSR-09", "SYSR-21",);
                sourceArtifact = "EGAS_RevA_FTTI_Tests.mldatx::TC_PSM03_ThrottleStuck";
            }
        }

        // PSM-04: External CAN Torque Request Fault (FLT-05) -> TorqueLimited
        verification <'VER-SM04-RevA-MW'> verSm04RevA_MW :> verSm04RevA {
            @SltTestHarnessBinding {
                harnessName = "EGAS_RevA_FTTI_Harness";
                ownerModel = "EGAS_RevA_Arch";
                testFileName = "EGAS_RevA_FTTI_Tests.mldatx";
                testSuiteName = "PSM_FTTI_Verification";
                testCaseName = "TC_PSM04_ExternalCanTimeout";
                testCaseKind = SltTestCaseKind::faultInjectionFttiTest;
                stopTimeSec = 3.0;
                activeFaultSet = "FS_FLT05_ExtCanFault";
            }
            @FaFaultInjectionBinding {
                faultId = "FLT-05";
                faultName = "Fault_ExtCAN_Timeout";
                targetModelElement = "EGAS_HW_Platform/Conn_Vehicle_CAN";
                targetPortOrSignal = "torqueInterventionMsg";
                faultBehavior = FaFaultBehaviorKind::signalLossTimeout;
                triggerKind = FaTriggerKind::timed;
                onsetTimeSec = 1.0;
                description =
                    "Freezes external CAN alive counter / drops frames at t=1.0 s (SCN-SM04) beyond K_EXT_ReqTimeout_s (100 ms).";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFdti";
                startSignalExpr = "FLT05_Active == 1";
                endSignalExpr = "SUD_L2_4_externalFaultConfirmed == 1";
                budgetParamName = "p1Fdti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-08";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFrti";
                startSignalExpr = "SUD_L2_4_externalFaultConfirmed == 1";
                endSignalExpr = "ECU_SafeState == TorqueLimited";
                budgetParamName = "p1Frti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-03";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFtti";
                startSignalExpr = "FLT05_Active == 1";
                endSignalExpr = "ECU_SafeState == TorqueLimited";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = false;
                requirementId = "SG-01";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFttiPhysical";
                startSignalExpr = "FLT05_Active == 1";
                endSignalExpr = "Plant_actualEngineTorque <= SUD_L2_1_permissibleTorque";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = true;
                requirementId = "SG-01";
            }
            @SltSafeStateAssertionBinding {
                assertionName = "Assert_PSM04_TorqueLimited";
                safeStateSignalExpr = "ECU_SafeState";
                expectedValue = "TorqueLimited";
                mustRemainLatched = true;
                requirementId = "FSR-04";
            }
            @SlReqLinkBinding {
                reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                linkKind = SlReqLinkKind::verifies;
                requirementIds = ("SG-01", "FSR-04", "SYSR-08", "SYSR-03",);
                sourceArtifact = "EGAS_RevA_FTTI_Tests.mldatx::TC_PSM04_ExternalCanTimeout";
            }
        }

        // PSM-05: L3 Independent Controller Monitoring / MCU Hang (FLT-06) -> FullCutOff
        verification <'VER-SM05-RevA-MW'> verSm05RevA_MW :> verSm05RevA {
            @SltTestHarnessBinding {
                harnessName = "EGAS_RevA_FTTI_Harness";
                ownerModel = "EGAS_RevA_Arch";
                testFileName = "EGAS_RevA_FTTI_Tests.mldatx";
                testSuiteName = "PSM_FTTI_Verification";
                testCaseName = "TC_PSM05_L3_ShutOff";
                testCaseKind = SltTestCaseKind::faultInjectionFttiTest;
                stopTimeSec = 3.0;
                activeFaultSet = "FS_FLT06_McuHangOrWrongQnA";
            }
            @FaFaultInjectionBinding {
                faultId = "FLT-06";
                faultName = "Fault_MCU_QnA_Hang";
                targetModelElement = "EGAS_HW_Platform/HW_MCU";
                targetPortOrSignal = "spiQnaAnswerOut";
                faultBehavior = FaFaultBehaviorKind::executionHang;
                triggerKind = FaTriggerKind::timed;
                onsetTimeSec = 1.0;
                description =
                    "Halts MCU Q&A responder at t=1.0 s (SCN-SM05) to verify L3 ASIC independent hardwired shut-off path.";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFdti";
                startSignalExpr = "FLT06_Active == 1";
                endSignalExpr = "HW_L3_ASIC_shutOffRequested == 1";
                budgetParamName = "l3Fdti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-04";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFrti";
                startSignalExpr = "HW_L3_ASIC_shutOffRequested == 1";
                endSignalExpr =
                    "ECU_SafeState == FullCutOff && HW_PowerStage_throttlePowerEnabled == 0 && HW_PowerStage_fuelInjectorEnabled == 0";
                budgetParamName = "l3Frti";
                isPhysicalTorqueMetric = false;
                requirementId = "SYSR-04";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFtti";
                startSignalExpr = "FLT06_Active == 1";
                endSignalExpr =
                    "ECU_SafeState == FullCutOff && HW_PowerStage_throttlePowerEnabled == 0 && HW_PowerStage_fuelInjectorEnabled == 0";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = false;
                requirementId = "SG-01";
            }
            @SltTimingAssessmentBinding {
                metricName = "measuredFttiPhysical";
                startSignalExpr = "FLT06_Active == 1";
                endSignalExpr =
                    "HW_PowerStage_throttlePowerEnabled == 0 && HW_PowerStage_fuelInjectorEnabled == 0 && Plant_actualEngineTorque <= P_ENG_IdleTorque_Nm";
                budgetParamName = "sg01Ftti";
                isPhysicalTorqueMetric = true;
                requirementId = "SG-01";
            }
            @SltSafeStateAssertionBinding {
                assertionName = "Assert_PSM05_FullCutOff";
                safeStateSignalExpr = "ECU_SafeState";
                expectedValue = "FullCutOff";
                mustRemainLatched = true;
                requirementId = "FSR-07";
            }
            @SlReqLinkBinding {
                reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                linkKind = SlReqLinkKind::verifies;
                requirementIds = ("SG-01", "FSR-07", "SYSR-04",);
                sourceArtifact = "EGAS_RevA_FTTI_Tests.mldatx::TC_PSM05_L3_ShutOff";
            }
        }

        // Nominal Driving Baseline (No Faults Active)
        verification <'VER-NOM01-RevA-MW'> verNom01RevA_MW :> verNom01RevA {
            @SltTestHarnessBinding {
                harnessName = "EGAS_RevA_FTTI_Harness";
                ownerModel = "EGAS_RevA_Arch";
                testFileName = "EGAS_RevA_FTTI_Tests.mldatx";
                testSuiteName = "Nominal_Baseline";
                testCaseName = "TC_NOM01_NominalDriving";
                testCaseKind = SltTestCaseKind::baselineTest;
                stopTimeSec = 3.0;
            }
            @SltSafeStateAssertionBinding {
                assertionName = "Assert_NOM01_NoFalseSafeState";
                safeStateSignalExpr = "ECU_SafeState";
                expectedValue = "NormalOperation";
                mustRemainLatched = false;
                requirementId = "Shr-01";
            }
            @SlReqLinkBinding {
                reqSetFileName = "EGAS_RevA_Requirements.slreqx";
                linkKind = SlReqLinkKind::verifies;
                requirementIds = "Shr-01";
                sourceArtifact = "EGAS_RevA_FTTI_Tests.mldatx::TC_NOM01_NominalDriving";
            }
        }
    } // package EgasArch_RevA_MathWorksBinding
    library package EgasSemanticLibrary {
        doc
        /* Purpose: Item-independent 3-Level Safety Monitoring Architecture SysML v2 Semantic Library grounded in the "Standardized E-Gas Monitoring Concept" (Version 6.0). 
         * Captures the reusable 3-Level Monitoring pattern across both classic external-ASIC (Fig. 3) and Lockstep-Core/EMM (Fig. 4) ECU architectures—including Level 1 Function, Level 2 Function Monitoring (torque/acceleration/overrun/raw signals), 
         * Level 3 Controller Monitoring (Q&A protocol, µC-internal HW tests, drive-cycle test policies), separated PowerOutputStage vs. IndependentShutoffPath roles, and EGAS mechanism taxonomy—without coupling to any specific vehicle item or powertrain.
         * Usage: Import this library into any EGAS-compliant ECU architecture model (`public import EgasSemanticLibrary::*;`). 
         * Apply role stereotypes (`#egasFc`, `#egasL1`, `#egasL2`, `#egasL3Sw`, `#egasL3Mm`, `#egasEmm`, `#egasHwBlock`, `#egasOutputStage`, `#egasShutoffPath`), 
         * Q&A protocol types (`QnaQuestion`, `QnaAnswer`, `QnaCommunicationPort`), Q&A protocol configuration (`QnaProtocolConfig`), raw-signal and test-policy metadata (`@EgasRawSignal`, `@EgasDiagnosticTestPolicy`), 
         * and `@EgasSafetyMechanism` across functional, logical, and technical layers.
         */
        public import MonitoringLevels::*;
        public import ArchitectureRoles::*;
        public import ControllerMonitoring::*;
        public import SafetyMechanisms::*;

        // =========================================================================
        // 1. MonitoringLevels: EGAS 3-Level Hierarchy, Confirmation, L2 Principles
        //    & Drive-Cycle Phases (EGAS v6.0 Sections 3, 5, 10.1.1, 10.1.3, 10.1.5)
        // =========================================================================
        package MonitoringLevels {
            doc
            /* Purpose: Core EGAS v6.0 enumerations for the 3-Level Monitoring hierarchy, fault debouncing states, error multiplicity classes, 
             * Level 2 monitoring principles, drive-cycle test execution phases, reaction reversibility, and driver warning modes.
             * Usage: Reference these enums in architectural role attributes, safety mechanism metadata, diagnostic test policies, and fault-confirmation state models.
             */

            enum def MonitoringLevel {
                doc
                /* Purpose: Identifies which tier of the standardized 3-Level Monitoring hierarchy an architectural element, shutoff path, or safety mechanism belongs to (EGAS v6.0 Sec. 10.1.1).
                 * Usage: Bound automatically on `Level1FunctionUnit`, `Level2MonitorUnit`, `Level3MonitorSoftware`, `MonitoringModule`, and `ErrorManagementModule`, and set explicitly in `@EgasSafetyMechanism` and `IndependentShutoffPath`.
                 */
                enum L1; // Level 1 (Function Level): nominal control functions, I/O component diagnostics, and fault reaction actuation.
                enum L2; // Level 2 (Function Monitoring Level): independent functional monitoring verifying L1 behavior and commanding safe-state reactions.
                enum L3; // Level 3 (Controller Monitoring Level): independent hardware/software supervision of MCU program flow, instruction/core integrity, and shutoff path.
            }

            enum def EgasFaultConfirmationState {
                doc
                /* Purpose: Models the EGAS 3-state fault debouncing progression from healthy operation to confirmed defect (EGAS v6.0 Sec. 5, EGAS_e-47–48).
                 * Usage: Use in diagnostic/debouncing state machines or status signals distinguishing transient spikes from confirmed faults.
                 */
                enum faultFree; // No fault condition detected; diagnostic debounce counter is at zero.
                enum assumedDefected; // Fault condition detected and debounce timer/counter is running, but confirmation threshold is not yet reached.
                enum confirmedDefected; // Fault persisted past the confirmation threshold; safety reaction or safe-state transition is mandated.
            }

            enum def EgasErrorMultiplicityKind {
                doc
                /* Purpose: Classifies single vs. multi-point error occurrences according to EGAS v6.0 definitions (Sec. 3, EGAS_e-18–21).
                 * Usage: Use in fault/error analyses or dependent-failure documentation to distinguish single-error coverage from latent/double/dual-error assumptions.
                 */
                enum singleError; // A single isolated error occurring in a previously fault-free system.
                enum latentError; // An undetected existing error that remains hidden until revealed by a test or combined with a second error.
                enum doubleError; // Two causally independent errors occurring simultaneously or within a short detection/reaction window.
                enum dualError; // Two causally independent errors occurring sequentially beyond a short period (typically an undetected latent error followed by a second error).
            }

            enum def L2MonitoringPrinciple {
                doc
                /* Purpose: Classifies the standardized EGAS v6.0 Level 2 continuous monitoring principles applicable across gasoline, diesel, hybrid, and electric powertrains (Sec. 10.1.3, EGAS_e-205, 578, 610–633).
                 * Usage: Bind to `@EgasSafetyMechanism { l2Principle = L2MonitoringPrinciple::<value>; }` on Level 2 monitoring mechanisms.
                 */
                enum torqueComparison; // Compares separately calculated permissible engine torque against estimated actual engine torque (Fig. 5, 6, 8).
                enum accelerationComparison; // Compares permissible vs. actual vehicle acceleration using wheel/vehicle speed or inertial acceleration sensor (A-SaCo; Fig. 7, 9, 11, 13).
                enum overrunMonitoring; // Parallel monitoring path detecting impermissible fuel injection during overrun at idle demand (Fig. 10).
                enum driverDemandPlausibility; // Stationary and dynamic reference-curve plausibility check limiting Level 1 driver demand (Sec. 10.1.3.9, Fig. 14–15).
            }

            enum def EgasTestExecutionPhase {
                doc
                /* Purpose: Distinguishes the three normative EGAS v6.0 driving-cycle execution phases for safety self-tests (EGAS_e-17, 337, 403–404, 639, 642, 648).
                 * Usage: Assign to `@EgasDiagnosticTestPolicy { executionPhase = ...; }` to formalize pre-start gating and power-latch retest rules.
                 */
                enum initialization; // Executed after ignition-on prior to authorizing engine start/propulsion.
                enum cyclicRuntime; // Executed periodically during active vehicle operation.
                enum powerLatchFollowUp; // Executed during ECU power-latch after ignition-off (if failed, mandatory retest in next initialization).
            }

            enum def EgasReactionReversibility {
                doc
                /* Purpose: Specifies whether a fault reaction may recover within the same driving cycle or remains latched until restart/repair (EGAS v6.0 Sec. 5, EGAS_e-49; Sec. 11).
                 * Usage: Bind to `@EgasSafetyMechanism { reversibility = ...; }` or fault-reaction specifications.
                 */
                enum reversible; // Reaction can be controllably reset without non-continuous transitions once the fault heals.
                enum irreversible; // Reaction (e.g., irreversible ICO, latched output-stage shutoff) remains active until the next driving cycle.
            }

            enum def EgasDriverWarningKind {
                doc
                /* Purpose: Classifies how the driver is informed when faults cause unintended or degraded system reactions (EGAS v6.0 Sec. 5, EGAS_e-52).
                 * Usage: Bind to `@EgasSafetyMechanism { driverWarning = ...; }` to document HMI warning obligations.
                 */
                enum none; // No explicit driver warning required for this mechanism.
                enum opticalWarning; // Visual dashboard indicator or warning lamp alerts the driver.
                enum drivingBehaviorModification; // Noticeable degradation (e.g., torque/power limitation) informs the driver.
            }
        } // package MonitoringLevels

        // =========================================================================
        // 2. ArchitectureRoles: Item-Independent 3-Level Logical & Technical Roles
        //    (EGAS v6.0 Sections 9 & 10.1, Fig. 3 & Fig. 4 — reusable across LV / TV)
        // =========================================================================
        package ArchitectureRoles {
            doc
            /* Purpose: Item-independent EGAS architectural role base definitions and semantic metadata tags separating structural hardware/software nodes (`PartUsage`) from independent shutoff connections (`ConnectionUsage`) and raw-signal annotations.
             * Usage: Specialize the abstract definitions or apply `#egasFc`, `#egasL1`, `#egasL2`, `#egasL3Sw`, `#egasL3Mm`, `#egasEmm`, `#egasHwBlock`, `#egasOutputStage`, `#egasShutoffPath`, and `@EgasRawSignal` onto logical and technical elements.
             */
            private import ScalarValues::*;
            private import Metaobjects::SemanticMetadata;
            private import SysML::*;
            private import FunctionalSafetySemanticLibrary::Types::AsilLevel;
            private import FunctionalSafetySemanticLibrary::Types::AsilOrigin;
            private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis
                    ::AsilAllocatedComponent;
            private import MonitoringLevels::MonitoringLevel;
            private import ControllerMonitoring::QnaProtocolConfig;

            abstract part def FunctionController :> AsilAllocatedComponent {
                doc
                /* Purpose: Abstract main processing unit (FC) hosting Level 1 control software, Level 2 monitoring software, and Level 3 software partner (`L3_SW`), supporting both standard (Fig. 3) and Lockstep-Core (Fig. 4) microcontrollers.
                 * Usage: Specialize or apply via `#egasFc` on the primary ECU microcontroller; set `isLockstepCore = true` when using µC-internal lockstep hardware monitoring (EGAS_e-634, 654).
                 */
                attribute isLockstepCore : Boolean default false;
            }

            abstract part def MonitoringModule :> AsilAllocatedComponent {
                doc
                /* Purpose: Abstract physically independent hardware monitoring module (`L3_MM`, e.g., watchdog ASIC or secondary controller) supervising the Function Controller via Q&A and driving an independent shutoff path (EGAS v6.0 Sec. 10.1.5), with `monitoringLevel` defaulted to `L3` and optional `qnaConfig` protocol parameters.
                 * Usage: Specialize or apply `#egasL3Mm` on external watchdog/monitoring hardware to formalize hardware-level independence against common-cause ECU failures, and optionally redefine `qnaConfig` with project Q&A bounds.
                 */
                attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L3;
                attribute qnaConfig : QnaProtocolConfig [0..1];
            }

            abstract part def Level1FunctionUnit :> AsilAllocatedComponent {
                doc
                /* Purpose: Abstract Level 1 functional component executing nominal control, I/O component diagnostics, and actuation commands (EGAS v6.0 Sec. 10.1.1), with `monitoringLevel` defaulted to `L1`.
                 * Usage: Apply via `#egasL1` on supervised L1 components to clearly separate them from independent L2 monitoring units.
                 */
                attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L1;
            }

            abstract part def Level2MonitorUnit :> AsilAllocatedComponent {
                doc
                /* Purpose: Abstract Level 2 central functional monitoring or reaction component independently verifying L1 behavior and triggering safe states (EGAS v6.0 Sec. 9, 10.1.3), with `monitoringLevel` defaulted to `L2`.
                 * Usage: Apply via `#egasL2` on L2 functional monitoring and safe-state reaction components.
                 */
                attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L2;
            }

            abstract part def Level3MonitorSoftware :> AsilAllocatedComponent {
                doc
                /* Purpose: Abstract Level 3 monitoring software (`L3_SW`) running on the Function Controller to compute Q&A partial results, verify program flow/memory, and supervise `L3_MM` (EGAS v6.0 Sec. 10.1.5), with `monitoringLevel` defaulted to `L3`.
                 * Usage: Apply via `#egasL3Sw` on the on-controller L3 responder component to distinguish it from both L1 control and the external `MonitoringModule`.
                 */
                attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L3;
            }

            abstract part def ErrorManagementModule :> AsilAllocatedComponent {
                doc
                /* Purpose: Abstract microcontroller-internal Hardware Error Management Module (EMM) aggregating ECC, MPU, and Lockstep-Core faults to independently disable output stages or trigger HW reset (EGAS v6.0 Fig. 4, 18, 20; EGAS_e-38, 634–636).
                 * Usage: Apply via `#egasEmm` on internal safety-management hardware blocks in Lockstep-Core ECU architectures.
                 */
                attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L3;
            }

            abstract part def AutonomousHwBlock :> AsilAllocatedComponent {
                doc
                /* Purpose: Abstract programmable autonomous hardware block (e.g., Timing Processing Unit TPU, PCP, or angle/time-synchronous co-processor) affecting safety-relevant outputs independently of the main CPU core (EGAS v6.0 EGAS_e-36, Sec. 10.1.5.5, Fig. 4).
                 * Usage: Apply via `#egasHwBlock` on co-processors or timer/trigger units that require dedicated RAM/ROM and calculation plausibility monitoring.
                 */
            }

            abstract part def PowerOutputStage :> AsilAllocatedComponent {
                doc
                /* Purpose: Abstract power-determining actuator output stage or safety-relevant bus cut-off hardware controlled by redundant `Enable` shutoff paths (EGAS v6.0 Fig. 3 & Fig. 4, Sec. 10.1.5.8).
                 * Usage: Apply via `#egasOutputStage` on hardware power stages or logical output-gating components (e.g., `powerStage`, `l2Output`) that physically remove actuation energy when any independent shutoff path de-asserts enable.
                 */
            }

            abstract connection def IndependentShutoffPath {
                doc
                /* Purpose: Abstract independent enable/shutoff signal path connecting a monitoring/reaction trigger source (FC/L2, `L3_MM`, or `EMM`) to a `PowerOutputStage`, verified once per driving cycle via shutoff path test (EGAS v6.0 EGAS_e-54–55, Sec. 10.1.5.8, Fig. 3/4).
                 * Usage: Apply via `#egasShutoffPath` on logical shutoff channels or physical hardwired shutoff lines (`ConnectionUsage`); ends are left unconstrained so both port-to-port and part-to-part connections are valid.
                 */
                attribute asil : AsilLevel;
                attribute asilOrigin : AsilOrigin default AsilOrigin::inherited;
                attribute sourceLevel : MonitoringLevel;
                end triggerEnd;
                end outputStageEnd;
            }

            metadata def EgasRawSignal {
                doc
                /* Purpose: Marks a port, signal item, flow, or channel as an unmodified EGAS "Raw Signal" sampled directly from HW input registers or data bus without Level 1 preprocessing (EGAS v6.0 Sec. 3, EGAS_e-28–30, 182, 236).
                 * Usage: Attach `@EgasRawSignal` to Level 2 input ports, signals, or channels so formal audits can verify Level 2 does not depend on Level 1-processed values.
                 */
            }

            // Abstract usages for SemanticMetadata typing
            abstract part functionControllerUnit : FunctionController [*];
            abstract part level1Unit : Level1FunctionUnit [*];
            abstract part level2Unit : Level2MonitorUnit [*];
            abstract part level3SwUnit : Level3MonitorSoftware [*];
            abstract part monitoringModuleUnit : MonitoringModule [*];
            abstract part errorManagementModuleUnit : ErrorManagementModule [*];
            abstract part autonomousHwBlockUnit : AutonomousHwBlock [*];
            abstract part powerOutputStageUnit : PowerOutputStage [*];
            abstract connection shutoffPathConnection : IndependentShutoffPath [*];

            // Semantic metadata tags for concise annotation in Logical/Technical views
            metadata def <egasFc> FunctionControllerMetadata :> SemanticMetadata {
                doc
                /* Purpose: Semantic metadata tag `#egasFc` typing a `PartUsage` as a `FunctionController` (FC).
                 * Usage: Prefix the primary ECU microcontroller as `#egasFc part mcu { ... }`.
                 */
                :> annotatedElement : SysML::PartUsage;
                :>> baseType = functionControllerUnit meta SysML::Usage;
            }

            metadata def <egasL1> Level1Metadata :> SemanticMetadata {
                doc
                /* Purpose: Semantic metadata tag `#egasL1` typing a `PartUsage` as a `Level1FunctionUnit`.
                 * Usage: Prefix L1 logical or physical parts as `#egasL1 part myControlUnit { ... }`.
                 */
                :> annotatedElement : SysML::PartUsage;
                :>> baseType = level1Unit meta SysML::Usage;
            }

            metadata def <egasL2> Level2Metadata :> SemanticMetadata {
                doc
                /* Purpose: Semantic metadata tag `#egasL2` typing a `PartUsage` as a `Level2MonitorUnit`.
                 * Usage: Prefix L2 monitoring or reaction parts as `#egasL2 part myMonitorUnit { ... }`.
                 */
                :> annotatedElement : SysML::PartUsage;
                :>> baseType = level2Unit meta SysML::Usage;
            }

            metadata def <egasL3Sw> Level3SwMetadata :> SemanticMetadata {
                doc
                /* Purpose: Semantic metadata tag `#egasL3Sw` typing a `PartUsage` as a `Level3MonitorSoftware`.
                 * Usage: Prefix on-controller L3 responder parts as `#egasL3Sw part myL3Software { ... }`.
                 */
                :> annotatedElement : SysML::PartUsage;
                :>> baseType = level3SwUnit meta SysML::Usage;
            }

            metadata def <egasL3Mm> Level3MmMetadata :> SemanticMetadata {
                doc
                /* Purpose: Semantic metadata tag `#egasL3Mm` typing a `PartUsage` as a `MonitoringModule` (`L3_MM`).
                 * Usage: Prefix external L3 monitoring hardware or logical parts as `#egasL3Mm part myWatchdogModule { ... }`.
                 */
                :> annotatedElement : SysML::PartUsage;
                :>> baseType = monitoringModuleUnit meta SysML::Usage;
            }

            metadata def <egasEmm> ErrorManagementModuleMetadata :> SemanticMetadata {
                doc
                /* Purpose: Semantic metadata tag `#egasEmm` typing a `PartUsage` as an `ErrorManagementModule` (EMM).
                 * Usage: Prefix internal hardware error management units as `#egasEmm part emm { ... }`.
                 */
                :> annotatedElement : SysML::PartUsage;
                :>> baseType = errorManagementModuleUnit meta SysML::Usage;
            }

            metadata def <egasHwBlock> AutonomousHwBlockMetadata :> SemanticMetadata {
                doc
                /* Purpose: Semantic metadata tag `#egasHwBlock` typing a `PartUsage` as an `AutonomousHwBlock` (e.g., TPU/PCP).
                 * Usage: Prefix autonomous programmable co-processors as `#egasHwBlock part tpu { ... }`.
                 */
                :> annotatedElement : SysML::PartUsage;
                :>> baseType = autonomousHwBlockUnit meta SysML::Usage;
            }

            metadata def <egasOutputStage> PowerOutputStageMetadata :> SemanticMetadata {
                doc
                /* Purpose: Semantic metadata tag `#egasOutputStage` typing a `PartUsage` as a `PowerOutputStage`.
                 * Usage: Prefix power-determining output stages as `#egasOutputStage part powerStage { ... }`.
                 */
                :> annotatedElement : SysML::PartUsage;
                :>> baseType = powerOutputStageUnit meta SysML::Usage;
            }

            metadata def <egasShutoffPath> IndependentShutoffPathMetadata :> SemanticMetadata {
                doc
                /* Purpose: Semantic metadata tag `#egasShutoffPath` typing a `ConnectionUsage` as an `IndependentShutoffPath`.
                 * Usage: Prefix logical or physical independent shutoff lines as `#egasShutoffPath connection l3ShutOffLine ...`.
                 */
                :> annotatedElement : SysML::ConnectionUsage;
                :>> baseType = shutoffPathConnection meta SysML::Usage;
            }
        } // package ArchitectureRoles

        // =========================================================================
        // 3. ControllerMonitoring: Level 3 Q&A Protocol, Test Paths, Reactions
        //    & Drive-Cycle Test Policies (EGAS v6.0 Section 10.1.5, Fig. 17–20)
        // =========================================================================
        package ControllerMonitoring {
            doc
            /* Purpose: Reusable EGAS Level 3 Question-and-Answer (Q&A) controller monitoring protocol items, port interface, comprehensive SW/HW test-path taxonomy, 
             * fault-reaction steps, Q&A protocol config, and drive-cycle diagnostic test policies (EGAS v6.0 Sec. 10.1.5).
             * Usage: Use `QnaQuestion`/`QnaAnswer` in functional flows and L3 state machines, `QnaCommunicationPort` (and `~QnaCommunicationPort`) 
             * on L3 interfaces, `QnaProtocolConfig` for normative Q&A bounds, and `@EgasDiagnosticTestPolicy` for startup/cyclic/power-latch test gating.
             */
            private import ScalarValues::*;
            private import ISQ::DurationValue;
            private import MonitoringLevels::EgasTestExecutionPhase;

            enum def L3TestPathKind {
                doc
                /* Purpose: Enumerates the software and µC-internal hardware diagnostic test paths under EGAS v6.0 Level 3 controller monitoring (Sec. 10.1.5, Fig. 17–20).
                 * Usage: Reference in L3 diagnostic coverage specifications, verification cases, or Q&A/EMM test-path allocations.
                 */
                enum programFlowCheck; // Verifies deterministic execution order and timeslots of monitored Level 2 modules (Sec. 10.1.5.3, EGAS_e-373–374).
                enum commandSetTest; // Function-specific or auto-generated CPU instruction-set test verifying processor core arithmetic/logic (Sec. 10.1.5.3 a–b).
                enum lockstepComparison; // Hardware lockstep-core comparison detecting processor-core computation divergence (Sec. 10.1.5.3 c, EGAS_e-654).
                enum adcTest; // Verifies analog-to-digital converter gradient, offset, and register/MUX stuck faults (Sec. 10.1.5.9).
                enum ramRomCyclicTest; // Software cyclic RAM/stack and ROM/Flash integrity verification (EGAS_e-641–648, Fig. 19–20).
                enum eccMemoryMonitoring; // Hardware ECC RAM/ROM error detection including correction-count threshold monitoring (EGAS_e-649, Fig. 20).
                enum mpuPermissionCheck; // Hardware Memory Protection Unit (MPU) violation monitoring enforcing FFI across ASIL partitions (Fig. 20, EGAS_e-664).
                enum hwErrorDetectionConfigCheck; // Cyclic/init verification that µC-internal error detection hardware (ECC, MPU, Lockstep) remains properly configured (EGAS_e-640, 656).
                enum hwErrorDetectionLatentTest; // Pre-start latent-defect test verifying error-detection HW penetrates the shutdown path (EGAS_e-639).
                enum programmableHwBlockTest; // Parameter/program memory and plausibility monitoring of autonomous HW blocks such as TPU/PCP (Sec. 10.1.5.5).
                enum internalPeripheryProtection; // Detection of addressing, data corruption, delay, and configuration faults on internal peripherals (Sec. 10.1.5.6).
                enum interCoreDataProtection; // Protection of safety-relevant data exchange across multi-core processors against falsification (Sec. 10.1.5.7).
                enum monitoringModuleSelfTest; // `L3_SW` transmits intentional wrong answers to verify `L3_MM` error-counter increment and liveness (Sec. 10.1.5.1.2).
                enum shutoffPathTest; // Verifies once per driving cycle that FC and `L3_MM` shutoff paths physically disable the output stage (Sec. 10.1.5.8).
            }

            enum def L3FaultReactionKind {
                doc
                /* Purpose: Classifies the escalating fault-reaction and reset steps executed by `L3_MM`, `L3_SW`, or `EMM` under EGAS v6.0 (Sec. 3, 10.1.5.10, Fig. 17–20).
                 * Usage: Reference in L3 monitoring state machines, watchdog/EMM reaction specifications, or memory-test fault-handling tables.
                 */
                enum incrementErrorCounter; // Increments the L3 wrong-answer counter without yet cutting off actuation (below fault threshold).
                enum disableOutputStages; // Immediately asserts an independent shutoff path to de-energize power-determining output stages.
                enum swReset; // Software-initiated controller reset via function call (e.g., ROM/RAM test or EMM config fault; EGAS_e-32).
                enum hwReset; // Hardware-initiated reset via external watchdog/`L3_MM` or internal EMM (EGAS_e-33, Fig. 18, 20).
                enum inhibitEngineStart; // Blocks engine run authorization until required pre-start tests (e.g., shutoff path, ROM) pass (EGAS_e-337, 404).
                enum remainInBootBlock; // Keeps ECU in boot block on incomplete/corrupted flash programming or repeated reset lockout (EGAS_e-430, 499, 501).
                enum retestInNextInit; // Schedules mandatory re-execution of a failed follow-up/power-latch test during the next initialization (EGAS_e-403, 648).
                enum permanentShutoffLockout; // Latches power-stage shutoff (currentless) until vehicle restart after exceeding max allowed resets (EGAS_e-422–423).
            }

            item def QnaQuestion {
                doc
                /* Purpose: Cyclic challenge payload transmitted from `L3_MM` to `L3_SW` carrying `questionId` and current `errorCounterStatus`.
                 * Usage: Type challenge outputs on `L3_MM`, inputs on `L3_SW`, and Q&A item flows across functional and logical layers.
                 */
                attribute questionId : Integer;
                attribute errorCounterStatus : Integer;
            }

            item def QnaAnswer {
                doc
                /* Purpose: Combined numerical diagnostic response returned from `L3_SW` to `L3_MM`, carrying `combinedTestResult`, validity flag `isValid`, and `isIntentionalFaultCheck` for `L3_MM` self-testing.
                 * Usage: Type response flows from `L3_SW` to `L3_MM` and guard L3 monitoring state transitions using `ans.isValid`.
                 */
                attribute combinedTestResult : Integer;
                attribute isValid : Boolean default true;
                attribute isIntentionalFaultCheck : Boolean default false;
            }

            port def QnaCommunicationPort {
                doc
                /* Purpose: Bidirectional Q&A interface between `L3_MM` (provider: `out question`, `in answer`) and `L3_SW` (conjugated `~QnaCommunicationPort` on the Function Controller).
                 * Usage: Instantiate `port qnaPort : QnaCommunicationPort;` on the monitoring module and `port qnaPort : ~QnaCommunicationPort;` on the Function Controller to guarantee directional port symmetry.
                 */
                out item question : QnaQuestion;
                in item answer : QnaAnswer;
            }

            attribute def QnaProtocolConfig {
                doc
                /* Purpose: Quantitative configuration structure specifying normative Level 3 Q&A supervision bounds (iteration period <= 80 ms, >= 10 questions, asymmetric error-counter increments/decrements, answer timing window, and max resets per driving cycle; EGAS v6.0 Sec. 10.1.5.1–10.1.5.4, 10.1.5.10).
                 * Usage: Redefine `MonitoringModule::qnaConfig` or instantiate `attribute qnaConfig : QnaProtocolConfig { ... }` on an L3 module or task using project catalog constants (`ISQ::DurationValue` supported).
                 */
                attribute maxIterationPeriod : DurationValue;
                attribute minQuestionCount : Integer;
                attribute faultReactionThreshold : Integer [0..1];
                attribute errorIncrementStep : Integer [0..1];
                attribute errorDecrementStep : Integer [0..1];
                attribute maxResetsPerDriveCycle : Integer [0..1];
                attribute answerWindowMin : DurationValue [0..1];
                attribute answerWindowMax : DurationValue [0..1];
            }

            metadata def EgasDiagnosticTestPolicy {
                doc
                /* Purpose: Normative EGAS v6.0 execution-phase and start-gating policy for startup, cyclic, and power-latch self-tests (shutoff path test, ROM/RAM check, ECC latent-defect test; EGAS_e-337, 403–404, 639, 642, 648).
                 * Usage: Attach to diagnostic actions, tasks, or safety mechanisms to make start-authorization blocking and power-latch retest rules machine-auditable.
                 */
                attribute executionPhase : EgasTestExecutionPhase [1..*];
                attribute blocksEngineStartOnFailure : Boolean default false;
                attribute retestInNextInitOnFault : Boolean default false;
                attribute intervalDriveCycles : Integer [0..1];
            }
        } // package ControllerMonitoring

        // =========================================================================
        // 4. SafetyMechanisms: EGAS Specialization of ISO 26262 SafetyMechanism
        // =========================================================================
        package SafetyMechanisms {
            doc
            /* Purpose: EGAS-specific specialization of ISO 26262 `SafetyMechanism` adding `monitoringLevel` (`L1`/`L2`/`L3`), item-independent `EgasMechanismCategory`, optional `l2Principle`, reaction `reversibility`, and `driverWarning`.
             * Usage: Specialize into an item-specific metadata def (adding project-specific typed fault modes if needed) or apply `@EgasSafetyMechanism` directly on active safety mechanisms.
             */
            private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis::SafetyMechanism;
            private import MonitoringLevels::MonitoringLevel;
            private import MonitoringLevels::L2MonitoringPrinciple;
            private import MonitoringLevels::EgasReactionReversibility;
            private import MonitoringLevels::EgasDriverWarningKind;

            enum def EgasMechanismCategory {
                doc
                /* Purpose: Categorizes item-independent EGAS v6.0 safety mechanisms across Levels 1, 2, and 3 (Sec. 5, 9, 10.1–10.3).
                 * Usage: Assign to `@EgasSafetyMechanism { egasCategory = EgasMechanismCategory::<value>; }` for structured 3-level compliance reporting.
                 */
                enum signalRangeCheck; // Single-channel electrical/value range check detecting short-to-ground, short-to-battery, or open-circuit faults.
                enum redundantSensorPlausibility; // Dual-channel cross-comparison between redundant sensors to detect drift or single-channel failure.
                enum actuatorPlausibility; // Comparison of commanded vs. actual actuator position/response to detect stuck or sluggish actuators.
                enum externalRequestProtection; // Checksum, alive-counter, timeout, and plausibility checks protecting external controller requests.
                enum continuousFunctionalMonitoring; // Level 2 independent calculation comparing estimated actual output against permissible limits (torque/acceleration/overrun).
                enum driverDemandPlausibility; // Stationary and dynamic driver-demand reference-curve check in Level 2 (Sec. 10.1.3.9).
                enum faultReactionMonitoring; // Level 2 supervision verifying that Level 1 actually executes commanded fault reactions (e.g., ICO; EGAS_e-206, 242, 531–532).
                enum programFlowCheck; // Program flow control verifying sequence and timeslots of safety-critical Level 2/3 modules (EGAS_e-208, 373).
                enum qnaControllerMonitoring; // Level 3 cyclic Question-and-Answer supervision of the main Function Controller by an independent module.
                enum hwErrorDetection; // µC-internal hardware error detection (Lockstep-Core, ECC, MPU, EMM; EGAS_e-637–656).
                enum independentShutoffPath; // Hardware-enforced output cut-off path independent of L1 control software.
                enum shutoffPathSelfTest; // Pre-drive or power-latch test verifying that FC and L3 shutoff paths actually disable the output stage.
                enum adcSelfTest; // Periodic ADC diagnostic verifying gradient, offset, and register/MUX integrity.
                enum memoryIntegrityTest; // Cyclic/startup RAM and ROM checksum, complement, or ECC test detecting memory corruption.
                enum powerSupplyMonitoring; // Supply voltage drift/out-of-range supervision triggering controllable reactions (EGAS_e-55, 502–503).
                enum programmingIntegrityCheck; // Flash programming completeness/integrity verification keeping ECU in boot block on fault (EGAS_e-498–501).
                enum safeEngineStop; // Independent safe engine stop on ignition-off (T15=off) bypassing the main controller (Sec. 10.3.1, EGAS_e-440–441).
            }

            metadata def EgasSafetyMechanism :> SafetyMechanism {
                doc
                /* Purpose: EGAS 3-level specialization of ISO 26262 `SafetyMechanism` binding each active mechanism to its `monitoringLevel` (`L1`/`L2`/`L3`), optional `egasCategory`, `l2Principle`, `reversibility`, and `driverWarning`.
                 * Usage: Specialize in a project common package or apply directly to parts, ports, channels, tasks, and chains so automated safety audits can slice mechanisms by ISO 26262 kind, EGAS level, and reaction properties.
                 */
                attribute monitoringLevel : MonitoringLevel;
                attribute egasCategory : EgasMechanismCategory [0..1];
                attribute l2Principle : L2MonitoringPrinciple [0..1];
                attribute reversibility : EgasReactionReversibility [0..1];
                attribute driverWarning : EgasDriverWarningKind [0..1];
            }
        } // package SafetyMechanisms
    } // library package EgasSemanticLibrary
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
    library package MathWorksSemanticLibrary {
        doc
        /* Purpose: Project- and domain-independent MathWorks toolchain SysML v2 Semantic Library
         * designed for Model-Based Design (MBD) and automated MathWorks MCP integration across
         * System Composer, Simulink, Stateflow, Simulink Fault Analyzer, Simulink Test, and Requirements Toolbox.
         * Encodes executable architectural, solver, periodic-rate, state-chart, fault-injection,
         * and FDTI/FRTI/FTTI timing-assessment metadata strictly in a standalone library so core
         * SPES 2020 viewpoint layers (`01_Requirements`..`04_Techincal`) remain vendor-neutral.
         *
         * Usage: Import this library exclusively inside concrete Design Revision binding packages
         * or V&V campaign packages (`public import MathWorksSemanticLibrary::*;` or targeted
         * sub-package imports). Annotate bound components, ports, tasks, state machines, faults,
         * and verification cases with `@Sc*`, `@Sl*`, `@Sf*`, `@Fa*`, `@Slt*`, and `@SlReq*` metadata so
         * MathWorks MCP can deterministically generate System Composer architectures, Simulink
         * models, Stateflow charts, Fault Analyzer fault sets, and Simulink Test harnesses.
         */
        public import SystemComposerMapping::*;
        public import SimulinkExecution::*;
        public import StateflowSemantics::*;
        public import SimulinkTestAndFaults::*;
        public import RequirementsToolboxMapping::*;

        // =========================================================================
        // 1. SystemComposerMapping: System Composer Architecture, Components,
        //    Interfaces, Connectors & Allocations
        // =========================================================================
        package SystemComposerMapping {
            doc
            /* Purpose: Strongly-typed metadata binding SysML v2 structural elements (`part`,
             * `port`, `connection`, `allocation`) to MathWorks System Composer architecture
             * models, component stereotypes, Simulink behavior references, interface
             * dictionaries (`.sldd`), and allocation sets.
             * Usage: Attach `@ScArchitectureModel` to a concrete Design Revision root,
             * `@ScComponentBinding` to logical/hardware parts, `@ScInterfaceBinding` to ports
             * or signal payloads, `@ScConnectorBinding` to physical/logical channels, and
             * `@ScAllocationBinding` to deployment allocations.
             */
            private import ScalarValues::*;

            enum def ScArchitectureDomainKind {
                doc
                /* Purpose: Identifies the System Composer architecture domain for a model.
                 * Usage: Assign to `@ScArchitectureModel { domain = ScArchitectureDomainKind::<value>; }`.
                 */
                enum systemArchitecture; // Top-level System Composer system architecture (`.slx`) integrating HW, SW, and plant boundaries.
                enum softwareArchitecture; // System Composer AUTOSAR or Simulink Software Architecture hosting periodic runnables/tasks.
                enum hardwareArchitecture; // System Composer physical hardware topology (ECUs, ASICs, power stages, sensors, actuators, buses).
                enum functionalArchitecture; // Platform-independent System Composer functional decomposition view.
            }

            enum def ScComponentImplKind {
                doc
                /* Purpose: Specifies how a System Composer component is realized for simulation.
                 * Usage: Assign to `@ScComponentBinding { implKind = ScComponentImplKind::<value>; }`.
                 */
                enum architectureComponent; // Hierarchical System Composer container composed of child components (no leaf behavior).
                enum simulinkBehavior; // Leaf component linked to an inline Simulink Behavior subsystem or referenced `.slx` model.
                enum stateflowBehavior; // Leaf component realized primarily by a Stateflow Chart executing modal logic.
                enum referenceModel; // Reusable external Simulink Model Reference (`Model` block) enabling modular compilation.
                enum variantComponent; // System Composer Variant Component selecting among multiple candidate design revisions.
                enum simscapePlantStub; // Continuous-time physical plant or actuator/engine ODE stub (Simulink/Simscape).
            }

            enum def ScInterfaceKind {
                doc
                /* Purpose: Classifies the System Composer Interface Editor / Data Dictionary type.
                 * Usage: Assign to `@ScInterfaceBinding { interfaceKind = ScInterfaceKind::<value>; }`.
                 */
                enum dataInterface; // Composite System Composer `DataInterface` (maps to a Simulink.Bus with multiple typed elements).
                enum valueType; // Scalar or vector System Composer `ValueType` (single physical/logical signal with unit & range).
                enum physicalInterface; // Bidirectional Simscape physical conserving domain interface (mechanical, electrical, hydraulic).
                enum busObject; // Explicit `Simulink.Bus` object stored in a Simulink Data Dictionary (`.sldd`).
                enum booleanTrigger; // Discrete boolean flag, hardware shut-off line, or function-call/event trigger signal.
            }

            enum def ScAllocationKind {
                doc
                /* Purpose: Classifies System Composer Allocation Editor mapping semantics.
                 * Usage: Assign to `@ScAllocationBinding { allocationKind = ScAllocationKind::<value>; }`.
                 */
                enum swToHw; // Allocates software/logical components or periodic tasks onto hardware processing nodes (MCU, ASIC).
                enum functionToComponent; // Allocates functional blocks onto logical or software architecture components.
                enum signalToBus; // Allocates logical communication channels onto physical hardware buses (CAN, SPI, ADC, hardwired).
                enum requirementToElement; // Links Requirements Toolbox requirement items to architecture or verification elements.
            }

            metadata def ScArchitectureModel {
                doc
                /* Purpose: Declares the target System Composer root model, shared Data Dictionary,
                 * and Stereotype Profile that MathWorks MCP should create or update.
                 * Usage: Attach to a concrete Design Revision package or root part, e.g.:
                 *   `@ScArchitectureModel { modelName = "EGAS_RevA_Arch"; domain = ScArchitectureDomainKind::systemArchitecture; dataDictionary = "EGAS_RevA_Dict.sldd"; }`
                 */
                attribute modelName : String;
                attribute domain : ScArchitectureDomainKind;
                attribute dataDictionary : String [0..1];
                attribute profileName : String [0..1];
                attribute rootComponent : String [0..1];
            }

            metadata def ScComponentBinding {
                doc
                /* Purpose: Maps a SysML v2 `part` to a System Composer component, its stereotype,
                 * and its underlying Simulink/Stateflow/Simscape implementation reference.
                 * Usage: Attach to bound hardware, logical, or plant parts in a Design Revision binding layer.
                 */
                attribute componentName : String;
                attribute implKind : ScComponentImplKind;
                attribute stereotype : String [0..1];
                attribute behaviorModelRef : String [0..1];
                attribute isAtomicSubsystem : Boolean default true;
                attribute description : String [0..1];
            }

            metadata def ScInterfaceBinding {
                doc
                /* Purpose: Maps a SysML v2 `port` or `item def` to a System Composer Interface
                 * Editor element (`DataInterface`, `ValueType`, `PhysicalInterface`, or `Simulink.Bus`).
                 * Usage: Attach to ports or signal items to guarantee deterministic port/bus generation.
                 */
                attribute interfaceName : String;
                attribute interfaceKind : ScInterfaceKind;
                attribute dataDictionary : String [0..1];
                attribute dataType : String [0..1];
                attribute dimensions : String [0..1];
                attribute unit : String [0..1];
                attribute isBusElementPort : Boolean default true;
            }

            metadata def ScConnectorBinding {
                doc
                /* Purpose: Maps a SysML v2 `connection` to a System Composer connector and optional
                 * physical bus transport-delay / signal-routing metadata.
                 * Usage: Attach to bound physical or logical connections in a Design Revision binding layer.
                 */
                attribute connectorName : String;
                attribute sourcePath : String [0..1];
                attribute targetPath : String [0..1];
                attribute signalName : String [0..1];
                attribute transportDelaySec : Real [0..1];
                attribute busChannelName : String [0..1];
            }

            metadata def ScAllocationBinding {
                doc
                /* Purpose: Maps a SysML v2 `allocate` relation to a System Composer Allocation Set
                 * entry (`.mldatx`), preserving SW-to-HW, function-to-SW, and channel-to-bus mappings.
                 * Usage: Attach to allocation statements or deployment binding blocks.
                 */
                attribute allocationSetName : String;
                attribute allocationKind : ScAllocationKind;
                attribute sourceElement : String;
                attribute targetElement : String;
            }
        } // package SystemComposerMapping

        // =========================================================================
        // 2. SimulinkExecution: Solver, Periodic Tasks, Rate Transitions,
        //    Transport Delays, Calibration Parameters & Plant ODE Stubs
        // =========================================================================
        package SimulinkExecution {
            doc
            /* Purpose: Typed execution semantics for Simulink simulation configuration,
             * periodic task scheduling, multi-rate transitions, physical bus transport delays,
             * Data Dictionary calibration parameters, and continuous plant/actuator stubs.
             * Usage: Attach `@SlSolverConfig` to the top-level simulation revision,
             * `@SlPeriodicTaskBinding` to real-time tasks, `@SlRateTransitionBinding` to
             * cross-rate boundaries, `@SlTransportDelayBinding` to physical channels,
             * `@SlParameterBinding` to calibration/plant contracts, and `@SlPlantStubBinding`
             * to continuous plant interfaces.
             */
            private import ScalarValues::*;

            enum def SlSolverTypeKind {
                doc
                /* Purpose: Selects Simulink fixed-step vs. variable-step integration family.
                 * Usage: Assign to `@SlSolverConfig { solverType = SlSolverTypeKind::<value>; }`.
                 */
                enum fixedStepDiscrete; // Fixed-step discrete solver (ideal for pure discrete ECU/Stateflow MIL/SIL).
                enum fixedStepContinuous; // Fixed-step continuous solver (required when combining periodic ECU tasks with continuous plant ODEs).
                enum variableStepContinuous; // Variable-step continuous solver (high-accuracy plant dynamics or Simscape physical networks).
            }

            enum def SlSolverNameKind {
                doc
                /* Purpose: Names the concrete Simulink numerical solver algorithm.
                 * Usage: Assign to `@SlSolverConfig { solverName = SlSolverNameKind::<value>; }`.
                 */
                enum FixedStepDiscrete; // Discrete (no continuous states).
                enum ode1; // Euler (first-order fixed-step).
                enum ode3; // Bogacki-Shampine (third-order fixed-step; recommended default for ECU + first-order plant FTTI MIL).
                enum ode4; // Runge-Kutta (fourth-order fixed-step).
                enum ode45; // Dormand-Prince (variable-step general-purpose continuous).
                enum ode23tb; // Stiff TR-BDF2 (variable-step stiff electrical/mechanical plant).
                enum daessc; // Differential Algebraic Equation solver for Simscape physical networks.
            }

            enum def SlRateTransitionMode {
                doc
                /* Purpose: Configures Simulink `Rate Transition` block behavior across asynchronous
                 * or multi-rate periodic task boundaries (e.g., L1 10 ms <-> L2 20 ms <-> L3 50 ms).
                 * Usage: Assign to `@SlRateTransitionBinding { mode = SlRateTransitionMode::<value>; }`.
                 */
                enum deterministicDataTransfer; // Guarantees deterministic delay and data integrity across periodic rates.
                enum ensureDataIntegrity; // Prevents torn reads without enforcing deterministic 1-sample delay.
                enum zoh; // Zero-Order Hold (fast-to-slow or continuous-to-discrete sampling).
                enum unitDelay; // Explicit 1-step unit delay breaking algebraic loops across feedback paths.
                enum directPassThrough; // Same-rate direct connection without rate-transition buffering.
            }

            enum def SlParameterStorageKind {
                doc
                /* Purpose: Identifies where a calibration or plant parameter lives in MATLAB/Simulink.
                 * Usage: Assign to `@SlParameterBinding { storageKind = SlParameterStorageKind::<value>; }`.
                 */
                enum simulinkParameter; // `Simulink.Parameter` object with explicit data type, units, and tunability.
                enum dataDictionaryEntry; // Entry inside a shared Simulink Data Dictionary (`.sldd`).
                enum modelWorkspace; // Model-local workspace variable scoped to one `.slx` file.
                enum baseWorkspace; // MATLAB base workspace variable (rapid prototyping only).
                enum tunableMaskParam; // Subsystem mask parameter tunable during simulation.
            }

            enum def SlPlantDynamicsKind {
                doc
                /* Purpose: Characterizes the continuous-time plant/actuator approximation used
                 * outside the discrete ECU boundary during closed-loop MIL verification.
                 * Usage: Assign to `@SlPlantStubBinding { dynamicsKind = SlPlantDynamicsKind::<value>; }`.
                 */
                enum firstOrderLag; // First-order transfer function `1 / (tau * s + 1)` with saturation and fail-safe return spring.
                enum secondOrderActuator; // Second-order electromechanical actuator dynamics (natural frequency + damping).
                enum lookupMapTorque; // Static or lagged 2D torque map `T = f(throttleAngle, engineRpm)` with fuel-cut gate.
                enum simscapePhysical; // Full Simscape physical network model (electrical/mechanical/thermal).
                enum customMatlabFunction; // Custom MATLAB Function or S-Function plant implementation.
            }

            metadata def SlSolverConfig {
                doc
                /* Purpose: Specifies the exact Simulink solver, base step size, stop time, and
                 * multitasking mode so MathWorks MCP configures `set_param` identically every run.
                 * Usage: Attach to the top-level Design Revision or simulation testbench root.
                 */
                attribute solverType : SlSolverTypeKind;
                attribute solverName : SlSolverNameKind;
                attribute fundamentalSampleTimeSec : Real;
                attribute stopTimeSec : Real;
                attribute startTimeSec : Real [0..1];
                attribute enableMultiTasking : Boolean default true;
            }

            metadata def SlPeriodicTaskBinding {
                doc
                /* Purpose: Maps a SysML v2 real-time periodic task (`PeriodicTask` / `action`)
                 * to a Simulink periodic rate / triggered subsystem / AUTOSAR runnable schedule.
                 * Usage: Attach to bound periodic tasks in a Design Revision binding layer.
                 */
                attribute sampleTimeSec : Real;
                attribute offsetTimeSec : Real [0..1];
                attribute priority : Integer [0..1];
                attribute wcetSec : Real [0..1];
                attribute isInterruptDriven : Boolean default false;
                attribute taskGroupName : String [0..1];
            }

            metadata def SlRateTransitionBinding {
                doc
                /* Purpose: Declares an explicit Simulink `Rate Transition` block between two tasks
                 * or between a continuous plant and discrete controller to avoid hidden sample delays.
                 * Usage: Attach to cross-rate connections or ports.
                 */
                attribute mode : SlRateTransitionMode;
                attribute sourceSampleTimeSec : Real;
                attribute targetSampleTimeSec : Real;
                attribute introducesUnitDelay : Boolean default false;
            }

            metadata def SlTransportDelayBinding {
                doc
                /* Purpose: Models physical bus propagation, ADC conversion, or hardwired shut-off
                 * latency using a Simulink `Transport Delay` or `Integer Delay` block.
                 * Usage: Attach to physical channels (`BUS-CAN`, `BUS-SPI`, `BUS-ADC`, `BUS-SO`, `BUS-DRV`).
                 */
                attribute delayTimeSec : Real;
                attribute initialOutput : Real default 0.0;
                attribute modelsPhysicalBus : Boolean default true;
            }

            metadata def SlParameterBinding {
                doc
                /* Purpose: Maps a SysML v2 calibration or plant contract parameter to a Simulink
                 * Data Dictionary entry or `Simulink.Parameter` object so Stateflow charts and
                 * Simulink blocks share a single source of truth with zero hardcoded magic numbers.
                 * Usage: Attach to `EgasCalibrationProfile` / `SimPlantParameterContract` bindings.
                 */
                attribute paramName : String;
                attribute storageKind : SlParameterStorageKind;
                attribute dataDictionary : String [0..1];
                attribute dataType : String default "double";
                attribute unit : String [0..1];
                attribute isTunable : Boolean default true;
            }

            metadata def SlPlantStubBinding {
                doc
                /* Purpose: Defines the closed-loop continuous plant/actuator stub contract needed
                 * to measure physical safe-state settling (`measuredFttiPhysical`) in Simulink.
                 * Usage: Attach to external plant or actuator boundary components in a Design Revision.
                 */
                attribute plantName : String;
                attribute dynamicsKind : SlPlantDynamicsKind;
                attribute timeConstantSec : Real [0..1];
                attribute inputSignals : String [0..*];
                attribute outputSignals : String [0..*];
                attribute modelReferenceName : String [0..1];
            }
        } // package SimulinkExecution

        // =========================================================================
        // 3. StateflowSemantics: Chart Configuration, Temporal Logic (`after`),
        //    State Roles, Transition Priority & Data Scoping
        // =========================================================================
        package StateflowSemantics {
            doc
            /* Purpose: Disambiguates SysML v2 state machines (`state def`, `state`, `transition`)
             * into deterministic MathWorks Stateflow Charts, including action language (`MATLAB`),
             * discrete sample-time inheritance, temporal logic operators (`after(T, sec)`),
             * transition evaluation priority, latch/reset policies, and chart data scoping.
             * Usage: Attach `@SfChartBinding` to exhibited state machines, `@SfStateBinding` to
             * key operational/safe states, `@SfTransitionBinding` to guarded/timed transitions,
             * and `@SfDataBinding` to chart I/O and calibration parameter bindings.
             */
            private import ScalarValues::*;

            enum def SfActionLanguageKind {
                doc
                /* Purpose: Selects the Stateflow Chart action language.
                 * Usage: Assign to `@SfChartBinding { actionLanguage = SfActionLanguageKind::<value>; }`.
                 */
                enum MATLAB; // MATLAB action language (recommended default for MathWorks MCP & MIL/SIL clarity).
                enum C; // C action language (legacy or low-level pointer/bitfield semantics).
            }

            enum def SfChartUpdateMethod {
                doc
                /* Purpose: Configures Stateflow Chart wake-up and update scheduling.
                 * Usage: Assign to `@SfChartBinding { updateMethod = SfChartUpdateMethod::<value>; }`.
                 */
                enum inherited; // Inherits periodic sample time from the enclosing task/rate subsystem.
                enum discrete; // Runs at an explicitly specified discrete sample time (`sampleTime`).
                enum continuous; // Runs with continuous solver updates (required only for continuous-time Stateflow ODEs).
            }

            enum def SfTemporalOperatorKind {
                doc
                /* Purpose: Maps SysML v2 `after <duration>` triggers to exact Stateflow temporal logic.
                 * Usage: Assign to `@SfTransitionBinding { temporalOperator = SfTemporalOperatorKind::<value>; }`.
                 */
                enum afterSec; // `after(param, sec)` — wall-clock simulation seconds (independent of sample rate).
                enum afterMsec; // `after(param, msec)` — wall-clock simulation milliseconds.
                enum afterTick; // `after(N, tick)` — discrete chart execution ticks.
                enum beforeSec; // `before(param, sec)` — true only before elapsed duration in source state.
                enum elapsedSec; // `elapsed(sec) >= param` — explicit elapsed-time guard expression.
                enum none; // No temporal operator; pure condition or event-driven transition.
            }

            enum def SfDataScopeKind {
                doc
                /* Purpose: Maps SysML v2 state-machine attributes/ports to Stateflow Symbol Scope.
                 * Usage: Assign to `@SfDataBinding { scope = SfDataScopeKind::<value>; }`.
                 */
                enum inputData; // Stateflow `Input` port driven by upstream Simulink signals.
                enum outputData; // Stateflow `Output` port driving downstream Simulink signals.
                enum localData; // Chart-internal persistent `Local` state variable (e.g., counters, timestamps).
                enum parameterData; // Chart `Parameter` bound directly to a Data Dictionary / `Simulink.Parameter`.
                enum constantData; // Compile-time immutable `Constant` inside the chart.
            }

            enum def SfLatchResetPolicy {
                doc
                /* Purpose: Explicitly declares safe-state latch and reset semantics so Stateflow
                 * charts never suffer unintended deadlock or premature auto-recovery.
                 * Usage: Assign to `@SfChartBinding { latchResetPolicy = SfLatchResetPolicy::<value>; }`.
                 */
                enum powerCycleOnly; // Safe state stays latched until Ignition T15 power-cycle (`PowerCycleResetEvent`).
                enum explicitResetEvent; // Safe state clears only on an explicit authorized reset event (e.g., diagnostic clear).
                enum selfHealingAfterDebounce; // Recoverable fault clears automatically after fault-free healing debounce.
                enum nonLatching; // Stateless or immediately reversible operational mode.
            }

            metadata def SfChartBinding {
                doc
                /* Purpose: Maps a SysML v2 `state def` / `exhibit state` to a Stateflow Chart with
                 * deterministic execution order, temporal resolution, and latch/reset semantics.
                 * Usage: Attach to bound state machines in a Design Revision binding layer.
                 */
                attribute chartName : String;
                attribute actionLanguage : SfActionLanguageKind default
                    SfActionLanguageKind::MATLAB;
                attribute updateMethod : SfChartUpdateMethod default SfChartUpdateMethod::inherited;
                attribute sampleTimeSec : Real [0..1];
                attribute executeAtInitialization : Boolean default true;
                attribute supportVariableSizing : Boolean default false;
                attribute enableBitOps : Boolean default false;
                attribute latchResetPolicy : SfLatchResetPolicy [0..1];
            }

            metadata def SfStateBinding {
                doc
                /* Purpose: Annotates a Stateflow state's role (default entry, safe state, parallel
                 * AND-decomposition) and optional MATLAB entry/during/exit action hints.
                 * Usage: Attach to critical states inside a bound state machine.
                 */
                attribute stateName : String;
                attribute isDefaultState : Boolean default false;
                attribute isSafeState : Boolean default false;
                attribute isParallelAndState : Boolean default false;
                attribute entryActionHint : String [0..1];
                attribute duringActionHint : String [0..1];
                attribute exitActionHint : String [0..1];
            }

            metadata def SfTransitionBinding {
                doc
                /* Purpose: Encodes deterministic Stateflow transition evaluation priority (`executionOrder`),
                 * MATLAB guard syntax, and temporal logic parameter binding (`after(T, sec)`).
                 * Usage: Attach to transitions where evaluation order or debounce timing is safety-critical.
                 */
                attribute transitionName : String;
                attribute executionOrder : Integer;
                attribute guardCondition : String [0..1];
                attribute temporalOperator : SfTemporalOperatorKind default
                    SfTemporalOperatorKind::none;
                attribute temporalParamName : String [0..1];
                attribute eventTrigger : String [0..1];
                attribute actionHint : String [0..1];
            }

            metadata def SfDataBinding {
                doc
                /* Purpose: Maps a SysML v2 attribute or signal to a Stateflow chart symbol (`Input`,
                 * `Output`, `Local`, or `Parameter`) with exact data type and initial value.
                 * Usage: Attach to chart I/O or calibration parameters for zero-ambiguity MCP generation.
                 */
                attribute dataName : String;
                attribute scope : SfDataScopeKind;
                attribute dataType : String default "double";
                attribute initialValue : String [0..1];
                attribute boundParamName : String [0..1];
            }
        } // package StateflowSemantics

        // =========================================================================
        // 4. SimulinkTestAndFaults: Simulink Fault Analyzer Injection &
        //    Simulink Test Harness / FDTI-FRTI-FTTI Verification Assessments
        // =========================================================================
        package SimulinkTestAndFaults {
            doc
            /* Purpose: Typed metadata connecting SysML v2 fault scenarios and verification cases
             * to MathWorks Simulink Fault Analyzer (fault models, triggers, injection targets)
             * and Simulink Test (test harnesses, test cases, temporal assessments for electrical
             * and physical FDTI/FRTI/FTTI, and safe-state latch assertions).
             * Usage: Attach `@FaFaultInjectionBinding` to fault scenarios, `@SltTestHarnessBinding`
             * to verification cases, and `@SltTimingAssessmentBinding` / `@SltSafeStateAssertionBinding`
             * to timing budgets and safe-state checks.
             */
            private import ScalarValues::*;

            enum def FaFaultBehaviorKind {
                doc
                /* Purpose: Maps a SysML v2 fault mode to a concrete Simulink Fault Analyzer
                 * built-in or custom fault behavior block.
                 * Usage: Assign to `@FaFaultInjectionBinding { faultBehavior = FaFaultBehaviorKind::<value>; }`.
                 */
                enum bias; // Adds a constant offset to the target signal (e.g., sensor offset or torque excess bias).
                enum gainDrift; // Applies multiplicative gain or ramp drift to a sensor channel (e.g., TPS1/TPS2 drift).
                enum stuckAtValue; // Overrides the signal to a constant stuck value (e.g., stuck throttle plate or stuck pedal).
                enum freezeLastValue; // Latches and holds the last pre-fault signal sample indefinitely.
                enum signalLossTimeout; // Drops CAN/SPI messages or freezes alive counter to trigger communication timeout.
                enum noiseInjection; // Injects high-frequency or random disturbance noise onto a sensor line.
                enum bitFlipCorruptCrc; // Corrupts E2E CRC / checksum or Q&A answer payload bits.
                enum executionHang; // Halts/stalls periodic task execution or Q&A responder to simulate MCU lockup/hang.
                enum customTrigger; // Custom Simulink Fault Analyzer subsystem behavior.
            }

            enum def FaTriggerKind {
                doc
                /* Purpose: Specifies how Simulink Fault Analyzer activates the injected fault.
                 * Usage: Assign to `@FaFaultInjectionBinding { triggerKind = FaTriggerKind::<value>; }`.
                 */
                enum timed; // Activates automatically at simulation time `onsetTime`.
                enum conditional; // Activates when a boolean Simulink trigger expression becomes true.
                enum alwaysOn; // Active from simulation start (`t = 0`).
                enum manual; // Activated interactively or via MATLAB test script callback.
            }

            enum def SltTestCaseKind {
                doc
                /* Purpose: Classifies the Simulink Test Manager test case template.
                 * Usage: Assign to `@SltTestHarnessBinding { testCaseKind = SltTestCaseKind::<value>; }`.
                 */
                enum baselineTest; // Compares logged simulation outputs against a stored baseline dataset.
                enum equivalenceTest; // Compares MIL vs. SIL/PIL outputs within numerical tolerances.
                enum simulationTest; // Runs a simulation and evaluates logical/temporal `verify` assessments.
                enum faultInjectionFttiTest; // Simulation test with an active Simulink Fault Analyzer fault set verifying FDTI/FRTI/FTTI.
            }

            enum def SltAssessmentKind {
                doc
                /* Purpose: Identifies the Simulink Test logical/temporal assessment operator.
                 * Usage: Assign to `@SltTimingAssessmentBinding { assessmentKind = SltAssessmentKind::<value>; }`.
                 */
                enum verifyLessThanOrEqual; // `verify(measured <= budget)` — primary check for FDTI, FRTI, and FTTI budgets.
                enum verifyEqual; // `verify(actual == expected)` — exact discrete state or mode match.
                enum verifyTrue; // `verify(condition)` — boolean invariant or fault-confirmation flag check.
                enum verifyFalse; // `verify(~condition)` — ensures power stage or fuel injector drive is disabled.
                enum verifyAlwaysAfter; // `always(signal == expected)` after safe-state entry (verifies latch persistence).
                enum verifyEventuallyWithin; // `eventually[0, T](condition)` — bounded-response temporal assessment.
            }

            metadata def FaFaultInjectionBinding {
                doc
                /* Purpose: Declares an executable Simulink Fault Analyzer fault object, specifying
                 * exact target signal/port path, fault behavior model, trigger type, and onset time.
                 * Usage: Attach to fault scenarios (`SCN-SM01`..`SCN-SM05`) in the binding layer.
                 */
                attribute faultId : String;
                attribute faultName : String;
                attribute targetModelElement : String;
                attribute targetPortOrSignal : String;
                attribute faultBehavior : FaFaultBehaviorKind;
                attribute triggerKind : FaTriggerKind default FaTriggerKind::timed;
                attribute onsetTimeSec : Real [0..1];
                attribute injectedValue : Real [0..1];
                attribute driftRate : Real [0..1];
                attribute description : String [0..1];
            }

            metadata def SltTestHarnessBinding {
                doc
                /* Purpose: Maps a SysML v2 `verification def` / `verification` usage to a Simulink
                 * Test Manager file (`.mldatx`), test suite, test case, harness, and active fault set.
                 * Usage: Attach to bound verification cases in the Design Revision or V&V campaign.
                 */
                attribute harnessName : String;
                attribute ownerModel : String;
                attribute testFileName : String;
                attribute testSuiteName : String;
                attribute testCaseName : String;
                attribute testCaseKind : SltTestCaseKind default
                    SltTestCaseKind::faultInjectionFttiTest;
                attribute stopTimeSec : Real [0..1];
                attribute activeFaultSet : String [0..1];
            }

            metadata def SltTimingAssessmentBinding {
                doc
                /* Purpose: Defines a measurable Simulink Test timing assessment (FDTI, FRTI, electrical
                 * FTTI, or physical torque-settling FTTI) by binding exact start/end signal expressions
                 * and the authoritative budget parameter name.
                 * Usage: Attach to timing verification constraints so MathWorks MCP auto-generates
                 * Simulink Test Assess / MATLAB verification scripts without ambiguity.
                 */
                attribute metricName : String;
                attribute startSignalExpr : String;
                attribute endSignalExpr : String;
                attribute budgetParamName : String;
                attribute assessmentKind : SltAssessmentKind default
                    SltAssessmentKind::verifyLessThanOrEqual;
                attribute isPhysicalTorqueMetric : Boolean default false;
                attribute requirementId : String [0..1];
            }

            metadata def SltSafeStateAssertionBinding {
                doc
                /* Purpose: Defines a Simulink Test safe-state assertion checking that the target safe
                 * state (e.g., TorqueLimited, FuelCutOff, FullCutOff) is reached and remains latched.
                 * Usage: Attach to verification cases alongside `@SltTimingAssessmentBinding`.
                 */
                attribute assertionName : String;
                attribute safeStateSignalExpr : String;
                attribute expectedValue : String;
                attribute mustRemainLatched : Boolean default true;
                attribute requirementId : String [0..1];
            }
        } // package SimulinkTestAndFaults

        // =========================================================================
        // 5. RequirementsToolboxMapping: Requirements Toolbox (.slreqx / .slmx)
        //    Requirement Sets & Implements / Verifies Traceability Links
        // =========================================================================
        package RequirementsToolboxMapping {
            doc
            /* Purpose: Strongly-typed metadata binding SysML v2 requirements, architectural
             * components, Stateflow charts, and Simulink Test verification cases to MathWorks
             * Requirements Toolbox requirement sets (`.slreqx`), link sets (`.slmx`), and
             * ISO 26262 traceability matrices (RTM) without polluting vendor-neutral `01_Requirements`.
             * Usage: Attach `@SlReqSetBinding` to the Design Revision binding root and
             * `@SlReqLinkBinding` to bound components (`implements`) and verification cases (`verifies`).
             */
            private import ScalarValues::*;

            enum def SlReqTypeKind {
                doc
                /* Requirement category inside a MathWorks Requirements Toolbox `.slreqx` set. */
                enum functional;
                enum safetyGoal;
                enum functionalSafety;
                enum technicalSafety;
                enum systemRequirement;
                enum stakeholderRequirement;
                enum informational;
            }

            enum def SlReqLinkKind {
                doc
                /* Requirements Toolbox link stereotype (`slreq.createLink` type). */
                enum implements;
                enum verifies;
                enum refines;
                enum derives;
                enum relatesTo;
            }

            enum def SlReqSyncDirectionKind {
                doc
                /* Synchronization direction between SysML v2 requirements and `.slreqx`. */
                enum sysmlToSlreqx;
                enum bidirectional;
                enum slreqxReferenceOnly;
            }

            metadata def SlReqSetBinding {
                doc
                /* Purpose: Binds a MathWorks Requirements Toolbox requirement set (`.slreqx`) and
                 * optional link set (`.slmx`) to a concrete Design Revision binding root, naming
                 * the SysML v2 requirement packages to import for automated RTM and coverage reports.
                 * Usage: Attach to the MathWorks-bound Design Revision root (`sampleRevA_MathWorks`).
                 */
                attribute reqSetFileName : String;
                attribute linkSetFileName : String [0..1];
                attribute reqSetName : String;
                attribute sourceSysmlPackages : String [1..*];
                attribute syncDirection : SlReqSyncDirectionKind default
                    SlReqSyncDirectionKind::sysmlToSlreqx;
                attribute generateRtmReport : Boolean default true;
            }

            metadata def SlReqLinkBinding {
                doc
                /* Purpose: Creates typed Requirements Toolbox traceability links (`implements`,
                 * `verifies`, `refines`, etc.) between a System Composer component, Stateflow chart,
                 * or Simulink Test case and one or more requirement IDs in `.slreqx`.
                 * Usage: Attach to bound components (`implements`) or verification cases (`verifies`).
                 */
                attribute reqSetFileName : String;
                attribute linkKind : SlReqLinkKind;
                attribute requirementIds : String [1..*];
                attribute sourceArtifact : String [0..1];
                attribute rationale : String [0..1];
            }
        } // package RequirementsToolboxMapping
    } // library package MathWorksSemanticLibrary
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
} // package EgasArch_Root
