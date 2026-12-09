function windingMmf = calc_winding_mmf(spatialAngleMech_rad, time_s, params, options, derived)
%CALC_WINDING_MMF Calculate the stator winding MMF source vector.
%
%   windingMmf = CALC_WINDING_MMF(spatialAngleMech_rad, time_s, params,
%   options, derived) evaluates the distributed three-phase stator winding MMF
%   at the requested mechanical angle vector.
%
%   Inputs:
%   - spatialAngleMech_rad: mechanical spatial angle vector in radians.
%   - time_s: time instant in seconds.
%   - params: physical machine and operating-point inputs.
%   - options: numerical options, including MMF harmonic truncation.
%   - derived: derived winding and operating-point parameters.
%
%   Output:
%   - windingMmf: MMF source structure. F_w is a column vector in ampere-turns.
%
%   Units:
%   - spatialAngleMech_rad is in radians.
%   - time_s is in seconds.
%   - F_w is in ampere-turns.
%
%   Numerical method:
%   - The MMF is evaluated by summing odd spatial harmonics up to
%     options.mmf.harmonicOrderMax.
%   - The expression uses the configured winding layout and phase current.

    if numel(time_s) ~= 1
        error('calc_winding_mmf:InvalidTime', 'time_s must be a scalar value.');
    end

    harmonicOrderMax = options.mmf.harmonicOrderMax;
    if harmonicOrderMax < 1 || fix(harmonicOrderMax) ~= harmonicOrderMax
        error('calc_winding_mmf:InvalidHarmonicOrder', ...
              'options.mmf.harmonicOrderMax must be a positive integer.');
    end

    %% Unpack winding and operating-point quantities
    harmonicOrder           = (1:2:harmonicOrderMax).';
    polePairs               = params.machine.polePairs;
    phaseCurrentPeak_A      = params.operatingPoint.currentPeak_A;
    currentAngle_rad    = derived.operatingPoint.currentAngle_rad;
    speedElectrical_radps   = derived.operatingPoint.speedElectrical_radps;
    slotsPerPolePerPhase    = derived.winding.slotsPerPolePerPhase;
    coilPitchRatio          = derived.winding.coilPitchRatio;
    electricalSlotPitch_rad = derived.stator.electricalSlotPitch_rad;
    turnsPerPhase           = derived.winding.turnsPerPhase;

    %% Calculate winding factors for each harmonic order
    pitchFactor        = sin(harmonicOrder * coilPitchRatio * pi / 2);
    distributionFactor = sin(harmonicOrder * slotsPerPolePerPhase * electricalSlotPitch_rad / 2) ./ ...
                         (slotsPerPolePerPhase * sin(harmonicOrder * electricalSlotPitch_rad / 2));
    windingFactor      = pitchFactor .* distributionFactor;

    %% Sum harmonic MMF components
    spatialAngleElec_rad = spatialAngleMech_rad(:).' * polePairs;
    currentPhase_rad     = speedElectrical_radps * time_s + currentAngle_rad;

    harmonicAmplitude_At = 2 / pi * turnsPerPhase .* windingFactor .* ...
                           phaseCurrentPeak_A / polePairs ./ harmonicOrder;

    positiveSequenceFactor = 1 + 2 * cosd((harmonicOrder + 1) * 60);
    negativeSequenceFactor = 1 + 2 * cosd((harmonicOrder - 1) * 60);

    mmfHarmonic_At = 0.5 * harmonicAmplitude_At .* ...
        (cos(currentPhase_rad + harmonicOrder * spatialAngleElec_rad) .* positiveSequenceFactor + ...
         cos(currentPhase_rad - harmonicOrder * spatialAngleElec_rad) .* negativeSequenceFactor);

    F_w = sum(mmfHarmonic_At, 1).';

    %% Assemble output
    windingMmf                       = struct();
    windingMmf.F_w                   = F_w;
    windingMmf.spatialAngleMech_rad  = spatialAngleMech_rad(:);
    windingMmf.time_s                = time_s;
    windingMmf.harmonicOrder         = harmonicOrder;
    windingMmf.turnsPerPhase         = turnsPerPhase;
end

