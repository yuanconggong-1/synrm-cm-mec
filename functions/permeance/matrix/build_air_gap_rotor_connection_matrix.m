function airGapRotorConnection = build_air_gap_rotor_connection_matrix(rotorLayerRaAngle_rad, airGapAngleVector_rad, ...
                                                                       rotorAngleMech_rad, initialRotorAngleMech_rad, ...
                                                                       activeAngleRange_rad)
%BUILD_AIR_GAP_ROTOR_CONNECTION_MATRIX Build air-gap-to-rotor connection matrix.
%
%   airGapRotorConnection = BUILD_AIR_GAP_ROTOR_CONNECTION_MATRIX(
%   rotorLayerRaAngle_rad, airGapAngleVector_rad, rotorAngleMech_rad,
%   initialRotorAngleMech_rad, activeAngleRange_rad) builds the
%   nearest-neighbor connection matrix between the air-gap MEC nodes and the
%   rotor layer-r_a nodes at one mechanical rotor position.
%
%   Inputs:
%   - rotorLayerRaAngle_rad: rotor layer-r_a node angles in radians.
%   - airGapAngleVector_rad: air-gap MEC node angles in radians.
%   - rotorAngleMech_rad: request-defined mechanical sweep angle in radians.
%   - initialRotorAngleMech_rad: mechanical rotor offset at t = 0 in radians.
%   - activeAngleRange_rad: active angular range in radians. Air-gap nodes
%     outside this range are left unconnected.
%
%   Output:
%   - airGapRotorConnection: structure with the connection matrix and the
%     rotor-frame mechanical air-gap angles used for the nearest-neighbor search.
%
%   Assumptions:
%   - All angles are mechanical angles.
%   - If an air-gap node is equally close to multiple rotor nodes, the
%     connection weight is split equally between the tied rotor nodes.
    if isempty(rotorLayerRaAngle_rad) || isempty(airGapAngleVector_rad)
        error('build_air_gap_rotor_connection_matrix:EmptyAngleVector', ...
              'rotorLayerRaAngle_rad and airGapAngleVector_rad must not be empty.');
    end

    if numel(rotorAngleMech_rad) ~= 1 || numel(initialRotorAngleMech_rad) ~= 1
        error('build_air_gap_rotor_connection_matrix:InvalidRotorAngle', ...
              'rotorAngleMech_rad and initialRotorAngleMech_rad must be scalar mechanical angles.');
    end

    if numel(activeAngleRange_rad) ~= 2
        error('build_air_gap_rotor_connection_matrix:InvalidActiveAngleRange', ...
              'activeAngleRange_rad must contain exactly two angle limits.');
    end

    %% Rotate air-gap node angles into the rotor reference frame
    rotorLayerRaAngle_rad        = mod(rotorLayerRaAngle_rad(:), 2 * pi);
    airGapAngleVector_rad        = airGapAngleVector_rad(:);
    airGapAngleRotorFrameMech_rad = mod(airGapAngleVector_rad - ...
                                         rotorAngleMech_rad - ...
                                         initialRotorAngleMech_rad, 2 * pi);

    %% Select active air-gap nodes
    thetaMin_rad = mod(activeAngleRange_rad(1), 2 * pi);
    thetaMax_rad = mod(activeAngleRange_rad(2), 2 * pi);

    if thetaMin_rad <= thetaMax_rad
        isActiveAirGapNode = airGapAngleRotorFrameMech_rad >= thetaMin_rad & airGapAngleRotorFrameMech_rad <= thetaMax_rad;
    else
        isActiveAirGapNode = airGapAngleRotorFrameMech_rad >= thetaMin_rad | airGapAngleRotorFrameMech_rad <= thetaMax_rad;
    end

    %% Build nearest-neighbor connection matrix
    numRotorNodes  = numel(rotorLayerRaAngle_rad);
    numAirGapNodes = numel(airGapAngleRotorFrameMech_rad);

    connectionMatrix_0_2pi = zeros(numRotorNodes, numAirGapNodes);

    if any(isActiveAirGapNode)
        activeAirGapAngleRotorFrameMech_rad = airGapAngleRotorFrameMech_rad(isActiveAirGapNode);

        angularDistance_rad = abs(mod(activeAirGapAngleRotorFrameMech_rad - rotorLayerRaAngle_rad.' + pi, 2 * pi) - pi);
        minimumDistance_rad = min(angularDistance_rad, [], 2);
        tieTolerance_rad    = 1e-12;
        isTiedRotorNode     = abs(angularDistance_rad - minimumDistance_rad) < tieTolerance_rad;

        activeColumnIndex = find(isActiveAirGapNode);

        for iColumn = 1:numel(activeColumnIndex)
            tiedRotorNodeIndex = find(isTiedRotorNode(iColumn, :));
            connectionWeight   = 1 / numel(tiedRotorNodeIndex);

            connectionMatrix_0_2pi(tiedRotorNodeIndex, activeColumnIndex(iColumn)) = connectionWeight;
        end
    end

    %% Store output
    airGapRotorConnection                                  = struct();
    airGapRotorConnection.matrix_0_2pi                     = connectionMatrix_0_2pi;
    airGapRotorConnection.airGapAngleRotorFrameMech_rad    = airGapAngleRotorFrameMech_rad;
    airGapRotorConnection.activeAngleRange_rad             = activeAngleRange_rad(:).';
    airGapRotorConnection.isActiveAirGapNode               = isActiveAirGapNode;
end
