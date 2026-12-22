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
        ref deployedSm : PhysicalSafetyMechanismDeployment [1] = psm01_PedalPlausibilityLimpHome;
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
        ref deployedSm : PhysicalSafetyMechanismDeployment [1] = psm02_TorqueMonitoringSafeState;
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
            itemId = ("EGAS-e52", "EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441",);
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
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489",);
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
        ref deployedSm : PhysicalSafetyMechanismDeployment [1] = psm04_ExternalAndInputProtection;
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
            itemId = ("EGAS-e51", "EGAS-e107", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e508",);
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
            faultPvsDeviation, faultTorqueExcess, faultTpsPlausibility, faultThrottleActuatorStuck,
            faultExternalCan, faultControllerIntegrity,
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
