function diagnostics = initialize_calculation_diagnostics(params, options, derived, runControl)
%INITIALIZE_CALCULATION_DIAGNOSTICS Initialize diagnostics for one MEC run.
%
%   diagnostics = INITIALIZE_CALCULATION_DIAGNOSTICS(params, options,
%   derived, runControl) creates the diagnostics structure used by
%   CALC_SYNRM_CM_MEC and stores run-level metadata that is known before the
%   numerical workflow starts.
%
%   Output fields:
%   - warningList: string array for non-fatal workflow warnings.
%   - geometry: geometry validity and margin diagnostics.
%   - timing: elapsed time for each calculation stage.
%   - runSummary: fixed model/run settings for this calculation.
%   - outputSummary: populated after requested outputs are attached.

    %% Initialize diagnostics groups
    diagnostics               = struct();
    diagnostics.warningList   = strings(0, 1);
    diagnostics.geometry      = struct();
    diagnostics.timing        = struct();
    diagnostics.runSummary    = struct();
    diagnostics.outputSummary = struct();

    %% Store run-level metadata
    diagnostics.runSummary.calculationTarget               = runControl.calculationTarget;
    diagnostics.runSummary.rotorPositionMode               = runControl.rotorPositionMode;
    diagnostics.runSummary.numRotorPositions               = derived.rotorPosition.numPositions;
    diagnostics.runSummary.useStatorSlotting               = options.slotting.useStatorSlotting;
    diagnostics.runSummary.useRotorSlotting                = options.slotting.useRotorSlotting;
    diagnostics.runSummary.useRotorRelativePermeanceTuning = options.slotting.rotor.useRelativePermeanceTuning;
    diagnostics.runSummary.rotorLambdaACorrection          = options.slotting.rotor.lambdaACorrection;
    diagnostics.runSummary.rotorLambdaBCorrection          = options.slotting.rotor.lambdaBCorrection;
    diagnostics.runSummary.linearSolveMethod               = string(options.solver.linearSolveMethod);
    diagnostics.runSummary.matlabVersion                   = string(version);
    diagnostics.runSummary.matlabRelease                   = string(version('-release'));
    diagnostics.runSummary.initialRotorAngleMech_rad       = derived.operatingPoint.initialRotorAngleMech_rad;
    diagnostics.runSummary.initialRotorAngleMech_deg       = rad2deg(derived.operatingPoint.initialRotorAngleMech_rad);

    % Keep the pole/slot identifiers close to diagnostics for future batch
    % summaries without requiring users to reopen the full params structure.
    diagnostics.runSummary.polePairs   = params.machine.polePairs;
    diagnostics.runSummary.slotNumber  = params.machine.slotNumber;
    diagnostics.runSummary.numBarriers = params.rotor.barrierLayerNumber;
end