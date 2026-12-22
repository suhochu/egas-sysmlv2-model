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
            ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer, ToolTargetKind::SimulinkPlant,
            ToolTargetKind::FormalReasoner,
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
