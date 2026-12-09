function plot_torque_waveform(torque, plotOptions)
%PLOT_TORQUE_WAVEFORM Plot torque waveform over mechanical rotor angle.
%
%   PLOT_TORQUE_WAVEFORM(torque, plotOptions) plots the electromagnetic
%   torque values stored by CALC_SYNRM_CM_MEC.
%
%   Inputs:
%   - torque: torque result structure from CALC_SYNRM_CM_MEC.
%   - plotOptions.figureId: MATLAB figure number.
%
%   Notes:
%   - Torque is a compact output and is always stored when the calculation
%     target is "torque".
%   - The x-axis is the mechanical rotor angle from the original requested
%     rotor-position vector.

    %% Resolve plot options
    if isfield(plotOptions, 'figureId')
        figureId = plotOptions.figureId;
    else
        figureId = 7;
    end

    xData     = torque.rotorAngleMech_deg(:);
    torque_Nm = torque.value_Nm(:);

    %% Plot torque waveform
    figure(figureId);
    clf;
    hold on;

    plot(xData, torque_Nm, 'LineWidth', 1.4, 'DisplayName', 'MST torque');

    if numel(torque_Nm) > 1
        yline(torque.average_Nm, '--', 'LineWidth', 1.0, 'DisplayName', 'Average torque');
    end

    grid on;
    xlabel('Mechanical rotor angle (deg)');
    ylabel('Torque (N*m)');
    title('Electromagnetic Torque Waveform');
    legend('Location', 'best');

end