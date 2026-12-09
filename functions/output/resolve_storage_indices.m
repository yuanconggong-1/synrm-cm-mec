function selectedIndices = resolve_storage_indices(storageMode, requestedIndices, numPositions, outputName)
%RESOLVE_STORAGE_INDICES Resolve selected rotor-position indices for storage.
%
%   selectedIndices = RESOLVE_STORAGE_INDICES(storageMode, requestedIndices,
%   numPositions, outputName) validates and resolves the selected rotor-position
%   indices for outputs that use the common "none" / "selected" / "all"
%   storage policy.
%
%   Inputs:
%   - storageMode: "none", "selected", or "all".
%   - requestedIndices: user-requested rotor-position indices for "selected".
%   - numPositions: total number of requested rotor positions.
%   - outputName: short output name used in error identifiers and messages.
%
%   Output:
%   - selectedIndices: row vector of rotor-position indices to store.

    %% Validate storage mode
    storageMode       = string(storageMode);
    validStorageModes = ["none", "selected", "all"];

    if ~any(storageMode == validStorageModes)
        error('resolve_storage_indices:InvalidStorageMode', ...
              '%s storageMode must be "none", "selected", or "all".', outputName);
    end

    %% Resolve selected indices
    if storageMode == "none"
        selectedIndices = [];
        return;
    end

    if storageMode == "all"
        selectedIndices = 1:numPositions;
        return;
    end

    selectedIndices = requestedIndices(:).';

    if any(selectedIndices < 1) || ...
            any(fix(selectedIndices) ~= selectedIndices) || ...
            any(selectedIndices > numPositions)
        error('resolve_storage_indices:InvalidSelectedIndices', ...
              '%s selectedRotorPositionIndices must be within the requested rotor-position range.', outputName);
    end
end