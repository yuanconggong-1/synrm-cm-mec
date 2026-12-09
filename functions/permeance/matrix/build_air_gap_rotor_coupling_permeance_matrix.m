function [P_ag_l, connectionMatrix_layerRa] = build_air_gap_rotor_coupling_permeance_matrix(connectionMatrix_0_2pi, P_ag_lIndividual, numLayers)
%BUILD_AIR_GAP_ROTOR_COUPLING_PERMEANCE_MATRIX Assemble lower air-gap coupling.
%
%   [P_ag_l, connectionMatrix_layerRa] =
%   BUILD_AIR_GAP_ROTOR_COUPLING_PERMEANCE_MATRIX(connectionMatrix_0_2pi,
%   P_ag_lIndividual, numLayers) transforms the air-gap-to-rotor connection
%   matrix from angular order into the rotor layer-r_a MEC node order and
%   assembles the lower air-gap coupling permeance matrix.
%
%   Inputs:
%   - connectionMatrix_0_2pi: air-gap-to-rotor connection matrix in sorted
%     angular order from 0 to 2*pi.
%   - P_ag_lIndividual: individual lower air-gap radial permeance.
%   - numLayers: number of rotor flux-barrier layers.
%
%   Outputs:
%   - P_ag_l: lower air-gap-to-rotor coupling permeance matrix.
%   - connectionMatrix_layerRa: connection matrix in rotor layer-r_a MEC node
%     order.
%
%   Assumptions:
%   - The rotor layer-r_a node order follows the validated reference MEC
%     topology.
%   - P_ag_lIndividual is either a scalar permeance or an array compatible with
%     connectionMatrix_layerRa for element-wise multiplication.

    if ~ismatrix(connectionMatrix_0_2pi) || isempty(connectionMatrix_0_2pi)
        error('build_air_gap_rotor_coupling_permeance_matrix:InvalidConnectionMatrix', ...
              'connectionMatrix_0_2pi must be a nonempty numeric matrix.');
    end

    if numel(numLayers) ~= 1 || numLayers < 1 || fix(numLayers) ~= numLayers
        error('build_air_gap_rotor_coupling_permeance_matrix:InvalidNumLayers', ...
              'numLayers must be a positive integer scalar.');
    end

    expectedRotorNodeCount = 4 * (numLayers + 1);

    if size(connectionMatrix_0_2pi, 1) ~= expectedRotorNodeCount
        error('build_air_gap_rotor_coupling_permeance_matrix:InvalidRotorNodeCount', ...
              'The row count of connectionMatrix_0_2pi must be 4 * (numLayers + 1).');
    end

    %% Transform connection matrix to rotor layer-r_a MEC node order
    % MEC ordering: positive-side r_a nodes first, followed by the`r`n    % negative-side r_a nodes. The signed order labels define the air-gap to`r`n    % rotor coupling convention.
    rotorLayerRaOrder = [-(numLayers + 1):-1, 1:2 * (numLayers + 1), -2 * (numLayers + 1):-(numLayers + 2)].';

    connectionMatrixWithOrder = [rotorLayerRaOrder, connectionMatrix_0_2pi];

    connectionMatrixPositive = sortrows(connectionMatrixWithOrder, 1);
    connectionMatrixPositive = connectionMatrixPositive(2 * (numLayers + 1) + 1:end, 2:end);

    connectionMatrixNegative = sortrows(connectionMatrixWithOrder, -1);
    connectionMatrixNegative = connectionMatrixNegative(2 * (numLayers + 1) + 1:end, 2:end);

    connectionMatrix_layerRa = [connectionMatrixPositive
                                connectionMatrixNegative];

    %% Assemble lower air-gap coupling permeance matrix
    if ~isscalar(P_ag_lIndividual) && ~isequal(size(P_ag_lIndividual), size(connectionMatrix_layerRa))
        error('build_air_gap_rotor_coupling_permeance_matrix:InvalidIndividualPermeanceSize', ...
              'P_ag_lIndividual must be scalar or have the same size as connectionMatrix_layerRa.');
    end

    P_ag_l = connectionMatrix_layerRa .* P_ag_lIndividual;
end
