function parameterValue = get_map_value_by_path(params, parameterPath)
%GET_MAP_VALUE_BY_PATH Read a parameter value from params by path.
%
%   parameterValue = GET_MAP_VALUE_BY_PATH(params, parameterPath) reads a
%   scalar or array value from params using a map parameter path.
%
%   Inputs:
%   - params: physical parameter structure.
%   - parameterPath: full parameter path string starting with "params.".
%
%   Outputs:
%   - parameterValue: value read from the requested parameter path.

    %% Read parameter value
    subscriptList = parse_map_parameter_path(parameterPath);
    parameterValue = subsref(params, subscriptList);
end
