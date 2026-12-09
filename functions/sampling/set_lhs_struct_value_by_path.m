function rootStruct = set_lhs_struct_value_by_path(rootStruct, variablePath, value)
%SET_LHS_STRUCT_VALUE_BY_PATH Write a params value from an LHS variable path.
%
%   rootStruct = SET_LHS_STRUCT_VALUE_BY_PATH(rootStruct, variablePath,
%   value) writes one scalar numeric value to rootStruct using a path such as
%   "params.stator.splitRatio" or "params.rotor.barrierDistance_mm(1)".

    %% Validate value
    if ~isnumeric(value) || ~isscalar(value)
        error('set_lhs_struct_value_by_path:InvalidValue', ...
              'The assigned LHS value must be one numeric scalar.');
    end

    %% Resolve path and assign value
    subscriptList = parse_lhs_parameter_path(variablePath);
    rootStruct = subsasgn(rootStruct, subscriptList, value);
end