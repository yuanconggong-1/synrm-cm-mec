function [xReflected, yReflected] = reflect_points_about_axis(x, y, axisAngle_rad)
%REFLECT_POINTS_ABOUT_AXIS Reflect points about a radial axis through origin.
%
%   [xReflected, yReflected] = REFLECT_POINTS_ABOUT_AXIS(x, y,
%   axisAngle_rad) reflects Cartesian points about the line through the
%   origin with mechanical angle axisAngle_rad.
%
%   Inputs:
%   - x, y: Cartesian point coordinates in a consistent local length unit.
%   - axisAngle_rad: mechanical angle of the reflection axis in radians.
%
%   Outputs:
%   - xReflected, yReflected: reflected Cartesian coordinates in the same
%     unit and shape as x and y.
%
%   Notes:
%   - This matrix form avoids the singularity of slope-based reflection
%     when the reflection axis is vertical.

    %% Reflect points using the axis-angle matrix
    cos2a = cos(2 * axisAngle_rad);
    sin2a = sin(2 * axisAngle_rad);

    xReflected = cos2a * x + sin2a * y;
    yReflected = sin2a * x - cos2a * y;
end
