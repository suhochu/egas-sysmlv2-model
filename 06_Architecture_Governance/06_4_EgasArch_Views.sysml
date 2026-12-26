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
                    MetadataUsageTag(baseViewElement, "EgasItemSafetyMechanism", NameType::name),
                    "smId",
                    NameType::name
                );
                attribute :>> featureRepresentation :> ColRep::featureValue;
            }
            view Level :> columnViews {
                :>> columnFeature = NamedUsage(
                    MetadataUsageTag(baseViewElement, "EgasItemSafetyMechanism", NameType::name),
                    "monitoringLevel",
                    NameType::name
                );
                attribute :>> featureRepresentation :> ColRep::featureValue;
            }
            view Kind :> columnViews {
                :>> columnFeature = NamedUsage(
                    MetadataUsageTag(baseViewElement, "EgasItemSafetyMechanism", NameType::name),
                    "kind",
                    NameType::name
                );
                attribute :>> featureRepresentation :> ColRep::featureValue;
            }
            view Category :> columnViews {
                :>> columnFeature = NamedUsage(
                    MetadataUsageTag(baseViewElement, "EgasItemSafetyMechanism", NameType::name),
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
