function theta_rad = calc_barrier_surface_intersection_angle(C, distanceToRotorOuterRadius_mm, polePairs, rotorOuterRadius_mm, shaftRadius_mm)
%CALC_BARRIER_SURFACE_INTERSECTION_ANGLE Calculate the barrier/rib intersection angle.
%
%   theta_rad = CALC_BARRIER_SURFACE_INTERSECTION_ANGLE(C,
%   distanceToRotorOuterRadius_mm, polePairs, rotorOuterRadius_mm,
%   shaftRadius_mm) returns the polar angle of the intersection between a
%   fluid-shaped flux-barrier line and the circle at
%   rotorOuterRadius_mm - distanceToRotorOuterRadius_mm.
%
%   Units:
%   - Length inputs are in millimeters.
%   - theta_rad is in radians.

    %% Evaluate intersection angle
    radiusRatio = (rotorOuterRadius_mm - distanceToRotorOuterRadius_mm) / shaftRadius_mm;

    numerator   = C * radiusRatio^polePairs;
    denominator = radiusRatio^(2 * polePairs) - 1;
    theta_rad   = asin(numerator / denominator) / polePairs;
end

