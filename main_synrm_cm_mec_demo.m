%% main_synrm_cm_mec_demo
% Run the demo-release SynRM CM-MEC workflow from saved case data.
%
% This script does not call default parameter functions. It selects one
% released case, loads its case configuration and precomputed intermediate
% data, and runs the public rotor-position-dependent MEC calculation.

clearvars;
clc;
close all;
warning('off', 'MATLAB:polyshape:repairedBySimplify');

%% 1. Configure environment

projectRoot = pwd;

if ~isfolder(fullfile(projectRoot, 'functions')) || ...
   ~isfolder(fullfile(projectRoot, 'data', 'demo_precomputed'))
    error('main_synrm_cm_mec_demo:ProjectRootNotFound', ...
        ['Please set the MATLAB Current Folder to the ', ...
         'synrm-cm-mec-v0.1.0-demo project root before running this script.']);
end

addpath(genpath(fullfile(projectRoot, 'functions')));

%% 2. Select released demo case

% Available released case IDs:
% - flux_pp2_i100_b45
% - flux_pp2_i150_b60
% - torque_pp2_i100_b45
% - torque_pp2_i150_b60
% - map_pp2_q3_fb3_allslotting
% - map_pp2_q3_fb3_statorslotting
% - lhs_pp2_q2
% - lhs_pp2_q3
% - lhs_pp3_q2
% - lhs_pp3_q3
%
% demoCase.dataSize controls the released data package size for LHS and map
% cases. Single-point cases ignore this field.
% - "small": lightweight n20 data package for quick GitHub demos.
% - "full": full released data package when available.
demoCase.caseId   = "lhs_pp2_q2";
demoCase.dataSize = "small";  % "full" or "small"
demoCase          = resolve_demo_case_files(demoCase, projectRoot);

%% 3. Load case configuration and precomputed data

caseConfigData   = load(demoCase.configFile, 'caseConfig');
demoDataFileData = load(demoCase.precomputedFile, 'demoData');

caseConfig = caseConfigData.caseConfig;
demoData   = demoDataFileData.demoData;

params  = caseConfig.params;
options = caseConfig.options;
request = caseConfig.request;
derived = caseConfig.derived;

%% 4. Configure demo calculation request

% Keep the loaded case request as the baseline and select the public outputs
% returned by the demo calculation.
request.calculationTarget                        = "torque";
request.outputs.geometry.enabled                 = true;
request.outputs.mapping.enabled                  = false;
request.outputs.relativePermeance.stator.enabled = false;
request.outputs.relativePermeance.rotor.enabled  = false;
request.outputs.individualPermeance.enabled      = false;
request.outputs.permeanceMatrix.static.enabled   = false;
request.outputs.permeanceMatrix.P_ag_l.storageMode = "none";      % "none", "selected", or "all"
request.outputs.mecSolution.storageMode            = "none";      % "none", "selected", or "all"
request.outputs.fluxDensity.storageMode            = "selected";  % "none", "selected", or "all"
request.outputs.fluxDensity.selectedRotorPositionIndices = 1;
request.outputs.torque.enabled                   = true;

% Plot switches can be enabled independently from returned output groups.
request.plot.geometry                         = false;
request.plot.rotorMapping                     = false;
request.plot.statorMapping                    = false;
request.plot.statorSlotting                   = false;
request.plot.rotorBarrierOpening              = false;
request.plot.mecArchitecture                  = false;
request.plot.fluxDensity.enabled              = false;
request.plot.fluxDensity.components           = "final";
request.plot.fluxDensity.direction            = "both";
request.plot.fluxDensity.rotorPositionIndices = 1;
request.plot.torque.enabled                   = false;

%% 5. Run selected demo calculation

if demoCase.task == "lhs"
    % LHS demo cases store one precomputed package per sampled design point.
    [lhsDemoResults, lhsDemoDiagnostics] = run_lhs_sampling_demo(params, options, request, demoData);
elseif demoCase.task == "torqueMap"
    % Torque-map demo cases store one precomputed package per exported grid point.
    [mapDemoResults, mapDemoDiagnostics] = run_two_parameter_map_demo(params, options, request, demoData);
else
    % Single-point demos store one precomputed package in demoData.case(1).
    precomputed = demoData.case(1).precomputed;
    [results, diagnostics] = calc_synrm_cm_mec_demo(params, options, request, derived, precomputed);
end

%% 6. Remove project paths

% Remove paths added by this script so the MATLAB session returns to the
% previous project-path state.
rmpath(genpath(fullfile(projectRoot, 'functions')));


