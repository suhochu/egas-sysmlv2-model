package EgasArch_Ctx_Context {
    doc
    /* SPES 2020 Requirements Viewpoint operational context model defining the EGAS System of Interest (`egasContext.egas`), its 3 internal subsystems (`accelerationPedal`, `ecu`, `throttleValve`), 8 external boundary ports, 7 external actors, top-level vehicle/safe states, and context-level item flows aligned with EGAS v6.0 Fig 1. Fixes the authoritative system boundary and subject targets (`egas`, `accelerationPedal`, `ecu`, `throttleValve`) inherited by all requirements, use cases, functional models, and logical black-box/white-box architectures. */
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Needs_Stakeholder::Driver;
    private import EgasArch_Beh_Behavior::*;
    private import EgasArch_Common_Foundation::*;

    @AbstractionScope {
        fidelity = FidelityLevel::logicalDiscrete;
        excludedDomains = (
            ExclusionDomainKind::continuousPlantPhysics, ExclusionDomainKind::manufacturingService,
        );
    }
    @ToolingBinding {
        targets = (ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer,);
        role = ToolArtifactRole::architectureStructure;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::simulationBoundary;
        requiresExternalValidation = true;
    }

    // Port Definitions (Reused 2+ times within EgasArch_Ctx_Context)

    port def AccelerationInputPort {
        doc
        /* Internal EGAS port carrying dual-channel pedal position (`PVS1`, `PVS2`) from `accelerationPedal` to `ecu`. */
        in item pedalPosition : AccelerationPedalPosition;
    }

    port def ThrottleControlPort {
        doc
        /* Bidirectional internal EGAS port between `ecu` and `throttleValve` carrying `out command` (`ThrottleControlCommand`) and `in feedback` (`TPS1`/`TPS2`). */
        out item command : ThrottleControlCommand;
        in item feedback : ThrottlePositionFeedback;
    }

    port def CruiseControlPort {
        doc
        /* Boundary port receiving optional cruise control lever requests from `ccLever` into `ecu` (EGAS v6.0 Fig 1). */
        in item ccRequest : CruiseControlRequest;
    }

    port def BrakeInputPort {
        doc
        /* Boundary port receiving redundant brake pressure and switch signals (`BrakePedalPosition`) from `brake` into `ecu`. */
        in item brakePosition : BrakePedalPosition;
    }

    port def SensorInputPort {
        doc
        /* Boundary port receiving physical engine sensor data (`engineSpeed`, `intakeAirMassFlow`) from `engine` into `ecu`. */
        in item engineSensor : EngineSensorData;
    }

    port def TorqueInterventionPort {
        doc
        /* Boundary port receiving E2E-protected `TorqueInterventionRequest` messages from external ECUs (TCU, ESP, AC) into `ecu`. */
        in item torqueRequest : TorqueInterventionRequest;
    }

    port def AirIntakePort {
        doc
        /* Boundary port outputting regulated `IntakeAirFlow` from `throttleValve` to `engine`. */
        out item airFlow : IntakeAirFlow;
    }

    port def FuelCommandPort {
        doc
        /* Boundary port outputting `FuelIgnitionCommand` from `ecu` to `fuelSystem`. */
        out item fuelCommand : FuelIgnitionCommand;
    }

    port def DashboardPort {
        doc
        /* Boundary port outputting optical `DashboardWarning` signals from `ecu` to `dashboard` HMI (EGAS_e52). */
        out item warning : DashboardWarning;
    }

    // Top-level Vehicle States (SafeState imported from FunctionalSafetySemanticLibrary::Types)
    state def OffState {
        doc
        /* Top-level vehicle/EGAS inactive state (ignition off, engine stopped). */
    }
    state def DrivingState {
        doc
        /* Top-level nominal operational state covering fault-free driver demand, external torque reduction, and brake override. */
    }
    state def TorqueLimited :> SafeState {
        doc
        /* Stage 1 Safe State (Limp-Home): Caps torque <= 50 N*m while keeping low-speed drivability. */
    }
    state def FuelCutOff :> SafeState {
        doc
        /* Stage 2 Safe State (L2 SW ICO): Cuts fuel injection when throttle/air-path control is lost. */
    }
    state def FullCutOff :> SafeState {
        doc
        /* Stage 3 Safe State (L3 HW Shut-Off): Independent ASIC cuts power stage and latches engine stop. */
    }

    // System Context Usage (EGAS-System + External Environment, EGAS v6.0 Fig 1)
    part egasContext {
        doc
        /* Operational system context aligned with EGAS v6.0 Fig 1, connecting the EGAS System of Interest (`egas`) to 7 external actors via 9 typed context-level item flows. Establishes a single unambiguous boundary shared across Requirements, Functional, and Logical viewpoints. */

        // System of Interest: EGAS-System (EGAS v6.0 Fig 1 dashed boundary)
        part egas {
            doc
            /* System of Interest (SoI) matching the EGAS v6.0 Fig 1 dashed boundary, exposing 8 external ports and composed of 3 internal subsystems (`accelerationPedal`, `ecu`, `throttleValve`) plus observable fault events and `EgasBehavior`. Defines the authoritative black-box boundary and Layer-0 subject for system-level requirements, scenarios, and V&V. */

            // System Boundary Ports
            port driverPedalInput : DriverPedalActuationPort;
            port cruiseControlInput : CruiseControlPort;
            port brakeInput : BrakeInputPort;
            port sensorInput : SensorInputPort;
            port torqueIntervention : TorqueInterventionPort;
            port airIntake : AirIntakePort;
            port fuelCommand : FuelCommandPort;
            port dashboardOutput : DashboardPort;
            port ignitionInput : IgnitionInputPort;
            port vehicleSpeedInput : VehicleSpeedPort;

            // Internal Subsystems (EGAS_e75~e77)
            part accelerationPedal {
                doc
                /* Internal EGAS subsystem (`EGAS_e75`, SReq-01) transducing mechanical driver pedal actuation into redundant dual-channel `PVS1`/`PVS2` signals for the ECU. Isolated as an SoI subsystem because EGAS v6.0 allocates `FSR-01` and `SYSR-16` directly to the pedal sensor assembly. */
                port driverInput : DriverPedalActuationPort;
                port pedalOutput : ~AccelerationInputPort;
            }

            part ecu {
                doc
                /* Internal EGAS Engine Control Unit subsystem (`EGAS_e76`, SReq-03–07) performing torque arbitration, diagnostics, and 3-Level Monitoring (L1/L2/L3). Primary computation and safety-reaction subsystem hosting most technical safety requirements and ECU-scoped verifications. */
                port torqueMonitor {
                    doc
                    /* Internal ECU observability port exposing `TorqueMonitorStatus` (permissible vs. actual torque and excess flag). */
                    out item monitorStatus : TorqueMonitorStatus;
                }
                port accelerationInput : AccelerationInputPort;
                port throttleControl : ThrottleControlPort;
                port cruiseControlInput : CruiseControlPort;
                port brakeInput : BrakeInputPort;
                port sensorInput : SensorInputPort;
                port torqueIntervention : TorqueInterventionPort;
                port fuelCommand : FuelCommandPort;
                port dashboardOutput : DashboardPort;
                port ignitionInput : IgnitionInputPort;
                port vehicleSpeedInput : VehicleSpeedPort;
            }

            part throttleValve {
                doc
                /* Internal EGAS subsystem (`EGAS_e77`, SReq-02) actuating intake airflow per ECU commands and returning redundant dual-channel `TPS1`/`TPS2` feedback. Isolated as an SoI subsystem because EGAS v6.0 allocates `FSR-02` and `SYSR-17` directly to the throttle valve assembly. */
                port throttleControl : ~ThrottleControlPort;
                port airIntake : AirIntakePort;
            }

            // Boundary Port Delegations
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

            // Internal Subsystem Interconnections (Fig 1)
            connect accelerationPedal.pedalOutput to ecu.accelerationInput;
            connect ecu.throttleControl to throttleValve.throttleControl;

            // Observable System Fault / Mode Events
            event occurrence unintendedAcceleration : UnintendedAccelerationEvent;
            event occurrence sensorOrActuatorFault : SensorOrActuatorFaultEvent;
            event occurrence externalRequestFault : ExternalRequestFaultEvent;
            event occurrence controllerFault : ControllerFaultEvent;
            event occurrence interventionReleased : InterventionReleasedEvent;

            exhibit state behavior : EgasBehavior;
        }

        // External Actors / Systems (Outside EGAS-System Boundary, Fig 1)
        part driver : Driver;

        part ccLever [0..1] {
            doc
            /* Optional external cruise control lever actor (EGAS v6.0 Fig 1). */
            port ccOutput : ~CruiseControlPort;
        }

        part brake {
            doc
            /* External vehicle brake system/switch actor converting driver brake actuation into `BrakePedalPosition` (EGAS v6.0 Fig 1). */
            port driverInput : DriverBrakeActuationPort;
            port brakeOutput : ~BrakeInputPort;
        }

        part externalEcu {
            doc
            /* External vehicle ECU actor (e.g., TCU, ESP, AC, ACC) issuing torque intervention requests and vehicle speed over CAN (EGAS v6.0 Fig 1). */
            port requestOutput : ~TorqueInterventionPort;
            port vehicleSpeedOutput : ~VehicleSpeedPort;
        }

        part ignitionSwitch {
            doc
            /* External physical Terminal 15 ignition switch actor supplying ignition on/off state (`SYSR-19`). */
            port ignitionOutput : ~IgnitionInputPort;
        }

        part engine {
            doc
            /* External combustion engine and torque-affecting sensor actor receiving `IntakeAirFlow` and supplying `EngineSensorData` (EGAS v6.0 Fig 1). */
            port sensorOutput : ~SensorInputPort;
            port airInput : ~AirIntakePort;
        }

        part fuelSystem {
            doc
            /* External fuel injection and ignition actuator system receiving `FuelIgnitionCommand` from `ecu` (EGAS v6.0 Fig 1). */
            port commandInput : ~FuelCommandPort;
        }

        part dashboard {
            doc
            /* External instrument cluster HMI actor displaying optical `DashboardWarning` alerts to the driver (EGAS_e52). */
            port warningInput : ~DashboardPort;
        }

        // Context-Level Item Flows
        flow of DriverPedalActuation
            from driver.P_pedalActuation.actuation to egas.driverPedalInput.actuation;
        flow of DriverBrakeActuation
            from driver.P_brakeActuation.actuation to brake.driverInput.actuation;
        flow of BrakePedalPosition
            from brake.brakeOutput.brakePosition to egas.brakeInput.brakePosition;
        flow of CruiseControlRequest
            from ccLever.ccOutput.ccRequest to egas.cruiseControlInput.ccRequest;
        flow of TorqueInterventionRequest
            from externalEcu.requestOutput.torqueRequest to egas.torqueIntervention.torqueRequest;
        flow of EngineSensorData
            from engine.sensorOutput.engineSensor to egas.sensorInput.engineSensor;
        flow of IntakeAirFlow from egas.airIntake.airFlow to engine.airInput.airFlow;
        flow of FuelIgnitionCommand
            from egas.fuelCommand.fuelCommand to fuelSystem.commandInput.fuelCommand;
        flow of DashboardWarning
            from egas.dashboardOutput.warning to dashboard.warningInput.warning;
        flow of IgnitionSignal
            from ignitionSwitch.ignitionOutput.ignition to egas.ignitionInput.ignition;
        flow of VehicleSpeedData
            from externalEcu.vehicleSpeedOutput.speedData to egas.vehicleSpeedInput.speedData;
    }
} // package EgasArch_Ctx_Context
