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
            ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer, ToolTargetKind::SimulinkPlant,
            ToolTargetKind::FormalReasoner,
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
