function mapResults = initialize_two_parameter_map_results(mapDefinition, mapGrid)
%INITIALIZE_TWO_PARAMETER_MAP_RESULTS Preallocate map result arrays.
%
%   mapResults = INITIALIZE_TWO_PARAMETER_MAP_RESULTS(mapDefinition, mapGrid)
%   creates the result structure for a two-parameter map run.
%
%   Inputs:
%   - mapDefinition: two-parameter map workflow definition.
%   - mapGrid: grid structure from build_two_parameter_grid.
%
%   Outputs:
%   - mapResults: initialized map result structure.

    %% Store definition and grid
    mapResults = struct();
    mapResults.definition = mapDefinition;

    mapResults.grid.variable1Name  = mapGrid.variable1Name;
    mapResults.grid.variable2Name  = mapGrid.variable2Name;
    mapResults.grid.variable1Value = mapGrid.variable1Value;
    mapResults.grid.variable2Value = mapGrid.variable2Value;
    mapResults.grid.numRows        = mapGrid.numRows;
    mapResults.grid.numCols        = mapGrid.numCols;

    %% Resolve result-record modes
    resultSize = [mapGrid.numRows, mapGrid.numCols];

    if ~mapDefinition.resultRecord.enabled
        return
    end

    modes = string(mapDefinition.resultRecord.modes);

    %% Preallocate torque records
    if any(modes == "averageTorque") || any(modes == "torqueRipple") || any(modes == "torqueWave")
        mapResults.torque = struct();
    end

    if any(modes == "averageTorque")
        mapResults.torque.average_Nm = NaN(resultSize);
    end

    if any(modes == "torqueRipple")
        mapResults.torque.ripple_pct = NaN(resultSize);
    end

    if any(modes == "torqueWave")
        mapResults.torque.wave = repmat(struct(), resultSize);
    end

    %% Preallocate flux-density records
    if any(modes == "fluxDensity")
        mapResults.fluxDensity = repmat(struct(), resultSize);
    end

    %% Preallocate run status
    if any(modes == "runStatus")
        mapResults.status = struct();
        mapResults.status.isComplete   = false(resultSize);
        mapResults.status.hasError     = false(resultSize);
        mapResults.status.errorMessage = strings(resultSize);
        mapResults.status.warningCount = zeros(resultSize);
    end

end
