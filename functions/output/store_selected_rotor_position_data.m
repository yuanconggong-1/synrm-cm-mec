function outputData = store_selected_rotor_position_data(outputData, selectedRotorPositionIndices, currentRotorPositionIndex, currentData)
%STORE_SELECTED_ROTOR_POSITION_DATA Store data for selected rotor positions.
%
%   outputData = STORE_SELECTED_ROTOR_POSITION_DATA(outputData,
%   selectedRotorPositionIndices, currentRotorPositionIndex, currentData) stores
%   currentData in a cell-array output buffer when the current rotor-position
%   index is selected for output.
%
%   Inputs:
%   - outputData: cell array preallocated for selected rotor-position outputs.
%   - selectedRotorPositionIndices: rotor-position indices selected for storage.
%   - currentRotorPositionIndex: current rotor-position loop index.
%   - currentData: data to store for the current rotor position.
%
%   Output:
%   - outputData: updated cell array.

    if ~iscell(outputData)
        error('store_selected_rotor_position_data:InvalidOutputData', ...
              'outputData must be a cell array.');
    end

    %% Store selected data
    storedIndex = find(selectedRotorPositionIndices == currentRotorPositionIndex, 1);

    if ~isempty(storedIndex)
        outputData{storedIndex} = currentData;
    end
end
