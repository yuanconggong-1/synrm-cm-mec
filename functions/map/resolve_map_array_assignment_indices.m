function selectedIndices = resolve_map_array_assignment_indices(params, parameterPath, assignmentMode, requestedIndices)
%RESOLVE_MAP_ARRAY_ASSIGNMENT_INDICES Resolve array indices for map assignment.
%
%   selectedIndices = RESOLVE_MAP_ARRAY_ASSIGNMENT_INDICES(params,
%   parameterPath, assignmentMode, requestedIndices) returns the array indices
%   that should receive the current map value.
%
%   Inputs:
%   - params: physical parameter structure.
%   - parameterPath: full parameter path string starting with "params.".
%   - assignmentMode: "all" or "selected".
%   - requestedIndices: user-selected indices for "selected" mode.
%
%   Outputs:
%   - selectedIndices: row vector of positive integer indices.
%
%   Notes:
%   - In the current map baseline, "all" array assignment uses active flux
%     barrier entries 1:params.rotor.barrierLayerNumber.

    %% Resolve target length
    parameterPath    = string(parameterPath);
    targetValue      = get_map_value_by_path(params, parameterPath);
    numTargetValues  = numel(targetValue);

    %% Resolve assignment indices
    switch string(assignmentMode)
        case "all"
            selectedIndices = 1:params.rotor.barrierLayerNumber;

        case "selected"
            selectedIndices = requestedIndices(:).';

        otherwise
            error('resolve_map_array_assignment_indices:UnsupportedAssignmentMode', ...
                  'Array assignment supports only "all" or "selected" mode.');
    end

    %% Validate assignment indices
    if isempty(selectedIndices)
        error('resolve_map_array_assignment_indices:EmptySelectedIndices', ...
              'Selected array indices must not be empty.');
    end

    if any(selectedIndices < 1) || any(selectedIndices ~= round(selectedIndices))
        error('resolve_map_array_assignment_indices:InvalidSelectedIndices', ...
              'Selected array indices must be positive integers.');
    end

    if max(selectedIndices) > numTargetValues
        error('resolve_map_array_assignment_indices:SelectedIndexOutOfRange', ...
              'Selected index exceeds the number of values in %s.', parameterPath);
    end
end
