function constant_c = calc_fluid_barrier_constant(theta_rad, distanceToRotorOuterRadius_mm, polePairs, rotorOuterRadius_mm, shaftRadius_mm)
%CALC_FLUID_BARRIER_CONSTANT Calculate the Zhukovsky barrier constant.
%
%   constant_c = CALC_FLUID_BARRIER_CONSTANT(theta_rad,
%   distanceToRotorOuterRadius_mm, polePairs, rotorOuterRadius_mm,
%   shaftRadius_mm) evaluates the constant used by the fluid-shaped rotor
%   flux-barrier equation.
%
%   Units:
%   - Length inputs are in millimeters.
%   - theta_rad is in radians.

    %% Evaluate barrier constant
    radiusRatio = (rotorOuterRadius_mm - distanceToRotorOuterRadius_mm) / shaftRadius_mm;
    sinTerm     = sin(polePairs * theta_rad);

    numerator   = radiusRatio^(2 * polePairs) - 1;
    denominator = radiusRatio^polePairs;
    constant_c  = sinTerm * numerator / denominator;
end

