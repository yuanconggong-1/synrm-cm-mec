function runControl = validate_calculation_request(options, request, derived)
%VALIDATE_CALCULATION_REQUEST Validate request/options consistency.
%
%   runControl = VALIDATE_CALCULATION_REQUEST(options, request, derived)
%   checks the high-level calculation target, rotor-position mode, slotting
%   output requests, and storage policies used by CALC_SYNRM_CM_MEC.
%
%   Output:
%   - runControl: compact structure with validated workflow switches and
%     storage modes used by the main calculation function.

    %% Validate calculation and rotor-position modes
    calculationTarget       = string(request.calculationTarget);
    validTargets            = ["fluxDensity", "torque"];
    rotorPositionMode       = string(request.rotorPositions.mode);
    validRotorPositionModes = ["single", "oneElectricalPeriod", "customRange", "customVector"];

    % Ensure the requested calculation target is supported.
    if ~any(calculationTarget == validTargets)
        error('validate_calculation_request:InvalidCalculationTarget', ...
              'request.calculationTarget must be "fluxDensity" or "torque".');
    end

    % Ensure the rotor-position generation mode is supported.
    if ~any(rotorPositionMode == validRotorPositionModes)
        error('validate_calculation_request:InvalidRotorPositionMode', ...
              'request.rotorPositions.mode must be "single", "oneElectricalPeriod", "customRange", or "customVector".');
    end

    % Tuning only applies when rotor slotting effect is included.
    if options.slotting.rotor.useRelativePermeanceTuning && ~options.slotting.useRotorSlotting
        error('validate_calculation_request:InvalidRotorTuningRequest', ...
              'Rotor relative permeance tuning requires options.slotting.useRotorSlotting = true.');
    end

    %% Resolve output and plot switches
    runControl                   = struct();
    runControl.calculationTarget = calculationTarget;
    runControl.rotorPositionMode = rotorPositionMode;
    runControl.output            = struct();
    runControl.plot              = struct();
    runControl.storageMode       = struct();

    runControl.output.geometry                = request.outputs.geometry.enabled;
    runControl.output.mapping                 = request.outputs.mapping.enabled;
    runControl.output.statorRelativePermeance = request.outputs.relativePermeance.stator.enabled;
    runControl.output.rotorRelativePermeance  = request.outputs.relativePermeance.rotor.enabled;
    runControl.output.individualPermeance     = request.outputs.individualPermeance.enabled;
    runControl.output.staticPermeanceMatrix   = request.outputs.permeanceMatrix.static.enabled;
    runControl.output.torque                  = request.outputs.torque.enabled;

    runControl.plot.fluxDensity     = request.plot.fluxDensity.enabled;
    runControl.plot.torque          = request.plot.torque.enabled;
    runControl.plot.mecArchitecture = request.plot.mecArchitecture;

    runControl.storageMode.fluxDensity = string(request.outputs.fluxDensity.storageMode);
    runControl.storageMode.P_ag_l      = string(request.outputs.permeanceMatrix.P_ag_l.storageMode);
    runControl.storageMode.mecSolution = string(request.outputs.mecSolution.storageMode);

    runControl.output.fluxDensity = runControl.storageMode.fluxDensity ~= "none";
    runControl.output.P_ag_l      = runControl.storageMode.P_ag_l ~= "none";
    runControl.output.mecSolution = runControl.storageMode.mecSolution ~= "none";

    %% Validate rotor-angle grid alignment
    initialRotorAngleMech_rad = derived.operatingPoint.initialRotorAngleMech_rad;
    airGapNodePitch_rad       = 2 * pi / derived.mec.numAirGapNodes;
    gridTolerance_rad         = 1e-10;
    initialAngleGridRemainder = abs(initialRotorAngleMech_rad / airGapNodePitch_rad - ...
                                    round(initialRotorAngleMech_rad / airGapNodePitch_rad));

    % The current flux-density postprocessing assumes rotor positions on the MEC air-gap grid.
    if initialAngleGridRemainder > gridTolerance_rad
        error('validate_calculation_request:InitialRotorAngleOffGrid', ...
              'params.operatingPoint.initialRotorAngleMech_deg must be an integer multiple of the MEC air-gap node pitch.');
    end

    %% Validate output consistency
    % Stator relative permeance can only be returned when it is calculated.
    if runControl.output.statorRelativePermeance && ~options.slotting.useStatorSlotting
        error('validate_calculation_request:InconsistentStatorSlottingOutputRequest', ...
              'Stator relative permeance output requires options.slotting.useStatorSlotting = true.');
    end

    % Rotor relative permeance can only be returned when it is calculated.
    if runControl.output.rotorRelativePermeance && ~options.slotting.useRotorSlotting
        error('validate_calculation_request:InconsistentRotorSlottingOutputRequest', ...
              'Rotor relative permeance output requires options.slotting.useRotorSlotting = true.');
    end

    % Flux-density runs must store at least one flux-density waveform.
    if calculationTarget == "fluxDensity" && runControl.storageMode.fluxDensity == "none"
        error('validate_calculation_request:FluxDensityStorageRequired', ...
              'Flux-density calculation requires request.outputs.fluxDensity.storageMode to be "selected" or "all".');
    end

    % Flux-density plotting uses stored data and should not trigger recomputation.
    if runControl.plot.fluxDensity && runControl.storageMode.fluxDensity == "none"
        error('validate_calculation_request:FluxDensityPlotStorageRequired', ...
              'Flux-density plotting requires request.outputs.fluxDensity.storageMode to be "selected" or "all".');
    end

    % Torque output is not available in flux-density-only mode.
    if calculationTarget == "fluxDensity" && runControl.output.torque
        error('validate_calculation_request:InconsistentOutputRequest', ...
              'Torque output cannot be requested when request.calculationTarget is "fluxDensity".');
    end

    % Torque-target runs must return the torque waveform.
    if calculationTarget == "torque" && ~runControl.output.torque
        error('validate_calculation_request:TorqueOutputRequired', ...
              'Torque calculation requires request.outputs.torque.enabled = true.');
    end

    % Torque plotting requires torque to be calculated first.
    if runControl.plot.torque && calculationTarget ~= "torque"
        error('validate_calculation_request:TorquePlotRequiresTorqueTarget', ...
              'Torque plotting requires request.calculationTarget = "torque".');
    end

    %% Validate plot storage dependency
    selectedFluxDensityIndices = resolve_storage_indices(runControl.storageMode.fluxDensity, ...
                                                         request.outputs.fluxDensity.selectedRotorPositionIndices, ...
                                                         derived.rotorPosition.numPositions, 'fluxDensity');

    % Plot indices must be a subset of stored flux-density positions.
    if runControl.plot.fluxDensity
        validate_stored_rotor_position_indices(request.plot.fluxDensity.rotorPositionIndices, selectedFluxDensityIndices, ...
                                               derived.rotorPosition.numPositions, 'flux-density plot');
    end

    %% Validate that the request returns data or creates plots
    hasRequestedOutput = runControl.output.geometry || ...
                         runControl.output.mapping || ...
                         runControl.output.statorRelativePermeance || ...
                         runControl.output.rotorRelativePermeance || ...
                         runControl.output.individualPermeance || ...
                         runControl.output.staticPermeanceMatrix || ...
                         runControl.output.P_ag_l || ...
                         runControl.output.mecSolution || ...
                         runControl.output.fluxDensity || ...
                         runControl.output.torque || ...
                         runControl.plot.mecArchitecture;

    % Avoid running the calculation without returning requested data or plots.
    if ~hasRequestedOutput
        error('validate_calculation_request:NoRequestedOutput', ...
              'At least one output or plot request must be enabled.');
    end
end
