function diagnostics = update_output_summary(diagnostics, results, runControl)
%UPDATE_OUTPUT_SUMMARY Summarize public outputs returned by one MEC run.
%
%   diagnostics = UPDATE_OUTPUT_SUMMARY(diagnostics, results, runControl)
%   updates diagnostics.outputSummary from the fields that are currently
%   present in results. It is safe to call after a complete run or after an
%   early return, such as invalid geometry.

    %% Record output group availability
    diagnostics.outputSummary.hasGeometry    = isfield(results, 'geometry');
    diagnostics.outputSummary.hasMapping     = isfield(results, 'mapping');
    diagnostics.outputSummary.hasFluxDensity = isfield(results, 'fluxDensity');
    diagnostics.outputSummary.hasTorque      = isfield(results, 'torque');
    diagnostics.outputSummary.hasMecSolution = isfield(results, 'mecSolution');
    diagnostics.outputSummary.hasP_ag_l      = isfield(results, 'permeanceMatrix') && ...
                                                isfield(results.permeanceMatrix, 'airGap') && ...
                                                isfield(results.permeanceMatrix.airGap, 'P_ag_l');

    %% Record storage policies
    diagnostics.outputSummary.fluxDensityStorageMode = runControl.storageMode.fluxDensity;
    diagnostics.outputSummary.P_ag_lStorageMode      = runControl.storageMode.P_ag_l;
    diagnostics.outputSummary.mecSolutionStorageMode = runControl.storageMode.mecSolution;

    %% Count stored rotor-position-dependent outputs
    if diagnostics.outputSummary.hasFluxDensity
        diagnostics.outputSummary.numStoredFluxDensityPositions = numel(results.fluxDensity.rotorPositionIndex);
    else
        diagnostics.outputSummary.numStoredFluxDensityPositions = 0;
    end

    if diagnostics.outputSummary.hasP_ag_l
        diagnostics.outputSummary.numStoredP_ag_lPositions = numel(results.permeanceMatrix.airGap.P_ag_l.rotorPositionIndex);
    else
        diagnostics.outputSummary.numStoredP_ag_lPositions = 0;
    end

    if diagnostics.outputSummary.hasMecSolution
        diagnostics.outputSummary.numStoredMecSolutionPositions = numel(results.mecSolution.rotorPositionIndex);
    else
        diagnostics.outputSummary.numStoredMecSolutionPositions = 0;
    end
end