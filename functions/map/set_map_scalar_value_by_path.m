function params = set_map_scalar_value_by_path(params, parameterPath, variableValue)
%SET_MAP_SCALAR_VALUE_BY_PATH Set one scalar map parameter by path.
%
%   params = SET_MAP_SCALAR_VALUE_BY_PATH(params, parameterPath,
%   variableValue) writes one scalar value into params using a path such as
%   "params.stator.splitRatio".
%
%   Inputs:
%   - params: physical parameter structure to update.
%   - parameterPath: full parameter path string starting with "params.".
%   - variableValue: scalar numeric value assigned to the target field.
%
%   Outputs:
%   - params: updated physical parameter structure.

    %% Validate scalar value
    if ~isnumeric(variableValue) || ~isscalar(variableValue)
        error('set_map_scalar_value_by_path:InvalidValue', ...
              'The assigned map value must be one numeric scalar.');
    end

    %% Assign scalar parameter
    subscriptList = parse_map_parameter_path(parameterPath);
    params = subsasgn(params, subscriptList, variableValue);
end
