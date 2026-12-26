%% build_02_arch.m
% Phase 2 (Option A rebuild): EGAS RevA System Composer architecture
% builder, restructured into a single-model, closed-loop-simulation
% "physically-integrated execution structure" (Option A).
%
% Idempotently (re)creates arch/EGAS_RevA_Arch.slx:
%   - Root component `EGAS_RevA_System` containing 6 physical execution
%     blocks directly (no `EGAS_Logical_SW_Arch` / `EGAS_ECU_SW` /
%     `EGAS_HW_Platform` containers):
%       `HW_PedalSensor`, `HW_MCU` (hosting `LC01_L1InputDiagnostics`,
%       `LC02_L1Control`, `LC03_L2Monitor_SUD` [-> `SUD_L2_1..6`],
%       `LC04_L2Reaction` directly inside it), `HW_PowerStage` (directly
%       performs the `LC05_L2OutputStage` behavior, no sub-component),
%       `HW_L3_ASIC` (directly performs the `LC06_L3Monitor` behavior, no
%       sub-component), `HW_ThrottleActuator`, `Plant_EngineTorque`.
%   - Links `EGAS_RevA_Dict.sldd` (Data Dictionary) and
%     `EGAS_Safety_Profile.xml` (Profile) created in Phase 1. The profile
%     name used by applyStereotype is read from the loaded profile, so it
%     always matches the registered name (0 `_MISSING_STEREOTYPE`).
%   - Idempotently extends the Dict with 15 additional Bus types (signals
%     that previously had no Dict Data Interface) as Data Interfaces
%     mirrored on Simulink.Bus objects (stored in the Dict), so every port in
%     the model is assigned a Dict Data Interface.
%   - Fixed-step `ode3` solver contract (1 ms, 0~3 s, multitasking).
%   - 13 physical connectors stamped with the `ConnectorTiming` stereotype
%     (`transportDelaySec`/`busChannelName`): the original 10 physical
%     connectors plus `Conn_SPI_QnA_Question`, `Conn_PwrStage_ThrottleCmdTap`
%     and `Conn_Throttle_to_Engine` (`HW_ThrottleActuator.actualThrottleAngle`
%     -> `Plant_EngineTorque.throttleAngleIn`, closing the throttle->engine
%     physical loop). `Conn_SPI_QnA*` carry the 10 ms <-> 40 ms
%     deterministicDataTransfer multi-rate attributes.
%   - All `LC01`..`LC04`/`SUD_L2_1..6` logical ports and internal channels
%     (03_Logical/02_1_EgasArch_Lwb_Logical.sysml,
%     03_Logical/03_EgasArch_Lwb_L2Monitor.sysml) are reproduced inside
%     `HW_MCU`; every externally-facing logical port is delegated through
%     `HW_MCU`'s boundary and, where no physical peer exists in this
%     6-block set (cruise, brake, vehicle speed, ignition, CAN, driver
%     pedal, dashboard, torque monitor), further to genuine root ports.
%
% SSoT: 07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml (Sections 1,
% 1.3, 1.4, 1.5, 1.6), 03_Logical/02_1_EgasArch_Lwb_Logical.sysml,
% 03_Logical/03_EgasArch_Lwb_L2Monitor.sysml,
% 00_Common/EgasArch_Common_Signals.sysml,
% 01_Requirements/02_4_EgasArch_Ctx_Context.sysml,
% 04_Techincal/01_egasarch_Tv_hardware.sysml,
% 04_Techincal/02_egasArch_Tv_Tasks.sysml.
%
% NOTE (SSoT naming deviation, confirmed with user): the binding file's
% @ScComponentBinding.stereotype strings use the prefix "EGAS_Profile.*",
% but the registered profile is "EGAS_Safety_Profile".
%
% NOTE (Option A restructuring, confirmed with user):
%   1. LC05/LC06 are no longer separate components: `HW_PowerStage` /
%      `HW_L3_ASIC` perform their behavior directly.
%   2. The old SW->HW Allocation Set (build_02_alloc.m,
%      EGAS_RevA_Alloc.mldatx) is retired; SW is nested inside its HW node.
%      TaskGroupName/SampleTimeSec/WCETSec now live on the components.
%   3. The LC02 <-> LC06 Q&A port (bidirectional in SysML) is split into
%      two unidirectional ports (question / answer) because System
%      Composer ports are unidirectional.

%% ------------------------------------------------------------------------
%% 0. Paths
%% ------------------------------------------------------------------------
scriptsDir = fileparts(mfilename('fullpath'));
projRoot = fileparts(scriptsDir); % .../08_Outputs/egas_reva_mw
dataDir = fullfile(projRoot, 'data');
archDir = fullfile(projRoot, 'arch');
if ~isfolder(archDir)
    mkdir(archDir);
end

dictBaseName = 'EGAS_RevA_Dict.sldd';
dictPath = fullfile(dataDir, dictBaseName);
profilePath = fullfile(dataDir, 'EGAS_Safety_Profile.xml');
addpath(dataDir); % data/ on the MATLAB path: dict + profile resolvable by name
modelName = 'EGAS_RevA_Arch';
modelPath = fullfile(archDir, [modelName '.slx']);

%% ------------------------------------------------------------------------
%% 1. Idempotent preparation: profile (ConnectorTiming) and Dict (buses)
%% ------------------------------------------------------------------------
profileStName = ensureConnectorTimingStereotype(profilePath, dataDir);

if bdIsLoaded(modelName)
    close_system(modelName, 0);
end
if isfile(modelPath)
    delete(modelPath);
end
newBusDefs = newBusDefinitions();
pruneStaleBuses(dictPath, dictBaseName, newBusDefs(:, 1));

