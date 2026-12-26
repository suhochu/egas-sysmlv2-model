%% build_01_dict_and_profile.m
% Phase 1: EGAS RevA Data Dictionary & Safety Profile builder.
%
% Idempotently (re)creates:
%   1. data/EGAS_RevA_Dict.sldd
%      - 22 Simulink.Parameter calibration/fixed/plant entries
%      - 2 enumerations (EgasSafeState, InterventionKind)
%      - 12 Simulink.Bus signal structures (from EgasArch_Common_Signals.sysml)
%   2. data/EGAS_Safety_Profile.xml
%      - "EGAS_Safety_Profile" System Composer profile (registered name equals the file name), 1 abstract base stereotype
%        (EgasElementBase: ASIL/SampleTimeSec/WCETSec/TaskGroupName) + 10
%        concrete component stereotypes inheriting from it.
%
% SSoT: 07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml (Sections 1.1,
% 1.1b, 1.2), 07_Revisions/02_EgasArch_SampleRevA.sysml,
% 00_Common/EgasArch_Common_Signals.sysml, 00_Common/EgasArch_Common_Catalog.sysml.

%% ------------------------------------------------------------------------
%% 0. Paths
%% ------------------------------------------------------------------------
scriptsDir = fileparts(mfilename('fullpath'));
projRoot = fileparts(scriptsDir); % .../08_Outputs/egas_reva_mw
dataDir = fullfile(projRoot, 'data');
if ~isfolder(dataDir)
    mkdir(dataDir);
end

dictPath = fullfile(dataDir, 'EGAS_RevA_Dict.sldd');
dictBaseName = 'EGAS_RevA_Dict.sldd';
profileTargetPath = fullfile(dataDir, 'EGAS_Safety_Profile.xml');

%% ------------------------------------------------------------------------
%% 1. Idempotent (re)creation of EGAS_RevA_Dict.sldd
%% ------------------------------------------------------------------------
Simulink.data.dictionary.closeAll(dictBaseName, '-discard');
if isfile(dictPath)
    delete(dictPath);
end

dictObj = Simulink.data.dictionary.create(dictPath);
designData = getSection(dictObj, 'Design Data');

% --- 1.1 Enumerations ------------------------------------------------------
addEnumType(designData, 'EgasSafeState', 'int32', ...
    'EGAS safe-state staging (SG-01, 02_3_EgasArch_Safety_Goal.sysml / 02_4_EgasArch_Ctx_Context.sysml).', ...
    {
    'NormalOperation', 0, 'Stage 0: nominal driving operation.';
    'TorqueLimited',   1, 'Stage 1: limp-home propulsion torque limitation.';
    'FuelCutOff',      2, 'Stage 2: irreversible L2 SW injection cut-off (ICO).';
    'FullCutOff',      3, 'Stage 3: independent L3 HW power-output-stage shut-off.';
    });

addEnumType(designData, 'InterventionKind', 'int32', ...
    'External ECU torque request type (00_Common/EgasArch_Common_Foundation.sysml).', ...
    {
    'absolute', 0, 'Requested torque is an absolute target value.';
    'relative', 1, 'Requested torque is a relative offset.';
    });

% --- 1.2 Calibration parameters (Tunable, Simulink.Parameter) --------------
% [name, value, dataType, docUnits, description]
tunableParams = {
    'K_SUD_ConfirmTime_s',     0.1,  'double', 's', 'SUD (L2 SUD coordinator) debounce confirmation time.';
    'K_PVS_DevLimit_pct',      5.0,  'double', '%', 'PVS1/PVS2 pedal sensor channel deviation limit.';
    'K_PVS_ConfirmTime_s',     0.05, 'double', 's', 'PVS channel-deviation debounce confirmation time.';
    'K_TPS_DevLimit_pct',      5.0,  'double', '%', 'TPS1/TPS2 throttle position sensor deviation limit.';
    'K_THR_TrackErrLimit_pct', 7.0,  'double', '%', 'Throttle actuator command-vs-feedback tracking error limit.';
    'K_TPS_ConfirmTime_s',     0.05, 'double', 's', 'TPS deviation / throttle tracking-error debounce confirmation time.';
    'K_EXT_ReqTimeout_s',      0.1,  'double', 's', 'External ECU (TCU/ESP/AC) torque-request bus timeout.';
    'K_L3_WrongAnsMax_cnt',    3,    'int32',  '',  'Level 3 Q&A maximum tolerated wrong-answer count.';
    };
for i = 1:size(tunableParams, 1)
    addScalarParameter(designData, tunableParams{i, 1}, tunableParams{i, 2}, ...
        tunableParams{i, 3}, tunableParams{i, 4}, true, tunableParams{i, 5});
