function [xReflected, yReflected] = reflect_point(x, y, lineSlope)
%REFLECT_POINT Reflect Cartesian points across a line through the origin.
%
%   [xReflected, yReflected] = REFLECT_POINT(x, y, lineSlope) mirrors the
%   input point coordinates across the line y = lineSlope * x.
%
%   Units:
%   - x, y, xReflected, and yReflected use the same length unit.

    %% Project points onto the reflection axis
    xProjection = (x + lineSlope * y) / (1 + lineSlope^2);
    yProjection = lineSlope * xProjection;

    %% Mirror points around the projection
    xReflected = 2 * xProjection - x;
    yReflected = 2 * yProjection - y;
end

