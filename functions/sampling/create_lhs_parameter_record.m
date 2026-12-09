function [parameterRecord, parameterRecordPlan] = create_lhs_parameter_record(numSamples, paramsBase, lhsDefinition)
%CREATE_LHS_PARAMETER_RECORD Create storage for sampled LHS parameters.
%
%   [parameterRecord, parameterRecordPlan] = CREATE_LHS_PARAMETER_RECORD(
%   numSamples, paramsBase, lhsDefinition) creates a compact parameter record
%   from lhsDefinition.variables. Indexed sampled variables that belong to the
%   same parameter vector are grouped into one output field, but only the
%   sampled indices are recorded.
%
%   Inputs:
%   - numSamples: number of valid samples to prepare.
%   - paramsBase: baseline physical parameter structure.
%   - lhsDefinition: LHS workflow definition with variable paths.
%
%   Outputs:
%   - parameterRecord: preallocated sampled-parameter record structure.
%   - parameterRecordPlan: field paths, sampled indices, and output names used
%     during updates.

    %% Build sampled-parameter record plan
    variablePaths = string(lhsDefinition.variables(:, 1));
    parameterRecord = struct();
    parameterRecordPlan = struct('path', {}, 'fieldName', {}, 'subscriptList', {}, 'sampledIndices', {}, 'numColumns', {});

    for iVariable = 1:numel(variablePaths)
        subscriptList = parse_lhs_parameter_path(variablePaths(iVariable));
        fieldOnlySubscriptList = subscriptList(strcmp({subscriptList.type}, '.'));
        fieldNames = string({fieldOnlySubscriptList.subs});
        recordPath = "params." + join(fieldNames, ".");
        fieldName = char(fieldNames(end));
        sampledIndex = get_lhs_sampled_index(subscriptList);
        iRecord = find(strcmp(string({parameterRecordPlan.path}), recordPath), 1);

        if isempty(iRecord)
            baselineValue = subsref(paramsBase, fieldOnlySubscriptList);

            if ~isnumeric(baselineValue)
                error('create_lhs_parameter_record:NonNumericParameter', ...
                      'LHS parameter record path %s must resolve to a numeric value.', recordPath);
            end

            iRecord = numel(parameterRecordPlan) + 1;
            parameterRecordPlan(iRecord).path = recordPath;
            parameterRecordPlan(iRecord).fieldName = fieldName;
            parameterRecordPlan(iRecord).subscriptList = fieldOnlySubscriptList;
            parameterRecordPlan(iRecord).sampledIndices = [];
            parameterRecordPlan(iRecord).numColumns = 0;
        end

        parameterRecordPlan(iRecord).sampledIndices = [parameterRecordPlan(iRecord).sampledIndices, sampledIndex];
    end

    %% Preallocate sampled-parameter records
    for iRecord = 1:numel(parameterRecordPlan)
        sampledIndices = parameterRecordPlan(iRecord).sampledIndices;
        sampledIndices = unique(sampledIndices, 'stable');
        parameterRecordPlan(iRecord).sampledIndices = sampledIndices;
        parameterRecordPlan(iRecord).numColumns = numel(sampledIndices);

        fieldName = parameterRecordPlan(iRecord).fieldName;
        parameterRecord.(fieldName) = zeros(numSamples, parameterRecordPlan(iRecord).numColumns);
    end
end

