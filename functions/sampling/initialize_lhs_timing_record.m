function timingRecord = initialize_lhs_timing_record(numSamples, timingFieldNames)
%INITIALIZE_LHS_TIMING_RECORD Preallocate per-sample LHS timing records.
%
%   timingRecord = INITIALIZE_LHS_TIMING_RECORD(numSamples, timingFieldNames)
%   creates diagnostics timing containers for one LHS workflow.
%
%   Inputs:
%   - numSamples: number of valid samples prepared for the current LHS run.
%   - timingFieldNames: scalar timing fields expected from model diagnostics.
%
%   Output:
%   - timingRecord: per-sample timing structure stored under diagnostics.

    %% Preallocate timing fields
    timingRecord = struct();

    for iTimingField = 1:numel(timingFieldNames)
        currentTimingField = timingFieldNames(iTimingField);
        timingRecord.(currentTimingField) = NaN(numSamples, 1);
    end
end