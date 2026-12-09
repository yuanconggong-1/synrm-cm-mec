function rotorPositionMecInput = update_rotor_position_dependent_mec_inputs(rotorAngleMech_rad, initialRotorAngleMech_rad, ...
                                                                              rotorTime_s, nodeCoordinates, ...
                                                                              individualPermeance, ...
                                                                              relativePermeance, params, options, derived)
%UPDATE_ROTOR_POSITION_DEPENDENT_MEC_INPUTS Update MEC inputs for one rotor position.
%   rotorPositionMecInput = UPDATE_ROTOR_POSITION_DEPENDENT_MEC_INPUTS(
%   rotorAngleMech_rad, initialRotorAngleMech_rad, rotorTime_s,
%   nodeCoordinates, individualPermeance, relativePermeance, params, options,
%   derived) collects all
%   MEC input quantities that depend on the current mechanical rotor position.
%
%   Purpose:
%   - Keep the rotor-position loop in the main calculation function compact.
%   - Separate position-dependent MEC input updates from the linear MEC solver.
%   - Provide one place for winding MMF, stator slotting sampling,
%     air-gap-to-rotor connection, and P_ag_l updates.
%
%   Units:
%   - initialRotorAngleMech_rad is the mechanical rotor offset at t = 0 in radians.
%   - rotorAngleMech_rad is the request-defined mechanical sweep angle in radians.
%   - rotorTime_s is the time corresponding to rotorAngleMech_rad in seconds.
%   - Relative permeance quantities are dimensionless.
%
%   Assumptions:
%   - Stator slotting relative permeance is first calculated over one stator
%     slot pitch and then sampled on the current computation-domain angle grid.
%   - The air-gap-to-rotor connection is based on nearest angular rotor
%     layer-r_a nodes in the current rotor reference frame.

    if numel(rotorAngleMech_rad) ~= 1 || numel(initialRotorAngleMech_rad) ~= 1 || numel(rotorTime_s) ~= 1
        error('update_rotor_position_dependent_mec_inputs:InvalidRotorPosition', ...
              'rotorAngleMech_rad, initialRotorAngleMech_rad, and rotorTime_s must be scalar values.');
    end

    %% Store rotor-position metadata
    rotorPositionMecInput                           = struct();
    rotorPositionMecInput.rotorAngleMech_rad        = rotorAngleMech_rad;
    rotorPositionMecInput.initialRotorAngleMech_rad = initialRotorAngleMech_rad;
    rotorPositionMecInput.rotorTime_s               = rotorTime_s;

    %% Calculate winding MMF on the MEC air-gap node domain
    windingMmf = calc_winding_mmf(derived.mec.airGapAngleVector_rad, rotorTime_s, params, options, derived);
    rotorPositionMecInput.mmf = windingMmf;

    %% Sample stator slotting relative permeance on the computation domain
    computationAngleMech_rad = derived.mec.airGapInterpAngleVector_rad(:) + ...
                               rotorAngleMech_rad + ...
                               initialRotorAngleMech_rad;

    if options.slotting.useStatorSlotting && isfield(relativePermeance, 'stator')
        statorSlottingOnDomain = map_stator_slotting_relative_permeance_to_computation_domain(relativePermeance.stator, ...
                                                                                              computationAngleMech_rad, ...
                                                                                              derived.stator.slotPitch_rad);
    else
        statorSlottingOnDomain             = struct();
        statorSlottingOnDomain.computationAngleMech_rad   = computationAngleMech_rad;
        statorSlottingOnDomain.lambdaA     = ones(size(computationAngleMech_rad));
        statorSlottingOnDomain.lambdaB     = zeros(size(computationAngleMech_rad));
        statorSlottingOnDomain.description = "slotlessDefault";
    end

    rotorPositionMecInput.statorSlotting = statorSlottingOnDomain;

    %% Build air-gap-to-rotor coupling permeance matrix
    rotorLayerRaAngle_rad = nodeCoordinates.rotor.layerRa.angle.all_0_2pi;
    activeAngleRange_rad  = [0, 2 * pi / params.machine.polePairs];

    airGapRotorConnection = build_air_gap_rotor_connection_matrix(rotorLayerRaAngle_rad, derived.mec.airGapAngleVector_rad, ...
                                                                  rotorAngleMech_rad, initialRotorAngleMech_rad, ...
                                                                  activeAngleRange_rad);

    [P_ag_l, connectionMatrix_layerRa] = build_air_gap_rotor_coupling_permeance_matrix(airGapRotorConnection.matrix_0_2pi, ...
                                                                                       individualPermeance.airGap.P_ag_l, ...
                                                                                       params.rotor.barrierLayerNumber);

    airGapRotorConnection.matrix_layerRa = connectionMatrix_layerRa;

    rotorPositionMecInput.airGapRotorConnection = airGapRotorConnection;
    rotorPositionMecInput.P_ag_l                = P_ag_l;

end


