function timingRecord = update_two_parameter_map_timing_record(timingRecord, iRow, iCol, diagnostics_i, modelElapsedTime_s)
%UPDATE_TWO_PARAMETER_MAP_TIMING_RECORD Store one grid-point timing record.
%
%   timingRecord = UPDATE_TWO_PARAMETER_MAP_TIMING_RECORD(timingRecord, iRow,
%   iCol, diagnostics_i, modelElapsedTime_s) stores the elapsed wall-clock time
%   of one map grid point and copies scalar model timing fields when available.
%
%   Inputs:
%   - timingRecord: preallocated per-grid-point timing structure.
%   - iRow: grid row index.
%   - iCol: grid column index.
%   - diagnostics_i: model diagnostics returned by calc_synrm_cm_mec.
%   - modelElapsedTime_s: elapsed wall-clock time for this model call.
%
%   Output:
%   - timingRecord: updated per-grid-point timing structure.

    %% Store model-call elapsed time
    timingRecord.modelElapsedTime_s(iRow, iCol) = modelElapsedTime_s;

    %% Store scalar model timing fields
    if isfield(diagnostics_i, 'timing')
        timingFieldNames = fieldnames(diagnostics_i.timing);

        for iTimingField = 1:numel(timingFieldNames)
            currentTimingField = timingFieldNames{iTimingField};
            currentTimingValue = diagnostics_i.timing.(currentTimingField);

            if isnumeric(currentTimingValue) && isscalar(currentTimingValue)
                if isfield(timingRecord, currentTimingField)
                    timingRecord.(currentTimingField)(iRow, iCol) = currentTimingValue;
                end
            end
        end
    end
end