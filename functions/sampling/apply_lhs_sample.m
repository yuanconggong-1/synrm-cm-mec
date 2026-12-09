function params = apply_lhs_sample(paramsBase, sampleRow, lhsDefinition)
%APPLY_LHS_SAMPLE Apply one LHS sample row to baseline params.
%
%   params = APPLY_LHS_SAMPLE(paramsBase, sampleRow, lhsDefinition) returns a
%   copy of paramsBase in which every sampled variable path has been updated
%   with the corresponding value from sampleRow.
%
%   Inputs:
%   - paramsBase: baseline physical parameter structure.
%   - sampleRow: one sampled variable row, ordered as lhsDefinition.variables.
%   - lhsDefinition: LHS workflow definition.
%
%   Outputs:
%   - params: updated physical parameter structure for one sample.

    %% Read sampled variable paths
    variableDefinition = lhsDefinition.variables;
    variablePath       = string(variableDefinition(:, 1));
    sampleRow          = sampleRow(:).';

    if numel(sampleRow) ~= numel(variablePath)
        error('apply_lhs_sample:InvalidSampleLength', ...
              'sampleRow must contain one value for each sampled variable.');
    end

    %% Write sampled values into params
    params = paramsBase;

    for iVariable = 1:numel(variablePath)
        params = set_lhs_struct_value_by_path(params, variablePath(iVariable), sampleRow(iVariable));
    end

end


