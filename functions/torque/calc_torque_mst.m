function torque_Nm = calc_torque_mst(polePairs, stackLength_m, airGapCenterRadius_m, mu0_Hpm, ...
                                     B_r_T, B_t_T, spatialAngleMech_rad)
%CALC_TORQUE_MST Calculate electromagnetic torque using Maxwell stress tensor.
%
%   torque_Nm = CALC_TORQUE_MST(polePairs, stackLength_m,
%   airGapCenterRadius_m, mu0_Hpm, B_r_T, B_t_T, spatialAngleMech_rad)
%   integrates the radial and tangential air-gap flux-density components
%   over one half electrical period in the air-gap domain.
%
%   Inputs:
%   - polePairs: number of machine pole pairs.
%   - stackLength_m: axial stack length in m.
%   - airGapCenterRadius_m: air-gap center radius in m.
%   - mu0_Hpm: vacuum permeability in H/m.
%   - B_r_T: radial flux density in T.
%   - B_t_T: tangential flux density in T.
%   - spatialAngleMech_rad: spatial integration angle in rad.
%
%   Output:
%   - torque_Nm: electromagnetic torque in N*m.
%
%   Assumptions:
%   - B_r_T, B_t_T, and spatialAngleMech_rad describe the same ordered
%     integration path.
%   - The supplied integration range follows the model symmetry used by the
%     conformal-mapping MEC formulation.

    %% Prepare integration vectors
    B_r_T            = B_r_T(:);
    B_t_T            = B_t_T(:);
    spatialAngleMech_rad = spatialAngleMech_rad(:);

    %% Integrate Maxwell stress tensor torque
    torque_Nm = 2 * polePairs * stackLength_m * airGapCenterRadius_m^2 / mu0_Hpm * trapz(spatialAngleMech_rad, B_t_T .* B_r_T);

end
