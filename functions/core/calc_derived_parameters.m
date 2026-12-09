function derived = calc_derived_parameters(params, options, request)
%CALC_DERIVED_PARAMETERS Calculate deterministic derived model parameters.
%
%   derived = CALC_DERIVED_PARAMETERS(params, options, request) calculates
%   deterministic intermediate values from the physical input parameters,
%   numerical options, and run request. It must not duplicate raw fields from
%   `params`, `options`, or `request`.
%
%   Purpose:
%   - Keep user-defined physical inputs in `params` unchanged.
%   - Keep numerical controls in `options` unchanged.
%   - Provide a single source for deterministic intermediate values used by
%     geometry generation, conformal mapping, MEC assembly, and postprocess.
%
%   Units:
%   - Lengths are in millimeters unless the field suffix states otherwise.
%   - Angles are stored in radians when the field suffix is `_rad`.
%   - Angular speed is stored in rad/s.
%
%   Assumptions:
%   - The slot geometry follows the configured stator slot parameterization.
%   - The machine has a symmetric distributed winding described by slot number,
%     pole pairs, phase number, parallel paths, and phase turns.
%   - Empty MEC node-count options are replaced by the documented default rules.

    derived = struct();

    %% Calculate basic machine dimensions
    statorOuterRadius_mm   = params.stator.outerRadius_mm;
    statorInnerRadius_mm   = params.stator.splitRatio * statorOuterRadius_mm;
    rotorOuterRadius_mm    = statorInnerRadius_mm - params.stator.airGap_mm;
    airGapCenterRadius_mm  = rotorOuterRadius_mm + params.stator.airGap_mm / 2;

    derived.stator.innerRadius_mm  = statorInnerRadius_mm;
    derived.rotor.outerRadius_mm   = rotorOuterRadius_mm;
    derived.airGap.centerRadius_mm = airGapCenterRadius_mm;

    %% Calculate stator slot geometry
    slotNumber  = params.machine.slotNumber;
    polePairs   = params.machine.polePairs;
    phaseNumber = params.winding.phaseNumber;

    derived.stator.slotPitch_rad           = 2 * pi / slotNumber;
    derived.stator.slotPitch_deg           = 360 / slotNumber;
    derived.stator.halfSlotPitch_rad       = pi / slotNumber;
    derived.stator.electricalSlotPitch_rad = derived.stator.slotPitch_rad * polePairs;

    toothWidth_mm = 2 * statorInnerRadius_mm * sin(params.stator.toothWidthRatio * derived.stator.halfSlotPitch_rad);

    slotShoulderRadius_mm = statorInnerRadius_mm + params.stator.Hs0_mm + params.stator.Hs1_mm - ...
                            toothWidth_mm / 2 * sin(derived.stator.halfSlotPitch_rad);
    slotShoulderHalfWidth_mm = slotShoulderRadius_mm * tan(derived.stator.halfSlotPitch_rad);
    Bs1_mm = 2 * (slotShoulderHalfWidth_mm - toothWidth_mm / 2 * cos(derived.stator.halfSlotPitch_rad));

    slotsPerPolePerPhase = slotNumber / (2 * polePairs * phaseNumber);
    turnsPerCoil         = params.winding.turnsPerCoil;
    turnsPerPhase        = params.winding.layerNumber * turnsPerCoil * slotsPerPolePerPhase * polePairs / ...
                           params.winding.parallelPathNumber;

    conductorArea_mm2  = pi * params.winding.copperDiameter_mm^2 / 4;
    slotCopperArea_mm2 = conductorArea_mm2 * turnsPerCoil * params.winding.strandsPerParallelPathBase / ...
                         params.winding.copperFillFactor;

    slotCornerRadius_mm = params.stator.slotCornerRadius_mm;

    % Quadratic slot-height equation derived from the target copper area.
    aQuad = tan(derived.stator.halfSlotPitch_rad);
    bQuad = Bs1_mm + 2 * tan(derived.stator.halfSlotPitch_rad) * ...
            (slotCornerRadius_mm + slotCornerRadius_mm * sin(derived.stator.halfSlotPitch_rad));
    cQuad = slotCornerRadius_mm^2 * ...
            (pi / 2 + derived.stator.halfSlotPitch_rad + ...
             sin(derived.stator.halfSlotPitch_rad) * cos(derived.stator.halfSlotPitch_rad)) + ...
            (slotCornerRadius_mm + slotCornerRadius_mm * sin(derived.stator.halfSlotPitch_rad)) * ...
            (Bs1_mm - 2 * slotCornerRadius_mm * cos(derived.stator.halfSlotPitch_rad)) + ...
            (Bs1_mm + params.stator.Bs0_mm) * params.stator.Hs1_mm / 2 - slotCopperArea_mm2;

    discriminant = bQuad^2 - 4 * aQuad * cQuad;
    if discriminant < 0
        error('calc_derived_parameters:InvalidSlotArea', ...
              ['The derived stator slot height is not real. ', ...
               'Check winding area, fill factor, and slot geometry inputs.']);
    end

    Hs2_mm                  = (-bQuad + sqrt(discriminant)) / (2 * aQuad);
    Bs2_mm                  = Bs1_mm + 2 * Hs2_mm * tan(derived.stator.halfSlotPitch_rad);
    yokeWidth_mm            = statorOuterRadius_mm - statorInnerRadius_mm - params.stator.Hs0_mm - ...
                              params.stator.Hs1_mm - Hs2_mm;
    yokeMeanRadius_mm       = statorOuterRadius_mm - yokeWidth_mm / 2;
    toothOuterRadius_mm     = statorOuterRadius_mm - yokeWidth_mm;
    Bs0_rad                 = params.stator.Bs0_mm / statorInnerRadius_mm;

    derived.stator.toothWidth_mm       = toothWidth_mm;
    derived.stator.Bs1_mm              = Bs1_mm;
    derived.stator.Bs2_mm              = Bs2_mm;
    derived.stator.Hs2_mm              = Hs2_mm;
    derived.stator.yokeWidth_mm        = yokeWidth_mm;
    derived.stator.yokeMeanRadius_mm   = yokeMeanRadius_mm;
    derived.stator.toothOuterRadius_mm = toothOuterRadius_mm;
    derived.stator.Bs0_rad             = Bs0_rad;

    %% Calculate winding derived values
    slotsPerPole = slotNumber / (2 * polePairs);

    derived.winding.slotsPerPole              = slotsPerPole;
    derived.winding.slotsPerPolePerPhase      = slotsPerPolePerPhase;
    derived.winding.coilThrow_slots           = slotsPerPole - params.winding.shortPitchSlotNumber;
    derived.winding.coilPitchRatio            = derived.winding.coilThrow_slots / slotsPerPole;
    derived.winding.turnsPerPhase             = turnsPerPhase;
    derived.winding.conductorArea_mm2         = conductorArea_mm2;
    derived.winding.requiredSlotCopperArea_mm2 = slotCopperArea_mm2;

    % Single-layer winding layout repeated over all pole pairs. Positive and
    % negative signs denote opposite coil-side current directions in a slot.
    windingLayoutOnePolePair = [2 * ones(1, slotsPerPolePerPhase), -1 * ones(1, slotsPerPolePerPhase), ...
                                3 * ones(1, slotsPerPolePerPhase), -2 * ones(1, slotsPerPolePerPhase), ...
                                1 * ones(1, slotsPerPolePerPhase), -3 * ones(1, slotsPerPolePerPhase)];
    derived.winding.layout = repmat(windingLayoutOnePolePair, 1, polePairs);

    %% Calculate rotor and MEC derived values
    % `bridgeWidthRa_mm` is the numerical construction width used for rotor\r\n    % r_a nodes. The physical bridge width remains in `params.rotor.bridgeWidth_mm`.
    if params.rotor.bridgeWidth_mm ~= 0
        derived.rotor.bridgeWidthRa_mm = params.rotor.bridgeWidth_mm;
    else
        derived.rotor.bridgeWidthRa_mm = 1;
    end

    if isempty(options.mec.numNodesPerSlot)
        numNodesPerSlot = round(90 / (slotNumber / polePairs));
    else
        numNodesPerSlot = options.mec.numNodesPerSlot;
    end

    if isempty(options.mec.numNodesPerSlotForBg)
        numNodesPerSlotForBg = round(1602 * 18 / (slotNumber / polePairs) / 2) * 2;
    else
        numNodesPerSlotForBg = options.mec.numNodesPerSlotForBg;
    end

    numStatorNodes = numNodesPerSlot * slotNumber;
    numAirGapNodes = numStatorNodes;

    derived.mec.alphaRibWidth_rad = deg2rad(options.mec.alphaRibWidth_deg);
    derived.mec.distanceLayerRcSymmetryLine_mm = ...
        (rotorOuterRadius_mm - params.rotor.barrierDistance_mm(1)) * tand(options.mec.alphaRibWidth_deg) / 2;

    derived.mec.numNodesPerSlot                 = numNodesPerSlot;
    derived.mec.numNodesPerSlotForBg            = numNodesPerSlotForBg;
    derived.mec.numStatorNodes                  = numStatorNodes;
    derived.mec.numAirGapNodes                  = numAirGapNodes;
    derived.mec.airGapAngleVector_rad           = 0:2*pi/numAirGapNodes:2*pi - 2*pi/numAirGapNodes;
    derived.mec.statorLayerAngleVector_rad      = 0:2*pi/numStatorNodes:2*pi - 2*pi/numStatorNodes;
    derived.mec.airGapInterpAngleVector_rad     = 0:2*pi/(numNodesPerSlotForBg * slotNumber):2*pi/polePairs;
    derived.mec.airGapOnePolePairAngleVector_rad = 0:2*pi/numAirGapNodes:2*pi/polePairs;

    %% Calculate operating point derived values
    derived.operatingPoint.speedMechanical_radps  = params.operatingPoint.speed_rpm / 60 * 2 * pi;
    derived.operatingPoint.speedElectrical_radps   = derived.operatingPoint.speedMechanical_radps * polePairs;
    derived.operatingPoint.currentAngle_rad        = deg2rad(params.operatingPoint.currentAngle_deg);
    derived.operatingPoint.initialRotorAngleMech_rad   = deg2rad(params.operatingPoint.initialRotorAngleMech_deg);

    %% Calculate rotor-position vector
    derived.rotorPosition = prepare_rotor_positions(params, request, derived);
end






