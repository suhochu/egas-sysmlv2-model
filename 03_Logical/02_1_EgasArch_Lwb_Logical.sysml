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
            ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer, ToolTargetKind::FormalReasoner,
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

            connection l1DemandToReactChannel connect l1Control.demandOut to l2Reaction.demandIn;
            connection safeDemandToOutChannel connect l2Reaction.safeDemandOut to l2Output.demandIn;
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
            from accelerationPedal.pedalOutput.pedalPosition to ecu.accelerationInput.pedalPosition;
        flow of ThrottleControlCommand
            from ecu.throttleControl.command to throttleValve.throttleControl.command;
        flow of ThrottlePositionFeedback
            from throttleValve.throttleControl.feedback to ecu.throttleControl.feedback;
    }

    // =========================================================================
    // Functional-to-Logical Allocations: FV Black Box (UF-01 ~ UF-15, 15/15)
    // =========================================================================
    allocation uf01 : Allocation allocate egasUf.torqueComparison to logicalEgasWb.ecu.l2Monitor;
    allocation uf02 : Allocation allocate egasUf.excessConfirmation to logicalEgasWb.ecu.l2Monitor;
    allocation uf03 : Allocation
        allocate egasUf.safeStateEnforcement to logicalEgasWb.ecu.l2Reaction;
    allocation uf04 : Allocation
        allocate egasUf.pedalSensorFaultDetection to logicalEgasWb.ecu.l1InputDiagnostics;
    allocation uf05 : Allocation allocate egasUf.limpHomeTorqueLimit to logicalEgasWb.ecu.l1Control;
    allocation uf06 : Allocation allocate egasUf.torqueArbitration to logicalEgasWb.ecu.l1Control;
    allocation uf07 : Allocation allocate egasUf.pedalOutputResponse to logicalEgasWb.ecu.l2Output;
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
        allocate egasUf.brakeAndCruiseSensorFaultDetection to logicalEgasWb.ecu.l1InputDiagnostics;
    allocation uf14 : Allocation allocate egasUf.pedalSensing to logicalEgasWb.accelerationPedal;
    allocation uf15 : Allocation
        allocate egasUf.throttleActuationAndSensing to logicalEgasWb.throttleValve;

    // =========================================================================
    // Functional-to-Logical Allocations: FV White Box (FN-01 ~ FN-26, 26/26)
    // =========================================================================
    allocation fn01 : Allocation
        allocate egasUfWb.torqueComparison.derivePermissibleTorque to logicalEgasWb.ecu.l2Monitor;
    allocation fn02 : Allocation
        allocate egasUfWb.torqueComparison.estimateActualTorque to logicalEgasWb.ecu.l2Monitor;
    allocation fn03 : Allocation
        allocate egasUfWb.torqueComparison.compareTorque to logicalEgasWb.ecu.l2Monitor;
    allocation fn04 : Allocation
        allocate egasUfWb.excessConfirmation.confirmExcessPersistence
        to logicalEgasWb.ecu.l2Monitor;
    allocation fn05 : Allocation
        allocate egasUfWb.excessConfirmation.issueSafeStateRequest to logicalEgasWb.ecu.l2Monitor;
    allocation fn06 : Allocation
        allocate egasUfWb.safeStateEnforcement.forceSafeStateDemand to logicalEgasWb.ecu.l2Reaction;
    allocation fn07 : Allocation
        allocate egasUfWb.safeStateEnforcement.raiseDriverWarning to logicalEgasWb.ecu.l2Reaction;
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
        allocate egasUfWb.torqueArbitration.arbitrateTorquePriority to logicalEgasWb.ecu.l1Control;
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
        allocate egasUfWb.pedalSensing.acquireDualPedalChannels to logicalEgasWb.accelerationPedal;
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
        ref :>> channels = (logicalEgasWb.ecu.l3QnaChannel, logicalEgasWb.ecu.l3ShutOffChannel,);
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
        :>> effect = "L2 actual-torque estimate and L2 output stage use the same wrong sensor data";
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
            logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction, logicalEgasWb.ecu.l2Output,
            logicalEgasWb.ecu.l3Monitor,
        );
        ref part :>> detectedByComponents = logicalEgasWb.ecu.l3Monitor;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e102", "EGAS-e339",); }
    }

    requirement indepL2FromL1 : FreedomFromInterference {
        doc
        /* Freedom-From-Interference (FFI) requirement isolating Level 2 (`l2Monitor`, `l2Reaction`) from Level 1 (`l1InputDiagnostics`, `l1Control`) on the shared ECU. */
        ref part :>> protectedPath = (logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction,);
        ref part :>> isolatedFrom = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
        );
        ref part :>> sharedResources = logicalEgasWb.ecu;
        ref :>> ffiChannels = (
            logicalEgasWb.ecu.l1DiagSafeReqToReactChannel, logicalEgasWb.ecu.l2SafeReqToCtrlChannel,
            logicalEgasWb.ecu.externalFaultChannel, logicalEgasWb.ecu.l1DemandToReactChannel,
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
        ref :>> ffiChannels = (logicalEgasWb.ecu.l3QnaChannel, logicalEgasWb.ecu.l3ShutOffChannel,);
        :>> demonstrated = false;
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e101", "EGAS-e111", "EGAS-e126", "EGAS-e127", "EGAS-e339",);
        }
    }
} // package EgasArch_Lwb_Logical