end

% --- 1.3 Fixed Safety & Config parameters (Non-tunable) --------------------
fixedParams = {
    'K_L3_QuestionCount_cnt',   12,   'int32',  '',    'Level 3 Q&A configured diagnostic question-pool size.';
    'T_L3_QnaCycle_s',          0.04, 'double', 's',   'Level 3 Q&A supervision task cycle period (l3QnaTask).';
    'K_LimpHomeTorqueLimit_Nm', 50,   'double', 'N*m', 'Stage 1 (TorqueLimited) maximum permissible propulsion torque.';
    'sg01Ftti',                 1.0,  'double', 's',   'Safety Goal SG-01 Fault Tolerant Time Interval (FTTI).';
    'p1Fdti',                   0.5,  'double', 's',   'Path P1 (Level 2) allocated Fault Detection Time Interval.';
    'p1Frti',                   0.3,  'double', 's',   'Path P1 (Level 2) allocated Fault Reaction Time Interval.';
    'l3Fdti',                   0.24, 'double', 's',   'Path P3 (Level 3) allocated Fault Detection Time Interval.';
    'l3Frti',                   0.3,  'double', 's',   'Path P3 (Level 3) allocated Fault Reaction Time Interval.';
    };
for i = 1:size(fixedParams, 1)
    addScalarParameter(designData, fixedParams{i, 1}, fixedParams{i, 2}, ...
        fixedParams{i, 3}, fixedParams{i, 4}, false, fixedParams{i, 5});
end

% --- 1.4 Plant Contract parameters (Simulink/Simscape plant stubs) ---------
plantParams = {
    'P_ENG_MaxTorque_Nm',       250,  'double', 'N*m', 'Plant_EngineTorque maximum deliverable engine torque.';
    'P_ENG_IdleTorque_Nm',      15,   'double', 'N*m', 'Plant_EngineTorque idle engine torque.';
    'P_THR_LimpHomeAngle_pct',  8.0,  'double', '%',   'Plant_ThrottleActuator default/limp-home throttle angle.';
    'P_THR_Tau_s',              0.03, 'double', 's',   'Plant_ThrottleActuator first-order-lag time constant.';
    'P_ENG_Tau_s',              0.08, 'double', 's',   'Plant_EngineTorque first-order-lag time constant.';
    'P_VEH_NominalSpeed_mps',   16.7, 'double', 'm/s', 'Nominal test vehicle speed (~60 km/h).';
    };
for i = 1:size(plantParams, 1)
    addScalarParameter(designData, plantParams{i, 1}, plantParams{i, 2}, ...
        plantParams{i, 3}, plantParams{i, 4}, false, plantParams{i, 5});
end

% --- 1.5 Data Interfaces / Simulink.Bus (EgasArch_Common_Signals.sysml) ----
% Each row: {busName, description, {elemName, dataType, unit; ...}}
busDefs = {
    'Bus_AccelerationPedalPosition', 'Redundant dual-channel accelerator pedal sensor signals (SReq-01, SYSR-16).', {
        'pvs1Percentage', 'double', '%';
        'pvs2Percentage', 'double', '%';
        };
    'Bus_ThrottleControlCommand', 'Electronic throttle actuation command from ecu to throttleValve.', {
        'targetAngle',        'double',  '%';
        'powerStageEnabled',  'boolean', '';
        };
    'Bus_ThrottlePositionFeedback', 'Redundant dual-channel throttle position feedback (SReq-02, SYSR-17).', {
        'tps1Percentage', 'double', '%';
        'tps2Percentage', 'double', '%';
        };
    'Bus_CruiseControlRequest', 'Optional cruise control lever input from ccLever to ecu (EGAS v6.0 Fig 1).', {
        'active',             'boolean', '';
        'cancelRequested',    'boolean', '';
        'targetSpeed',        'double',  'm/s';
        };
    'Bus_BrakePedalPosition', 'Redundant brake system signal from brake to ecu (EGAS_e38, e198).', {
        'pressure',                 'double',  'Pa';
        'stopLightSwitchActive',    'boolean', '';
        'brakeTestSwitchActive',    'boolean', '';
        };
    'Bus_EngineSensorData', 'Physical engine state feedback from engine to ecu (EGAS_e137-e138).', {
        'engineSpeed',          'double', 'rad/s';
        'intakeAirMassFlow',    'double', 'kg/s';
        };
    'Bus_TorqueInterventionRequest', 'External ECU torque intervention frame (EGAS_e51, SReq-04).', {
        'requestedTorqueDelta', 'double',                   'N*m';
        'interventionType',     'Enum: InterventionKind',   '';
        'aliveCounter',         'int32',                    '';
        'checksum',             'int32',                    '';
        };
    'Bus_TorqueMonitorStatus', 'Observable L2 torque-monitoring diagnostic snapshot.', {
        'permissibleTorque', 'double',  'N*m';
        'actualTorque',      'double',  'N*m';
        'excessDetected',    'boolean', '';
        };
    'Bus_BrakeCruiseFaultStatus', 'Confirmed brake-switch or cruise-lever sensor fault status (SReq-03, SYSR-18).', {
        'faultConfirmed',            'boolean', '';
        'cruiseControlSwitchedOff',  'boolean', '';
        };
    'Bus_PowerProgrammingFaultStatus', 'Confirmed ROM/program-flow integrity or power-supply fault status (SReq-06, SYSR-20).', {
        'faultConfirmed',             'boolean', '';
        'bootBlockOrShutoffActive',   'boolean', '';
        };
    'Bus_StartupSelfTestStatus', 'Pre-start Level 3 self-test result (EGAS_e403, e404, e642).', {
        'shutdownPathTestPassed', 'boolean', '';
        'romIntegrityTestPassed', 'boolean', '';
        'engineStartPermitted',   'boolean', '';
        };
    'Bus_InjectionCutOffRequest', 'Stage 2 Safe State (FuelCutOff) request (EGAS_e34, FSR-05, SYSR-09).', {
        'icoRequested', 'boolean', '';
        'irreversible', 'boolean', '';
        };
    };