%% ------------------------------------------------------------------------
%% 2. Idempotent (re)creation of EGAS_RevA_Arch.slx
%% ------------------------------------------------------------------------
model = systemcomposer.createModel(modelName);
set_param(modelName, 'DataDictionary', dictBaseName);
applyProfile(model, profilePath);
ifDict = model.InterfaceDictionary;
addMissingBusInterfaces(ifDict, newBusDefs);

set_param(modelName, ...
    'SolverType', 'Fixed-step', ...
    'Solver', 'ode3', ...
    'FixedStep', '0.001', ...
    'StartTime', '0.0', ...
    'StopTime', '3.0', ...
    'ConcurrentTasks', 'on');

root = model.Architecture;

% --- 2.1 Components --------------------------------------------------------
% newComp args: parentArch, name, stereotype, ASIL, Ts [s], WCET [s],
%               TaskGroupName, description
sysRoot = newComp(root, 'EGAS_RevA_System', profileStName, 'LogicalSystem', 'B', 0.001, 0, 'System_1ms', ...
    'EGAS_RevA physically-integrated closed-loop system (6 execution blocks).');
sysArch = sysRoot.Architecture;

hwPedal = newComp(sysArch, 'HW_PedalSensor', profileStName, 'SensorHW', 'B', 0.001, 0, 'HW_1ms', ...
    'Dual-channel PVS1/PVS2 pedal sensor HW (HW-PED).');
hwMcu = newComp(sysArch, 'HW_MCU', profileStName, 'MCU', 'B', 0.01, 0.005, 'MCU_10ms', ...
    'Main MCU hosting LC01..LC04 (WCET = L1 2 ms + L2M 2 ms + L2R 1 ms).');
hwPwr = newComp(sysArch, 'HW_PowerStage', profileStName, 'PowerOutputStage', 'B', 0.001, 0, 'HW_1ms', ...
    'Power stage performing LC05_L2OutputStage behavior. behaviorModelRef: HW_LC05_OutputStage.slx');
hwL3 = newComp(sysArch, 'HW_L3_ASIC', profileStName, 'Level3ASIC', 'B', 0.04, 0.001, 'L3_ASIC_40ms', ...
    'Independent L3 ASIC performing LC06_L3Monitor behavior. behaviorModelRef: HW_LC06_L3Monitor.slx');
hwThr = newComp(sysArch, 'HW_ThrottleActuator', profileStName, 'ActuatorHW', 'B', 0.001, 0, 'Plant_1ms', ...
    'Throttle body HW plant. behaviorModelRef: EGAS_Plant_Throttle.slx');
plantEng = newComp(sysArch, 'Plant_EngineTorque', profileStName, 'ActuatorHW', 'QM', 0.001, 0, 'Plant_1ms', ...
    'Continuous engine-torque plant. behaviorModelRef: EGAS_Plant_Engine.slx');

mcuArch = hwMcu.Architecture;
lc01 = newComp(mcuArch, 'LC01_L1InputDiagnostics', profileStName, 'Level1', 'B', 0.01, 0.002, 'MCU_10ms_L1', ...
    'L1 input diagnostics (PVS/brake/CC plausibility). behaviorModelRef: SW_LC01_PvsDiag.slx');
lc02 = newComp(mcuArch, 'LC02_L1Control', profileStName, 'Level1', 'B', 0.01, 0.002, 'MCU_10ms_L1', ...
    'Nominal torque demand, brake override, L3 Q&A responder. behaviorModelRef: SW_LC02_L1Control.slx');
lc03 = newComp(mcuArch, 'LC03_L2Monitor_SUD', profileStName, 'Level2', 'B', 0.01, 0.002, 'MCU_10ms_L2', ...
    'Decomposed into Layer-1 SUD units (SUD-L2-1..6).');
lc04 = newComp(mcuArch, 'LC04_L2Reaction', profileStName, 'Level2', 'B', 0.01, 0.001, 'MCU_10ms_L2React', ...
    'L2 safe-state override and ICO escalation. behaviorModelRef: SW_LC04_L2Reaction.slx');

% SUD units run inside the LC03 task: the 2 ms WCET budget is held at LC03.
sudDefs = {
    'SUD_L2_1_PermissibleTorque',    'Compute permissible torque (FN-01). behaviorModelRef: SW_SUD_L2_1_PermTorque.slx';
    'SUD_L2_2_ActualTorque',         'Estimate actual torque (FN-02). behaviorModelRef: SW_SUD_L2_2_ActTorque.slx';
    'SUD_L2_3_ExcessJudge',          'Compare torque, debounce & flag excess (FN-03..05). behaviorModelRef: SW_SUD_L2_3_ExcessJudge.slx';
    'SUD_L2_4_ExternalRequestGuard', 'Check ext ECU & CC checksum/alive counter (FN-21). behaviorModelRef: SW_SUD_L2_4_ExtGuard.slx';
    'SUD_L2_5_ThrottleActuatorDiag', 'Check TPS1/TPS2 & throttle actuator/ICO (FN-14,22). behaviorModelRef: SW_SUD_L2_5_ThrottleDiag.slx';
    'SUD_L2_6_SafeStateCoordinator', 'Merge L2 faults into safeStateRequestOut. behaviorModelRef: SW_SUD_L2_6_Coordinator.slx';
    };
sud = cell(1, size(sudDefs, 1));
for i = 1:size(sudDefs, 1)
    sud{i} = newComp(lc03.Architecture, sudDefs{i, 1}, profileStName, 'Level2', 'B', 0.01, 0, 'MCU_10ms_L2', sudDefs{i, 2});
end

