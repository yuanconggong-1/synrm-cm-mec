function parameterRecord = update_lhs_parameter_record(parameterRecord, iSample, params_i, parameterRecordPlan)
%UPDATE_LHS_PARAMETER_RECORD Store sampled parameter values for one sample.
%
%   parameterRecord = UPDATE_LHS_PARAMETER_RECORD(parameterRecord, iSample,
%   params_i, parameterRecordPlan) reads the sampled parameter entries defined
%   in parameterRecordPlan from params_i and stores them in the corresponding
%   row of parameterRecord.
%
%   Inputs:
%   - parameterRecord: preallocated sampled-parameter record structure.
%   - iSample: row index of the current valid sample.
%   - params_i: sampled physical parameter structure.
%   - parameterRecordPlan: output of CREATE_LHS_PARAMETER_RECORD.
%
%   Outputs:
%   - parameterRecord: updated sampled-parameter record structure.

    %% Store sampled parameter values
    for iRecord = 1:numel(parameterRecordPlan)
        fieldName = parameterRecordPlan(iRecord).fieldName;
        sampledIndices = parameterRecordPlan(iRecord).sampledIndices;
        parameterValue = subsref(params_i, parameterRecordPlan(iRecord).subscriptList);
        parameterValue = parameterValue(:).';
        parameterValue = parameterValue(sampledIndices);

        if numel(parameterValue) ~= parameterRecordPlan(iRecord).numColumns
            error('update_lhs_parameter_record:InconsistentParameterSize', ...
                  'Parameter record field %s changed size during LHS sampling.', fieldName);
        end

        parameterRecord.(fieldName)(iSample, :) = parameterValue;
    end
end
