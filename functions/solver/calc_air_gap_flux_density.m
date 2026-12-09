function fluxDensity = calc_air_gap_flux_density(mecSolution, rotorPositionMecInput, relativePermeance, ...
                                                  params, options, derived)
%CALC_AIR_GAP_FLUX_DENSITY Calculate air-gap flux-density components.
%
%   fluxDensity = CALC_AIR_GAP_FLUX_DENSITY(mecSolution,
%   rotorPositionMecInput, relativePermeance, params, options, derived)
%   postprocesses MEC magnetic potentials into radial and tangential air-gap
%   flux density and applies optional stator slotting and rotor barrier-opening
%   relative-permeance corrections.
%
%   Inputs:
%   - mecSolution: magnetic-potential solution from SOLVE_MEC_EQUATION.
%   - rotorPositionMecInput: one-position slotting and coupling inputs.
%   - relativePermeance: stator and rotor relative permeance profiles.
%   - params: physical machine parameters.
%   - options: slotting and solver options.
%   - derived: deterministic derived quantities.
%
%   Output:
%   - fluxDensity: base, intermediate, and final air-gap flux-density fields.
%
%   Units:
%   - Flux density is in tesla.
%   - Spatial angles are mechanical angles in radians.

    %% Select the one-pole-pair flux-density domain
    slotPitch_rad   = 2 * pi / params.machine.slotNumber;
    polePairs       = params.machine.polePairs;
    numNodesPerSlot = derived.mec.numNodesPerSlot;

    domainMargin_rad = slotPitch_rad / numNodesPerSlot / 2;
    inFluxDomain     = mecSolution.airGapAngleRotorFrameMech_rad > -domainMargin_rad & ...
                       mecSolution.airGapAngleRotorFrameMech_rad < 2 * pi / polePairs + domainMargin_rad;

    F_s = mecSolution.F_s(inFluxDomain);
    F_g = mecSolution.F_g(inFluxDomain);

    %% Calculate slotless air-gap flux density
    mu0_Hpm               = params.material.mu0_Hpm;
    airGap_mm             = params.stator.airGap_mm;
    airGapCenterRadius_mm = derived.airGap.centerRadius_mm;
    numAirGapNodes        = derived.mec.numAirGapNodes;

    B_r = (F_s - F_g) * mu0_Hpm / (airGap_mm / 2 / 1000);
    B_t = (circshift(F_g, -1) - F_g) * mu0_Hpm ...
          / (2 * pi / numAirGapNodes * airGapCenterRadius_mm / 1000);

    symmetryStartIndex = (length(B_r) - 1) / 2 + 1;
    B_r                = copy_symmetric_tail(B_r, symmetryStartIndex, numNodesPerSlot);
    B_t                = copy_symmetric_tail(B_t, symmetryStartIndex, numNodesPerSlot);

    % Mechanical spatial angle for the one-pole-pair interpolation domain.
    spatialAngleMech_rad = derived.mec.airGapInterpAngleVector_rad(:);
    B_rInterp        = interp1(derived.mec.airGapOnePolePairAngleVector_rad(:), B_r(:), spatialAngleMech_rad);
    B_tInterp        = interp1(derived.mec.airGapOnePolePairAngleVector_rad(:), B_t(:), spatialAngleMech_rad);

    %% Apply stator slotting-effect correction
    if options.slotting.useStatorSlotting
        statorLambdaA = rotorPositionMecInput.statorSlotting.lambdaA(:);
        statorLambdaB = rotorPositionMecInput.statorSlotting.lambdaB(:);
    else
        statorLambdaA = ones(size(spatialAngleMech_rad));
        statorLambdaB = zeros(size(spatialAngleMech_rad));
    end

    B_sr = B_rInterp .* statorLambdaA + B_tInterp .* statorLambdaB;
    B_st = B_tInterp .* statorLambdaA - B_rInterp .* statorLambdaB;

    %% Apply rotor barrier-opening correction
    if options.slotting.useRotorSlotting
        rotorLambdaA = relativePermeance.rotor.expanded.lambdaA(:);
        rotorLambdaB = relativePermeance.rotor.expanded.lambdaB(:);
    else
        rotorLambdaA = ones(size(spatialAngleMech_rad));
        rotorLambdaB = zeros(size(spatialAngleMech_rad));
    end

    B_rr  = B_rInterp .* rotorLambdaA + B_tInterp .* rotorLambdaB;
    B_rt  = B_tInterp .* rotorLambdaA - B_rInterp .* rotorLambdaB;
    B_rsr = B_sr .* rotorLambdaA + B_st .* rotorLambdaB;
    B_rst = B_st .* rotorLambdaA - B_sr .* rotorLambdaB;

    %% Select the final flux-density result
    if options.slotting.useStatorSlotting && options.slotting.useRotorSlotting
        finalB_r         = B_rsr;
        finalB_t         = B_rst;
        finalDescription = "statorSlottingAndRotorBarrierOpening";
    elseif options.slotting.useStatorSlotting
        finalB_r         = B_sr;
        finalB_t         = B_st;
        finalDescription = "statorSlottingOnly";
    elseif options.slotting.useRotorSlotting
        finalB_r         = B_rr;
        finalB_t         = B_rt;
        finalDescription = "rotorBarrierOpeningOnly";
    else
        finalB_r         = B_rInterp;
        finalB_t         = B_tInterp;
        finalDescription = "slotless";
    end

    %% Assemble output structure
    fluxDensity                         = struct();
    % Mechanical spatial angle after interpolation.
    fluxDensity.spatialAngleMech_rad        = spatialAngleMech_rad;
    % Mechanical spatial angle before interpolation.
    fluxDensity.slotlessSpatialAngleMech_rad = derived.mec.airGapOnePolePairAngleVector_rad(:);
    fluxDensity.B_r                     = B_r(:);
    fluxDensity.B_t                     = B_t(:);
    fluxDensity.B_rInterp               = B_rInterp(:);
    fluxDensity.B_tInterp               = B_tInterp(:);
    fluxDensity.B_sr                    = B_sr(:);
    fluxDensity.B_st                    = B_st(:);
    fluxDensity.B_rr                    = B_rr(:);
    fluxDensity.B_rt                    = B_rt(:);
    fluxDensity.B_rsr                   = B_rsr(:);
    fluxDensity.B_rst                   = B_rst(:);
    fluxDensity.final.B_r               = finalB_r(:);
    fluxDensity.final.B_t               = finalB_t(:);
    fluxDensity.final.description       = finalDescription;
end