% --- 2.2 Ports + Data Interfaces (name, direction, Dict bus/interface) ------
addPorts(sysArch, ifDict, {
    'driverPedalIn',      'in',  'Bus_DriverPedalActuation';
    'vehicleCanIn',       'in',  'Bus_TorqueInterventionRequest';
    'cruiseControlInput', 'in',  'Bus_CruiseControlRequest';
    'brakeInput',         'in',  'Bus_BrakePedalPosition';
    'vehicleSpeedInput',  'in',  'Bus_VehicleSpeedData';
    'ignitionInput',      'in',  'Bus_IgnitionSignal';
    'dashboardWarningOut','out', 'Bus_DashboardWarning';
    'torqueMonitorOut',   'out', 'Bus_TorqueMonitorStatus';
    });

addPorts(hwPedal.Architecture, ifDict, {
    'driverPedalIn', 'in',  'Bus_DriverPedalActuation';
    'pvsAnalogOut',  'out', 'Bus_AccelerationPedalPosition';
    });
addPorts(mcuArch, ifDict, {
    'pvsAnalogIn',        'in',  'Bus_AccelerationPedalPosition';
    'brakeInput',         'in',  'Bus_BrakePedalPosition';
    'cruiseControlInput', 'in',  'Bus_CruiseControlRequest';
    'vehicleCanIn',       'in',  'Bus_TorqueInterventionRequest';
    'vehicleSpeedInput',  'in',  'Bus_VehicleSpeedData';
    'tpsAnalogIn',        'in',  'Bus_ThrottlePositionFeedback';
    'throttleCmdTapIn',   'in',  'Bus_ThrottleControlCommand';
    'engineSensorIn',     'in',  'Bus_EngineSensorData';
    'ignitionInput',      'in',  'Bus_IgnitionSignal';
    'spiQuestionIn',      'in',  'Bus_QnaQuestion';
    'spiQnaOut',          'out', 'Bus_QnaAnswer';
    'mcuCtrlOut',         'out', 'Bus_TorqueDemand';
    'l2IcoOut',           'out', 'Bus_InjectionCutOffRequest';
    'dashboardOutput',    'out', 'Bus_DashboardWarning';
    'torqueMonitor',      'out', 'Bus_TorqueMonitorStatus';
    });
addPorts(hwPwr.Architecture, ifDict, {
    'mcuCtrlIn',        'in',  'Bus_TorqueDemand';
    'l2IcoIn',          'in',  'Bus_InjectionCutOffRequest';
    'l3ShutOffIn',      'in',  'Bus_ShutOffRequest';
    'ignitionInput',    'in',  'Bus_IgnitionSignal';
    'throttleDriveOut', 'out', 'Bus_ThrottleControlCommand';
    'throttleCmdTapOut','out', 'Bus_ThrottleControlCommand';
    'fuelInjectorOut',  'out', 'Bus_FuelIgnitionCommand';
    });
addPorts(hwL3.Architecture, ifDict, {
    'spiQnaIn',            'in',  'Bus_QnaAnswer';
    'ignitionInput',       'in',  'Bus_IgnitionSignal';
    'spiQuestionOut',      'out', 'Bus_QnaQuestion';
    'hardwiredShutOffOut', 'out', 'Bus_ShutOffRequest';
    });
addPorts(hwThr.Architecture, ifDict, {
    'throttleDriveIn',     'in',  'Bus_ThrottleControlCommand';
    'tpsAnalogOut',        'out', 'Bus_ThrottlePositionFeedback';
    'actualThrottleAngle', 'out', 'Bus_ThrottleAngle';
    });
addPorts(plantEng.Architecture, ifDict, {
    'fuelInjectorDriveCmdIn', 'in',  'Bus_FuelIgnitionCommand';
    'throttleAngleIn',        'in',  'Bus_ThrottleAngle';
    'engineSensorOut',        'out', 'Bus_EngineSensorData';
    });

% LC01..LC04 ports (02_1_EgasArch_Lwb_Logical.sysml)
addPorts(lc01.Architecture, ifDict, {
    'accelerationInput',   'in',  'Bus_AccelerationPedalPosition';
    'brakeInput',          'in',  'Bus_BrakePedalPosition';
    'cruiseControlInput',  'in',  'Bus_CruiseControlRequest';
    'pedalFaultOut',       'out', 'Bus_PedalFaultStatus';
    'safeStateRequestOut', 'out', 'Bus_SafeStateRequest';
    });
addPorts(lc02.Architecture, ifDict, {
    'accelerationInput',   'in',  'Bus_AccelerationPedalPosition';
    'cruiseControlInput',  'in',  'Bus_CruiseControlRequest';
    'brakeInput',          'in',  'Bus_BrakePedalPosition';
    'torqueIntervention',  'in',  'Bus_TorqueInterventionRequest';
    'vehicleSpeedInput',   'in',  'Bus_VehicleSpeedData';
    'pedalFaultIn',        'in',  'Bus_PedalFaultStatus';
    'externalFaultIn',     'in',  'Bus_ExternalRequestFaultStatus';
    'l1DiagSafeReqIn',     'in',  'Bus_SafeStateRequest';
    'l2MonitorSafeReqIn',  'in',  'Bus_SafeStateRequest';
    'qnaQuestionIn',       'in',  'Bus_QnaQuestion';
    'demandOut',           'out', 'Bus_TorqueDemand';
    'qnaAnswerOut',        'out', 'Bus_QnaAnswer';
    });
