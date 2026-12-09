function params = set_map_array_value_by_path(params, parameterPath, selectedIndices, variableValue)
%SET_MAP_ARRAY_VALUE_BY_PATH Set selected entries of an array parameter.
%
%   params = SET_MAP_ARRAY_VALUE_BY_PATH(params, parameterPath,
%   selectedIndices, variableValue) updates selected entries of an array field
%   in params.
%
%   Inputs:
%   - params: physical parameter structure to update.
%   - parameterPath: full parameter path string starting with "params.".
%   - selectedIndices: indices to update in the target array.
%   - variableValue: scalar value assigned to the selected entries.
%
%   Outputs:
%   - params: updated physical parameter structure.

    %% Validate scalar value and target indices
    if ~isnumeric(variableValue) || ~isscalar(variableValue)
        error('set_map_array_value_by_path:InvalidValue', ...
              'The assigned map value must be one numeric scalar.');
    end

    if isempty(selectedIndices)
        error('set_map_array_value_by_path:EmptySelectedIndices', ...
              'selectedIndices must not be empty for array assignment.');
    end

    selectedIndices = selectedIndices(:).';

    %% Read, update, and write back target array
    subscriptList = parse_map_parameter_path(parameterPath);
    targetValue   = subsref(params, subscriptList);

    if ~isnumeric(targetValue)
        error('set_map_array_value_by_path:NonNumericTarget', ...
              'The target map parameter must be numeric for array assignment.');
    end

    targetValue(selectedIndices) = variableValue;
    params = subsasgn(params, subscriptList, targetValue);
end
