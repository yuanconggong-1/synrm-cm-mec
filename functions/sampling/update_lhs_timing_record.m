function timingRecord = update_lhs_timing_record(timingRecord, iSample, diagnostics_i)
%UPDATE_LHS_TIMING_RECORD Store per-sample LHS timing diagnostics.
%
%   timingRecord = UPDATE_LHS_TIMING_RECORD(timingRecord, iSample,
%   diagnostics_i) copies scalar model timing fields from the current MEC
%   calculation diagnostics when available.
%
%   Inputs:
%   - timingRecord: preallocated per-sample timing structure.
%   - iSample: row index of the current prepared sample.
%   - diagnostics_i: model diagnostics returned by calc_synrm_cm_mec.
%
%   Output:
%   - timingRecord: updated per-sample timing structure.

    %% Store scalar model timing fields
    if isfield(diagnostics_i, 'timing')
        timingFieldNames = fieldnames(diagnostics_i.timing);
        recordFieldNames = fieldnames(timingRecord);

        if isempty(recordFieldNames)
            return
        end

        numSamples = numel(timingRecord.(recordFieldNames{1}));

        for iTimingField = 1:numel(timingFieldNames)
            currentTimingField = timingFieldNames{iTimingField};
            currentTimingValue = diagnostics_i.timing.(currentTimingField);

            if isnumeric(currentTimingValue) && isscalar(currentTimingValue)
                if ~isfield(timingRecord, currentTimingField)
                    timingRecord.(currentTimingField) = NaN(numSamples, 1);
                end

                timingRecord.(currentTimingField)(iSample) = currentTimingValue;
            end
        end
    end
end