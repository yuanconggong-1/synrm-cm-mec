function resultRecord = initialize_lhs_result_record(numSamples, lhsDefinition)
%INITIALIZE_LHS_RESULT_RECORD Preallocate compact LHS model-result records.
%
%   resultRecord = INITIALIZE_LHS_RESULT_RECORD(numSamples, lhsDefinition)
%   creates the scalar result containers requested by
%   lhsDefinition.resultRecord.modes. Large waveform and field outputs are
%   intentionally excluded from this compact record.
%
%   Inputs:
%   - numSamples: number of valid samples prepared for the current LHS run.
%   - lhsDefinition: LHS workflow definition.
%
%   Outputs:
%   - resultRecord: preallocated scalar result record structure.

    %% Resolve result-record modes
    modes = string(lhsDefinition.resultRecord.modes);

    resultRecord = struct();
    resultRecord.modes = modes;

    %% Torque summary records
    if any(modes == "averageTorque") || any(modes == "torqueRipple")
        resultRecord.torque = struct();
    end

    if any(modes == "averageTorque")
        resultRecord.torque.average_Nm = NaN(numSamples, 1);
    end

    if any(modes == "torqueRipple")
        resultRecord.torque.ripple_pct = NaN(numSamples, 1);
    end

    if any(modes == "torqueWave")
        resultRecord.torque.wave = repmat(struct(), numSamples, 1);
    end

    %% Flux-density records
    if any(modes == "fluxDensity")
        resultRecord.fluxDensity = repmat(struct(), numSamples, 1);
    end

    %% Model-run status records
    if any(modes == "runStatus")
        resultRecord.status = struct();
        resultRecord.status.isComplete   = false(numSamples, 1);
        resultRecord.status.hasError     = false(numSamples, 1);
        resultRecord.status.errorMessage = strings(numSamples, 1);
        resultRecord.status.warningCount = NaN(numSamples, 1);
    end
end