function rotorPosition = prepare_rotor_positions(params, request, derived)
%PREPARE_ROTOR_POSITIONS Build the rotor-position vector for one run.
%
%   rotorPosition = PREPARE_ROTOR_POSITIONS(params, request, derived) converts
%   the user-facing rotor-position request into the final mechanical rotor-angle
%   vector used by the CM-MEC calculation.
%
%   Inputs:
%   - params: physical machine and operating-point inputs.
%   - request: run request structure with rotor-position mode and custom values.
%   - derived: deterministic values already calculated from params and options.
%
%   Output:
%   - rotorPosition: final rotor-position vector and metadata.
%
%   Units:
%   - Mechanical rotor angles are stored in radians and degrees.
%   - Time is stored in seconds and is derived from mechanical speed.
%
%   Supported modes:
%   - "single": use exactly one mechanical rotor angle.
%   - "oneElectricalPeriod": from zero to one electrical period endpoint
%     excluding the final periodic point.
%   - "customRange": use an explicit fixed-step mechanical rotor-angle range.
%   - "customVector": use a user-defined rotor-angle vector in degrees.

    %% Validate request mode
    mode       = string(request.rotorPositions.mode);
    validModes = ["single", "oneElectricalPeriod", "customRange", "customVector"];

    if ~any(mode == validModes)
        error('prepare_rotor_positions:InvalidMode', ...
              'request.rotorPositions.mode must be "single", "oneElectricalPeriod", "customRange", or "customVector".');
    end

    %% Calculate default mechanical angle step
    slotPitch_rad     = derived.stator.slotPitch_rad;
    numNodesPerSlot   = derived.mec.numNodesPerSlot;
    stepAngleMech_rad = slotPitch_rad / numNodesPerSlot;
    polePairs         = params.machine.polePairs;

    %% Build mechanical rotor-angle vector
    switch mode
        case "single"
            singleRotorAngleMech_deg = request.rotorPositions.singleRotorAngleMech_deg;

            if numel(singleRotorAngleMech_deg) ~= 1
                error('prepare_rotor_positions:InvalidSingleAngle', ...
                      'request.rotorPositions.singleRotorAngleMech_deg must contain exactly one rotor angle.');
            end

            rotorAngleMech_rad = deg2rad(singleRotorAngleMech_deg);
            stepAngleMech_rad  = 0;

        case "oneElectricalPeriod"
            % Sweep one electrical period from the request reference angle zero.
            % The operating-point initial rotor angle is handled separately
            % in rotor-position-dependent MEC updates.
            endRotorAngleMech_rad = 2 * pi / polePairs - stepAngleMech_rad;
            rotorAngleMech_rad    = 0:stepAngleMech_rad:endRotorAngleMech_rad;

        case "customRange"
            startRotorAngleMech_rad  = request.rotorPositions.customRangeStartRotorAngleMech_rad;
            endRotorAngleMech_rad    = request.rotorPositions.customRangeEndRotorAngleMech_rad;
            customStepAngleMech_rad  = request.rotorPositions.customRangeStepRotorAngleMech_rad;

            if isempty(startRotorAngleMech_rad) || isempty(endRotorAngleMech_rad) || isempty(customStepAngleMech_rad)
                error('prepare_rotor_positions:EmptyCustomRange', ...
                      ['customRange mode requires explicit start angle, ', ...
                       'end angle, and fixed step angle.']);
            end

            if numel(startRotorAngleMech_rad) ~= 1 || numel(endRotorAngleMech_rad) ~= 1 || numel(customStepAngleMech_rad) ~= 1
                error('prepare_rotor_positions:InvalidCustomRange', ...
                      'customRange start angle, end angle, and step angle must be scalar values.');
            end

            if customStepAngleMech_rad <= 0
                error('prepare_rotor_positions:InvalidCustomRangeStep', ...
                      'customRangeStepRotorAngleMech_rad must be positive.');
            end

            rotorAngleMech_rad = startRotorAngleMech_rad:customStepAngleMech_rad:endRotorAngleMech_rad;
            stepAngleMech_rad  = customStepAngleMech_rad;

        case "customVector"
            rotorAngleMech_rad = deg2rad(request.rotorPositions.customRotorAngleMech_deg(:).');

            if numel(rotorAngleMech_rad) > 1
                stepAngleMech_rad = rotorAngleMech_rad(2) - rotorAngleMech_rad(1);
            else
                stepAngleMech_rad = 0;
            end
    end

    if isempty(rotorAngleMech_rad)
        error('prepare_rotor_positions:EmptyAngleVector', 'The rotor-position angle vector must not be empty.');
    end

    %% Build time vector
    speedMechanical_radps = derived.operatingPoint.speedMechanical_radps;

    if speedMechanical_radps == 0
        error('prepare_rotor_positions:ZeroMechanicalSpeed', ...
              ['The current CM-MEC torque and MMF workflow requires a ', ...
               'nonzero mechanical speed.']);
    end

    % Use the absolute mechanical angle as the time reference, matching the
    % validated torque loop where t = t_rad / omega_mech.
    time_s = rotorAngleMech_rad / speedMechanical_radps;

    %% Store output
    rotorPosition.mode               = mode;
    rotorPosition.rotorAngleMech_rad = rotorAngleMech_rad;
    rotorPosition.rotorAngleMech_deg = rad2deg(rotorAngleMech_rad);
    rotorPosition.time_s             = time_s;
    rotorPosition.stepAngleMech_rad  = stepAngleMech_rad;
    rotorPosition.stepAngleMech_deg  = rad2deg(stepAngleMech_rad);
    rotorPosition.numPositions       = numel(rotorAngleMech_rad);
end

