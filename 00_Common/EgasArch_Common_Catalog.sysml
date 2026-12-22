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
            @SourceRef { document = "Legacy SHR-08 (vehicle dynamics and ergonomics guidelines)"; }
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
            attribute derivedL3MaxWindow : DurationQuantity = l3WrongAnswerThreshold * qnaCycleMax {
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