addPorts(lc03.Architecture, ifDict, {
    'accelerationInput',   'in',  'Bus_AccelerationPedalPosition';
    'cruiseControlInput',  'in',  'Bus_CruiseControlRequest';
    'brakeInput',          'in',  'Bus_BrakePedalPosition';
    'torqueIntervention',  'in',  'Bus_TorqueInterventionRequest';
    'sensorInput',         'in',  'Bus_EngineSensorData';
    'tpsFeedbackIn',       'in',  'Bus_ThrottlePositionFeedback';
    'throttleCmdIn',       'in',  'Bus_ThrottleControlCommand';
    'torqueMonitor',       'out', 'Bus_TorqueMonitorStatus';
    'safeStateRequestOut', 'out', 'Bus_SafeStateRequest';
    'externalFaultOut',    'out', 'Bus_ExternalRequestFaultStatus';
    'throttleFaultOut',    'out', 'Bus_ThrottleFaultStatus';
    'icoRequestOut',       'out', 'Bus_InjectionCutOffRequest';
    });
addPorts(lc04.Architecture, ifDict, {
    'ignitionInput',      'in',  'Bus_IgnitionSignal';
    'l1DiagSafeReqIn',    'in',  'Bus_SafeStateRequest';
    'l2MonitorSafeReqIn', 'in',  'Bus_SafeStateRequest';
    'throttleFaultIn',    'in',  'Bus_ThrottleFaultStatus';
    'icoRequestIn',       'in',  'Bus_InjectionCutOffRequest';
    'demandIn',           'in',  'Bus_TorqueDemand';
    'dashboardOutput',    'out', 'Bus_DashboardWarning';
    'safeDemandOut',      'out', 'Bus_TorqueDemand';
    'icoRequestOut',      'out', 'Bus_InjectionCutOffRequest';
    });

% SUD_L2_1..6 ports (03_EgasArch_Lwb_L2Monitor.sysml)
addPorts(sud{1}.Architecture, ifDict, {
    'accelerationInput',  'in',  'Bus_AccelerationPedalPosition';
    'cruiseControlInput', 'in',  'Bus_CruiseControlRequest';
    'brakeInput',         'in',  'Bus_BrakePedalPosition';
    'torqueIntervention', 'in',  'Bus_TorqueInterventionRequest';
    'permissibleOut',     'out', 'Bus_TorqueValue';
    });
addPorts(sud{2}.Architecture, ifDict, {
    'sensorInput', 'in',  'Bus_EngineSensorData';
    'actualOut',   'out', 'Bus_TorqueValue';
    });
addPorts(sud{3}.Architecture, ifDict, {
    'permissibleIn',      'in',  'Bus_TorqueValue';
    'actualIn',           'in',  'Bus_TorqueValue';
    'torqueMonitor',      'out', 'Bus_TorqueMonitorStatus';
    'excessSafeStateOut', 'out', 'Bus_SafeStateRequest';
    });
addPorts(sud{4}.Architecture, ifDict, {
    'torqueIntervention', 'in',  'Bus_TorqueInterventionRequest';
    'cruiseControlInput', 'in',  'Bus_CruiseControlRequest';
    'externalFaultOut',   'out', 'Bus_ExternalRequestFaultStatus';
    'extSafeStateOut',    'out', 'Bus_SafeStateRequest';
    });
addPorts(sud{5}.Architecture, ifDict, {
    'sensorInput',      'in',  'Bus_EngineSensorData';
    'tpsFeedbackIn',    'in',  'Bus_ThrottlePositionFeedback';
    'throttleCmdIn',    'in',  'Bus_ThrottleControlCommand';
    'throttleFaultOut', 'out', 'Bus_ThrottleFaultStatus';
    'icoRequestOut',    'out', 'Bus_InjectionCutOffRequest';
    'tpsSafeStateOut',  'out', 'Bus_SafeStateRequest';
    });
addPorts(sud{6}.Architecture, ifDict, {
    'excessReqIn',       'in',  'Bus_SafeStateRequest';
    'extReqIn',          'in',  'Bus_SafeStateRequest';
    'tpsReqIn',          'in',  'Bus_SafeStateRequest';
    'safeStateRequestOut','out','Bus_SafeStateRequest';
    });

%% ------------------------------------------------------------------------
%% 3. Internal wiring
%% ------------------------------------------------------------------------
% --- 3.1 LC03 boundary delegation and SUD internal connections -------------
% Rows: {boundaryPort, 'in'|'out', child, childPort}
sudKids = struct('S1', sud{1}, 'S2', sud{2}, 'S3', sud{3}, 'S4', sud{4}, 'S5', sud{5}, 'S6', sud{6});
delegate(lc03, sudKids, {
    'accelerationInput',  'in',  'S1', 'accelerationInput';
    'cruiseControlInput', 'in',  'S1', 'cruiseControlInput';
    'cruiseControlInput', 'in',  'S4', 'cruiseControlInput';
    'brakeInput',         'in',  'S1', 'brakeInput';
    'torqueIntervention', 'in',  'S1', 'torqueIntervention';
    'torqueIntervention', 'in',  'S4', 'torqueIntervention';
    'sensorInput',        'in',  'S2', 'sensorInput';
    'sensorInput',        'in',  'S5', 'sensorInput';
    'tpsFeedbackIn',      'in',  'S5', 'tpsFeedbackIn';
    'throttleCmdIn',      'in',  'S5', 'throttleCmdIn';
    'torqueMonitor',      'out', 'S3', 'torqueMonitor';
    'externalFaultOut',   'out', 'S4', 'externalFaultOut';
    'throttleFaultOut',   'out', 'S5', 'throttleFaultOut';
    'icoRequestOut',      'out', 'S5', 'icoRequestOut';
    'safeStateRequestOut','out', 'S6', 'safeStateRequestOut';
    });
