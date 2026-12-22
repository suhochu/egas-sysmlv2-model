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
