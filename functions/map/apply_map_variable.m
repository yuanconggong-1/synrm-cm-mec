function params = apply_map_variable(params, variableDefinition, variableValue)
%APPLY_MAP_VARIABLE Apply one map-variable value to params.
%
%   params = APPLY_MAP_VARIABLE(params, variableDefinition, variableValue)
%   updates params according to the variable path and assignment mode defined
%   by one mapDefinition.variables entry.
%
%   Inputs:
%   - params: physical parameter structure to update.
%   - variableDefinition: one map-variable definition.
%   - variableValue: scalar value at the current grid point.
%
%   Outputs:
%   - params: updated physical parameter structure.
%
%   Supported assignment modes:
%   - "scalar": assign the value to one scalar parameter path.
%   - "all": assign the value to active flux-barrier entries
%     1:params.rotor.barrierLayerNumber for array parameters.
%   - "selected": assign the value to variableDefinition.selectedIndices.

    %% Resolve assignment request
    parameterPath  = string(variableDefinition.parameterPath);
    assignmentMode = string(variableDefinition.assignmentMode);
    selectedIndices = [];

    if isfield(variableDefinition, 'selectedIndices')
        selectedIndices = variableDefinition.selectedIndices;
    end

    %% Apply map value
    switch assignmentMode
        case "scalar"
            params = set_map_scalar_value_by_path(params, parameterPath, variableValue);

        case {"all", "selected"}
            selectedIndices = resolve_map_array_assignment_indices(params, parameterPath, ...
                                                                   assignmentMode, selectedIndices);
            params = set_map_array_value_by_path(params, parameterPath, selectedIndices, variableValue);

        otherwise
            error('apply_map_variable:UnsupportedAssignmentMode', ...
                  'Unsupported map assignment mode: %s', assignmentMode);
    end
end


