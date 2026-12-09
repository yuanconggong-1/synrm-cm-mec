function reflectedAngle_rad = reflect_angle(angle_rad, axisAngle_rad)
%REFLECT_ANGLE Reflect angles across an angular symmetry axis.
%
%   reflectedAngle_rad = REFLECT_ANGLE(angle_rad, axisAngle_rad) returns the
%   angle mirrored around axisAngle_rad.
%
%   Units:
%   - Input and output angles are in radians.

    %% Reflect angle
    reflectedAngle_rad = 2 * axisAngle_rad - angle_rad;
end

