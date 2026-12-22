package EgasArch_Scn_Scenario {
    doc
    /* Black-box operational and safety use cases (UC_Common, UC1 through UC5) defining port-to-port boundary interactions, temporal ordering, and formal Assume/Require timing/state contracts for the EGAS system. Operationalizes Stakeholder Requirements (SHRs) and Functional Safety Requirements (FSRs) into observable boundary scenarios with explicit Preconditions, Invariants, Postconditions, and FDTI/FRTI/FTTI timing budgets before internal decomposition. */
    private import ScalarValues::*;
    private import Occurrences::Occurrence;
    private import Time::TimeOf;
    private import EgasArch_Common_Foundation::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Common_Catalog::SafetyTargets::*;
    private import EgasArch_Common_Catalog::RequirementTargets::*;
    private import EgasArch_Needs_Stakeholder::Driver;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Beh_Behavior::*;
    private import SI::*;

    @AbstractionScope {
        fidelity = FidelityLevel::executableBehavioral;
        excludedDomains = ExclusionDomainKind::continuousPlantPhysics;
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::SimulinkTest);
        role = ToolArtifactRole::faultInjectionScenario;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::simulationBoundary;
        requiresExternalValidation = true;
    }

    // Precondition, Postcondition, Invariant, and #nominalUC are imported from
    // SystemArchitectureSemanticLibrary::ScenariosAndContracts;
    // FDTI/FRTI/FTTI constraints and #safeUC are imported from FunctionalSafetySemanticLibrary.

    // -------------------------------------------------------------------------
    // UC_Common: Safe State Transition & Driver Warning (FRTI Scope)
    // -------------------------------------------------------------------------
    #safeUC use case <UC_Common> transitionToSafeState {
        subject egasSystem :> egasContext.egas {
            event occurrence safeAirSent;
            event occurrence safeFuelSent;
            event occurrence driverWarningSent;
        }
        actor engine :> egasContext.engine {
            event occurrence safeAirReceived;
        }
        actor fuelSystem :> egasContext.fuelSystem {
            event occurrence safeFuelReceived;
        }
        actor dashboard :> egasContext.dashboard {
            event occurrence driverWarningReceived;
        }

        // Boundary trigger & stage parameters from parent #safeUC use case (UC4 / UC5)
        in ref faultConfirmed : Occurrence;
        in attribute ucCutOffRequired : Boolean;

        // Black-box milestone marking completion of transition into the safe state
        event occurrence safeStateReached;

        // FRTI: elapsed time from fault confirmation until safe-state transition completes
        out attribute actualFrti : DurationQuantity =
            TimeOf(safeStateReached) - TimeOf(faultConfirmed);

        // 1. Boundary Messages (Lifeline Event-to-Event)
        message safeAirOutput of IntakeAirFlow
            from egasSystem.safeAirSent to engine.safeAirReceived;
        message safeFuelOutput of FuelIgnitionCommand
            from egasSystem.safeFuelSent to fuelSystem.safeFuelReceived;
        message driverWarningOutput of DashboardWarning
            from egasSystem.driverWarningSent to dashboard.driverWarningReceived;

        // 2. Temporal Ordering (Fault Confirmation -> Safe-State Outputs -> Safe State Reached)
        first faultConfirmed then egasSystem.safeAirSent;
        first faultConfirmed then egasSystem.safeFuelSent;
        first faultConfirmed then egasSystem.driverWarningSent;
        first egasSystem.safeAirSent then safeStateReached;
        first egasSystem.safeFuelSent then safeStateReached;
        first egasSystem.driverWarningSent then safeStateReached;

        // 3. FRTI Completion Bound
        assert constraint frtiCompletionBound {
            TimeOf(safeStateReached) >= TimeOf(egasSystem.behavior.safeState.start)
        }

        objective reachSafeStateObjective {
            doc
            /* Complete transition to the applicable safe state and warn the driver within FRTI. */
            assume constraint inv_systemOperational : Invariant {
                doc
                /* EGAS power supply and safety reaction paths remain operational. */
                isInState(egasSystem.behavior)
            }
            require constraint post_safeStateReached : Postcondition {
                (ucCutOffRequired implies
                    (isInState(egasSystem.behavior.safeState.fuelCutOff) or
                        isInState(egasSystem.behavior.safeState.fullCutOff))) and
                (not ucCutOffRequired implies
                    isInState(egasSystem.behavior.safeState.torqueLimited))
            }
            require constraint post_frtiWithinBudget : FrtiConstraint {
                in :>> measuredFrti = actualFrti;
                in :>> maxFrti = frtiBudget;
            }
        }
    }

    // -------------------------------------------------------------------------
    // UC1: Deliver Driver Torque (Nominal: normalDriving.driverDemand)
    // -------------------------------------------------------------------------
    #nominalUC use case <UC1> deliverDriverTorque {
        subject egasSystem :> egasContext.egas {
            event occurrence pedalReceived;
            event occurrence engineSensorReceived;
            event occurrence airFlowSent;
            event occurrence fuelCommandSent;

            first pedalReceived then airFlowSent;
            first engineSensorReceived then airFlowSent;
            first pedalReceived then fuelCommandSent;
            first engineSensorReceived then fuelCommandSent;
        }
        actor driver : Driver {
            event occurrence pedalSent;
        }
        actor engine :> egasContext.engine {
            event occurrence sensorSent;
            event occurrence airFlowReceived;

            first sensorSent then airFlowReceived;
        }
        actor fuelSystem :> egasContext.fuelSystem {
            event occurrence fuelCommandReceived;
        }

        // Externally observable steady-state torque tracking error
        attribute steadyStateTrackingError : PercentQuantity;

        // 1. Boundary Messages (Lifeline Event-to-Event)
        message pedalInput of DriverPedalActuation
            from driver.pedalSent to egasSystem.pedalReceived;
        message engineSensorInput of EngineSensorData
            from engine.sensorSent to egasSystem.engineSensorReceived;
        message airFlowOutput of IntakeAirFlow
            from egasSystem.airFlowSent to engine.airFlowReceived;
        message fuelCommandOutput of FuelIgnitionCommand
            from egasSystem.fuelCommandSent to fuelSystem.fuelCommandReceived;

        objective deliverDriverTorqueObjective {
            doc
            /* Nominal black-box capability: respond to the driver's accelerator pedal input by delivering air and fuel/ignition commands accurately and within the pedal response budget (Shr-01, Shr-03). */
            assume constraint pre_drivingMode : Precondition {
                isInState(egasSystem.behavior.normalDriving.driverDemand)
            }
            require constraint post_nominalDelivery : Postcondition {
                TimeOf(airFlowOutput) - TimeOf(pedalInput.endShot) <= pedalResponseBudget and
                TimeOf(fuelCommandOutput) - TimeOf(pedalInput.endShot) <= pedalResponseBudget and
                steadyStateTrackingError <= steadyStateTrackingLimit
            }
        }

        dependency uc1RefinesShrs
            from deliverDriverTorque
            to SteadyStatePrecisionRequirement, PedalResponseRequirement;
    }

    // -------------------------------------------------------------------------
    // UC2: Override Torque on Brake (Nominal: normalDriving.brakeOverride)
    // -------------------------------------------------------------------------
    #nominalUC use case <UC2> overrideTorqueOnBrake {
        subject egasSystem :> egasContext.egas {
            event occurrence pedalReceived;
            event occurrence ccRequestReceived;
            event occurrence brakeReceived;
            event occurrence engineSensorReceived;
            event occurrence airFlowSent;
            event occurrence fuelCommandSent;

            first pedalReceived then airFlowSent;
            first ccRequestReceived then airFlowSent;
            first brakeReceived then airFlowSent;
            first engineSensorReceived then airFlowSent;
            first pedalReceived then fuelCommandSent;
            first ccRequestReceived then fuelCommandSent;
            first brakeReceived then fuelCommandSent;
            first engineSensorReceived then fuelCommandSent;
        }
        actor driver : Driver {
            event occurrence pedalSent;
            event occurrence brakePedalPressed;
        }
        actor ccLever :> egasContext.ccLever [0..1] {
            event occurrence ccRequestSent;
        }
        actor brake :> egasContext.brake {
            event occurrence brakePedalReceived;
            event occurrence brakePositionSent;

            first brakePedalReceived then brakePositionSent;
        }
        actor engine :> egasContext.engine {
            event occurrence sensorSent;
            event occurrence airFlowReceived;

            first sensorSent then airFlowReceived;
        }
        actor fuelSystem :> egasContext.fuelSystem {
            event occurrence fuelCommandReceived;
        }

        // 1. Boundary Messages (Lifeline Event-to-Event)
        message pedalInput of DriverPedalActuation
            from driver.pedalSent to egasSystem.pedalReceived;
        message ccRequestInput of CruiseControlRequest
            from ccLever.ccRequestSent to egasSystem.ccRequestReceived;
        message pressBrakePedal of DriverBrakeActuation
            from driver.brakePedalPressed to brake.brakePedalReceived;
        message brakeInput of BrakePedalPosition
            from brake.brakePositionSent to egasSystem.brakeReceived;
        message engineSensorInput of EngineSensorData
            from engine.sensorSent to egasSystem.engineSensorReceived;
        message airFlowOutput of IntakeAirFlow
            from egasSystem.airFlowSent to engine.airFlowReceived;
        message fuelCommandOutput of FuelIgnitionCommand
            from egasSystem.fuelCommandSent to fuelSystem.fuelCommandReceived;

        // 2. Release Ordering
        first egasSystem.airFlowSent then egasSystem.interventionReleased;
        first egasSystem.fuelCommandSent then egasSystem.interventionReleased;

        objective overrideTorqueOnBrakeObjective {
            doc
            /* Nominal arbitration capability: while the driver requests propulsion by accelerator pedal (or cruise control) and operates the service brake, give brake priority, limit propulsion power within the intervention response budget, and return to driver demand on release (Shr-05). */
            assume constraint pre_normalDriving : Precondition {
                isInState(egasSystem.behavior.normalDriving)
            }
            require constraint post_brakeOverrideResponse : Postcondition {
                TimeOf(airFlowOutput) - TimeOf(brakeInput.endShot) <= interventionResponseBudget and
                TimeOf(fuelCommandOutput) - TimeOf(brakeInput.endShot) <=
                interventionResponseBudget and
                isInState(egasSystem.behavior.normalDriving.driverDemand)
            }
        }

        dependency uc2RefinesShr05 from overrideTorqueOnBrake to BrakeOverrideRequirement;
    }

    // -------------------------------------------------------------------------
    // UC3: Handle External Torque Intervention (Nominal: normalDriving.externalIntervention)
    // -------------------------------------------------------------------------
    #nominalUC use case <UC3> handleExternalTorqueIntervention {
        subject egasSystem :> egasContext.egas {
            event occurrence externalRequestReceived;
            event occurrence engineSensorReceived;
            event occurrence airFlowSent;
            event occurrence fuelCommandSent;

            first externalRequestReceived then airFlowSent;
            first engineSensorReceived then airFlowSent;
            first externalRequestReceived then fuelCommandSent;
            first engineSensorReceived then fuelCommandSent;
        }
        actor externalEcu :> egasContext.externalEcu {
            event occurrence externalRequestSent;
        }
        actor engine :> egasContext.engine {
            event occurrence sensorSent;
            event occurrence airFlowReceived;

            first sensorSent then airFlowReceived;
        }
        actor fuelSystem :> egasContext.fuelSystem {
            event occurrence fuelCommandReceived;
        }

        // 1. Boundary Messages (Lifeline Event-to-Event)
        message externalRequestInput of TorqueInterventionRequest
            from externalEcu.externalRequestSent to egasSystem.externalRequestReceived;
        message engineSensorInput of EngineSensorData
            from engine.sensorSent to egasSystem.engineSensorReceived;
        message airFlowOutput of IntakeAirFlow
            from egasSystem.airFlowSent to engine.airFlowReceived;
        message fuelCommandOutput of FuelIgnitionCommand
            from egasSystem.fuelCommandSent to fuelSystem.fuelCommandReceived;

        // 2. Release Ordering
        first egasSystem.airFlowSent then egasSystem.interventionReleased;
        first egasSystem.fuelCommandSent then egasSystem.interventionReleased;

        objective handleExternalTorqueInterventionObjective {
            doc
            /* Nominal arbitration capability: upon a valid torque reduction request from an external ECU (e.g., ESP, TCU, AC), reduce air and fuel/ignition commands within the intervention response budget and return to driver demand once released (Shr-02). */
            assume constraint pre_normalDriving : Precondition {
                isInState(egasSystem.behavior.normalDriving)
            }
            require constraint post_externalReductionResponse : Postcondition {
                TimeOf(airFlowOutput) - TimeOf(externalRequestInput.endShot) <=
                interventionResponseBudget and
                TimeOf(fuelCommandOutput) - TimeOf(externalRequestInput.endShot) <=
                interventionResponseBudget and
                isInState(egasSystem.behavior.normalDriving.driverDemand)
            }
        }

        dependency uc3RefinesShr02
            from handleExternalTorqueIntervention
            to TorqueInterventionRequirement;
    }

    // -------------------------------------------------------------------------
    // UC4: Protect Against Faulty External Torque Request (Safety: FSR-04)
    // -------------------------------------------------------------------------
    #safeUC use case <UC4> protectExternalTorqueRequest {
        subject egasSystem :> egasContext.egas {
            event occurrence externalRequestReceived;
            event occurrence faultDetected;
            event occurrence safeStateTriggered;

            first externalRequestReceived then faultDetected;
            first faultDetected then safeStateTriggered;
        }
        actor externalEcu :> egasContext.externalEcu {
            event occurrence externalRequestSent;
        }

        :>> ftti = sg01Ftti;
        :>> fdtiBudget = p1Fdti;
        :>> frtiBudget = p1Frti;

        // FDTI measurement: faulty external torque-increasing request arrival -> fault confirmed
        attribute actualFdti : DurationQuantity =
            TimeOf(egasSystem.externalRequestFault) - TimeOf(externalRequestInput.endShot);

        // 1. Boundary Message (Lifeline Event-to-Event with Named Payload for Fault Condition)
        message externalRequestInput of faultyRequest : TorqueInterventionRequest
            from externalEcu.externalRequestSent to egasSystem.externalRequestReceived;
        message callTransitionToSafeState
            from egasSystem.faultDetected to egasSystem.safeStateTriggered;

        // 2. Included Safe-State Transition (FRTI Scope -> Stage 1 TorqueLimited)
        include use case enterSafeState :> transitionToSafeState {
            subject :>> egasSystem;
            :>> ftti = protectExternalTorqueRequest.ftti;
            :>> frtiBudget = protectExternalTorqueRequest.frtiBudget;
            in :>> faultConfirmed = egasSystem.externalRequestFault;
            in :>> ucCutOffRequired = false;
        }

        // 3. Temporal Ordering (Faulty External Request -> Fault Detected/Confirmed -> UC_Common)
        first egasSystem.externalRequestReceived then egasSystem.externalRequestFault;
        first egasSystem.externalRequestFault then enterSafeState;

        objective protectExternalTorqueRequestObjective {
            doc
            /* Safety capability (FDTI + Included FRTI -> FTTI): detect a faulty, corrupted, or missing torque-increasing request from an external ECU (transmission path / actuality check) within FDTI, inhibit the request, and transition to safeState.torqueLimited via UC_Common within FTTI (FSR-04). */
            assume constraint inv_systemOperational : Invariant {
                doc
                /* The EGAS system remains operational throughout fault detection and transition. */
                isInState(egasSystem.behavior)
            }
            assume constraint pre_normalDriving : Precondition {
                isInState(egasSystem.behavior.normalDriving)
            }
            assume constraint pre_faultyTorqueIncreasingRequest : Precondition {
                doc
                /* External ECU sends a torque-increasing request (requestedTorqueDelta > 0) with a transmission-path, plausibility, or actuality fault (FSR-04). */
                externalRequestInput.faultyRequest.requestedTorqueDelta > 0 [N * m]
            }
            require constraint post_externalFaultFdti : FdtiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> maxFdti = fdtiBudget;
            }
            require constraint post_externalFaultFtti : FttiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> measuredFrti = enterSafeState.actualFrti;
                in :>> maxFtti = ftti;
            }
            require constraint post_torqueLimitedEntered : Postcondition {
                doc
                /* Faulty external torque-increasing request is inhibited and EGAS enters Stage 1 safe state (torqueLimited) without delivering unintended torque. */
                isInState(egasSystem.behavior.safeState.torqueLimited)
            }
        }

        dependency uc4RefinesFsr04
            from protectExternalTorqueRequest
            to fsr04_ExternalTorqueRequestProtection;
    }

    // -------------------------------------------------------------------------
    // UC5: Monitor and Protect Against Unintended Acceleration (Safety: FSR-01~03, 05~07)
    // -------------------------------------------------------------------------
    #safeUC use case <UC5> monitorAndProtectTorque {
        subject egasSystem :> egasContext.egas {
            event occurrence pedalReceived;
            event occurrence brakeReceived;
            event occurrence ccRequestReceived;
            event occurrence engineSensorReceived;
            event occurrence faultDetected;
            event occurrence safeStateTriggered;

            first pedalReceived then faultDetected;
            first brakeReceived then faultDetected;
            first ccRequestReceived then faultDetected;
            first engineSensorReceived then faultDetected;
            first faultDetected then safeStateTriggered;
        }
        actor driver : Driver {
            event occurrence pedalSent;
        }
        actor brake :> egasContext.brake {
            event occurrence brakePositionSent;
        }
        actor ccLever :> egasContext.ccLever [0..1] {
            event occurrence ccRequestSent;
        }
        actor engine :> egasContext.engine {
            event occurrence sensorSent;
        }

        :>> ftti = sg01Ftti;
        :>> fdtiBudget = p1Fdti;
        :>> frtiBudget = p1Frti;

        // Black-box observable fault lifecycle events & severity input for FDTI measurement
        in attribute cutOffRequired : Boolean;
        event occurrence faultOnset;
        event occurrence confirmedFault;

        attribute actualFdti : DurationQuantity = TimeOf(confirmedFault) - TimeOf(faultOnset);

        // 1. Boundary Messages & Safe-State Delegation Trigger
        message pedalInput of DriverPedalActuation
            from driver.pedalSent to egasSystem.pedalReceived;
        message brakeInput of BrakePedalPosition
            from brake.brakePositionSent to egasSystem.brakeReceived;
        message ccRequestInput of CruiseControlRequest
            from ccLever.ccRequestSent to egasSystem.ccRequestReceived;
        message engineSensorInput of EngineSensorData
            from engine.sensorSent to egasSystem.engineSensorReceived;
        message callTransitionToSafeState
            from egasSystem.faultDetected to egasSystem.safeStateTriggered;

        // 2. Included Safe-State Transition (FRTI Scope)
        include use case enterSafeState :> transitionToSafeState {
            subject :>> egasSystem;
            :>> ftti = monitorAndProtectTorque.ftti;
            :>> frtiBudget = monitorAndProtectTorque.frtiBudget;
            in :>> faultConfirmed = monitorAndProtectTorque.confirmedFault;
            in :>> ucCutOffRequired = monitorAndProtectTorque.cutOffRequired;
        }

        // 3. Temporal Ordering (Inputs -> Fault Onset -> Fault Confirmed -> Safe-State Call -> UC_Common)
        first egasSystem.pedalReceived then faultOnset;
        first egasSystem.engineSensorReceived then faultOnset;
        first faultOnset then confirmedFault;
        first confirmedFault then egasSystem.faultDetected;
        first egasSystem.safeStateTriggered then enterSafeState;

        objective protectAgainstUnintendedAccelerationObjective {
            doc
            /* Core safety capability (FDTI + Included FRTI -> FTTI): prevent unintended vehicle acceleration under sensor, actuator, torque-excess, or controller faults by confirming the fault within FDTI and delegating the safe-state transition to UC_Common (FRTI), so that FDTI + FRTI <= FTTI (FSR-01~03, 05~07). */
            assume constraint inv_systemOperational : Invariant {
                doc
                /* The EGAS system remains operational with independent monitoring active. */
                isInState(egasSystem.behavior)
            }
            assume constraint pre_monitoringActive : Precondition {
                isInState(egasSystem.behavior.normalDriving)
            }
            require constraint post_faultDetectionFdti : FdtiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> maxFdti = fdtiBudget;
            }
            require constraint post_safeStateWithinFtti : FttiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> measuredFrti = enterSafeState.actualFrti;
                in :>> maxFtti = ftti;
            }
            require constraint post_safeStateEntered : Postcondition {
                isInState(egasSystem.behavior.safeState)
            }
        }

        dependency uc5RefinesFsrs
            from monitorAndProtectTorque
            to
                fsr01_PedalSensorPlausibility,
                fsr02_ThrottleSensorPlausibility,
                fsr03_SensorSystemFaultDetection,
                fsr05_ActuatorErrorDetection,
                fsr06_TorqueExcessSafeState,
                fsr07_FunctionControllerMonitoring;
    }
} // package EgasArch_Scn_Scenario
