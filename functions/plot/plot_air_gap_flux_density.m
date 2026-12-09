function plot_air_gap_flux_density(fluxDensity, plotOptions)
%PLOT_AIR_GAP_FLUX_DENSITY Plot selected air-gap flux-density components.
%
%   PLOT_AIR_GAP_FLUX_DENSITY(fluxDensity, plotOptions) plots selected radial
%   and/or tangential air-gap flux-density components for selected stored rotor
%   positions.
%
%   Inputs:
%   - fluxDensity: stored flux-density result from CALC_SYNRM_CM_MEC.
%   - plotOptions.figureId: MATLAB figure number.
%   - plotOptions.components: component groups to plot. Supported values are
%     "slotless", "stator", "rotor", "combined", "final", and "all".
%   - plotOptions.direction: "radial", "tangential", or "both".
%   - plotOptions.rotorPositionIndices: original rotor-position indices to plot.
%
%   Notes:
%   - plotOptions.rotorPositionIndices refer to the original rotor-position
%     vector, not to stored-column numbers.
%   - Requested rotor positions must already be stored in fluxDensity.

    requiredFields = ["spatialAngleMech_rad", "rotorPositionIndex", "rotorAngleMech_deg"];

    for iField = 1:numel(requiredFields)
        if ~isfield(fluxDensity, requiredFields(iField))
            error('plot_air_gap_flux_density:MissingFluxDensityField', ...
                  'fluxDensity must contain spatial angle and rotor-position metadata.');
        end
    end

    %% Resolve plot options
    if isfield(plotOptions, 'figureId')
        figureId = plotOptions.figureId;
    else
        figureId = 6;
    end

    if isfield(plotOptions, 'components')
        componentNames = string(plotOptions.components);
    else
        componentNames = "final";
    end

    if any(componentNames == "all")
        componentNames = ["slotless", "stator", "rotor", "combined", "final"];
    end

    if isfield(plotOptions, 'direction')
        plotDirection = string(plotOptions.direction);
    else
        plotDirection = "both";
    end

    validComponents = ["slotless", "stator", "rotor", "combined", "final"];
    validDirections = ["radial", "tangential", "both"];

    if any(~ismember(componentNames, validComponents))
        error('plot_air_gap_flux_density:InvalidComponent', ...
              'plotOptions.components must contain "slotless", "stator", "rotor", "combined", "final", or "all".');
    end

    if ~any(plotDirection == validDirections)
        error('plot_air_gap_flux_density:InvalidDirection', ...
              'plotOptions.direction must be "radial", "tangential", or "both".');
    end

    if isfield(plotOptions, 'rotorPositionIndices')
        requestedRotorPositionIndices = plotOptions.rotorPositionIndices(:).';
    else
        requestedRotorPositionIndices = fluxDensity.rotorPositionIndex(1);
    end

    [isStored, storedColumnIndex] = ismember(requestedRotorPositionIndices, fluxDensity.rotorPositionIndex);

    if any(~isStored)
        missingIndices = requestedRotorPositionIndices(~isStored);
        error('plot_air_gap_flux_density:RequestedPositionNotStored', ...
              ['Requested flux-density plot rotor-position indices are not stored: ', num2str(missingIndices)]);
    end

    %% Prepare figure
    figure(figureId);
    clf;

    spatialAngle_deg = rad2deg(fluxDensity.spatialAngleMech_rad(:));

    %% Plot radial flux-density components
    if plotDirection == "radial" || plotDirection == "both"
        if plotDirection == "both"
            subplot(2, 1, 1);
        end

        hold on;

        for iComponent = 1:numel(componentNames)
            componentName = componentNames(iComponent);

            if componentName == "slotless"
                radialData = fluxDensity.B_rInterp;
                legendPrefix = "slotless Br";
            elseif componentName == "stator"
                radialData = fluxDensity.B_sr;
                legendPrefix = "stator Br";
            elseif componentName == "rotor"
                radialData = fluxDensity.B_rr;
                legendPrefix = "rotor Br";
            elseif componentName == "combined"
                radialData = fluxDensity.B_rsr;
                legendPrefix = "combined Br";
            else
                radialData = fluxDensity.final.B_r;
                legendPrefix = "final Br";
            end

            for iPosition = 1:numel(storedColumnIndex)
                currentColumn = storedColumnIndex(iPosition);
                currentLabel  = sprintf('%s, rotor %.4g deg', legendPrefix, fluxDensity.rotorAngleMech_deg(currentColumn));
                plot(spatialAngle_deg, radialData(:, currentColumn), 'LineWidth', 1.2, 'DisplayName', currentLabel);
            end
        end

        grid on;
        xlabel('Mechanical spatial angle (deg)');
        ylabel('Radial flux density (T)');
        title('Air-Gap Radial Flux Density');
        legend('Location', 'best');
    end

    %% Plot tangential flux-density components
    if plotDirection == "tangential" || plotDirection == "both"
        if plotDirection == "both"
            subplot(2, 1, 2);
        end

        hold on;

        for iComponent = 1:numel(componentNames)
            componentName = componentNames(iComponent);

            if componentName == "slotless"
                tangentialData = fluxDensity.B_tInterp;
                legendPrefix = "slotless Bt";
            elseif componentName == "stator"
                tangentialData = fluxDensity.B_st;
                legendPrefix = "stator Bt";
            elseif componentName == "rotor"
                tangentialData = fluxDensity.B_rt;
                legendPrefix = "rotor Bt";
            elseif componentName == "combined"
                tangentialData = fluxDensity.B_rst;
                legendPrefix = "combined Bt";
            else
                tangentialData = fluxDensity.final.B_t;
                legendPrefix = "final Bt";
            end

            for iPosition = 1:numel(storedColumnIndex)
                currentColumn = storedColumnIndex(iPosition);
                currentLabel  = sprintf('%s, rotor %.4g deg', legendPrefix, fluxDensity.rotorAngleMech_deg(currentColumn));
                plot(spatialAngle_deg, tangentialData(:, currentColumn), 'LineWidth', 1.2, 'DisplayName', currentLabel);
            end
        end

        grid on;
        xlabel('Mechanical spatial angle (deg)');
        ylabel('Tangential flux density (T)');
        title('Air-Gap Tangential Flux Density');
        legend('Location', 'best');
    end
end
