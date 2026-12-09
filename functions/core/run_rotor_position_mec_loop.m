function rotorPositionResult = run_rotor_position_mec_loop(nodeCoordinates, individualPermeance, ...
                                                                              permeanceMatrix, relativePermeance, ...
                                                                              params, options, request, derived)
%RUN_ROTOR_POSITION_MEC_LOOP Run rotor-position-dependent MEC workflow.
%
%   RUN_ROTOR_POSITION_MEC_LOOP(nodeCoordinates, individualPermeance,
%   permeanceMatrix, relativePermeance, params, options, request, derived)
%   loops over the requested rotor positions, updates the position-dependent
%   MEC inputs, solves the MEC equation, calculates air-gap flux density, and
%   collects requested rotor-position-dependent outputs.
%
%   Inputs:
%   - nodeCoordinates: MEC node-coordinate data.
%   - individualPermeance: individual MEC permeances.
%   - permeanceMatrix: static MEC permeance matrix blocks.
%   - relativePermeance: stator and rotor relative permeance profiles.
%   - params: physical machine and operating-point inputs.
%   - options: model-formulation and numerical-solver options.
%   - request: run target, rotor-position range, and output-selection flags.
%   - derived: deterministic values calculated from params, options, and request.
%
%   Outputs:
%   - rotorPositionResult: requested rotor-position-dependent outputs.

    %% Unpack rotor-position request
    rotorPosition              = derived.rotorPosition;
    numRotorPositions          = rotorPosition.numPositions;
    calculationTarget          = string(request.calculationTarget);
    calculateTorque            = calculationTarget == "torque";
    initialRotorAngleMech_rad  = derived.operatingPoint.initialRotorAngleMech_rad;
    P_ag_lStorageMode          = string(request.outputs.permeanceMatrix.P_ag_l.storageMode);
    mecSolutionStorageMode     = string(request.outputs.mecSolution.storageMode);
    fluxDensityStorageMode     = string(request.outputs.fluxDensity.storageMode);

    outputP_ag_l      = P_ag_lStorageMode ~= "none";
    outputMecSolution = mecSolutionStorageMode ~= "none";
    outputFluxDensity = fluxDensityStorageMode ~= "none";

    selectedP_ag_lIndices = resolve_storage_indices(P_ag_lStorageMode, ...
                                                    request.outputs.permeanceMatrix.P_ag_l.selectedRotorPositionIndices, ...
                                                    numRotorPositions, 'P_ag_l');

    selectedMecSolutionIndices = resolve_storage_indices(mecSolutionStorageMode, ...
                                                         request.outputs.mecSolution.selectedRotorPositionIndices, ...
                                                         numRotorPositions, 'mecSolution');

    selectedFluxDensityIndices = resolve_storage_indices(fluxDensityStorageMode, ...
                                                         request.outputs.fluxDensity.selectedRotorPositionIndices, ...
                                                         numRotorPositions, 'fluxDensity');

    %% Initialize requested output buffers
    rotorPositionResult = struct();

    if outputP_ag_l
        P_ag_lData = cell(1, numel(selectedP_ag_lIndices));
    end

    if outputMecSolution
        mecSolutionData = cell(1, numel(selectedMecSolutionIndices));
    end

    if outputFluxDensity
        fluxDensityData = cell(1, numel(selectedFluxDensityIndices));
    end

    if calculateTorque
        torque_Nm = nan(numRotorPositions, 1);
    end

    %% Run rotor-position loop
    for iPosition = 1:numRotorPositions
        currentRotorAngleMech_rad = rotorPosition.rotorAngleMech_rad(iPosition);
        currentRotorTime_s        = rotorPosition.time_s(iPosition);

        % Update position-dependent MEC inputs:
        % - winding MMF source on the full air-gap node domain
        % - stator slotting relative permeance on the computation domain
        % - air-gap-to-rotor connection and lower air-gap permeance P_ag_l
        rotorPositionMecInput = update_rotor_position_dependent_mec_inputs(currentRotorAngleMech_rad, initialRotorAngleMech_rad, ...
                                                                           currentRotorTime_s, nodeCoordinates, ...
                                                                           individualPermeance, ...
                                                                           relativePermeance, params, options, derived);
        % Solve the MEC system equation and return magnetic scalar
        % potentials for stator, air-gap, and rotor MEC layers.
        mecSolution = solve_mec_equation(permeanceMatrix, rotorPositionMecInput, options, derived);

        % Calculate slotless, stator-corrected, rotor-corrected, and final
        % air-gap flux-density components for the current rotor position.
        fluxDensity = calc_air_gap_flux_density(mecSolution, rotorPositionMecInput, relativePermeance, ...
                                                params, options, derived);

        if calculateTorque
            % Flux density is calculated over one full pole-pair domain, while
            % MST torque only needs the one-pole symmetry-domain samples.
            % The final flux-density components already include the enabled
            % stator and rotor slotting effects.
            torqueIntegrationIndex = 1:(numel(fluxDensity.spatialAngleMech_rad) - 1) / 2 + 1;

            torque_Nm(iPosition) = calc_torque_mst(params.machine.polePairs, params.machine.stackLength_mm / 1000, ...
                                                   derived.airGap.centerRadius_mm / 1000, params.material.mu0_Hpm, ...
                                                   fluxDensity.final.B_r(torqueIntegrationIndex), ...
                                                   fluxDensity.final.B_t(torqueIntegrationIndex), ...
                                                   fluxDensity.spatialAngleMech_rad(torqueIntegrationIndex));
        end

        % Store requested position-dependent data only when the current
        % position belongs to the selected/all output policy.
        if outputP_ag_l
            P_ag_lData = store_selected_rotor_position_data(P_ag_lData, selectedP_ag_lIndices, ...
                                                            iPosition, rotorPositionMecInput.P_ag_l);
        end

        if outputMecSolution
            mecSolutionData = store_selected_rotor_position_data(mecSolutionData, selectedMecSolutionIndices, ...
                                                                 iPosition, mecSolution);
        end

        if outputFluxDensity
            fluxDensityData = store_selected_rotor_position_data(fluxDensityData, selectedFluxDensityIndices, ...
                                                                 iPosition, fluxDensity);
        end
    end

    %% Store requested air-gap-to-rotor coupling output
    if outputP_ag_l
        rotorPositionResult.permeanceMatrix.airGap.P_ag_l                        = struct();
        rotorPositionResult.permeanceMatrix.airGap.P_ag_l.storageMode            = P_ag_lStorageMode;
        rotorPositionResult.permeanceMatrix.airGap.P_ag_l.rotorPositionIndex     = selectedP_ag_lIndices;
        rotorPositionResult.permeanceMatrix.airGap.P_ag_l.rotorAngleMech_rad   = rotorPosition.rotorAngleMech_rad(selectedP_ag_lIndices);
        rotorPositionResult.permeanceMatrix.airGap.P_ag_l.rotorAngleMech_deg   = rotorPosition.rotorAngleMech_deg(selectedP_ag_lIndices);
        rotorPositionResult.permeanceMatrix.airGap.P_ag_l.rotorPositionTime_s    = rotorPosition.time_s(selectedP_ag_lIndices);
        rotorPositionResult.permeanceMatrix.airGap.P_ag_l.data                   = P_ag_lData;
    end

    %% Store requested MEC solution output
    if outputMecSolution
        rotorPositionResult.mecSolution                        = struct();
        rotorPositionResult.mecSolution.storageMode            = mecSolutionStorageMode;
        rotorPositionResult.mecSolution.rotorPositionIndex     = selectedMecSolutionIndices;
        rotorPositionResult.mecSolution.rotorAngleMech_rad     = rotorPosition.rotorAngleMech_rad(selectedMecSolutionIndices);
        rotorPositionResult.mecSolution.rotorAngleMech_deg     = rotorPosition.rotorAngleMech_deg(selectedMecSolutionIndices);
        rotorPositionResult.mecSolution.rotorPositionTime_s    = rotorPosition.time_s(selectedMecSolutionIndices);
        rotorPositionResult.mecSolution.data                   = mecSolutionData;
    end

    %% Store requested flux-density output
    if outputFluxDensity
        firstFluxDensity = fluxDensityData{1};

        rotorPositionResult.fluxDensity                        = struct();
        rotorPositionResult.fluxDensity.storageMode            = fluxDensityStorageMode;
        rotorPositionResult.fluxDensity.rotorPositionIndex     = selectedFluxDensityIndices;
        rotorPositionResult.fluxDensity.rotorAngleMech_rad     = rotorPosition.rotorAngleMech_rad(selectedFluxDensityIndices);
        rotorPositionResult.fluxDensity.rotorAngleMech_deg     = rotorPosition.rotorAngleMech_deg(selectedFluxDensityIndices);
        rotorPositionResult.fluxDensity.rotorPositionTime_s    = rotorPosition.time_s(selectedFluxDensityIndices);
        rotorPositionResult.fluxDensity.spatialAngleMech_rad   = firstFluxDensity.spatialAngleMech_rad;
        rotorPositionResult.fluxDensity.B_r                    = cell2mat(cellfun(@(x) x.B_r, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.B_t                    = cell2mat(cellfun(@(x) x.B_t, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.B_rInterp              = cell2mat(cellfun(@(x) x.B_rInterp, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.B_tInterp              = cell2mat(cellfun(@(x) x.B_tInterp, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.B_sr                   = cell2mat(cellfun(@(x) x.B_sr, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.B_st                   = cell2mat(cellfun(@(x) x.B_st, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.B_rr                   = cell2mat(cellfun(@(x) x.B_rr, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.B_rt                   = cell2mat(cellfun(@(x) x.B_rt, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.B_rsr                  = cell2mat(cellfun(@(x) x.B_rsr, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.B_rst                  = cell2mat(cellfun(@(x) x.B_rst, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.final.B_r              = cell2mat(cellfun(@(x) x.final.B_r, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.final.B_t              = cell2mat(cellfun(@(x) x.final.B_t, fluxDensityData, 'UniformOutput', false));
        rotorPositionResult.fluxDensity.final.description      = firstFluxDensity.final.description;
    end

    %% Store torque waveform output
    if calculateTorque
        rotorPositionResult.torque                        = struct();
        rotorPositionResult.torque.rotorPositionIndex     = (1:numRotorPositions).';
        rotorPositionResult.torque.rotorAngleMech_rad     = rotorPosition.rotorAngleMech_rad(:);
        rotorPositionResult.torque.rotorAngleMech_deg     = rotorPosition.rotorAngleMech_deg(:);
        rotorPositionResult.torque.rotorPositionTime_s    = rotorPosition.time_s(:);
        rotorPositionResult.torque.value_Nm               = torque_Nm;
        rotorPositionResult.torque.average_Nm             = mean(torque_Nm);

        if numRotorPositions > 1
            rotorPositionResult.torque.ripple_pct = ...
                (max(torque_Nm) - min(torque_Nm)) / rotorPositionResult.torque.average_Nm * 100;
        else
            rotorPositionResult.torque.ripple_pct = NaN;
        end
    end
end


