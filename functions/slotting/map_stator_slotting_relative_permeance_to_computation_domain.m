function statorSlottingOnDomain = map_stator_slotting_relative_permeance_to_computation_domain(statorSlotting, computationAngleMech_rad, slotPitch_rad)
%MAP_STATOR_SLOTTING_RELATIVE_PERMEANCE_TO_COMPUTATION_DOMAIN Sample stator slotting permeance.
%
%   statorSlottingOnDomain = MAP_STATOR_SLOTTING_RELATIVE_PERMEANCE_TO_COMPUTATION_DOMAIN(
%   statorSlotting, computationAngleMech_rad, slotPitch_rad) maps the one-slot
%   stator slotting-effect relative-permeance profile onto a requested
%   computation-domain angle vector.
%
%   Inputs:
%   - statorSlotting: output from CALC_STATOR_SLOTTING_EFFECT over one stator
%     slot pitch.
%   - computationAngleMech_rad: mechanical computation-domain angle vector where
%     the one-slot stator profile should be sampled.
%   - slotPitch_rad: stator slot pitch in radians.
%
%   Outputs:
%   - statorSlottingOnDomain: sampled lambdaA and lambdaB values on the
%     requested computation-domain angle vector.
%
%   Units:
%   - Angles are mechanical angles in radians.
%   - lambdaA and lambdaB are dimensionless.
%
%   Numerical method:
%   - The computation angle is folded into one stator slot pitch using modulo.
%   - The one-slot profile is sampled with linear interpolation.

    if slotPitch_rad <= 0 || numel(slotPitch_rad) ~= 1
        error('map_stator_slotting_relative_permeance_to_computation_domain:InvalidSlotPitch', ...
              'slotPitch_rad must be a positive scalar value.');
    end

    requiredFields = ["slotAngleMech_rad", "lambdaA", "lambdaB"];
    for iField = 1:numel(requiredFields)
        if ~isfield(statorSlotting, requiredFields(iField))
            error('map_stator_slotting_relative_permeance_to_computation_domain:MissingField', ...
                  'statorSlotting must contain slotAngleMech_rad, lambdaA, and lambdaB.');
        end
    end

    %% Fold mechanical computation angles into one stator slot pitch
    slotAngleOneSlotMech_rad = mod(computationAngleMech_rad(:), slotPitch_rad);

    %% Interpolate one-slot relative-permeance profile
    slotAngleProfileMech_rad = statorSlotting.slotAngleMech_rad(:);
    lambdaAProfile           = statorSlotting.lambdaA(:);
    lambdaBProfile           = statorSlotting.lambdaB(:);

    lambdaA = interp1(slotAngleProfileMech_rad, lambdaAProfile, slotAngleOneSlotMech_rad, 'linear');
    lambdaB = interp1(slotAngleProfileMech_rad, lambdaBProfile, slotAngleOneSlotMech_rad, 'linear');

    %% Assemble output
    statorSlottingOnDomain                         = struct();
    statorSlottingOnDomain.computationAngleMech_rad = computationAngleMech_rad(:); % Mechanical computation-domain angle.
    statorSlottingOnDomain.slotAngleOneSlotMech_rad = slotAngleOneSlotMech_rad;
    statorSlottingOnDomain.lambdaA                  = lambdaA;
    statorSlottingOnDomain.lambdaB                  = lambdaB;
    statorSlottingOnDomain.description              = "statorSlottingSampledOnComputationDomain";
end


