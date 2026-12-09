function derivedRecord = update_lhs_derived_record(derivedRecord, iSample, derived_i, derivedRecordPlan)
%UPDATE_LHS_DERIVED_RECORD Store changed derived values for one sample.
%
%   derivedRecord = UPDATE_LHS_DERIVED_RECORD(derivedRecord, iSample,
%   derived_i, derivedRecordPlan) reads the derived fields defined in
%   derivedRecordPlan from derived_i and stores them in the corresponding row
%   of derivedRecord.
%
%   Inputs:
%   - derivedRecord: preallocated changed-derived-parameter record structure.
%   - iSample: row index of the current valid sample.
%   - derived_i: derived parameter structure for the current LHS sample.
%   - derivedRecordPlan: output of BUILD_LHS_DERIVED_RECORD_PLAN.
%
%   Outputs:
%   - derivedRecord: updated changed-derived-parameter record structure.

    %% Store changed derived values
    for iRecord = 1:numel(derivedRecordPlan)
        fieldName = derivedRecordPlan(iRecord).fieldName;
        derivedValue = subsref(derived_i, derivedRecordPlan(iRecord).subscriptList);
        derivedValue = derivedValue(:).';

        if numel(derivedValue) ~= derivedRecordPlan(iRecord).numColumns
            error('update_lhs_derived_record:InconsistentDerivedSize', ...
                  'Derived record field %s changed size during LHS sampling.', fieldName);
        end

        derivedRecord.(fieldName)(iSample, :) = derivedValue;
    end
end
