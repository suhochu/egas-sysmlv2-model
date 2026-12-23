library package MathWorksSemanticLibrary {
    doc
    /* Purpose: Project- and domain-independent MathWorks toolchain SysML v2 Semantic Library
     * designed for Model-Based Design (MBD) and automated MathWorks MCP integration across
     * System Composer, Simulink, Stateflow, Simulink Fault Analyzer, Simulink Test, and Requirements Toolbox.
     * Encodes executable architectural, solver, periodic-rate, state-chart, fault-injection,
     * and FDTI/FRTI/FTTI timing-assessment metadata strictly in a standalone library so core
     * SPES 2020 viewpoint layers (`01_Requirements`..`04_Techincal`) remain vendor-neutral.
     *
     * Usage: Import this library exclusively inside concrete Design Revision binding packages
     * or V&V campaign packages (`public import MathWorksSemanticLibrary::*;` or targeted
     * sub-package imports). Annotate bound components, ports, tasks, state machines, faults,
     * and verification cases with `@Sc*`, `@Sl*`, `@Sf*`, `@Fa*`, `@Slt*`, and `@SlReq*` metadata so
     * MathWorks MCP can deterministically generate System Composer architectures, Simulink
     * models, Stateflow charts, Fault Analyzer fault sets, and Simulink Test harnesses.
     */
    public import SystemComposerMapping::*;
    public import SimulinkExecution::*;
    public import StateflowSemantics::*;
    public import SimulinkTestAndFaults::*;
    public import RequirementsToolboxMapping::*;

    // =========================================================================
    // 1. SystemComposerMapping: System Composer Architecture, Components,
    //    Interfaces, Connectors & Allocations
    // =========================================================================
    package SystemComposerMapping {
        doc
        /* Purpose: Strongly-typed metadata binding SysML v2 structural elements (`part`,
         * `port`, `connection`, `allocation`) to MathWorks System Composer architecture
         * models, component stereotypes, Simulink behavior references, interface
         * dictionaries (`.sldd`), and allocation sets.
         * Usage: Attach `@ScArchitectureModel` to a concrete Design Revision root,
         * `@ScComponentBinding` to logical/hardware parts, `@ScInterfaceBinding` to ports
         * or signal payloads, `@ScConnectorBinding` to physical/logical channels, and
         * `@ScAllocationBinding` to deployment allocations.
         */
        private import ScalarValues::*;

        enum def ScArchitectureDomainKind {
            doc
            /* Purpose: Identifies the System Composer architecture domain for a model.
             * Usage: Assign to `@ScArchitectureModel { domain = ScArchitectureDomainKind::<value>; }`.
             */
            enum systemArchitecture; // Top-level System Composer system architecture (`.slx`) integrating HW, SW, and plant boundaries.
            enum softwareArchitecture; // System Composer AUTOSAR or Simulink Software Architecture hosting periodic runnables/tasks.
            enum hardwareArchitecture; // System Composer physical hardware topology (ECUs, ASICs, power stages, sensors, actuators, buses).
            enum functionalArchitecture; // Platform-independent System Composer functional decomposition view.
        }

        enum def ScComponentImplKind {
            doc
            /* Purpose: Specifies how a System Composer component is realized for simulation.
             * Usage: Assign to `@ScComponentBinding { implKind = ScComponentImplKind::<value>; }`.
             */
            enum architectureComponent; // Hierarchical System Composer container composed of child components (no leaf behavior).
            enum simulinkBehavior; // Leaf component linked to an inline Simulink Behavior subsystem or referenced `.slx` model.
            enum stateflowBehavior; // Leaf component realized primarily by a Stateflow Chart executing modal logic.
            enum referenceModel; // Reusable external Simulink Model Reference (`Model` block) enabling modular compilation.
            enum variantComponent; // System Composer Variant Component selecting among multiple candidate design revisions.
            enum simscapePlantStub; // Continuous-time physical plant or actuator/engine ODE stub (Simulink/Simscape).
        }

        enum def ScInterfaceKind {
            doc
            /* Purpose: Classifies the System Composer Interface Editor / Data Dictionary type.
             * Usage: Assign to `@ScInterfaceBinding { interfaceKind = ScInterfaceKind::<value>; }`.
             */
            enum dataInterface; // Composite System Composer `DataInterface` (maps to a Simulink.Bus with multiple typed elements).
            enum valueType; // Scalar or vector System Composer `ValueType` (single physical/logical signal with unit & range).
            enum physicalInterface; // Bidirectional Simscape physical conserving domain interface (mechanical, electrical, hydraulic).
            enum busObject; // Explicit `Simulink.Bus` object stored in a Simulink Data Dictionary (`.sldd`).
            enum booleanTrigger; // Discrete boolean flag, hardware shut-off line, or function-call/event trigger signal.
        }

        enum def ScAllocationKind {
            doc
            /* Purpose: Classifies System Composer Allocation Editor mapping semantics.
             * Usage: Assign to `@ScAllocationBinding { allocationKind = ScAllocationKind::<value>; }`.
             */
            enum swToHw; // Allocates software/logical components or periodic tasks onto hardware processing nodes (MCU, ASIC).
            enum functionToComponent; // Allocates functional blocks onto logical or software architecture components.
            enum signalToBus; // Allocates logical communication channels onto physical hardware buses (CAN, SPI, ADC, hardwired).
            enum requirementToElement; // Links Requirements Toolbox requirement items to architecture or verification elements.
        }

        metadata def ScArchitectureModel {
            doc
            /* Purpose: Declares the target System Composer root model, shared Data Dictionary,
             * and Stereotype Profile that MathWorks MCP should create or update.
             * Usage: Attach to a concrete Design Revision package or root part, e.g.:
             *   `@ScArchitectureModel { modelName = "EGAS_RevA_Arch"; domain = ScArchitectureDomainKind::systemArchitecture; dataDictionary = "EGAS_RevA_Dict.sldd"; }`
             */
            attribute modelName : String;
            attribute domain : ScArchitectureDomainKind;
            attribute dataDictionary : String [0..1];
            attribute profileName : String [0..1];
            attribute rootComponent : String [0..1];
        }

        metadata def ScComponentBinding {
            doc
            /* Purpose: Maps a SysML v2 `part` to a System Composer component, its stereotype,
             * and its underlying Simulink/Stateflow/Simscape implementation reference.
             * Usage: Attach to bound hardware, logical, or plant parts in a Design Revision binding layer.
             */
            attribute componentName : String;
            attribute implKind : ScComponentImplKind;
            attribute stereotype : String [0..1];
            attribute behaviorModelRef : String [0..1];
            attribute isAtomicSubsystem : Boolean default true;
            attribute description : String [0..1];
        }

        metadata def ScInterfaceBinding {
            doc
            /* Purpose: Maps a SysML v2 `port` or `item def` to a System Composer Interface
             * Editor element (`DataInterface`, `ValueType`, `PhysicalInterface`, or `Simulink.Bus`).
             * Usage: Attach to ports or signal items to guarantee deterministic port/bus generation.
             */
            attribute interfaceName : String;
            attribute interfaceKind : ScInterfaceKind;
            attribute dataDictionary : String [0..1];
            attribute dataType : String [0..1];
            attribute dimensions : String [0..1];
            attribute unit : String [0..1];
            attribute isBusElementPort : Boolean default true;
        }

        metadata def ScConnectorBinding {
            doc
            /* Purpose: Maps a SysML v2 `connection` to a System Composer connector and optional
             * physical bus transport-delay / signal-routing metadata.
             * Usage: Attach to bound physical or logical connections in a Design Revision binding layer.
             */
            attribute connectorName : String;
            attribute sourcePath : String [0..1];
            attribute targetPath : String [0..1];
            attribute signalName : String [0..1];
            attribute transportDelaySec : Real [0..1];
            attribute busChannelName : String [0..1];
        }

        metadata def ScAllocationBinding {
            doc
            /* Purpose: Maps a SysML v2 `allocate` relation to a System Composer Allocation Set
             * entry (`.mldatx`), preserving SW-to-HW, function-to-SW, and channel-to-bus mappings.
             * Usage: Attach to allocation statements or deployment binding blocks.
             */
            attribute allocationSetName : String;
            attribute allocationKind : ScAllocationKind;
            attribute sourceElement : String;
            attribute targetElement : String;
        }
    } // package SystemComposerMapping

    // =========================================================================
    // 2. SimulinkExecution: Solver, Periodic Tasks, Rate Transitions,
    //    Transport Delays, Calibration Parameters & Plant ODE Stubs
    // =========================================================================
    package SimulinkExecution {
        doc
        /* Purpose: Typed execution semantics for Simulink simulation configuration,
         * periodic task scheduling, multi-rate transitions, physical bus transport delays,
         * Data Dictionary calibration parameters, and continuous plant/actuator stubs.
         * Usage: Attach `@SlSolverConfig` to the top-level simulation revision,
         * `@SlPeriodicTaskBinding` to real-time tasks, `@SlRateTransitionBinding` to
         * cross-rate boundaries, `@SlTransportDelayBinding` to physical channels,
         * `@SlParameterBinding` to calibration/plant contracts, and `@SlPlantStubBinding`
         * to continuous plant interfaces.
         */
        private import ScalarValues::*;

        enum def SlSolverTypeKind {
            doc
            /* Purpose: Selects Simulink fixed-step vs. variable-step integration family.
             * Usage: Assign to `@SlSolverConfig { solverType = SlSolverTypeKind::<value>; }`.
             */
            enum fixedStepDiscrete; // Fixed-step discrete solver (ideal for pure discrete ECU/Stateflow MIL/SIL).
            enum fixedStepContinuous; // Fixed-step continuous solver (required when combining periodic ECU tasks with continuous plant ODEs).
            enum variableStepContinuous; // Variable-step continuous solver (high-accuracy plant dynamics or Simscape physical networks).
        }

        enum def SlSolverNameKind {
            doc
            /* Purpose: Names the concrete Simulink numerical solver algorithm.
             * Usage: Assign to `@SlSolverConfig { solverName = SlSolverNameKind::<value>; }`.
             */
            enum FixedStepDiscrete; // Discrete (no continuous states).
            enum ode1; // Euler (first-order fixed-step).
            enum ode3; // Bogacki-Shampine (third-order fixed-step; recommended default for ECU + first-order plant FTTI MIL).
            enum ode4; // Runge-Kutta (fourth-order fixed-step).
            enum ode45; // Dormand-Prince (variable-step general-purpose continuous).
            enum ode23tb; // Stiff TR-BDF2 (variable-step stiff electrical/mechanical plant).
            enum daessc; // Differential Algebraic Equation solver for Simscape physical networks.
        }

        enum def SlRateTransitionMode {
            doc
            /* Purpose: Configures Simulink `Rate Transition` block behavior across asynchronous
             * or multi-rate periodic task boundaries (e.g., L1 10 ms <-> L2 20 ms <-> L3 50 ms).
             * Usage: Assign to `@SlRateTransitionBinding { mode = SlRateTransitionMode::<value>; }`.
             */
            enum deterministicDataTransfer; // Guarantees deterministic delay and data integrity across periodic rates.
            enum ensureDataIntegrity; // Prevents torn reads without enforcing deterministic 1-sample delay.
            enum zoh; // Zero-Order Hold (fast-to-slow or continuous-to-discrete sampling).
            enum unitDelay; // Explicit 1-step unit delay breaking algebraic loops across feedback paths.
            enum directPassThrough; // Same-rate direct connection without rate-transition buffering.
        }

        enum def SlParameterStorageKind {
            doc
            /* Purpose: Identifies where a calibration or plant parameter lives in MATLAB/Simulink.
             * Usage: Assign to `@SlParameterBinding { storageKind = SlParameterStorageKind::<value>; }`.
             */
            enum simulinkParameter; // `Simulink.Parameter` object with explicit data type, units, and tunability.
            enum dataDictionaryEntry; // Entry inside a shared Simulink Data Dictionary (`.sldd`).
            enum modelWorkspace; // Model-local workspace variable scoped to one `.slx` file.
            enum baseWorkspace; // MATLAB base workspace variable (rapid prototyping only).
            enum tunableMaskParam; // Subsystem mask parameter tunable during simulation.
        }

        enum def SlPlantDynamicsKind {
            doc
            /* Purpose: Characterizes the continuous-time plant/actuator approximation used
             * outside the discrete ECU boundary during closed-loop MIL verification.
             * Usage: Assign to `@SlPlantStubBinding { dynamicsKind = SlPlantDynamicsKind::<value>; }`.
             */
            enum firstOrderLag; // First-order transfer function `1 / (tau * s + 1)` with saturation and fail-safe return spring.
            enum secondOrderActuator; // Second-order electromechanical actuator dynamics (natural frequency + damping).
            enum lookupMapTorque; // Static or lagged 2D torque map `T = f(throttleAngle, engineRpm)` with fuel-cut gate.
            enum simscapePhysical; // Full Simscape physical network model (electrical/mechanical/thermal).
            enum customMatlabFunction; // Custom MATLAB Function or S-Function plant implementation.
        }

        metadata def SlSolverConfig {
            doc
            /* Purpose: Specifies the exact Simulink solver, base step size, stop time, and
             * multitasking mode so MathWorks MCP configures `set_param` identically every run.
             * Usage: Attach to the top-level Design Revision or simulation testbench root.
             */
            attribute solverType : SlSolverTypeKind;
            attribute solverName : SlSolverNameKind;
            attribute fundamentalSampleTimeSec : Real;
            attribute stopTimeSec : Real;
            attribute startTimeSec : Real [0..1];
            attribute enableMultiTasking : Boolean default true;
        }

        metadata def SlPeriodicTaskBinding {
            doc
            /* Purpose: Maps a SysML v2 real-time periodic task (`PeriodicTask` / `action`)
             * to a Simulink periodic rate / triggered subsystem / AUTOSAR runnable schedule.
             * Usage: Attach to bound periodic tasks in a Design Revision binding layer.
             */
            attribute sampleTimeSec : Real;
            attribute offsetTimeSec : Real [0..1];
            attribute priority : Integer [0..1];
            attribute wcetSec : Real [0..1];
            attribute isInterruptDriven : Boolean default false;
            attribute taskGroupName : String [0..1];
        }

        metadata def SlRateTransitionBinding {
            doc
            /* Purpose: Declares an explicit Simulink `Rate Transition` block between two tasks
             * or between a continuous plant and discrete controller to avoid hidden sample delays.
             * Usage: Attach to cross-rate connections or ports.
             */
            attribute mode : SlRateTransitionMode;
            attribute sourceSampleTimeSec : Real;
            attribute targetSampleTimeSec : Real;
            attribute introducesUnitDelay : Boolean default false;
        }

        metadata def SlTransportDelayBinding {
            doc
            /* Purpose: Models physical bus propagation, ADC conversion, or hardwired shut-off
             * latency using a Simulink `Transport Delay` or `Integer Delay` block.
             * Usage: Attach to physical channels (`BUS-CAN`, `BUS-SPI`, `BUS-ADC`, `BUS-SO`, `BUS-DRV`).
             */
            attribute delayTimeSec : Real;
            attribute initialOutput : Real default 0.0;
            attribute modelsPhysicalBus : Boolean default true;
        }

        metadata def SlParameterBinding {
            doc
            /* Purpose: Maps a SysML v2 calibration or plant contract parameter to a Simulink
             * Data Dictionary entry or `Simulink.Parameter` object so Stateflow charts and
             * Simulink blocks share a single source of truth with zero hardcoded magic numbers.
             * Usage: Attach to `EgasCalibrationProfile` / `SimPlantParameterContract` bindings.
             */
            attribute paramName : String;
            attribute storageKind : SlParameterStorageKind;
            attribute dataDictionary : String [0..1];
            attribute dataType : String default "double";
            attribute unit : String [0..1];
            attribute isTunable : Boolean default true;
        }

        metadata def SlPlantStubBinding {
            doc
            /* Purpose: Defines the closed-loop continuous plant/actuator stub contract needed
             * to measure physical safe-state settling (`measuredFttiPhysical`) in Simulink.
             * Usage: Attach to external plant or actuator boundary components in a Design Revision.
             */
            attribute plantName : String;
            attribute dynamicsKind : SlPlantDynamicsKind;
            attribute timeConstantSec : Real [0..1];
            attribute inputSignals : String [0..*];
            attribute outputSignals : String [0..*];
            attribute modelReferenceName : String [0..1];
        }
    } // package SimulinkExecution

    // =========================================================================
    // 3. StateflowSemantics: Chart Configuration, Temporal Logic (`after`),
    //    State Roles, Transition Priority & Data Scoping
    // =========================================================================
    package StateflowSemantics {
        doc
        /* Purpose: Disambiguates SysML v2 state machines (`state def`, `state`, `transition`)
         * into deterministic MathWorks Stateflow Charts, including action language (`MATLAB`),
         * discrete sample-time inheritance, temporal logic operators (`after(T, sec)`),
         * transition evaluation priority, latch/reset policies, and chart data scoping.
         * Usage: Attach `@SfChartBinding` to exhibited state machines, `@SfStateBinding` to
         * key operational/safe states, `@SfTransitionBinding` to guarded/timed transitions,
         * and `@SfDataBinding` to chart I/O and calibration parameter bindings.
         */
        private import ScalarValues::*;

        enum def SfActionLanguageKind {
            doc
            /* Purpose: Selects the Stateflow Chart action language.
             * Usage: Assign to `@SfChartBinding { actionLanguage = SfActionLanguageKind::<value>; }`.
             */
            enum MATLAB; // MATLAB action language (recommended default for MathWorks MCP & MIL/SIL clarity).
            enum C; // C action language (legacy or low-level pointer/bitfield semantics).
        }

        enum def SfChartUpdateMethod {
            doc
            /* Purpose: Configures Stateflow Chart wake-up and update scheduling.
             * Usage: Assign to `@SfChartBinding { updateMethod = SfChartUpdateMethod::<value>; }`.
             */
            enum inherited; // Inherits periodic sample time from the enclosing task/rate subsystem.
            enum discrete; // Runs at an explicitly specified discrete sample time (`sampleTime`).
            enum continuous; // Runs with continuous solver updates (required only for continuous-time Stateflow ODEs).
        }

        enum def SfTemporalOperatorKind {
            doc
            /* Purpose: Maps SysML v2 `after <duration>` triggers to exact Stateflow temporal logic.
             * Usage: Assign to `@SfTransitionBinding { temporalOperator = SfTemporalOperatorKind::<value>; }`.
             */
            enum afterSec; // `after(param, sec)` — wall-clock simulation seconds (independent of sample rate).
            enum afterMsec; // `after(param, msec)` — wall-clock simulation milliseconds.
            enum afterTick; // `after(N, tick)` — discrete chart execution ticks.
            enum beforeSec; // `before(param, sec)` — true only before elapsed duration in source state.
            enum elapsedSec; // `elapsed(sec) >= param` — explicit elapsed-time guard expression.
            enum none; // No temporal operator; pure condition or event-driven transition.
        }

        enum def SfDataScopeKind {
            doc
            /* Purpose: Maps SysML v2 state-machine attributes/ports to Stateflow Symbol Scope.
             * Usage: Assign to `@SfDataBinding { scope = SfDataScopeKind::<value>; }`.
             */
            enum inputData; // Stateflow `Input` port driven by upstream Simulink signals.
            enum outputData; // Stateflow `Output` port driving downstream Simulink signals.
            enum localData; // Chart-internal persistent `Local` state variable (e.g., counters, timestamps).
            enum parameterData; // Chart `Parameter` bound directly to a Data Dictionary / `Simulink.Parameter`.
            enum constantData; // Compile-time immutable `Constant` inside the chart.
        }

        enum def SfLatchResetPolicy {
            doc
            /* Purpose: Explicitly declares safe-state latch and reset semantics so Stateflow
             * charts never suffer unintended deadlock or premature auto-recovery.
             * Usage: Assign to `@SfChartBinding { latchResetPolicy = SfLatchResetPolicy::<value>; }`.
             */
            enum powerCycleOnly; // Safe state stays latched until Ignition T15 power-cycle (`PowerCycleResetEvent`).
            enum explicitResetEvent; // Safe state clears only on an explicit authorized reset event (e.g., diagnostic clear).
            enum selfHealingAfterDebounce; // Recoverable fault clears automatically after fault-free healing debounce.
            enum nonLatching; // Stateless or immediately reversible operational mode.
        }

        metadata def SfChartBinding {
            doc
            /* Purpose: Maps a SysML v2 `state def` / `exhibit state` to a Stateflow Chart with
             * deterministic execution order, temporal resolution, and latch/reset semantics.
             * Usage: Attach to bound state machines in a Design Revision binding layer.
             */
            attribute chartName : String;
            attribute actionLanguage : SfActionLanguageKind default SfActionLanguageKind::MATLAB;
            attribute updateMethod : SfChartUpdateMethod default SfChartUpdateMethod::inherited;
            attribute sampleTimeSec : Real [0..1];
            attribute executeAtInitialization : Boolean default true;
            attribute supportVariableSizing : Boolean default false;
            attribute enableBitOps : Boolean default false;
            attribute latchResetPolicy : SfLatchResetPolicy [0..1];
        }

        metadata def SfStateBinding {
            doc
            /* Purpose: Annotates a Stateflow state's role (default entry, safe state, parallel
             * AND-decomposition) and optional MATLAB entry/during/exit action hints.
             * Usage: Attach to critical states inside a bound state machine.
             */
            attribute stateName : String;
            attribute isDefaultState : Boolean default false;
            attribute isSafeState : Boolean default false;
            attribute isParallelAndState : Boolean default false;
            attribute entryActionHint : String [0..1];
            attribute duringActionHint : String [0..1];
            attribute exitActionHint : String [0..1];
        }

        metadata def SfTransitionBinding {
            doc
            /* Purpose: Encodes deterministic Stateflow transition evaluation priority (`executionOrder`),
             * MATLAB guard syntax, and temporal logic parameter binding (`after(T, sec)`).
             * Usage: Attach to transitions where evaluation order or debounce timing is safety-critical.
             */
            attribute transitionName : String;
            attribute executionOrder : Integer;
            attribute guardCondition : String [0..1];
            attribute temporalOperator : SfTemporalOperatorKind default
                SfTemporalOperatorKind::none;
            attribute temporalParamName : String [0..1];
            attribute eventTrigger : String [0..1];
            attribute actionHint : String [0..1];
        }

        metadata def SfDataBinding {
            doc
            /* Purpose: Maps a SysML v2 attribute or signal to a Stateflow chart symbol (`Input`,
             * `Output`, `Local`, or `Parameter`) with exact data type and initial value.
             * Usage: Attach to chart I/O or calibration parameters for zero-ambiguity MCP generation.
             */
            attribute dataName : String;
            attribute scope : SfDataScopeKind;
            attribute dataType : String default "double";
            attribute initialValue : String [0..1];
            attribute boundParamName : String [0..1];
        }
    } // package StateflowSemantics

    // =========================================================================
    // 4. SimulinkTestAndFaults: Simulink Fault Analyzer Injection &
    //    Simulink Test Harness / FDTI-FRTI-FTTI Verification Assessments
    // =========================================================================
    package SimulinkTestAndFaults {
        doc
        /* Purpose: Typed metadata connecting SysML v2 fault scenarios and verification cases
         * to MathWorks Simulink Fault Analyzer (fault models, triggers, injection targets)
         * and Simulink Test (test harnesses, test cases, temporal assessments for electrical
         * and physical FDTI/FRTI/FTTI, and safe-state latch assertions).
         * Usage: Attach `@FaFaultInjectionBinding` to fault scenarios, `@SltTestHarnessBinding`
         * to verification cases, and `@SltTimingAssessmentBinding` / `@SltSafeStateAssertionBinding`
         * to timing budgets and safe-state checks.
         */
        private import ScalarValues::*;

        enum def FaFaultBehaviorKind {
            doc
            /* Purpose: Maps a SysML v2 fault mode to a concrete Simulink Fault Analyzer
             * built-in or custom fault behavior block.
             * Usage: Assign to `@FaFaultInjectionBinding { faultBehavior = FaFaultBehaviorKind::<value>; }`.
             */
            enum bias; // Adds a constant offset to the target signal (e.g., sensor offset or torque excess bias).
            enum gainDrift; // Applies multiplicative gain or ramp drift to a sensor channel (e.g., TPS1/TPS2 drift).
            enum stuckAtValue; // Overrides the signal to a constant stuck value (e.g., stuck throttle plate or stuck pedal).
            enum freezeLastValue; // Latches and holds the last pre-fault signal sample indefinitely.
            enum signalLossTimeout; // Drops CAN/SPI messages or freezes alive counter to trigger communication timeout.
            enum noiseInjection; // Injects high-frequency or random disturbance noise onto a sensor line.
            enum bitFlipCorruptCrc; // Corrupts E2E CRC / checksum or Q&A answer payload bits.
            enum executionHang; // Halts/stalls periodic task execution or Q&A responder to simulate MCU lockup/hang.
            enum customTrigger; // Custom Simulink Fault Analyzer subsystem behavior.
        }

        enum def FaTriggerKind {
            doc
            /* Purpose: Specifies how Simulink Fault Analyzer activates the injected fault.
             * Usage: Assign to `@FaFaultInjectionBinding { triggerKind = FaTriggerKind::<value>; }`.
             */
            enum timed; // Activates automatically at simulation time `onsetTime`.
            enum conditional; // Activates when a boolean Simulink trigger expression becomes true.
            enum alwaysOn; // Active from simulation start (`t = 0`).
            enum manual; // Activated interactively or via MATLAB test script callback.
        }

        enum def SltTestCaseKind {
            doc
            /* Purpose: Classifies the Simulink Test Manager test case template.
             * Usage: Assign to `@SltTestHarnessBinding { testCaseKind = SltTestCaseKind::<value>; }`.
             */
            enum baselineTest; // Compares logged simulation outputs against a stored baseline dataset.
            enum equivalenceTest; // Compares MIL vs. SIL/PIL outputs within numerical tolerances.
            enum simulationTest; // Runs a simulation and evaluates logical/temporal `verify` assessments.
            enum faultInjectionFttiTest; // Simulation test with an active Simulink Fault Analyzer fault set verifying FDTI/FRTI/FTTI.
        }

        enum def SltAssessmentKind {
            doc
            /* Purpose: Identifies the Simulink Test logical/temporal assessment operator.
             * Usage: Assign to `@SltTimingAssessmentBinding { assessmentKind = SltAssessmentKind::<value>; }`.
             */
            enum verifyLessThanOrEqual; // `verify(measured <= budget)` — primary check for FDTI, FRTI, and FTTI budgets.
            enum verifyEqual; // `verify(actual == expected)` — exact discrete state or mode match.
            enum verifyTrue; // `verify(condition)` — boolean invariant or fault-confirmation flag check.
            enum verifyFalse; // `verify(~condition)` — ensures power stage or fuel injector drive is disabled.
            enum verifyAlwaysAfter; // `always(signal == expected)` after safe-state entry (verifies latch persistence).
            enum verifyEventuallyWithin; // `eventually[0, T](condition)` — bounded-response temporal assessment.
        }

        metadata def FaFaultInjectionBinding {
            doc
            /* Purpose: Declares an executable Simulink Fault Analyzer fault object, specifying
             * exact target signal/port path, fault behavior model, trigger type, and onset time.
             * Usage: Attach to fault scenarios (`SCN-SM01`..`SCN-SM05`) in the binding layer.
             */
            attribute faultId : String;
            attribute faultName : String;
            attribute targetModelElement : String;
            attribute targetPortOrSignal : String;
            attribute faultBehavior : FaFaultBehaviorKind;
            attribute triggerKind : FaTriggerKind default FaTriggerKind::timed;
            attribute onsetTimeSec : Real [0..1];
            attribute injectedValue : Real [0..1];
            attribute driftRate : Real [0..1];
            attribute description : String [0..1];
        }

        metadata def SltTestHarnessBinding {
            doc
            /* Purpose: Maps a SysML v2 `verification def` / `verification` usage to a Simulink
             * Test Manager file (`.mldatx`), test suite, test case, harness, and active fault set.
             * Usage: Attach to bound verification cases in the Design Revision or V&V campaign.
             */
            attribute harnessName : String;
            attribute ownerModel : String;
            attribute testFileName : String;
            attribute testSuiteName : String;
            attribute testCaseName : String;
            attribute testCaseKind : SltTestCaseKind default
                SltTestCaseKind::faultInjectionFttiTest;
            attribute stopTimeSec : Real [0..1];
            attribute activeFaultSet : String [0..1];
        }

        metadata def SltTimingAssessmentBinding {
            doc
            /* Purpose: Defines a measurable Simulink Test timing assessment (FDTI, FRTI, electrical
             * FTTI, or physical torque-settling FTTI) by binding exact start/end signal expressions
             * and the authoritative budget parameter name.
             * Usage: Attach to timing verification constraints so MathWorks MCP auto-generates
             * Simulink Test Assess / MATLAB verification scripts without ambiguity.
             */
            attribute metricName : String;
            attribute startSignalExpr : String;
            attribute endSignalExpr : String;
            attribute budgetParamName : String;
            attribute assessmentKind : SltAssessmentKind default
                SltAssessmentKind::verifyLessThanOrEqual;
            attribute isPhysicalTorqueMetric : Boolean default false;
            attribute requirementId : String [0..1];
        }

        metadata def SltSafeStateAssertionBinding {
            doc
            /* Purpose: Defines a Simulink Test safe-state assertion checking that the target safe
             * state (e.g., TorqueLimited, FuelCutOff, FullCutOff) is reached and remains latched.
             * Usage: Attach to verification cases alongside `@SltTimingAssessmentBinding`.
             */
            attribute assertionName : String;
            attribute safeStateSignalExpr : String;
            attribute expectedValue : String;
            attribute mustRemainLatched : Boolean default true;
            attribute requirementId : String [0..1];
        }
    } // package SimulinkTestAndFaults

    // =========================================================================
    // 5. RequirementsToolboxMapping: Requirements Toolbox (.slreqx / .slmx)
    //    Requirement Sets & Implements / Verifies Traceability Links
    // =========================================================================
    package RequirementsToolboxMapping {
        doc
        /* Purpose: Strongly-typed metadata binding SysML v2 requirements, architectural
         * components, Stateflow charts, and Simulink Test verification cases to MathWorks
         * Requirements Toolbox requirement sets (`.slreqx`), link sets (`.slmx`), and
         * ISO 26262 traceability matrices (RTM) without polluting vendor-neutral `01_Requirements`.
         * Usage: Attach `@SlReqSetBinding` to the Design Revision binding root and
         * `@SlReqLinkBinding` to bound components (`implements`) and verification cases (`verifies`).
         */
        private import ScalarValues::*;

        enum def SlReqTypeKind {
            doc
            /* Requirement category inside a MathWorks Requirements Toolbox `.slreqx` set. */
            enum functional;
            enum safetyGoal;
            enum functionalSafety;
            enum technicalSafety;
            enum systemRequirement;
            enum stakeholderRequirement;
            enum informational;
        }

        enum def SlReqLinkKind {
            doc
            /* Requirements Toolbox link stereotype (`slreq.createLink` type). */
            enum implements;
            enum verifies;
            enum refines;
            enum derives;
            enum relatesTo;
        }

        enum def SlReqSyncDirectionKind {
            doc
            /* Synchronization direction between SysML v2 requirements and `.slreqx`. */
            enum sysmlToSlreqx;
            enum bidirectional;
            enum slreqxReferenceOnly;
        }

        metadata def SlReqSetBinding {
            doc
            /* Purpose: Binds a MathWorks Requirements Toolbox requirement set (`.slreqx`) and
             * optional link set (`.slmx`) to a concrete Design Revision binding root, naming
             * the SysML v2 requirement packages to import for automated RTM and coverage reports.
             * Usage: Attach to the MathWorks-bound Design Revision root (`sampleRevA_MathWorks`).
             */
            attribute reqSetFileName : String;
            attribute linkSetFileName : String [0..1];
            attribute reqSetName : String;
            attribute sourceSysmlPackages : String [1..*];
            attribute syncDirection : SlReqSyncDirectionKind default
                SlReqSyncDirectionKind::sysmlToSlreqx;
            attribute generateRtmReport : Boolean default true;
        }

        metadata def SlReqLinkBinding {
            doc
            /* Purpose: Creates typed Requirements Toolbox traceability links (`implements`,
             * `verifies`, `refines`, etc.) between a System Composer component, Stateflow chart,
             * or Simulink Test case and one or more requirement IDs in `.slreqx`.
             * Usage: Attach to bound components (`implements`) or verification cases (`verifies`).
             */
            attribute reqSetFileName : String;
            attribute linkKind : SlReqLinkKind;
            attribute requirementIds : String [1..*];
            attribute sourceArtifact : String [0..1];
            attribute rationale : String [0..1];
        }
    } // package RequirementsToolboxMapping
} // library package MathWorksSemanticLibrary