wire(sud{1}, 'permissibleOut',      sud{3}, 'permissibleIn');
wire(sud{2}, 'actualOut',           sud{3}, 'actualIn');
wire(sud{3}, 'excessSafeStateOut',  sud{6}, 'excessReqIn');
wire(sud{4}, 'extSafeStateOut',     sud{6}, 'extReqIn');
wire(sud{5}, 'tpsSafeStateOut',     sud{6}, 'tpsReqIn');

% --- 3.2 HW_MCU boundary delegation and LC01..LC04 logical channels --------
mcuKids = struct('LC01', lc01, 'LC02', lc02, 'LC03', lc03, 'LC04', lc04);
delegate(hwMcu, mcuKids, {
    'pvsAnalogIn',        'in',  'LC01', 'accelerationInput';
    'pvsAnalogIn',        'in',  'LC02', 'accelerationInput';
    'pvsAnalogIn',        'in',  'LC03', 'accelerationInput';
    'brakeInput',         'in',  'LC01', 'brakeInput';
    'brakeInput',         'in',  'LC02', 'brakeInput';
    'brakeInput',         'in',  'LC03', 'brakeInput';
    'cruiseControlInput', 'in',  'LC01', 'cruiseControlInput';
    'cruiseControlInput', 'in',  'LC02', 'cruiseControlInput';
    'cruiseControlInput', 'in',  'LC03', 'cruiseControlInput';
    'vehicleCanIn',       'in',  'LC02', 'torqueIntervention';
    'vehicleCanIn',       'in',  'LC03', 'torqueIntervention';
    'vehicleSpeedInput',  'in',  'LC02', 'vehicleSpeedInput';
    'tpsAnalogIn',        'in',  'LC03', 'tpsFeedbackIn';
    'throttleCmdTapIn',   'in',  'LC03', 'throttleCmdIn';
    'engineSensorIn',     'in',  'LC03', 'sensorInput';
    'ignitionInput',      'in',  'LC04', 'ignitionInput';
    'spiQuestionIn',      'in',  'LC02', 'qnaQuestionIn';
    'spiQnaOut',          'out', 'LC02', 'qnaAnswerOut';
    'mcuCtrlOut',         'out', 'LC04', 'safeDemandOut';
    'l2IcoOut',           'out', 'LC04', 'icoRequestOut';
    'dashboardOutput',    'out', 'LC04', 'dashboardOutput';
    'torqueMonitor',      'out', 'LC03', 'torqueMonitor';
    });
wire(lc01, 'pedalFaultOut',       lc02, 'pedalFaultIn');
wire(lc01, 'safeStateRequestOut', lc02, 'l1DiagSafeReqIn');
wire(lc01, 'safeStateRequestOut', lc04, 'l1DiagSafeReqIn');
wire(lc03, 'safeStateRequestOut', lc02, 'l2MonitorSafeReqIn');
wire(lc03, 'safeStateRequestOut', lc04, 'l2MonitorSafeReqIn');
wire(lc03, 'externalFaultOut',    lc02, 'externalFaultIn');
wire(lc03, 'throttleFaultOut',    lc04, 'throttleFaultIn');
wire(lc03, 'icoRequestOut',       lc04, 'icoRequestIn');
wire(lc02, 'demandOut',           lc04, 'demandIn');

% --- 3.3 EGAS_RevA_System boundary delegation (to physical blocks) ---------
sysKids = struct('PED', hwPedal, 'MCU', hwMcu, 'PWR', hwPwr, 'L3', hwL3);
delegate(sysRoot, sysKids, {
    'driverPedalIn',       'in',  'PED', 'driverPedalIn';
    'cruiseControlInput',  'in',  'MCU', 'cruiseControlInput';
    'brakeInput',          'in',  'MCU', 'brakeInput';
    'vehicleSpeedInput',   'in',  'MCU', 'vehicleSpeedInput';
    'ignitionInput',       'in',  'MCU', 'ignitionInput';
    'ignitionInput',       'in',  'PWR', 'ignitionInput';
    'ignitionInput',       'in',  'L3',  'ignitionInput';
    'dashboardWarningOut', 'out', 'MCU', 'dashboardOutput';
    'torqueMonitorOut',    'out', 'MCU', 'torqueMonitor';
    });

%% ------------------------------------------------------------------------
%% 4. Physical connectors (@ScConnectorBinding / @SlTransportDelayBinding)
%% ------------------------------------------------------------------------
% Rows: {connName, srcComp, srcPort, dstComp, dstPort, busChannelName,
%        transportDelaySec, isRateTransition, sourceTsSec, targetTsSec}
connDefs = {
    'Conn_PVS_ADC',               hwPedal,  'pvsAnalogOut',        hwMcu,    'pvsAnalogIn',            'BUS-ADC-PVS',  0.001, false, 0,    0;
    'Conn_TPS_ADC',               hwThr,    'tpsAnalogOut',        hwMcu,    'tpsAnalogIn',            'BUS-ADC-TPS',  0.001, false, 0,    0;
    'Conn_ENG_ADC',               plantEng, 'engineSensorOut',     hwMcu,    'engineSensorIn',         'BUS-ADC-ENG',  0.001, false, 0,    0;
    'Conn_MCU_to_PwrStage',       hwMcu,    'mcuCtrlOut',          hwPwr,    'mcuCtrlIn',              'BUS-DRV-CTRL', 0.001, false, 0,    0;
    'Conn_L2_ICO_Hardwired',      hwMcu,    'l2IcoOut',            hwPwr,    'l2IcoIn',                'BUS-SO-L2',    0.001, false, 0,    0;
    'Conn_L3_ShutOff_Hardwired',  hwL3,     'hardwiredShutOffOut', hwPwr,    'l3ShutOffIn',            'BUS-SO-L3',    0.001, false, 0,    0;
    'Conn_PwrStage_to_Throttle',  hwPwr,    'throttleDriveOut',    hwThr,    'throttleDriveIn',        'BUS-DRV-THR',  0.001, false, 0,    0;
    'Conn_PwrStage_to_FuelInj',   hwPwr,    'fuelInjectorOut',     plantEng, 'fuelInjectorDriveCmdIn', 'BUS-DRV-FUEL', 0.001, false, 0,    0;
    'Conn_SPI_QnA',               hwMcu,    'spiQnaOut',           hwL3,     'spiQnaIn',               'BUS-SPI',      0.001, true,  0.01, 0.04;
    'Conn_SPI_QnA_Question',      hwL3,     'spiQuestionOut',      hwMcu,    'spiQuestionIn',          'BUS-SPI',      0.001, true,  0.04, 0.01;
    'Conn_PwrStage_ThrottleCmdTap', hwPwr,  'throttleCmdTapOut',   hwMcu,    'throttleCmdTapIn',       'BUS-DRV-TAP',  0.001, false, 0,    0;
    'Conn_Throttle_to_Engine',    hwThr,    'actualThrottleAngle', plantEng, 'throttleAngleIn',        'BUS-PHY-THR',  0.001, false, 0,    0;
    };
