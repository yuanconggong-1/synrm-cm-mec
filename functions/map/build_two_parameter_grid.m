function mapGrid = build_two_parameter_grid(mapDefinition)
%BUILD_TWO_PARAMETER_GRID Build the rectangular two-parameter map grid.
%
%   mapGrid = BUILD_TWO_PARAMETER_GRID(mapDefinition) returns meshgrid-style
%   arrays for the two map variables.
%
%   Inputs:
%   - mapDefinition: two-parameter map workflow definition.
%
%   Outputs:
%   - mapGrid: structure containing grid arrays and metadata.

    %% Read variable vectors
    variable1 = mapDefinition.variables(1);
    variable2 = mapDefinition.variables(2);

    variable1Values = variable1.values(:).';
    variable2Values = variable2.values(:).';

    %% Build rectangular grid
    [variable1Grid, variable2Grid] = meshgrid(variable1Values, variable2Values);

    %% Store grid metadata
    mapGrid = struct();
    mapGrid.variable1Name  = variable1.name;
    mapGrid.variable2Name  = variable2.name;
    mapGrid.variable1Value = variable1Grid;
    mapGrid.variable2Value = variable2Grid;
    mapGrid.numRows        = size(variable1Grid, 1);
    mapGrid.numCols        = size(variable1Grid, 2);
end
