function radius_mm = calc_fluid_barrier_radius(C, theta_rad, polePairs, shaftRadius_mm)
%CALC_FLUID_BARRIER_RADIUS Calculate the radius of a fluid-shaped barrier line.
%
%   radius_mm = CALC_FLUID_BARRIER_RADIUS(C, theta_rad, polePairs,
%   shaftRadius_mm) evaluates the polar radius of the Zhukovsky-based rotor
%   flux-barrier curve.
%
%   Units:
%   - shaftRadius_mm and radius_mm are in millimeters.
%   - theta_rad is in radians.

    %% Evaluate polar radius
    sinTerm     = sin(polePairs * theta_rad);
    denominator = 2 * sinTerm;
    base        = (C + sqrt(C^2 + 4 * sinTerm.^2)) ./ denominator;
    radius_mm   = shaftRadius_mm * base.^(1 / polePairs);
end

