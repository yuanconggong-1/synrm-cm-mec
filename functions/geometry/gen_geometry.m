function [geometry, geometryStatus] = gen_geometry(geometryInput, geometryOptions)
%GEN_GEOMETRY Generate and validate SynRM rotor and stator geometry.
%
%   [geometry, geometryStatus] = GEN_GEOMETRY(geometryInput, geometryOptions)
%   builds the rotor flux-barrier polyshapes and one stator slot sector for
%   the conformal-mapping MEC model.
%
%   Inputs:
%   - geometryInput: minimal geometry input structure prepared by the caller.
%   - geometryOptions: geometry plotting and validation options.
%
%   Outputs:
%   - geometry: rotor/stator polyshapes and construction parameters.
%   - geometryStatus: validity flag, constraint values, and failure reasons.
%
%   Units:
%   - Lengths are in millimeters.
%   - Angles with the suffix `_rad` are in radians.
%
%   Assumptions:
%   - The rotor barrier construction follows the validated no-bridge
%     fluid-shaped flux-barrier geometry.
%   - The stator geometry represents one slot sector and is later repeated by
%     the conformal-mapping and MEC workflows.

    if ~isstruct(geometryInput)
        error('gen_geometry:InvalidGeometryInput', ...
            'geometryInput must be a structure.');
    end

    if ~isstruct(geometryOptions)
        error('gen_geometry:InvalidGeometryOptions', ...
            'geometryOptions must be a structure.');
    end

    usePlot = logical(geometryOptions.plotGeometry);
    if isfield(geometryOptions, 'figureId')
        figureId = geometryOptions.figureId;
    else
        figureId = 1;
    end

    %% Initialize outputs and plotting
    geometry = struct();
    geometryStatus = struct();
    geometryStatus.isValid          = false;
    geometryStatus.constraintValues = [];
    geometryStatus.constraintNames  = strings(0, 1);
    geometryStatus.failureReasons  = strings(0, 1);

    g = geometryInput;

    if usePlot
        figure(figureId);
        clf;
        hold on;
    end

    %% Read parameters
    rotor_radius_outer = g.rotorOuterRadius_mm;
    radius_shaft       = g.shaftRadius_mm;
    number_pole_pairs  = g.polePairs;
    number_layers      = g.barrierLayerNumber;

    %% Define local geometry discretization constants
    numRotorBoundaryPoints            = 501;  % Rotor and shaft boundary polyline resolution.
    numGeometryCheckPoints            = 51;   % Boundary resolution for rotor overlap validation regions.
    numBarrierSurfacePreviewPoints    = 50;   % Fluid-barrier surface resolution for barriers without ribs.
    numRibBarrierSurfacePreviewPoints = 25;   % Fluid-barrier surface resolution for rib-limited barrier segments.
    numBarrierArcPreviewPoints        = 13;   % Circular bridge-side arc resolution for flux-barrier pockets.
    numRibConnectionPoints            = 20;   % Straight rib connection-line resolution.
    numStatorAirArcPoints             = 20;   % Stator slot-opening air arc resolution.
    numStatorCoilCornerArcPoints      = 5;    % Coil corner fillet arc resolution.
    numStatorValidationArcPoints      = 50;   % Stator validation-region arc resolution.
    statorValidationRadialMargin_mm   = 5;    % Radial margin for the stator validation shell.
    slotOpeningValidationMargin_mm    = 0.01; % Small radial offset used to remove the slot-opening validation gap.

    %% Create shaft and rotor iron regions
    theta_rotor = linspace(0, 2 * pi / number_pole_pairs, numRotorBoundaryPoints);
    x_rotor_out = rotor_radius_outer * cos(theta_rotor);
    y_rotor_out = rotor_radius_outer * sin(theta_rotor);

    x_rotor_in = radius_shaft * cos(flip(theta_rotor));
    y_rotor_in = radius_shaft * sin(flip(theta_rotor));

    rotorPolyshapeRegions.body = polyshape([x_rotor_out, x_rotor_in], [y_rotor_out, y_rotor_in]);
    if usePlot
        plot(rotorPolyshapeRegions.body, 'FaceColor', [219 219 219]/255, 'FaceAlpha', 1, 'LineWidth', 1);
    end
    if usePlot
        axis equal;
    end
    x_shaft = radius_shaft * cos(theta_rotor);
    y_shaft = radius_shaft * sin(theta_rotor);

    rotorPolyshapeRegions.shaft = polyshape([0, x_shaft, 0], [0, y_shaft, 0]);
    if usePlot
        plot(rotorPolyshapeRegions.shaft, 'FaceColor', 'w', 'FaceAlpha', 1, 'LineWidth', 1);
    end
    theta_shaft_check = linspace(0, 2 * pi, numGeometryCheckPoints);
    x_shaft_check = radius_shaft * cos(theta_shaft_check);
    y_shaft_check = radius_shaft * sin(theta_shaft_check);

    theta_rotor_check = linspace(2 * pi / (2 * number_pole_pairs), 2 * pi, numGeometryCheckPoints);
    x_rotor_check = rotor_radius_outer * cos(theta_rotor_check);
    y_rotor_check = rotor_radius_outer * sin(theta_rotor_check);

    maxRotorGeometryCheckRegions   = 1 + 2 * number_layers;
    rotorGeometryCheckRegions      = repmat(polyshape, 1, maxRotorGeometryCheckRegions);
    rotorGeometryCheckRegionIndex  = 1;
    rotorGeometryCheckRegions(1)   = union(polyshape(x_shaft_check, y_shaft_check), ...
                                           polyshape([0, x_rotor_check, 0], [0, y_rotor_check, 0]));

    %% Calculate rotor flux-barrier construction parameters
    for i_layers = 1:number_layers
        % Read flux-barrier parameters
        Distance = 0;
        if i_layers == 1
            d_value = g.barrierDistance_mm(i_layers);
            Distance = Distance + d_value;
        else
            for i_loop_layer = 1:i_layers
                d_value = g.barrierDistance_mm(i_loop_layer);
                if i_loop_layer == 1
                    Distance = Distance + d_value;
                else
                    u_value = g.barrierThickness_mm(i_loop_layer - 1);
                    Distance = Distance + d_value + u_value;
                end
            end
        end

        bridge_thickness = g.bridgeWidth_mm;
        rib_thickness = g.radialRibWidth_mm(i_layers);
        barrier_thickness = g.barrierThickness_mm(i_layers);

        % Calculate the constant of the Zhukovsky equation
        C_1 = calc_fluid_barrier_constant(pi / (2 * number_pole_pairs), Distance, number_pole_pairs, rotor_radius_outer, radius_shaft);
        C_2 = calc_fluid_barrier_constant(pi / (2 * number_pole_pairs), Distance + 0.5 * barrier_thickness, number_pole_pairs, rotor_radius_outer, radius_shaft);
        C_3 = calc_fluid_barrier_constant(pi / (2 * number_pole_pairs), Distance + barrier_thickness, number_pole_pairs, rotor_radius_outer, radius_shaft);

        arc_temp.C_1 = C_1;
        arc_temp.C_2 = C_2;
        arc_temp.C_3 = C_3;
        % Calculate polar angles where the fluid-shaped barrier lines meet the bridge circle.
        Theta_1 = calc_barrier_surface_intersection_angle(C_1, bridge_thickness, number_pole_pairs, rotor_radius_outer, radius_shaft);
        Theta_2 = calc_barrier_surface_intersection_angle(C_2, bridge_thickness, number_pole_pairs, rotor_radius_outer, radius_shaft);
        Theta_3 = calc_barrier_surface_intersection_angle(C_3, bridge_thickness, number_pole_pairs, rotor_radius_outer, radius_shaft);

        arc_temp.right_middle.Theta = Theta_2;
    
        % Right-side outer barrier corner points
        arc_temp.rightLower.Theta_end = Theta_3;
        arc_temp.rightLower.x_end = (rotor_radius_outer - bridge_thickness) * cos(arc_temp.rightLower.Theta_end);
        arc_temp.rightLower.y_end = (rotor_radius_outer - bridge_thickness) * sin(arc_temp.rightLower.Theta_end);

        arc_temp.rightUpper.Theta_end = Theta_1;
        arc_temp.rightUpper.x_end = (rotor_radius_outer - bridge_thickness) * cos(arc_temp.rightUpper.Theta_end);
        arc_temp.rightUpper.y_end = (rotor_radius_outer - bridge_thickness) * sin(arc_temp.rightUpper.Theta_end);

        % Left-side outer barrier corner points
        arc_temp.leftLower.Theta_end = pi / number_pole_pairs - arc_temp.rightLower.Theta_end;
        arc_temp.leftLower.x_end = (rotor_radius_outer - bridge_thickness) * cos(arc_temp.leftLower.Theta_end);
        arc_temp.leftLower.y_end = (rotor_radius_outer - bridge_thickness) * sin(arc_temp.leftLower.Theta_end);

        arc_temp.leftUpper.Theta_end = pi / number_pole_pairs - arc_temp.rightUpper.Theta_end;
        arc_temp.leftUpper.x_end = (rotor_radius_outer - bridge_thickness) * cos(arc_temp.leftUpper.Theta_end);
        arc_temp.leftUpper.y_end = (rotor_radius_outer - bridge_thickness) * sin(arc_temp.leftUpper.Theta_end);
        % Create rotor flux-barrier polyshape regions
        if rib_thickness == 0
            Theta_polylines_1 = linspace(arc_temp.rightUpper.Theta_end, arc_temp.leftUpper.Theta_end, numBarrierSurfacePreviewPoints);
            numerator_1 = C_1 + sqrt(C_1^2 + 4 * sin(number_pole_pairs * Theta_polylines_1).^2);
            denominator_1 = 2 * sin(number_pole_pairs * Theta_polylines_1);
            R_polylines_1 = radius_shaft .* (numerator_1 ./ denominator_1).^(1 / number_pole_pairs);
            [x1, y1] = pol2cart(Theta_polylines_1, R_polylines_1);
            arc_temp.num_polylines.length_upper_polyline = sum(hypot(diff(x1), diff(y1)));
            arc_temp.num_polylines.num_upper_polyline = min(50, max(10, ceil(arc_temp.num_polylines.length_upper_polyline / 2)));

            Theta_polylines_2 = linspace(arc_temp.leftLower.Theta_end, arc_temp.rightLower.Theta_end, numBarrierSurfacePreviewPoints);
            numerator_2 = C_3 + sqrt(C_3^2 + 4 * sin(number_pole_pairs * Theta_polylines_2).^2);
            denominator_2 = 2 * sin(number_pole_pairs * Theta_polylines_2);
            R_polylines_2 = radius_shaft .* (numerator_2 ./ denominator_2).^(1 / number_pole_pairs);
            [x2, y2] = pol2cart(Theta_polylines_2, R_polylines_2);
            arc_temp.num_polylines.length_lower_polyline = sum(hypot(diff(x2), diff(y2)));
            arc_temp.num_polylines.num_lower_polyline = min(50, max(10, ceil(arc_temp.num_polylines.length_lower_polyline / 2)));

            theta_arc = linspace(arc_temp.leftUpper.Theta_end, arc_temp.leftLower.Theta_end, numBarrierArcPreviewPoints);
            x_arc_left = (rotor_radius_outer - bridge_thickness) * cos(theta_arc);
            y_arc_left = (rotor_radius_outer - bridge_thickness) * sin(theta_arc);
            arc_temp.num_polylines.length_upper_arc = sum(hypot(diff(x_arc_left), diff(y_arc_left)));
            arc_temp.num_polylines.num_upper_arc = min(12, max(5, ceil(arc_temp.num_polylines.length_upper_arc / 0.5)));
            x_arc_left(1)   = []; % x1(end)
            y_arc_left(1)   = []; % y1(end)
            x_arc_left(end) = []; % x1(end)
            y_arc_left(end) = []; % y1(end)
        

            theta_arc = linspace(arc_temp.rightLower.Theta_end, arc_temp.rightUpper.Theta_end, numBarrierArcPreviewPoints);
            x_arc_right = (rotor_radius_outer - bridge_thickness) * cos(theta_arc);
            y_arc_right = (rotor_radius_outer - bridge_thickness) * sin(theta_arc);
            arc_temp.num_polylines.length_arc = sum(hypot(diff(x_arc_right), diff(y_arc_right)));
            arc_temp.num_polylines.num_arc = min(12, max(5, ceil(arc_temp.num_polylines.length_arc / 0.5)));
            x_arc_right(1)   = []; % x_arc_left_upper(end)
            y_arc_right(1)   = []; % y_arc_left_upper(end)
            x_arc_right(end) = []; % x2(1)
            y_arc_right(end) = []; % y2(1)


            rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers)]) = polyshape([x1, x_arc_left, x2, x_arc_right], ...
                [y1, y_arc_left, y2, y_arc_right]);
            rotorPolyshapeRegions.(['barrierSecondPoleLayer' num2str(i_layers)]) = rotate(rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers)]), 360/(2*number_pole_pairs));

            if usePlot
                plot(rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers)]), 'FaceColor', 'w', 'FaceAlpha', 1, 'LineWidth', 1);
                plot(rotorPolyshapeRegions.(['barrierSecondPoleLayer' num2str(i_layers)]), 'FaceColor', 'w', 'FaceAlpha', 1, 'LineWidth', 1);
            end
            rotorGeometryCheckRegionIndex = rotorGeometryCheckRegionIndex + 1;
            rotorGeometryCheckRegions(rotorGeometryCheckRegionIndex) = rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers)]);

            arc_temp.cornerPoint.LeftOuterUpper = [arc_temp.leftUpper.x_end, arc_temp.leftUpper.y_end];
            arc_temp.cornerPoint.LeftOuterLower = [arc_temp.leftLower.x_end, arc_temp.leftLower.y_end];
            arc_temp.cornerPoint.RightOuterUpper = [arc_temp.rightUpper.x_end, arc_temp.rightUpper.y_end];
            arc_temp.cornerPoint.RightOuterLower = [arc_temp.rightLower.x_end, arc_temp.rightLower.y_end];
        else
            % Create right-side rotor pocket with radial rib
            initial_guess = deg2rad(360 / (4 * g.polePairs) - 2);
            objFun_upper = @(theta) calc_rib_line_residual(C_1, theta, rib_thickness / 2, number_pole_pairs, radius_shaft);
            objFun_lower = @(theta) calc_rib_line_residual(C_3, theta, rib_thickness / 2, number_pole_pairs, radius_shaft);
            options = optimoptions('lsqnonlin', ...
                'Algorithm', 'levenberg-marquardt', ...
                'FunctionTolerance', 1e-15, ...
                'StepTolerance', 1e-15, ...
                'OptimalityTolerance', 1e-15, ...
                'Display', 'none');

            Theta_rib_upper = lsqnonlin(objFun_upper, initial_guess, [], [], options);
            Theta_rib_lower = lsqnonlin(objFun_lower, initial_guess, [], [], options);

            arc_temp.Theta_rib_upper = Theta_rib_upper;
            arc_temp.Theta_rib_lower = Theta_rib_lower;
        
            Theta_polylines_1 = linspace(arc_temp.rightUpper.Theta_end, Theta_rib_upper, numRibBarrierSurfacePreviewPoints);
            numerator_1 = C_1 + sqrt(C_1^2 + 4 * sin(number_pole_pairs * Theta_polylines_1).^2);
            denominator_1 = 2 * sin(number_pole_pairs * Theta_polylines_1);
            R_polylines_1 = radius_shaft .* (numerator_1 ./ denominator_1).^(1 / number_pole_pairs);
            [x1, y1] = pol2cart(Theta_polylines_1, R_polylines_1);
            arc_temp.num_polylines.length_upper_polyline = sum(hypot(diff(x1), diff(y1)));
            arc_temp.num_polylines.num_upper_polyline = min(25, max(5, ceil(arc_temp.num_polylines.length_upper_polyline / 2)));

            Theta_polylines_2 = linspace(Theta_rib_lower, arc_temp.rightLower.Theta_end, numRibBarrierSurfacePreviewPoints);
            numerator_2 = C_3 + sqrt(C_3^2 + 4 * sin(number_pole_pairs * Theta_polylines_2).^2);
            denominator_2 = 2 * sin(number_pole_pairs * Theta_polylines_2);
            R_polylines_2 = radius_shaft .* (numerator_2 ./ denominator_2).^(1 / number_pole_pairs);
            [x2, y2] = pol2cart(Theta_polylines_2, R_polylines_2);
            arc_temp.num_polylines.length_lower_polyline = sum(hypot(diff(x2), diff(y2)));
            arc_temp.num_polylines.num_lower_polyline = min(25, max(5, ceil(arc_temp.num_polylines.length_lower_polyline / 2)));
        
            k_rib_line = (y1(end)-y2(1))/(x1(end)-x2(1));
            b_rib_line = y1(end)-k_rib_line*x1(end);
        
            x1_2 = linspace(x1(end), x2(1), numRibConnectionPoints);
            y1_2 = k_rib_line*x1_2 + b_rib_line;
            x1_2(1) = [];
            x1_2(end) = [];
            y1_2(1) = [];
            y1_2(end) = [];

            theta_arc = linspace(arc_temp.rightLower.Theta_end, arc_temp.rightUpper.Theta_end, numBarrierArcPreviewPoints);
            x_arc_right = (rotor_radius_outer - bridge_thickness) * cos(theta_arc);
            y_arc_right = (rotor_radius_outer - bridge_thickness) * sin(theta_arc);
            arc_temp.num_polylines.length_arc = sum(hypot(diff(x_arc_right), diff(y_arc_right)));
            arc_temp.num_polylines.num_arc = min(12, max(5, ceil(arc_temp.num_polylines.length_arc / 0.5)));
            x_arc_right(1)   = []; % x2(end)
            y_arc_right(1)   = []; % y2(end)
            x_arc_right(end) = []; % x_arc_right_upper(1)
            y_arc_right(end) = []; % y_arc_right_upper(1)


            rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers) 'Right']) = polyshape([x1, x1_2, x2, x_arc_right], [y1, y1_2, y2, y_arc_right], 'KeepCollinearPoints', true);
            rotorPolyshapeRegions.(['barrierSecondPoleLayer' num2str(i_layers) 'Right']) = rotate(rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers) 'Right']), 360/(2*number_pole_pairs));
            rotorGeometryCheckRegionIndex = rotorGeometryCheckRegionIndex + 1;
            rotorGeometryCheckRegions(rotorGeometryCheckRegionIndex) = rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers) 'Right']);

            % Mirror right-side rotor pocket to the left side
            [x_left, y_left] = reflect_point([x1, x1_2, x2, x_arc_right], [y1, y1_2, y2, y_arc_right], tan(2 * pi / (2 * number_pole_pairs * 2)));
            rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers) 'Left']) = polyshape(x_left, y_left, 'KeepCollinearPoints', true);
            rotorPolyshapeRegions.(['barrierSecondPoleLayer' num2str(i_layers) 'Left']) = rotate(rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers) 'Left']), 360/(2*number_pole_pairs));
            rotorGeometryCheckRegionIndex = rotorGeometryCheckRegionIndex + 1;
            rotorGeometryCheckRegions(rotorGeometryCheckRegionIndex) = rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers) 'Left']);

            if usePlot
                plot(rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers) 'Right']), 'FaceColor', 'w', 'FaceAlpha', 1, 'LineWidth', 1);
                plot(rotorPolyshapeRegions.(['barrierSecondPoleLayer' num2str(i_layers) 'Right']), 'FaceColor', 'w', 'FaceAlpha', 1, 'LineWidth', 1);
                plot(rotorPolyshapeRegions.(['barrierLayer' num2str(i_layers) 'Left']), 'FaceColor', 'w', 'FaceAlpha', 1, 'LineWidth', 1);
                plot(rotorPolyshapeRegions.(['barrierSecondPoleLayer' num2str(i_layers) 'Left']), 'FaceColor', 'w', 'FaceAlpha', 1, 'LineWidth', 1);
            end
        
            [x_corner_LeftInnerUpper, y_corner_LeftInnerUpper] = reflect_point(x1(end), y1(end), tan(2 * pi / (2 * number_pole_pairs * 2)));
            [x_corner_LeftInnerLower, y_corner_LeftInnerLower] = reflect_point(x2(1), y2(1), tan(2 * pi / (2 * number_pole_pairs * 2)));

            arc_temp.cornerPoint.LeftOuterUpper = [arc_temp.leftUpper.x_end, arc_temp.leftUpper.y_end];
            arc_temp.cornerPoint.LeftOuterLower = [arc_temp.leftLower.x_end, arc_temp.leftLower.y_end];
            arc_temp.cornerPoint.LeftInnerUpper = [x_corner_LeftInnerUpper, y_corner_LeftInnerUpper];
            arc_temp.cornerPoint.LeftInnerLower = [x_corner_LeftInnerLower, y_corner_LeftInnerLower];

            arc_temp.cornerPoint.RightOuterUpper = [arc_temp.rightUpper.x_end, arc_temp.rightUpper.y_end];
            arc_temp.cornerPoint.RightOuterLower = [arc_temp.rightLower.x_end, arc_temp.rightLower.y_end];
            arc_temp.cornerPoint.RightInnerUpper = [x1(end), y1(end)];
            arc_temp.cornerPoint.RightInnerLower = [x2(1), y2(1)];
        end
        arc.(['layer_' num2str(i_layers)]) = arc_temp;
        clear arc_temp
    end
    %% Generate stator slot-sector geometry
    % Stator corner fields use polar slot-sector names:
    % - thetaMin/thetaMax denote the smaller/larger mechanical polar-angle side.
    % - radialInner/radialOuter denote the smaller/larger radius side.
    % Local stator construction variables follow the same theta/radial convention.
    % Slot opening air region before rotation.
    airThetaMaxRadialInner  = [-g.Bs0_mm / 2, sqrt(g.statorInnerRadius_mm^2 - (g.Bs0_mm / 2)^2)];
    airThetaMaxRadialOuter  = [airThetaMaxRadialInner(1), airThetaMaxRadialInner(2) + g.Hs0_mm];
    airThetaMinRadialOuter  = [-airThetaMaxRadialOuter(1), airThetaMaxRadialOuter(2)];
    airThetaMinRadialInner  = [-airThetaMaxRadialInner(1), airThetaMaxRadialInner(2)];

    t = linspace(atan(airThetaMinRadialInner(2) / airThetaMinRadialInner(1)), ...
                 atan(airThetaMaxRadialInner(2) / airThetaMaxRadialInner(1)) + pi, ...
                 numStatorAirArcPoints);

    airInnerArcX = g.statorInnerRadius_mm * cos(t);
    airInnerArcY = g.statorInnerRadius_mm * sin(t);

    statorSlotParameters.coordinates.beforeRotate.air.thetaMaxRadialInner  = [airInnerArcX(end), airInnerArcY(end)];
    statorSlotParameters.coordinates.beforeRotate.air.thetaMinRadialInner  = [airInnerArcX(1), airInnerArcY(1)];
    statorSlotParameters.coordinates.beforeRotate.air.thetaMinRadialOuter  = airThetaMinRadialOuter;
    statorSlotParameters.coordinates.beforeRotate.air.thetaMaxRadialOuter  = airThetaMaxRadialOuter;

    statorPolyshapeRegions.air = polyshape([airThetaMaxRadialOuter(1), airThetaMinRadialOuter(1), airInnerArcX], ...
                                           [airThetaMaxRadialOuter(2), airThetaMinRadialOuter(2), airInnerArcY]);

    % Slot wedge region before rotation.
    wedgeThetaMaxRadialInner  = airThetaMaxRadialOuter;
    wedgeThetaMinRadialInner  = airThetaMinRadialOuter;
    wedgeThetaMaxRadialOuter  = [-g.Bs1_mm / 2, wedgeThetaMaxRadialInner(2) + g.Hs1_mm];
    wedgeThetaMinRadialOuter  = [-wedgeThetaMaxRadialOuter(1), wedgeThetaMaxRadialOuter(2)];

    statorSlotParameters.tooth_tip_angle = atand(g.Hs1_mm / abs(wedgeThetaMaxRadialOuter(1) - wedgeThetaMaxRadialInner(1)));
    statorPolyshapeRegions.wedge = polyshape([wedgeThetaMaxRadialInner(1), wedgeThetaMaxRadialOuter(1), wedgeThetaMinRadialOuter(1), wedgeThetaMinRadialInner(1)], ...
                                             [wedgeThetaMaxRadialInner(2), wedgeThetaMaxRadialOuter(2), wedgeThetaMinRadialOuter(2), wedgeThetaMinRadialInner(2)]);

    statorSlotParameters.coordinates.beforeRotate.wedge.thetaMaxRadialInner  = wedgeThetaMaxRadialInner;
    statorSlotParameters.coordinates.beforeRotate.wedge.thetaMinRadialInner  = wedgeThetaMinRadialInner;
    statorSlotParameters.coordinates.beforeRotate.wedge.thetaMaxRadialOuter  = wedgeThetaMaxRadialOuter;
    statorSlotParameters.coordinates.beforeRotate.wedge.thetaMinRadialOuter  = wedgeThetaMinRadialOuter;

    % Theta-max coil region before rotation.
    coilThetaMaxRadialInner  = wedgeThetaMaxRadialOuter;
    coilThetaMaxRadialOuter  = [-g.Bs2_mm / 2, coilThetaMaxRadialInner(2) + g.Hs2_mm];

    coilThetaMaxFilletCenter = coilThetaMaxRadialOuter + g.slotCornerRadius_mm * [cos(g.halfSlotPitch_rad), sin(g.halfSlotPitch_rad)];
    coilThetaMaxFilletAngleStart_rad = pi + g.halfSlotPitch_rad;
    coilThetaMaxFilletAngleEnd_rad   = pi / 2;

    t = linspace(coilThetaMaxFilletAngleStart_rad, coilThetaMaxFilletAngleEnd_rad, numStatorCoilCornerArcPoints);

    coilThetaMaxFilletArcX = coilThetaMaxFilletCenter(1) + g.slotCornerRadius_mm * cos(t);
    coilThetaMaxFilletArcY = coilThetaMaxFilletCenter(2) + g.slotCornerRadius_mm * sin(t);

    coilCenterlineRadialOuter = [0, coilThetaMaxRadialOuter(2) + g.slotCornerRadius_mm * (1 + sin(g.halfSlotPitch_rad))];
    coilCenterlineRadialInner = [0, coilThetaMaxRadialInner(2)];

    statorPolyshapeRegions.coilLeft = polyshape([coilThetaMaxRadialInner(1), coilThetaMaxFilletArcX, coilCenterlineRadialOuter(1), coilCenterlineRadialInner(1)], ...
                                                [coilThetaMaxRadialInner(2), coilThetaMaxFilletArcY, coilCenterlineRadialOuter(2), coilCenterlineRadialInner(2)]);

    % Theta-min coil region mirrored from the theta-max coil region.
    coilThetaMinRadialInner  = wedgeThetaMinRadialOuter;
    coilThetaMinRadialOuter  = [-coilThetaMaxRadialOuter(1), coilThetaMaxRadialOuter(2)];
    coilThetaMinFilletArcX              = -coilThetaMaxFilletArcX;
    coilThetaMinFilletArcY              = coilThetaMaxFilletArcY;
    coilThetaMinCenterlineRadialOuter   = [-coilCenterlineRadialOuter(1), coilCenterlineRadialOuter(2)];
    coilThetaMinCenterlineRadialInner   = [-coilCenterlineRadialInner(1), coilCenterlineRadialInner(2)];

    statorPolyshapeRegions.coilRight = polyshape([coilThetaMinRadialInner(1), coilThetaMinFilletArcX, coilThetaMinCenterlineRadialOuter(1), coilThetaMinCenterlineRadialInner(1)], ...
                                                 [coilThetaMinRadialInner(2), coilThetaMinFilletArcY, coilThetaMinCenterlineRadialOuter(2), coilThetaMinCenterlineRadialInner(2)]);

    statorSlotParameters.slot_depth = max(statorPolyshapeRegions.coilRight.Vertices(:, 2)) - airThetaMaxRadialInner(2);

    statorSlotParameters.coordinates.beforeRotate.coil.thetaMaxRadialInner  = coilThetaMaxRadialInner;
    statorSlotParameters.coordinates.beforeRotate.coil.thetaMinRadialInner  = coilThetaMinRadialInner;
    statorSlotParameters.coordinates.beforeRotate.coil.thetaMaxRadialOuter  = coilThetaMaxRadialOuter;
    statorSlotParameters.coordinates.beforeRotate.coil.thetaMinRadialOuter  = coilThetaMinRadialOuter;

    % Stator core sector before subtracting slot regions.
    coreBoundaryAngle_rad = linspace(pi / 2 - g.halfSlotPitch_rad, ...
                                     g.halfSlotPitch_rad + pi / 2, ...
                                     round(rad2deg(2 * pi / g.slotNumber)) * 2);

    coreInnerBoundaryX = g.statorInnerRadius_mm * cos(coreBoundaryAngle_rad);
    coreInnerBoundaryY = g.statorInnerRadius_mm * sin(coreBoundaryAngle_rad);

    coreOuterBoundaryX = g.statorOuterRadius_mm * cos(flip(coreBoundaryAngle_rad));
    coreOuterBoundaryY = g.statorOuterRadius_mm * sin(flip(coreBoundaryAngle_rad));

    statorPolyshapeRegions.core = polyshape([coreInnerBoundaryX, coreOuterBoundaryX], ...
                                            [coreInnerBoundaryY, coreOuterBoundaryY]);

    statorSlotParameters.coordinates.beforeRotate.core.thetaMaxRadialInner  = [coreInnerBoundaryX(end), coreInnerBoundaryY(end)];
    statorSlotParameters.coordinates.beforeRotate.core.thetaMinRadialInner  = [coreInnerBoundaryX(1), coreInnerBoundaryY(1)];
    statorSlotParameters.coordinates.beforeRotate.core.thetaMaxRadialOuter  = [coreOuterBoundaryX(1), coreOuterBoundaryY(1)];
    statorSlotParameters.coordinates.beforeRotate.core.thetaMinRadialOuter  = [coreOuterBoundaryX(end), coreOuterBoundaryY(end)];

    % Remove slot regions from the stator core sector.
    statorPolyshapeRegions.core = subtract(statorPolyshapeRegions.core, statorPolyshapeRegions.air);
    statorPolyshapeRegions.core = subtract(statorPolyshapeRegions.core, statorPolyshapeRegions.wedge);
    statorPolyshapeRegions.core = subtract(statorPolyshapeRegions.core, statorPolyshapeRegions.coilLeft);
    statorPolyshapeRegions.core = subtract(statorPolyshapeRegions.core, statorPolyshapeRegions.coilRight);

    % Rotate stator slot sector into the model coordinate system.
    statorRotationAngle_rad = pi / 2 - g.halfSlotPitch_rad;
    statorRotationAngle_deg = -statorRotationAngle_rad * 180 / pi;

    statorPolyshapeRegions.air       = rotate(statorPolyshapeRegions.air, statorRotationAngle_deg);
    statorPolyshapeRegions.wedge     = rotate(statorPolyshapeRegions.wedge, statorRotationAngle_deg);
    statorPolyshapeRegions.coilLeft  = rotate(statorPolyshapeRegions.coilLeft, statorRotationAngle_deg);
    statorPolyshapeRegions.coilRight = rotate(statorPolyshapeRegions.coilRight, statorRotationAngle_deg);
    statorPolyshapeRegions.core      = rotate(statorPolyshapeRegions.core, statorRotationAngle_deg);

    % Rotate key stator corner points.
    % Air region.
    [statorSlotParameters.coordinates.afterRotate.air.thetaMaxRadialInner(1), ...
     statorSlotParameters.coordinates.afterRotate.air.thetaMaxRadialInner(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.air.thetaMaxRadialInner, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.air.thetaMaxRadialOuter(1), ...
     statorSlotParameters.coordinates.afterRotate.air.thetaMaxRadialOuter(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.air.thetaMaxRadialOuter, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.air.thetaMinRadialInner(1), ...
     statorSlotParameters.coordinates.afterRotate.air.thetaMinRadialInner(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.air.thetaMinRadialInner, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.air.thetaMinRadialOuter(1), ...
     statorSlotParameters.coordinates.afterRotate.air.thetaMinRadialOuter(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.air.thetaMinRadialOuter, ...
                     [0, 0], statorRotationAngle_rad);

    % Wedge region.
    [statorSlotParameters.coordinates.afterRotate.wedge.thetaMaxRadialInner(1), ...
     statorSlotParameters.coordinates.afterRotate.wedge.thetaMaxRadialInner(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.wedge.thetaMaxRadialInner, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.wedge.thetaMaxRadialOuter(1), ...
     statorSlotParameters.coordinates.afterRotate.wedge.thetaMaxRadialOuter(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.wedge.thetaMaxRadialOuter, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.wedge.thetaMinRadialInner(1), ...
     statorSlotParameters.coordinates.afterRotate.wedge.thetaMinRadialInner(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.wedge.thetaMinRadialInner, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.wedge.thetaMinRadialOuter(1), ...
     statorSlotParameters.coordinates.afterRotate.wedge.thetaMinRadialOuter(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.wedge.thetaMinRadialOuter, ...
                     [0, 0], statorRotationAngle_rad);

    % Coil regions.
    [statorSlotParameters.coordinates.afterRotate.coil.thetaMaxRadialInner(1), ...
     statorSlotParameters.coordinates.afterRotate.coil.thetaMaxRadialInner(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.coil.thetaMaxRadialInner, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.coil.thetaMaxRadialOuter(1), ...
     statorSlotParameters.coordinates.afterRotate.coil.thetaMaxRadialOuter(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.coil.thetaMaxRadialOuter, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.coil.thetaMinRadialInner(1), ...
     statorSlotParameters.coordinates.afterRotate.coil.thetaMinRadialInner(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.coil.thetaMinRadialInner, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.coil.thetaMinRadialOuter(1), ...
     statorSlotParameters.coordinates.afterRotate.coil.thetaMinRadialOuter(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.coil.thetaMinRadialOuter, ...
                     [0, 0], statorRotationAngle_rad);

    % Stator core region.
    [statorSlotParameters.coordinates.afterRotate.core.thetaMaxRadialInner(1), ...
     statorSlotParameters.coordinates.afterRotate.core.thetaMaxRadialInner(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.core.thetaMaxRadialInner, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.core.thetaMaxRadialOuter(1), ...
     statorSlotParameters.coordinates.afterRotate.core.thetaMaxRadialOuter(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.core.thetaMaxRadialOuter, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.core.thetaMinRadialInner(1), ...
     statorSlotParameters.coordinates.afterRotate.core.thetaMinRadialInner(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.core.thetaMinRadialInner, ...
                     [0, 0], statorRotationAngle_rad);

    [statorSlotParameters.coordinates.afterRotate.core.thetaMinRadialOuter(1), ...
     statorSlotParameters.coordinates.afterRotate.core.thetaMinRadialOuter(2)] = ...
        rotate_point(statorSlotParameters.coordinates.beforeRotate.core.thetaMinRadialOuter, ...
                     [0, 0], statorRotationAngle_rad);

    % Plot generated stator slot sector.
    if usePlot
        plot(statorPolyshapeRegions.air, 'FaceColor', 'w', 'FaceAlpha', 1, 'LineWidth', 1);
        plot(statorPolyshapeRegions.wedge, 'FaceColor', 'w', 'FaceAlpha', 1, 'LineWidth', 1);
        plot(statorPolyshapeRegions.coilLeft, 'FaceColor', [205 103 34]/255, 'FaceAlpha', 1, 'LineWidth', 1);
        plot(statorPolyshapeRegions.coilRight, 'FaceColor', [205 103 34]/255, 'FaceAlpha', 1, 'LineWidth', 1);
        plot(statorPolyshapeRegions.core, 'FaceColor', [219 219 219]/255, 'FaceAlpha', 1, 'LineWidth', 1);
        axis equal;
        drawnow;
    end

    %% Build stator validation region
    statorValidationAngle_rad = linspace(-pi / 6, ...
                                         2 * g.halfSlotPitch_rad + pi / 6, ...
                                         numStatorValidationArcPoints);

    statorValidationInnerBoundaryX = (g.statorInnerRadius_mm - statorValidationRadialMargin_mm) * cos(statorValidationAngle_rad);
    statorValidationInnerBoundaryY = (g.statorInnerRadius_mm - statorValidationRadialMargin_mm) * sin(statorValidationAngle_rad);

    statorValidationOuterBoundaryX = (g.statorOuterRadius_mm + statorValidationRadialMargin_mm) * cos(flip(statorValidationAngle_rad));
    statorValidationOuterBoundaryY = (g.statorOuterRadius_mm + statorValidationRadialMargin_mm) * sin(flip(statorValidationAngle_rad));

    statorGeometryCheckRegion = polyshape([statorValidationInnerBoundaryX, statorValidationOuterBoundaryX], ...
                                          [statorValidationInnerBoundaryY, statorValidationOuterBoundaryY]);

    % Remove the slot-opening angular sector from the validation shell.
    slotOpeningCutoutAngle_rad = linspace(0, 2 * g.halfSlotPitch_rad, numStatorValidationArcPoints);
    slotOpeningCutoutInnerBoundaryX = (g.statorInnerRadius_mm - slotOpeningValidationMargin_mm) * cos(slotOpeningCutoutAngle_rad);
    slotOpeningCutoutInnerBoundaryY = (g.statorInnerRadius_mm - slotOpeningValidationMargin_mm) * sin(slotOpeningCutoutAngle_rad);

    slotOpeningCutoutOuterBoundaryX = (g.statorOuterRadius_mm + slotOpeningValidationMargin_mm) * cos(flip(slotOpeningCutoutAngle_rad));
    slotOpeningCutoutOuterBoundaryY = (g.statorOuterRadius_mm + slotOpeningValidationMargin_mm) * sin(flip(slotOpeningCutoutAngle_rad));

    slotOpeningValidationCutout = polyshape([slotOpeningCutoutInnerBoundaryX, slotOpeningCutoutOuterBoundaryX], ...
                                            [slotOpeningCutoutInnerBoundaryY, slotOpeningCutoutOuterBoundaryY]);

    statorGeometryCheckRegion = subtract(statorGeometryCheckRegion, slotOpeningValidationCutout);

    statorGeometryCheckRegion = [statorGeometryCheckRegion...
                                 statorPolyshapeRegions.coilLeft...
                                 statorPolyshapeRegions.coilRight...
                                 statorPolyshapeRegions.wedge...
                                 statorPolyshapeRegions.air];

    %% Check the geometry
    % Rotor overlap check.
    rotorGeometryCheckRegions = rotorGeometryCheckRegions(1:rotorGeometryCheckRegionIndex);
    rotorOverlapMatrix    = overlaps(rotorGeometryCheckRegions);
    numRotorDomains       = size(rotorOverlapMatrix, 1);
    numRotorSelfOverlaps  = nnz(rotorOverlapMatrix == 1);

    % Stator overlap check.
    statorOverlapMatrix   = overlaps(statorGeometryCheckRegion);
    numStatorDomains      = size(statorOverlapMatrix, 1);
    numStatorSelfOverlaps = nnz(statorOverlapMatrix == 1);

    if numRotorDomains == numRotorSelfOverlaps && numStatorDomains == numStatorSelfOverlaps
        valGeometry = 1;
    else
        valGeometry = 0;
    end

    %% Validate geometry constraints
    constraintValues = zeros(3, 1);
    constraintNames = [
        "slotOpeningNarrowerThanSlotShoulder"
        "polyshapeOverlapCheck"
        "minimumStatorYokeMargin"
        ];

    if g.Bs0_mm < g.Bs1_mm
        constraintValues(1) = -1;
    else
        constraintValues(1) = 1;
    end

    if valGeometry == 1
        constraintValues(2) = -1;
    else
        constraintValues(2) = 1;
    end

    remainingStatorYokeMargin_mm = (g.statorOuterRadius_mm - g.statorInnerRadius_mm) - statorSlotParameters.slot_depth;
    constraintValues(3) = geometryOptions.minStatorYokeMargin_mm - ...
        remainingStatorYokeMargin_mm;

    geometryStatus.constraintValues = constraintValues;
    geometryStatus.constraintNames = constraintNames;
    geometryStatus.remainingStatorYokeMargin_mm = remainingStatorYokeMargin_mm;
    geometryStatus.polyshapeOverlapIsValid = (valGeometry == 1);
    geometryStatus.isValid = all(constraintValues < 0);

    if constraintValues(1) >= 0
        geometryStatus.failureReasons(end + 1, 1) = ...
            "The stator slot opening width must be smaller than Bs1.";
    end

    if constraintValues(2) >= 0
        geometryStatus.failureReasons(end + 1, 1) = ...
            "The generated rotor or stator polyshape regions overlap incorrectly.";
    end

    if constraintValues(3) >= 0
        geometryStatus.failureReasons(end + 1, 1) = ...
            "The remaining stator yoke margin is below the requested minimum.";
    end

    %% Pack output structure
    geometry.rotor.polyshape.body = rotorPolyshapeRegions.body;
    geometry.rotor.polyshape.shaft = rotorPolyshapeRegions.shaft;
    geometry.rotor.polyshape.fluxBarrier = struct();
    rotorPolyshapeFieldNames = fieldnames(rotorPolyshapeRegions);
    for iField = 1:numel(rotorPolyshapeFieldNames)
        fieldName = rotorPolyshapeFieldNames{iField};
        if ~strcmp(fieldName, 'body') && ~strcmp(fieldName, 'shaft')
            geometry.rotor.polyshape.fluxBarrier.(fieldName) = ...
                rotorPolyshapeRegions.(fieldName);
        end
    end
    geometry.rotor.parameters = struct();
    for iLayer = 1:number_layers
        sourceLayerName = ['layer_' num2str(iLayer)];
        targetLayerName = ['layer' num2str(iLayer)];
        geometry.rotor.parameters.(targetLayerName) = arc.(sourceLayerName);
    end

    geometry.stator.polyshape.air = statorPolyshapeRegions.air;
    geometry.stator.polyshape.wedge = statorPolyshapeRegions.wedge;
    geometry.stator.polyshape.coilLeft = statorPolyshapeRegions.coilLeft;
    geometry.stator.polyshape.coilRight = statorPolyshapeRegions.coilRight;
    geometry.stator.polyshape.core = statorPolyshapeRegions.core;

    geometry.stator.parameters.slotDepth_mm = statorSlotParameters.slot_depth;
    geometry.stator.parameters.toothTipAngle_deg = statorSlotParameters.tooth_tip_angle;

    geometry.stator.parameters.coordinates.beforeRotate.air.thetaMaxRadialInner = ...
        statorSlotParameters.coordinates.beforeRotate.air.thetaMaxRadialInner;
    geometry.stator.parameters.coordinates.beforeRotate.air.thetaMinRadialInner = ...
        statorSlotParameters.coordinates.beforeRotate.air.thetaMinRadialInner;
    geometry.stator.parameters.coordinates.beforeRotate.air.thetaMaxRadialOuter = ...
        statorSlotParameters.coordinates.beforeRotate.air.thetaMaxRadialOuter;
    geometry.stator.parameters.coordinates.beforeRotate.air.thetaMinRadialOuter = ...
        statorSlotParameters.coordinates.beforeRotate.air.thetaMinRadialOuter;

    geometry.stator.parameters.coordinates.beforeRotate.wedge.thetaMaxRadialInner = ...
        statorSlotParameters.coordinates.beforeRotate.wedge.thetaMaxRadialInner;
    geometry.stator.parameters.coordinates.beforeRotate.wedge.thetaMinRadialInner = ...
        statorSlotParameters.coordinates.beforeRotate.wedge.thetaMinRadialInner;
    geometry.stator.parameters.coordinates.beforeRotate.wedge.thetaMaxRadialOuter = ...
        statorSlotParameters.coordinates.beforeRotate.wedge.thetaMaxRadialOuter;
    geometry.stator.parameters.coordinates.beforeRotate.wedge.thetaMinRadialOuter = ...
        statorSlotParameters.coordinates.beforeRotate.wedge.thetaMinRadialOuter;

    geometry.stator.parameters.coordinates.beforeRotate.coil.thetaMaxRadialInner = ...
        statorSlotParameters.coordinates.beforeRotate.coil.thetaMaxRadialInner;
    geometry.stator.parameters.coordinates.beforeRotate.coil.thetaMinRadialInner = ...
        statorSlotParameters.coordinates.beforeRotate.coil.thetaMinRadialInner;
    geometry.stator.parameters.coordinates.beforeRotate.coil.thetaMaxRadialOuter = ...
        statorSlotParameters.coordinates.beforeRotate.coil.thetaMaxRadialOuter;
    geometry.stator.parameters.coordinates.beforeRotate.coil.thetaMinRadialOuter = ...
        statorSlotParameters.coordinates.beforeRotate.coil.thetaMinRadialOuter;

    geometry.stator.parameters.coordinates.beforeRotate.core.thetaMaxRadialInner = ...
        statorSlotParameters.coordinates.beforeRotate.core.thetaMaxRadialInner;
    geometry.stator.parameters.coordinates.beforeRotate.core.thetaMinRadialInner = ...
        statorSlotParameters.coordinates.beforeRotate.core.thetaMinRadialInner;
    geometry.stator.parameters.coordinates.beforeRotate.core.thetaMaxRadialOuter = ...
        statorSlotParameters.coordinates.beforeRotate.core.thetaMaxRadialOuter;
    geometry.stator.parameters.coordinates.beforeRotate.core.thetaMinRadialOuter = ...
        statorSlotParameters.coordinates.beforeRotate.core.thetaMinRadialOuter;

    geometry.stator.parameters.coordinates.afterRotate.air.thetaMaxRadialInner = ...
        statorSlotParameters.coordinates.afterRotate.air.thetaMaxRadialInner;
    geometry.stator.parameters.coordinates.afterRotate.air.thetaMinRadialInner = ...
        statorSlotParameters.coordinates.afterRotate.air.thetaMinRadialInner;
    geometry.stator.parameters.coordinates.afterRotate.air.thetaMaxRadialOuter = ...
        statorSlotParameters.coordinates.afterRotate.air.thetaMaxRadialOuter;
    geometry.stator.parameters.coordinates.afterRotate.air.thetaMinRadialOuter = ...
        statorSlotParameters.coordinates.afterRotate.air.thetaMinRadialOuter;

    geometry.stator.parameters.coordinates.afterRotate.wedge.thetaMaxRadialInner = ...
        statorSlotParameters.coordinates.afterRotate.wedge.thetaMaxRadialInner;
    geometry.stator.parameters.coordinates.afterRotate.wedge.thetaMinRadialInner = ...
        statorSlotParameters.coordinates.afterRotate.wedge.thetaMinRadialInner;
    geometry.stator.parameters.coordinates.afterRotate.wedge.thetaMaxRadialOuter = ...
        statorSlotParameters.coordinates.afterRotate.wedge.thetaMaxRadialOuter;
    geometry.stator.parameters.coordinates.afterRotate.wedge.thetaMinRadialOuter = ...
        statorSlotParameters.coordinates.afterRotate.wedge.thetaMinRadialOuter;

    geometry.stator.parameters.coordinates.afterRotate.coil.thetaMaxRadialInner = ...
        statorSlotParameters.coordinates.afterRotate.coil.thetaMaxRadialInner;
    geometry.stator.parameters.coordinates.afterRotate.coil.thetaMinRadialInner = ...
        statorSlotParameters.coordinates.afterRotate.coil.thetaMinRadialInner;
    geometry.stator.parameters.coordinates.afterRotate.coil.thetaMaxRadialOuter = ...
        statorSlotParameters.coordinates.afterRotate.coil.thetaMaxRadialOuter;
    geometry.stator.parameters.coordinates.afterRotate.coil.thetaMinRadialOuter = ...
        statorSlotParameters.coordinates.afterRotate.coil.thetaMinRadialOuter;

    geometry.stator.parameters.coordinates.afterRotate.core.thetaMaxRadialInner = ...
        statorSlotParameters.coordinates.afterRotate.core.thetaMaxRadialInner;
    geometry.stator.parameters.coordinates.afterRotate.core.thetaMinRadialInner = ...
        statorSlotParameters.coordinates.afterRotate.core.thetaMinRadialInner;
    geometry.stator.parameters.coordinates.afterRotate.core.thetaMaxRadialOuter = ...
        statorSlotParameters.coordinates.afterRotate.core.thetaMaxRadialOuter;
    geometry.stator.parameters.coordinates.afterRotate.core.thetaMinRadialOuter = ...
        statorSlotParameters.coordinates.afterRotate.core.thetaMinRadialOuter;

    geometry.validation = geometryStatus;

    end




