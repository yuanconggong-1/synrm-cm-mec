function validate_stored_rotor_position_indices(requestedIndices, storedIndices, numPositions, requestName)
%VALIDATE_STORED_ROTOR_POSITION_INDICES Validate plot/output rotor positions.
%
%   VALIDATE_STORED_ROTOR_POSITION_INDICES(requestedIndices, storedIndices,
%   numPositions, requestName) checks that requested rotor-position indices are
%   inside the resolved rotor-position range and are already stored.
%
%   Inputs:
%   - requestedIndices: rotor-position indices requested by a plot or output.
%   - storedIndices: rotor-position indices available in the stored data.
%   - numPositions: total number of requested rotor positions.
%   - requestName: short request name used in error messages.

    %% Validate requested index range
    requestedIndices = requestedIndices(:).';

    if any(requestedIndices < 1) || ...
            any(fix(requestedIndices) ~= requestedIndices) || ...
            any(requestedIndices > numPositions)
        error('validate_stored_rotor_position_indices:InvalidRequestedIndices', ...
              '%s rotor-position indices must be within the requested rotor-position range.', requestName);
    end

    %% Validate stored-data availability
    if any(~ismember(requestedIndices, storedIndices))
        error('validate_stored_rotor_position_indices:RequestedPositionNotStored', ...
              'Every %s rotor position must already be stored by the corresponding output request.', requestName);
    end
end