for i = 1:size(busDefs, 1)
    addBusType(designData, busDefs{i, 1}, busDefs{i, 2}, busDefs{i, 3});
end

saveChanges(dictObj);
close(dictObj);
fprintf('[Phase1] EGAS_RevA_Dict.sldd saved: %s\n', dictPath);

%% ------------------------------------------------------------------------
%% 2. Idempotent (re)creation of EGAS_Safety_Profile.xml
%% ------------------------------------------------------------------------
systemcomposer.profile.Profile.closeAll();
if isfile(profileTargetPath)
    delete(profileTargetPath);
end

profile = systemcomposer.profile.Profile.createProfile('EGAS_Safety_Profile');

baseStereotype = addStereotype(profile, 'EgasElementBase', ...
    'AppliesTo', 'Component', 'Abstract', true, ...
    'Description', 'Common EGAS stereotype base carrying ASIL and timing/task metadata shared by all 10 concrete stereotypes.');
addProperty(baseStereotype, 'ASIL', 'Type', 'string', 'DefaultValue', '"QM"');
addProperty(baseStereotype, 'SampleTimeSec', 'Type', 'double', 'Units', 's', 'DefaultValue', '0');
addProperty(baseStereotype, 'WCETSec', 'Type', 'double', 'Units', 's', 'DefaultValue', '0');
addProperty(baseStereotype, 'TaskGroupName', 'Type', 'string', 'DefaultValue', '""');

% {stereotypeName, description}
stereotypeDefs = {
    'LogicalSystem',     'Top-level EGAS logical/SW architecture root (EGAS_Logical_SW_Arch, EGAS_RevA_System).';
    'ECU',               'Electronic Control Unit software container (EGAS_ECU_SW).';
    'Level1',            'Level 1 input diagnostics & control components (LC01_L1InputDiagnostics, LC02_L1Control).';
    'Level2',            'Level 2 monitoring/SUD & reaction components (LC03_L2Monitor_SUD, LC04_L2Reaction, SUD_L2_1..6).';
    'PowerOutputStage',  'Level 2 output/power-stage components (LC05_L2OutputStage, HW_PowerStage).';
    'Level3ASIC',        'Independent Level 3 controller-monitoring components (LC06_L3Monitor, HW_L3_ASIC).';
    'HardwarePlatform',  'Physical hardware platform container (EGAS_HW_Platform).';
    'SensorHW',          'Physical sensor hardware nodes (e.g. HW_PedalSensor).';
    'MCU',               'Main microcontroller unit hardware (HW_MCU).';
    'ActuatorHW',        'Physical actuator hardware (HW_ThrottleActuator).';
    };
for i = 1:size(stereotypeDefs, 1)
    addStereotype(profile, stereotypeDefs{i, 1}, 'Parent', baseStereotype, ...
        'Description', stereotypeDefs{i, 2});
end

savedProfilePath = save(profile, dataDir);
if ~strcmp(savedProfilePath, profileTargetPath)
    if isfile(profileTargetPath)
        delete(profileTargetPath);
    end
    movefile(savedProfilePath, profileTargetPath);
