function [xRotated, yRotated] = rotate_point(point, origin, rotationAngle_rad)
%ROTATE_POINT Rotate a Cartesian point around a selected origin.
%
%   [xRotated, yRotated] = ROTATE_POINT(point, origin, rotationAngle_rad)
%   rotates point clockwise by rotationAngle_rad around origin. The rounded
%   output matches the historical geometry construction tolerance.
%
%   Units:
%   - point, origin, xRotated, and yRotated use the same length unit.
%   - rotationAngle_rad is in radians.

    %% Read point and origin coordinates
    x  = point(1);
    y  = point(2);
    x0 = origin(1);
    y0 = origin(2);

    %% Rotate in polar coordinates
    radius     = sqrt((x - x0)^2 + (y - y0)^2);
    angle_rad  = atan2(y - y0, x - x0);
    rotatedRad = angle_rad - rotationAngle_rad;

    xRotated = round(radius * cos(rotatedRad), 8);
    yRotated = round(radius * sin(rotatedRad), 8);
end

