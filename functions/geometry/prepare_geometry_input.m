function geometryInput = prepare_geometry_input(params, derived)
%PREPARE_GEOMETRY_INPUT Build the minimal input for gen_geometry.
%
%   geometryInput = PREPARE_GEOMETRY_INPUT(params, derived) maps the public
%   parameter structures into geometry-only fields required by GEN_GEOMETRY.
%
%   Units:
%   - Lengths are in millimeters.
%   - Angles with the suffix `_rad` are in radians.

    %% Pack rotor geometry inputs
    geometryInput = struct();

    geometryInput.rotorOuterRadius_mm = derived.rotor.outerRadius_mm;
    geometryInput.shaftRadius_mm       = params.rotor.shaftRadius_mm;
    geometryInput.polePairs            = params.machine.polePairs;
    geometryInput.barrierLayerNumber   = params.rotor.barrierLayerNumber;
    geometryInput.barrierDistance_mm   = params.rotor.barrierDistance_mm;
    geometryInput.barrierThickness_mm  = params.rotor.barrierThickness_mm;
    geometryInput.radialRibWidth_mm    = params.rotor.radialRibWidth_mm;
    geometryInput.bridgeWidth_mm       = params.rotor.bridgeWidth_mm;

    %% Pack stator geometry inputs
    geometryInput.statorOuterRadius_mm = params.stator.outerRadius_mm;
    geometryInput.statorInnerRadius_mm = derived.stator.innerRadius_mm;
    geometryInput.slotNumber           = params.machine.slotNumber;
    geometryInput.Bs0_mm               = params.stator.Bs0_mm;
    geometryInput.Bs1_mm               = derived.stator.Bs1_mm;
    geometryInput.Bs2_mm               = derived.stator.Bs2_mm;
    geometryInput.Hs0_mm               = params.stator.Hs0_mm;
    geometryInput.Hs1_mm               = params.stator.Hs1_mm;
    geometryInput.Hs2_mm               = derived.stator.Hs2_mm;
    geometryInput.slotCornerRadius_mm  = params.stator.slotCornerRadius_mm;
    geometryInput.halfSlotPitch_rad    = derived.stator.halfSlotPitch_rad;
end

