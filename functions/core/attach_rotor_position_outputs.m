function results = attach_rotor_position_outputs(results, rotorPositionResult, runControl)
%ATTACH_ROTOR_POSITION_OUTPUTS Attach requested position-dependent outputs.
%
%   results = ATTACH_ROTOR_POSITION_OUTPUTS(results, rotorPositionResult,
%   runControl) copies rotor-position-dependent outputs from the rotor-position
%   loop result to the public result structure according to the validated request
%   switches in runControl.
%
%   Outputs handled here:
%   - Lower air-gap-to-rotor permeance matrix P_ag_l.
%   - MEC solution snapshots.
%   - Air-gap flux-density waveforms.
%   - Torque waveform.

    %% Store requested lower air-gap-to-rotor permeance matrix
    if runControl.output.P_ag_l
        if ~isfield(results, 'permeanceMatrix')
            results.permeanceMatrix = struct();
        end

        if ~isfield(results.permeanceMatrix, 'airGap')
            results.permeanceMatrix.airGap = struct();
        end

        results.permeanceMatrix.airGap.P_ag_l = rotorPositionResult.permeanceMatrix.airGap.P_ag_l;
    end

    %% Store requested MEC solution snapshots
    if runControl.output.mecSolution
        results.mecSolution = rotorPositionResult.mecSolution;
    end

    %% Store requested flux-density waveforms
    if runControl.output.fluxDensity
        results.fluxDensity = rotorPositionResult.fluxDensity;
    end

    %% Store requested torque waveform
    if runControl.output.torque
        results.torque = rotorPositionResult.torque;
    end
end