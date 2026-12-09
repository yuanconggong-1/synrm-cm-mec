function plot_two_parameter_contour_map(mapGrid, mapValue, plotOptions)
%PLOT_TWO_PARAMETER_CONTOUR_MAP Plot a filled two-parameter contour map.
%
%   PLOT_TWO_PARAMETER_CONTOUR_MAP(mapGrid, mapValue, plotOptions) plots a
%   filled contour map with optional dashed contour lines and labels.
%
%   Inputs:
%   - mapGrid.variable1Value: x-axis map variable matrix.
%   - mapGrid.variable2Value: y-axis map variable matrix.
%   - mapValue: scalar result matrix on the same grid.
%   - plotOptions.figureId: MATLAB figure number.
%   - plotOptions.title: figure title.
%   - plotOptions.xLabel: x-axis label.
%   - plotOptions.yLabel: y-axis label.
%   - plotOptions.colorbarLabel: colorbar label.
%   - plotOptions.nFillLevels: number of filled contour levels.
%   - plotOptions.lineLevels: contour-line levels, or empty for automatic levels.
%   - plotOptions.colorLimits: color-axis limits, or empty for automatic limits.
%
%   Notes:
%   - NaN values are left in the map and are ignored by MATLAB contour routines.
%   - The function uses contourf for the color map and overlays dashed white
%     contour lines for readability.

    %% Resolve plot data and options
    xGrid         = mapGrid.variable1Value;
    yGrid         = mapGrid.variable2Value;
    figureId      = plotOptions.figureId;
    titleText     = plotOptions.title;
    xLabel        = plotOptions.xLabel;
    yLabel        = plotOptions.yLabel;
    colorbarLabel = plotOptions.colorbarLabel;
    nFillLevels   = plotOptions.nFillLevels;
    lineLevels    = plotOptions.lineLevels;
    colorLimits   = plotOptions.colorLimits;

    if isempty(lineLevels)
        finiteValue = mapValue(~isnan(mapValue));

        if isempty(finiteValue)
            lineLevels = 10;
        elseif min(finiteValue) == max(finiteValue)
            lineLevels = linspace(min(finiteValue) - 1, max(finiteValue) + 1, 8);
        else
            lineLevels = linspace(min(finiteValue), max(finiteValue), 8);
        end
    end

    %% Plot filled contour map
    figure(figureId);
    clf;
    hold on;

    contourf(xGrid, yGrid, mapValue, nFillLevels, 'LineColor', 'none');
    colormap(turbo);

    if ~isempty(colorLimits)
        caxis(colorLimits);
    end

    colorbarHandle = colorbar;
    ylabel(colorbarHandle, colorbarLabel);

    %% Overlay contour lines
    [contourMatrix, contourHandle] = contour(xGrid, yGrid, mapValue, lineLevels, ...
                                             'LineColor', 'w', ...
                                             'LineStyle', '--', ...
                                             'LineWidth', 1.2);

    clabel(contourMatrix, contourHandle, ...
           'Color', 'w', ...
           'FontName', 'Times New Roman', ...
           'FontSize', 12, ...
           'LabelSpacing', 300);

    %% Format axes
    grid on;
    box on;
    xlabel(xLabel);
    ylabel(yLabel);
    title(titleText);
end

