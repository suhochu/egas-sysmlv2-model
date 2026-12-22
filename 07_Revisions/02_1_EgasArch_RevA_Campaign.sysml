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
