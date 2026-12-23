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
            ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer, ToolTargetKind::SimulinkPlant,
            ToolTargetKind::StateflowChart, ToolTargetKind::SimulinkTest,
            ToolTargetKind::RequirementsToolbox,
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
                inputSignals = ("actualThrottleAngle", "fuelInjectorDriveCmd", "ignitionEnabled",);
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
                    sourceArtifact = "EGAS_ECU_SW/LC03_L2Monitor_SUD/SUD_L2_4_ExternalRequestGuard";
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
                    sourceArtifact = "EGAS_ECU_SW/LC03_L2Monitor_SUD/SUD_L2_5_ThrottleActuatorDiag";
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
            endSignalExpr = "ECU_SafeState == FuelCutOff && HW_PowerStage_fuelInjectorEnabled == 0";
            budgetParamName = "p1Frti";
            isPhysicalTorqueMetric = false;
            requirementId = "SYSR-21";
        }
        @SltTimingAssessmentBinding {
            metricName = "measuredFtti";
            startSignalExpr = "FLT03_Active == 1";
            endSignalExpr = "ECU_SafeState == FuelCutOff && HW_PowerStage_fuelInjectorEnabled == 0";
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
            endSignalExpr = "ECU_SafeState == FuelCutOff && HW_PowerStage_fuelInjectorEnabled == 0";
            budgetParamName = "p1Frti";
            isPhysicalTorqueMetric = false;
            requirementId = "SYSR-21";
        }
        @SltTimingAssessmentBinding {
            metricName = "measuredFtti";
            startSignalExpr = "FLT04_Active == 1";
            endSignalExpr = "ECU_SafeState == FuelCutOff && HW_PowerStage_fuelInjectorEnabled == 0";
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