for i = 1:size(connDefs, 1)
    makeTimedConnector(getPort(connDefs{i, 2}, connDefs{i, 3}), getPort(connDefs{i, 4}, connDefs{i, 5}), ...
        connDefs{i, 1}, profileStName, connDefs{i, 6}, connDefs{i, 7}, connDefs{i, 8}, connDefs{i, 9}, connDefs{i, 10});
end

% Conn_Vehicle_CAN: system boundary port -> HW_MCU.vehicleCanIn (2 ms).
makeTimedConnector(archPortOf(sysRoot, 'vehicleCanIn'), getPort(hwMcu, 'vehicleCanIn'), ...
    'Conn_Vehicle_CAN', profileStName, 'BUS-CAN', 0.002, false, 0, 0);
numTimedConnectors = size(connDefs, 1) + 1;

%% ------------------------------------------------------------------------
%% 5. Root model boundary ports (delegated to EGAS_RevA_System ports)
%% ------------------------------------------------------------------------
sysPorts = sysArch.Ports;
for i = 1:numel(sysPorts)
    if strcmpi(char(sysPorts(i).Direction), 'Input')
        portDir = 'in';
    else
        portDir = 'out';
    end
    rootPort = addPort(root, sysPorts(i).Name, portDir);
    setInterface(rootPort, sysPorts(i).Interface);
    connect(rootPort, getPort(sysRoot, sysPorts(i).Name));
end

%% ------------------------------------------------------------------------
%% 6. Save
%% ------------------------------------------------------------------------
save_system(modelName, modelPath);
fprintf('[Phase2] EGAS_RevA_Arch.slx saved: %s\n', modelPath);

%% ------------------------------------------------------------------------
%% 7. Gate verification
%% ------------------------------------------------------------------------
rows = collectRows(root, 0, '');
fprintf('\n=== Phase 2 Gate: EGAS_RevA_Arch.slx hierarchy (%d components) ===\n', numel(rows));
fprintf('%-46s %-30s %5s %9s %8s %7s %7s %-18s\n', ...
    'Component', 'Stereotype', 'Ports', 'Interface', 'Unconn.', 'Ts[s]', 'WCET[s]', 'TaskGroupName');
totPorts = 0;
totIface = 0;
totUnconn = 0;
missingStereotype = 0;
for i = 1:numel(rows)
    r = rows(i);
    fprintf('%-46s %-30s %5d %4d/%-4d %8d %7s %7s %-18s\n', ...
        [repmat('  ', 1, r.depth) r.name], r.stereotype, r.nPorts, r.nIface, r.nPorts, r.nUnconn, ...
        r.ts, r.wcet, r.group);
    totPorts = totPorts + r.nPorts;
    totIface = totIface + r.nIface;
    totUnconn = totUnconn + r.nUnconn;
    missingStereotype = missingStereotype + isempty(r.stereotype);
end
rootPorts = root.Ports;
rootUnconn = sum(arrayfun(@(p) isempty(p.Connectors), rootPorts));
rootIface = sum(arrayfun(@(p) ~isempty(p.Interface), rootPorts));
totPorts = totPorts + numel(rootPorts);
totIface = totIface + rootIface;
totUnconn = totUnconn + rootUnconn;
fprintf('\nTotal components                 : %d\n', numel(rows));
fprintf('Total ports (incl. %d root ports) : %d\n', numel(rootPorts), totPorts);
fprintf('Interface assignment rate        : %d/%d (%.1f%%)\n', totIface, totPorts, 100 * totIface / totPorts);
fprintf('Unconnected ports                : %d\n', totUnconn);
fprintf('Components missing a stereotype  : %d\n', missingStereotype);
fprintf('Total connectors                 : %d (timed physical connectors: %d)\n', ...
    countConnectors(root), numTimedConnectors);

try
    set_param(modelName, 'SimulationCommand', 'update');
    fprintf('Update Diagram: PASSED\n');
catch ME
    fprintf('Update Diagram: FAILED - %s\n', ME.message);
end

close_system(modelName, true);
Simulink.data.dictionary.closeAll(dictBaseName, '-discard');
systemcomposer.profile.Profile.closeAll();
fprintf('\n[Phase2] build_02_arch.m complete.\n');

