package EgasArch_Common_Signals {
    doc
    /* Authoritative signal and payload dictionary defining all EGAS system boundary signals (10), internal subsystem signals (3), and ECU internal monitoring/control signals (12). Enforces uniform, strongly-typed item flows across RV context/scenarios, FV action flows, and LV logical channels without embedding numeric thresholds or timing limits in signal definitions. */
    private import ISQ::*;
    private import ScalarValues::*;
    private import EgasArch_Common_Foundation::*;

    @AbstractionScope {
        fidelity = FidelityLevel::logicalDiscrete;
        excludedDomains = (
            ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::continuousPlantPhysics,
        );
    }
    @ToolingBinding {
        targets = (
            ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer, ToolTargetKind::SimulinkPlant,
        );
        role = ToolArtifactRole::interfaceBus;
    }

    // 1. System Boundary Signals (External Actors <-> EGAS-System, EGAS Fig 1)
    item def DriverPedalActuation {
        doc
        /* Mechanical/human accelerator pedal travel input from `driver` to `accelerationPedal` at the EGAS system boundary. */
        attribute accelerationPedalTravel : PercentQuantity;
    }

    item def DriverBrakeActuation {
        doc
        /* Mechanical/human service brake pedal travel input from `driver` to external `brake` system. */
        attribute brakePedalTravel : PercentQuantity;
    }

    item def CruiseControlRequest {
        doc
        /* Optional cruise control lever input (`active`, `cancelRequested`, optional `targetSpeed`) from `ccLever` to `ecu` (EGAS v6.0 Fig 1). */
        attribute active : Boolean;
        attribute cancelRequested : Boolean;
        attribute targetSpeed : SpeedQuantity [0..1];
    }

    item def BrakePedalPosition {
        doc
        /* Redundant brake system signal (`pressure`, `stopLightSwitchActive`, `brakeTestSwitchActive`) from `brake` to `ecu` (EGAS_e38, e198). */
        attribute pressure : PressureQuantity;
        attribute stopLightSwitchActive : Boolean;
        attribute brakeTestSwitchActive : Boolean;
    }

    item def EngineSensorData {
        doc
        /* Physical engine state feedback (`engineSpeed`, optional `intakeAirMassFlow`) from `engine` to `ecu` (EGAS_e137–e138). */
        attribute engineSpeed : AngularVelocityQuantity;
        attribute intakeAirMassFlow : MassFlowRateQuantity [0..1];
    }

    item def TorqueInterventionRequest {
        doc
        /* External ECU torque intervention frame (`requestedTorqueDelta`, `interventionType`, `aliveCounter`, `checksum`) from `externalEcu` (TCU, ESP, AC) to `ecu` (EGAS_e51, SReq-04). */
        attribute requestedTorqueDelta : TorqueQuantity;
        attribute interventionType : InterventionKind;
        attribute aliveCounter : Integer;
        attribute checksum : Integer;
    }

    item def IntakeAirFlow {
        doc
        /* Regulated intake air `massFlow` delivered from `throttleValve` to `engine` across the system boundary. */
        attribute massFlow : MassFlowRateQuantity;
    }

    item def FuelIgnitionCommand {
        doc
        /* Fuel injection and ignition actuation command (`injectionPulseWidth`) from `ecu` to `fuelSystem`. */
        attribute injectionPulseWidth : DurationQuantity;
    }

    item def DashboardWarning {
        doc
        /* Optical driver warning signal (`warningActive`) from `ecu` to `dashboard` HMI (EGAS_e52). */
        attribute warningActive : Boolean;
    }

    item def IgnitionSignal {
        doc
        /* Physical ignition switch status (`terminal15On`) used to trigger independent safe engine stop on ignition-off (EGAS SReq-06, `SYSR-19`). */
        attribute terminal15On : Boolean;
    }

    item def VehicleSpeedData {
        doc
        /* Vehicle longitudinal speed feedback (`vehicleSpeed`) used to determine moving-vehicle brake-override condition (`Shr-05`, `val-Shr-05`). */
        attribute vehicleSpeed : SpeedQuantity;
    }

    // 2. EGAS Internal Subsystem Signals (Pedal <-> ECU <-> ThrottleValve)
    item def AccelerationPedalPosition {
        doc
        /* Redundant dual-channel accelerator pedal sensor signals (`pvs1Percentage`, `pvs2Percentage`) from `accelerationPedal` to `ecu` (EGAS SReq-01, `SYSR-16`). */
        attribute pvs1Percentage : PercentQuantity;
        attribute pvs2Percentage : PercentQuantity;
    }

    item def ThrottleControlCommand {
        doc
        /* Electronic throttle actuation command (`targetAngle`, `powerStageEnabled`) from `ecu` to `throttleValve`. */
        attribute targetAngle : PercentQuantity;
        attribute powerStageEnabled : Boolean;
    }

    item def ThrottlePositionFeedback {
        doc
        /* Redundant dual-channel throttle position feedback (`tps1Percentage`, `tps2Percentage`) from `throttleValve` to `ecu` (EGAS SReq-02, `SYSR-17`). */
        attribute tps1Percentage : PercentQuantity;
        attribute tps2Percentage : PercentQuantity;
    }

    // 3. ECU Internal Signals (L1 / L2 / L3 & User Functions)
    item def TorqueDemand {
        doc
        /* Internal ECU absolute `requestedTorque` passed from L1 arbitration through L2 safe-state enforcement to the output stage. */
        attribute requestedTorque : TorqueQuantity;
    }

    item def TorqueExcessFlag {
        doc
        /* Boolean L2 comparison output (`excessDetected`) indicating whether estimated actual torque exceeds permissible torque. */
        attribute excessDetected : Boolean;
    }

    item def TorqueMonitorStatus {
        doc
        /* Observable L2 torque-monitoring diagnostic snapshot (`permissibleTorque`, `actualTorque`, `excessDetected`). */
        attribute permissibleTorque : TorqueQuantity;
        attribute actualTorque : TorqueQuantity;
        attribute excessDetected : Boolean;
    }

    item def SafeStateRequest {
        doc
        /* Confirmed L1/L2 fault reaction request (`requested`) commanding transition to Stage 1 (`TorqueLimited`) or higher safe state. */
        attribute requested : Boolean;
    }

    item def PedalFaultStatus {
        doc
        /* Confirmed dual-channel pedal sensor fault status (`faultConfirmed`) from `l1InputDiagnostics` (`UF-04`) to `l1Control` (`UF-05`, `UF-06`). */
        attribute faultConfirmed : Boolean;
    }

    item def ThrottleFaultStatus {
        doc
        /* Confirmed throttle position sensor or actuator fault status (`faultConfirmed`) from `l2Monitor` (`UF-10`) to `l2Reaction` (`UF-03`). */
        attribute faultConfirmed : Boolean;
    }

    item def ExternalRequestFaultStatus {
        doc
        /* Confirmed faulty or timed-out external torque-request status (`faultConfirmed`) from `l2Monitor` (`UF-11`) to `l1Control` (`UF-06`). */
        attribute faultConfirmed : Boolean;
    }

    item def BrakeCruiseFaultStatus {
        doc
        /* Confirmed brake-switch or cruise-lever sensor fault status (`faultConfirmed`, `cruiseControlSwitchedOff`; EGAS SReq-03, `SYSR-18`). */
        attribute faultConfirmed : Boolean;
        attribute cruiseControlSwitchedOff : Boolean;
    }

    item def PowerProgrammingFaultStatus {
        doc
        /* Confirmed ROM/program-flow integrity or power-supply fault status (`faultConfirmed`, `bootBlockOrShutoffActive`; EGAS SReq-06, `SYSR-20`). */
        attribute faultConfirmed : Boolean;
        attribute bootBlockOrShutoffActive : Boolean;
    }

    item def StartupSelfTestStatus {
        doc
        /* Pre-start Level 3 self-test result (`shutdownPathTestPassed`, `romIntegrityTestPassed`, `engineStartPermitted`; EGAS_e403, e404, e642). */
        attribute shutdownPathTestPassed : Boolean;
        attribute romIntegrityTestPassed : Boolean;
        attribute engineStartPermitted : Boolean;
    }

    item def InjectionCutOffRequest {
        doc
        /* Stage 2 Safe State (`FuelCutOff`) request (`icoRequested`, `irreversible`) from `l2Monitor` through `l2Reaction` to `l2Output` (EGAS_e34, `FSR-05`, `SYSR-09`). */
        attribute icoRequested : Boolean;
        attribute irreversible : Boolean;
    }

    item def ShutOffRequest {
        doc
        /* Stage 3 Safe State (`FullCutOff`) independent power-output-stage shut-off request (`requested`) from `l3Monitor` directly to `l2Output` (`FSR-07`, `SYSR-04`). */
        attribute requested : Boolean;
    }

    // 4. Shared Driver Boundary Port Definitions (decouples Needs_Stakeholder from Ctx_Context)
    port def DriverPedalActuationPort {
        doc
        /* Boundary port receiving mechanical accelerator pedal actuation from `driver` into `accelerationPedal`. */
        in item actuation : DriverPedalActuation;
    }

    port def DriverBrakeActuationPort {
        doc
        /* Context-level mechanical interface from `driver` to the external `brake` system. */
        in item actuation : DriverBrakeActuation;
    }

    port def IgnitionInputPort {
        doc
        /* Boundary port receiving physical Terminal 15 ignition switch status (`SYSR-19`). */
        in item ignition : IgnitionSignal;
    }

    port def VehicleSpeedPort {
        doc
        /* Boundary port receiving longitudinal vehicle speed from chassis/ESP ECU (`Shr-05`, `val-Shr-05`). */
        in item speedData : VehicleSpeedData;
    }
} // package EgasArch_Common_Signals
