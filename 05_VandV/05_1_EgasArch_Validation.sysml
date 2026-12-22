package EgasArch_Val_Validation {
    doc
    /* Reusable ISO 26262-4 Clause 8 / SPES 2020 Validation templates (`verification def`)
     * validating `SG-01` and `Shr-01`..`05` independently of concrete design revisions.
     * Each runtime validation template accepts `designRev : EgasDesignRevision` and evaluates
     * simulation-observed outputs against fixed catalog criteria. Concrete execution cases
     * for `SampleRevA` (and future `RevB`/`RevC`) are instantiated in `EgasArch_RevA_Campaign`. */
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
         * quantitatively against fixed `SafetyTargets` thresholds. */
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest);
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
             * and log FTTI, safe-state entry, optical warning, and peak excess torque. */
            @VerificationMethod {
                kind = (VerificationMethodKind::test, VerificationMethodKind::analyze);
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
            itemId = ("EGAS-e83", "EGAS-e87");
        }
    }

    // =========================================================================
    // 2. Nominal & Process Stakeholder Requirement Validation Templates (Shr-01 ~ Shr-05)
    // =========================================================================
    verification def <'VAL-SHR01-DEF'> SteadyStatePrecisionValidation {
        doc
        /* Reusable dynamometer demonstration template (`VAL-SHR01-DEF`) validating steady-state
         * torque tracking error (`<= steadyStateTrackingLimit`) and transient overshoot
         * (`<= maxOvershootLimit`). */
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest);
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
         * plus clean restoration of driver demand. */
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest);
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
         * verifying air/fuel command latency `<= pedalResponseBudget` while preserving safety priority. */
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest);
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
         * products (`Shr-04`, `EGAS-e90`). Explicitly excluded from `SimulinkTest` binding. */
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
         * response latency `<= interventionResponseBudget`, and recovery (`Shr-05`, EGAS 10.1.2.4). */
        @ToolingBinding {
            targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest);
            role = ToolArtifactRole::faultInjectionScenario;
        }
        subject egasSystem :> egasContext.egas;
        objective {
            verify BrakeOverrideRequirement;
        }

        in ref designRev : EgasDesignRevision [1];
        in attribute testVehicleSpeed : SpeedQuantity = designRev.plantContract.nominalTestVehicleSpeed;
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
            itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247");
        }
    }
} // package EgasArch_Val_Validation