%% ==========================================================================
%% Local helper functions
%% ==========================================================================
function profileName = ensureConnectorTimingStereotype(profilePath, saveDir)
%ENSURECONNECTORTIMINGSTEREOTYPE Idempotently add the Connector-applicable
%   "ConnectorTiming" stereotype to the profile and return the profile's
%   actual registered name (the prefix applyStereotype must use).
systemcomposer.profile.Profile.closeAll();
profile = systemcomposer.profile.Profile.load(profilePath);
profileName = profile.Name;
existingNames = {profile.Stereotypes.Name};
if ~any(strcmp(existingNames, 'ConnectorTiming'))
    st = addStereotype(profile, 'ConnectorTiming', 'AppliesTo', 'Connector', ...
        'Description', ...
        ['Physical bus transport-delay / multi-rate transition metadata ' ...
         '(03_EgasArch_RevA_MathWorksBinding.sysml section 1.5, ' ...
         '@SlTransportDelayBinding / @SlRateTransitionBinding).']);
    addProperty(st, 'BusChannelName', 'Type', 'string', 'DefaultValue', '""');
    addProperty(st, 'TransportDelaySec', 'Type', 'double', 'Units', 's', 'DefaultValue', '0');
    addProperty(st, 'IsRateTransition', 'Type', 'boolean', 'DefaultValue', 'false');
    addProperty(st, 'SourceSampleTimeSec', 'Type', 'double', 'Units', 's', 'DefaultValue', '0');
    addProperty(st, 'TargetSampleTimeSec', 'Type', 'double', 'Units', 's', 'DefaultValue', '0');
    save(profile, saveDir);
end
systemcomposer.profile.Profile.closeAll();
end

function pruneStaleBuses(dictPath, dictBaseName, busNames)
%PRUNESTALEBUSES Remove plain Design Data Simulink.Bus entries of the given
%   names that are not yet Data Interfaces. Such leftovers (e.g. from an
%   earlier run) would block the mirrored interface of the same name.
Simulink.data.dictionary.closeAll(dictBaseName, '-discard');
scDict = systemcomposer.openDictionary(dictPath);
interfaceNames = scDict.getInterfaceNames();
close(scDict);
Simulink.data.dictionary.closeAll(dictBaseName, '-discard');
dictObj = Simulink.data.dictionary.open(dictPath);
section = getSection(dictObj, 'Design Data');
for i = 1:numel(busNames)
    if ~any(strcmp(interfaceNames, busNames{i})) && exist(section, busNames{i})
        deleteEntry(section, busNames{i});
    end
end
saveChanges(dictObj);
close(dictObj);
end

function addMissingBusInterfaces(ifDict, busDefs)
%ADDMISSINGBUSINTERFACES Idempotently add the Bus types that Phase 1 did not
%   define as Data Interfaces mirrored on Simulink.Bus objects, so they are
%   stored as Simulink.Bus entries in EGAS_RevA_Dict.sldd and saved with it.
existingNames = ifDict.getInterfaceNames();
for i = 1:size(busDefs, 1)
    if any(strcmp(existingNames, busDefs{i, 1}))
        continue
    end
    elems = busDefs{i, 3};
    busElems = Simulink.BusElement.empty(0, size(elems, 1));
    for k = 1:size(elems, 1)
        be = Simulink.BusElement;
        be.Name = elems{k, 1};
        be.DataType = elems{k, 2};
        if ~isempty(elems{k, 3})
            be.Unit = elems{k, 3};
        end
        busElems(k) = be;
    end
    busObj = Simulink.Bus;
    busObj.Description = busDefs{i, 2};
    busObj.Elements = busElems;
    addInterface(ifDict, busDefs{i, 1}, 'SimulinkBus', busObj);
end
save(ifDict);
end

function busDefs = newBusDefinitions()
%NEWBUSDEFINITIONS Bus types for internal signals (EgasArch_Common_Signals.sysml,
%   Ctx_Context.sysml, EgasSemanticLibrary::ControllerMonitoring) missing in Phase 1.
% {busName, description, {elemName, dataType, unit; ...}}
busDefs = {
    'Bus_DriverPedalActuation', 'Driver accelerator pedal travel into HW_PedalSensor.', {
        'accelerationPedalTravel', 'double', '%'; };
    'Bus_SafeStateRequest', 'Confirmed L1/L2 fault reaction request (Stage 1 or higher).', {
        'requested', 'boolean', ''; };
    'Bus_PedalFaultStatus', 'Confirmed dual-channel pedal sensor fault status (LC01 -> LC02).', {
        'faultConfirmed', 'boolean', ''; };
    'Bus_ThrottleFaultStatus', 'Confirmed throttle sensor/actuator fault status (LC03 -> LC04).', {
        'faultConfirmed', 'boolean', ''; };
    'Bus_ExternalRequestFaultStatus', 'Confirmed external torque-request fault status (LC03 -> LC02).', {
        'faultConfirmed', 'boolean', ''; };
    'Bus_TorqueDemand', 'Internal ECU absolute torque demand (L1 -> L2 -> output stage).', {
        'requestedTorque', 'double', 'N*m'; };
    'Bus_ShutOffRequest', 'Stage 3 independent L3 shut-off request.', {
        'requested', 'boolean', ''; };
    'Bus_DashboardWarning', 'Optical driver warning signal (EGAS_e52).', {
        'warningActive', 'boolean', ''; };
    'Bus_IgnitionSignal', 'Terminal 15 ignition switch status (SYSR-19).', {
        'terminal15On', 'boolean', ''; };
    'Bus_VehicleSpeedData', 'Vehicle longitudinal speed feedback (Shr-05).', {
        'vehicleSpeed', 'double', 'm/s'; };
    'Bus_FuelIgnitionCommand', 'Fuel injection / ignition actuation command.', {
        'injectionPulseWidth', 'double', 's'; };
    'Bus_QnaQuestion', 'L3 Q&A challenge (L3 monitor -> L1 control).', {
        'questionId', 'int32', ''; 'errorCounterStatus', 'int32', ''; };
    'Bus_QnaAnswer', 'L3 Q&A response (L1 control -> L3 monitor).', {
        'combinedTestResult', 'int32', ''; 'isValid', 'boolean', ''; 'isIntentionalFaultCheck', 'boolean', ''; };
    'Bus_TorqueValue', 'Internal scalar torque value between SUD_L2 units.', {
        'torque', 'double', 'N*m'; };
    'Bus_ThrottleAngle', 'Actual throttle plate angle from HW_ThrottleActuator to Plant_EngineTorque.', {
        'actualAngle', 'double', '%'; };
    };
