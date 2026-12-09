function [results, diagnostics] = calc_synrm_cm_mec_demo(params, options, request, derived, precomputed)
%CALC_SYNRM_CM_MEC_DEMO Run demo-release SynRM CM-MEC calculation.
%
%   [results, diagnostics] = CALC_SYNRM_CM_MEC_DEMO(params, options,
%   request, derived, precomputed) runs the demo-release CM-MEC workflow
%   using stored intermediate data for the offline-generated model-building blocks.
%
%   Inputs:
%   - params, options, request, derived: loaded case configuration structures.
%   - precomputed: demo-release intermediate data package.
%
%   Outputs:
%   - results: requested geometry, precomputed groups, flux density, or torque.
%   - diagnostics: geometry status, timing, and output summary.
%
%   Workflow:
%   This function follows the public CM-MEC calculation sequence while`r`n%   reading stored demo data for the offline-generated mapping, slotting,`r`n%   individual-permeance, and static MEC matrix blocks.
    totalTimer = tic;

    results = struct();

    % Validate request/options consistency and collect workflow switches.
    runControl = validate_calculation_request(options, request, derived);

    % Initialize diagnostics groups and store run-level metadata.
    diagnostics = initialize_calculation_diagnostics(params, options, derived, runControl);

    %% Unpack validated workflow switches
    outputGeometry                = runControl.output.geometry;
    outputMapping                 = runControl.output.mapping;
    outputStatorRelativePermeance = runControl.output.statorRelativePermeance;
    outputRotorRelativePermeance  = runControl.output.rotorRelativePermeance;
    outputIndividualPermeance     = runControl.output.individualPermeance;
    outputStaticPermeanceMatrix   = runControl.output.staticPermeanceMatrix;
    plotFluxDensity               = runControl.plot.fluxDensity;
    plotTorque                    = runControl.plot.torque;
    plotMecArchitecture           = runControl.plot.mecArchitecture;

    %% Generate and validate geometry
    geometryTimer = tic;

    geometryInput                          = prepare_geometry_input(params, derived);
    geometryOptions                        = struct();
    geometryOptions.plotGeometry           = request.plot.geometry;
    geometryOptions.figureId               = request.plot.figureId.geometry;
    geometryOptions.minStatorYokeMargin_mm = options.geometry.minStatorYokeMargin_mm;

    try
        [geometry, geometryStatus] = gen_geometry(geometryInput, geometryOptions);
    catch errorInfo
        geometry = struct();

        geometryStatus                              = struct();
        geometryStatus.isValid                      = false;
        geometryStatus.constraintValues             = [];
        geometryStatus.constraintNames              = strings(0, 1);
        geometryStatus.remainingStatorYokeMargin_mm = NaN;
        geometryStatus.polyshapeOverlapIsValid      = false;
        geometryStatus.failureReasons               = "Geometry construction raised a MATLAB exception; see errorMessage.";
        geometryStatus.errorIdentifier              = string(errorInfo.identifier);
        geometryStatus.errorMessage                 = string(errorInfo.message);

        if isempty(errorInfo.stack)
            geometryStatus.errorFunction = "";
            geometryStatus.errorLine     = NaN;
        else
            geometryStatus.errorFunction = string(errorInfo.stack(1).name);
            geometryStatus.errorLine     = errorInfo.stack(1).line;
        end
    end

    diagnostics.geometry          = geometryStatus;
    diagnostics.timing.geometry_s = toc(geometryTimer);

    if outputGeometry
        results.geometry = geometry;
    end

    if ~geometryStatus.isValid
        diagnostics.timing.total_s = toc(totalTimer);
        diagnostics = update_output_summary(diagnostics, results, runControl);
        return;
    end

    %% Map rotor geometry to the conformal plane
    rotorMappingTimer = tic;
    mapping           = struct();

    if isfield(precomputed, 'mapping') && isfield(precomputed.mapping, 'rotor')
        mapping.rotor = precomputed.mapping.rotor;
    end

    diagnostics.timing.rotorMapping_s = toc(rotorMappingTimer);

    %% Map stator geometry to the conformal plane
    statorMappingTimer = tic;

    if isfield(precomputed, 'mapping') && isfield(precomputed.mapping, 'stator')
        mapping.stator = precomputed.mapping.stator;
    end

    diagnostics.timing.statorMapping_s = toc(statorMappingTimer);

    if outputMapping && isfield(precomputed, 'mapping')
        results.mapping = mapping;
    end

    relativePermeance = struct();

    %% Calculate stator slotting-effect relative permeance
    statorSlottingTimer = tic;

    if options.slotting.useStatorSlotting && ...
       isfield(precomputed, 'relativePermeance') && ...
       isfield(precomputed.relativePermeance, 'stator')
        relativePermeance.stator = precomputed.relativePermeance.stator;
    end

    diagnostics.timing.statorSlotting_s = toc(statorSlottingTimer);

    if outputStatorRelativePermeance && isfield(relativePermeance, 'stator')
        results.relativePermeance.stator = relativePermeance.stator;
    end

    %% Calculate rotor barrier-opening relative permeance
    rotorBarrierOpeningTimer = tic;

    if options.slotting.useRotorSlotting && ...
       isfield(precomputed, 'relativePermeance') && ...
       isfield(precomputed.relativePermeance, 'rotor')
        relativePermeance.rotor = precomputed.relativePermeance.rotor;
    end

    diagnostics.timing.rotorBarrierOpening_s = toc(rotorBarrierOpeningTimer);

    if outputRotorRelativePermeance && isfield(relativePermeance, 'rotor')
        results.relativePermeance.rotor = relativePermeance.rotor;
    end

    %% Calculate individual MEC permeances and node coordinates
    individualPermeanceTimer = tic;

    if isfield(precomputed, 'individualPermeance')
        individualPermeance = precomputed.individualPermeance;
    else
        individualPermeance = struct();
    end

    if isfield(precomputed, 'nodeCoordinates')
        nodeCoordinates = precomputed.nodeCoordinates;
    else
        nodeCoordinates = struct();
    end

    diagnostics.timing.individualPermeance_s = toc(individualPermeanceTimer);

    if outputIndividualPermeance && isfield(precomputed, 'individualPermeance')
        results.individualPermeance = individualPermeance;

        if isfield(precomputed, 'nodeCoordinates')
            results.nodeCoordinates = nodeCoordinates;
        end
    end

    if plotMecArchitecture && isfield(precomputed, 'nodeCoordinates')
        % Plot the rotor-side MEC architecture from stored demo data.
        plot_mec_architecture_splane_overview(geometry, nodeCoordinates, params, derived, request);

        if isfield(mapping, 'rotor')
            plot_mec_architecture_wplane_qaxis(mapping.rotor, nodeCoordinates, params, derived, request);
            plot_mec_architecture_wplane_daxis(mapping.rotor, nodeCoordinates, params, derived, request);
        end
    end

    %% Build static MEC permeance matrix blocks
    permeanceMatrixTimer = tic;

    if isfield(precomputed, 'permeanceMatrix')
        permeanceMatrix = precomputed.permeanceMatrix;
    else
        permeanceMatrix = struct();
    end

    diagnostics.timing.permeanceMatrix_s = toc(permeanceMatrixTimer);

    if outputStaticPermeanceMatrix && isfield(precomputed, 'permeanceMatrix')
        results.permeanceMatrix = permeanceMatrix;
    end

    %% Run rotor-position-dependent MEC calculation
    rotorPositionCalculationTimer = tic;

    rotorPositionResult = run_rotor_position_mec_loop(nodeCoordinates, individualPermeance, ...
                                                      permeanceMatrix, relativePermeance, ...
                                                      params, options, request, derived);

    diagnostics.timing.rotorPositionCalculation_s = toc(rotorPositionCalculationTimer);

    if plotFluxDensity
        fluxDensityPlotOptions          = request.plot.fluxDensity;
        fluxDensityPlotOptions.figureId = request.plot.figureId.fluxDensity;
        plot_air_gap_flux_density(rotorPositionResult.fluxDensity, fluxDensityPlotOptions);
    end

    if plotTorque
        torquePlotOptions          = request.plot.torque;
        torquePlotOptions.figureId = request.plot.figureId.torque;
        plot_torque_waveform(rotorPositionResult.torque, torquePlotOptions);
    end

    %% Attach requested rotor-position-dependent outputs
    % Copy requested position-dependent outputs from the rotor-position loop result.
    results = attach_rotor_position_outputs(results, rotorPositionResult, runControl);

    diagnostics.timing.total_s = toc(totalTimer);

    % Summarize the public outputs that are actually present in results.
    diagnostics = update_output_summary(diagnostics, results, runControl);
end