end
systemcomposer.profile.Profile.closeAll();
fprintf('[Phase1] EGAS_Safety_Profile.xml saved: %s\n', profileTargetPath);

%% ------------------------------------------------------------------------
%% 3. Gate verification: report all saved entries & stereotypes
%% ------------------------------------------------------------------------
verifyDictObj = Simulink.data.dictionary.open(dictPath);
verifySection = getSection(verifyDictObj, 'Design Data');
allEntries = find(verifySection);
fprintf('\n=== Phase 1 Gate: EGAS_RevA_Dict.sldd entries (%d total) ===\n', numel(allEntries));
fprintf('%-32s %-12s %s\n', 'Entry Name', 'Class', 'Value/Elements');
for i = 1:numel(allEntries)
    entryVal = getValue(allEntries(i));
    switch class(entryVal)
        case 'Simulink.Parameter'
            detail = sprintf('Value=%s DataType=%s', mat2str(double(entryVal.Value)), entryVal.DataType);
        case 'Simulink.Bus'
            detail = sprintf('%d elements', numel(entryVal.Elements));
        case 'Simulink.data.dictionary.EnumTypeDefinition'
            detail = sprintf('%d members (%s)', numel(entryVal.Enumerals), ...
                strjoin({entryVal.Enumerals.Name}, ','));
        otherwise
            detail = class(entryVal);
    end
    fprintf('%-32s %-12s %s\n', allEntries(i).Name, class(entryVal), detail);
end
Simulink.data.dictionary.closeAll(dictBaseName, '-discard');

verifyProfile = systemcomposer.profile.Profile.load(profileTargetPath);
allStereotypes = verifyProfile.Stereotypes;
fprintf('\n=== Phase 1 Gate: EGAS_Safety_Profile.xml stereotypes (%d total) ===\n', numel(allStereotypes));
fprintf('%-20s %-12s %-10s %s\n', 'Stereotype', 'AppliesTo', 'Abstract', 'Property Count');
for i = 1:numel(allStereotypes)
    st = allStereotypes(i);
    fprintf('%-20s %-12s %-10d %d\n', st.Name, char(st.AppliesTo), st.Abstract, numel(st.Properties));
end
systemcomposer.profile.Profile.closeAll();

fprintf('\n[Phase1] Build complete.\n');

%% ==========================================================================
%% Local helper functions
%% ==========================================================================
function addEnumType(section, typeName, storageType, description, members)
%ADDENUMTYPE Add or replace a Simulink.data.dictionary.EnumTypeDefinition entry.
%   members is an Nx3 cell array: {memberName, memberValue, memberDescription}.
if exist(section, typeName)
    deleteEntry(section, typeName);
end
enumDef = Simulink.data.dictionary.EnumTypeDefinition;
enumDef.StorageType = storageType;
enumDef.Description = description;
for i = 1:size(members, 1)
    appendEnumeral(enumDef, members{i, 1}, members{i, 2}, members{i, 3});
end
removeEnumeral(enumDef, 1); % drop the default placeholder 'enum1' member
addEntry(section, typeName, enumDef);
end

function addScalarParameter(section, name, value, dataType, docUnits, isTunable, description)
%ADDSCALARPARAMETER Add or replace a Simulink.Parameter dictionary entry.
%   isTunable=true uses CoderInfo.StorageClass='ExportedGlobal' (tunable
%   calibration); isTunable=false leaves the default 'Auto' storage class
%   (fixed normative budget / plant contract value, inlined at code-gen).
if exist(section, name)
    deleteEntry(section, name);
end
p = Simulink.Parameter;
p.Value = value;
p.DataType = dataType;
p.Description = description;
if ~isempty(docUnits)
    p.DocUnits = docUnits;
end
if isTunable
    p.CoderInfo.StorageClass = 'ExportedGlobal';
end
addEntry(section, name, p);
end

function addBusType(section, name, description, elements)
%ADDBUSTYPE Add or replace a Simulink.Bus dictionary entry.
%   elements is an Nx3 cell array: {elemName, dataType, unit}.
if exist(section, name)
    deleteEntry(section, name);
end
busElems = Simulink.BusElement.empty(0, size(elements, 1));
for i = 1:size(elements, 1)
    be = Simulink.BusElement;
    be.Name = elements{i, 1};
    be.DataType = elements{i, 2};
    if ~isempty(elements{i, 3})
        be.Unit = elements{i, 3};
    end
    busElems(i) = be;
end
busObj = Simulink.Bus;
busObj.Description = description;
busObj.Elements = busElems;
addEntry(section, name, busObj);
end
