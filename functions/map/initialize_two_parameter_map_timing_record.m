function timingRecord = initialize_two_parameter_map_timing_record(resultSize, timingFieldNames)
%INITIALIZE_TWO_PARAMETER_MAP_TIMING_RECORD Preallocate map timing diagnostics.
%
%   timingRecord = INITIALIZE_TWO_PARAMETER_MAP_TIMING_RECORD(resultSize,
%   timingFieldNames) creates per-grid-point timing containers for one
%   two-parameter map workflow.
%
%   Inputs:
%   - resultSize: two-element grid size [numRows, numCols].
%   - timingFieldNames: scalar timing fields expected from model diagnostics.
%
%   Output:
%   - timingRecord: per-grid-point timing structure stored under diagnostics.

    %% Preallocate timing fields
    timingRecord = struct();
    timingRecord.modelElapsedTime_s = NaN(resultSize);

    for iTimingField = 1:numel(timingFieldNames)
        currentTimingField = timingFieldNames(iTimingField);
        timingRecord.(currentTimingField) = NaN(resultSize);
    end
end