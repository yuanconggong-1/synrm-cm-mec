function residual = calc_rib_line_residual(C, theta_rad, halfRibWidth_mm, polePairs, shaftRadius_mm)
%CALC_RIB_LINE_RESIDUAL Residual between a barrier curve and the rib line.
%
%   residual = CALC_RIB_LINE_RESIDUAL(C, theta_rad, halfRibWidth_mm,
%   polePairs, shaftRadius_mm) is used by the nonlinear solve that locates
%   where the fluid-shaped barrier curve meets the radial rib boundary.
%
%   Units:
%   - Length inputs are in millimeters.
%   - theta_rad is in radians.

    %% Convert barrier point to Cartesian coordinates
    radius_mm = calc_fluid_barrier_radius(C, theta_rad, polePairs, shaftRadius_mm);

    x_mm = radius_mm * cos(theta_rad);
    y_mm = radius_mm * sin(theta_rad);

    %% Evaluate rib-line residual
    lineSlope     = tan(pi / (2 * polePairs));
    lineIntercept = halfRibWidth_mm * sqrt(1 + lineSlope^2);
    residual      = y_mm - lineSlope * x_mm + lineIntercept;
end