end

function comp = newComp(parentArch, name, profileName, stereotype, asil, ts, wcet, group, description)
%NEWCOMP Add a component and apply the stereotype with ASIL/timing props.
comp = addComponent(parentArch, name);
st = [profileName '.' stereotype];
applyStereotype(comp, st);
setProperty(comp, [st '.ASIL'], asil);
setProperty(comp, [st '.SampleTimeSec'], num2str(ts));
setProperty(comp, [st '.WCETSec'], num2str(wcet));
setProperty(comp, [st '.TaskGroupName'], group);
set_param(comp.SimulinkHandle, 'Description', description);
end

function addPorts(arch, ifDict, defs)
%ADDPORTS Add ports {name, dir, interfaceName} and assign the Dict interface.
for i = 1:size(defs, 1)
    p = addPort(arch, defs{i, 1}, defs{i, 2});
    ifc = getInterface(ifDict, defs{i, 3});
    if isempty(ifc)
        error('build_02_arch:missingInterface', 'Data Interface %s not found in dictionary.', defs{i, 3});
    end
    setInterface(p, ifc);
end
end

function p = archPortOf(comp, name)
%ARCHPORTOF Boundary (inner-side) architecture port of a component.
ports = comp.Architecture.Ports;
p = ports(strcmp({ports.Name}, name));
end

function delegate(parentComp, kids, rows)
%DELEGATE Connect a parent's boundary ports to child ports.
%   rows: {boundaryPort, 'in'|'out', childField, childPort}
for i = 1:size(rows, 1)
    boundary = archPortOf(parentComp, rows{i, 1});
    childPort = getPort(kids.(rows{i, 3}), rows{i, 4});
    if strcmp(rows{i, 2}, 'in')
        connect(boundary, childPort);
    else
        connect(childPort, boundary);
    end
end
end

function wire(srcComp, srcPort, dstComp, dstPort)
%WIRE Internal channel between two sibling components.
connect(getPort(srcComp, srcPort), getPort(dstComp, dstPort));
end

function conn = makeTimedConnector(srcPort, dstPort, connName, profileStName, ...
    busChannelName, transportDelaySec, isRateTransition, sourceTsSec, targetTsSec)
%MAKETIMEDCONNECTOR Create a named connector stamped with ConnectorTiming.
conn = connect(srcPort, dstPort);
conn.Name = connName;
stName = [profileStName '.ConnectorTiming'];
applyStereotype(conn, stName);
setProperty(conn, [stName '.BusChannelName'], busChannelName);
setProperty(conn, [stName '.TransportDelaySec'], num2str(transportDelaySec));
setProperty(conn, [stName '.IsRateTransition'], mat2str(isRateTransition));
if isRateTransition
    setProperty(conn, [stName '.SourceSampleTimeSec'], num2str(sourceTsSec));
    setProperty(conn, [stName '.TargetSampleTimeSec'], num2str(targetTsSec));
end
end

function rows = collectRows(archObj, depth, ~)
%COLLECTROWS Depth-first gate rows: name, stereotype, port/interface/
%   unconnected counts and timing properties for every component.
rows = struct('depth', {}, 'name', {}, 'stereotype', {}, 'nPorts', {}, 'nIface', {}, ...
    'nUnconn', {}, 'ts', {}, 'wcet', {}, 'group', {});
comps = archObj.Components;
for i = 1:numel(comps)
    c = comps(i);
    ports = c.Ports;
    nUnconn = sum(arrayfun(@(p) isempty(p.Connectors), ports));
    kids = c.Architecture.Components;
    if ~isempty(kids)
        innerPorts = c.Architecture.Ports;
        nUnconn = nUnconn + sum(arrayfun(@(p) isempty(p.Connectors), innerPorts));
    end
    stNames = string(c.getStereotypes());
    r.depth = depth;
    r.name = c.Name;
    r.stereotype = '';
    r.ts = '-';
    r.wcet = '-';
    r.group = '-';
    if ~isempty(stNames)
        st = char(stNames(1));
        r.stereotype = st(find(st == '.', 1) + 1:end);
        r.ts = char(string(getProperty(c, [st '.SampleTimeSec'])));
        r.wcet = char(string(getProperty(c, [st '.WCETSec'])));
        r.group = strrep(char(string(getProperty(c, [st '.TaskGroupName']))), '''', '');
    end
    r.nPorts = numel(ports);
    r.nIface = sum(arrayfun(@(p) ~isempty(p.Interface), ports));
    r.nUnconn = nUnconn;
    rows(end + 1) = r; %#ok<AGROW>
    rows = [rows, collectRows(c.Architecture, depth + 1, '')]; %#ok<AGROW>
end
end

function n = countConnectors(archObj)
%COUNTCONNECTORS Total connector count over the whole hierarchy.
n = numel(archObj.Connectors);
comps = archObj.Components;
for i = 1:numel(comps)
    n = n + countConnectors(comps(i).Architecture);
end
end
