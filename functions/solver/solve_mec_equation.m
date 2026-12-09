function mecSolution = solve_mec_equation(permeanceMatrix, rotorPositionMecInput, options, derived)
%SOLVE_MEC_EQUATION Solve the MEC magnetic scalar-potential equation.
%
%   mecSolution = SOLVE_MEC_EQUATION(permeanceMatrix, rotorPositionMecInput,
%   options, derived) assembles the rotor-position-dependent MEC
%   matrix and solves for stator, air-gap, and rotor magnetic potentials.
%
%   Inputs:
%   - permeanceMatrix: static MEC matrix blocks.
%   - rotorPositionMecInput: one-position MEC inputs including MMF and P_ag_l.
%   - options: numerical-solver options.
%   - derived: deterministic derived quantities.
%
%   Output:
%   - mecSolution: magnetic-potential solution, winding MMF source, and selected air-gap domain.
%
%   Units:
%   - Magnetic potential and winding MMF values are in ampere-turns.
%   - Angles are mechanical angles in radians.
%
%   Notes:
%   - `options.solver.linearSolveMethod` selects the linear solution method:
%     "pinv", "backslash", "lsqminnorm", "sparseBackslash", and "decomposition".
%   - The selected air-gap columns define the local solution-domain cropping
%     around the active air-gap-to-rotor coupling window.

    %% Unpack static and rotor-position-dependent inputs
    P_y       = permeanceMatrix.stator.P_y;
    P_st      = permeanceMatrix.stator.P_st;
    P_s       = permeanceMatrix.stator.P_s;
    P_ag_main = permeanceMatrix.airGap.P_ag_main;
    P_ag_u    = permeanceMatrix.airGap.P_ag_u;
    P_ag_l    = rotorPositionMecInput.P_ag_l;
    P_a       = permeanceMatrix.rotor.P_a;
    P_ab      = permeanceMatrix.rotor.P_ab;
    P_b       = permeanceMatrix.rotor.P_b;
    P_bc      = permeanceMatrix.rotor.P_bc;
    P_c       = permeanceMatrix.rotor.P_c;
    F_w       = rotorPositionMecInput.mmf.F_w;
    F_w_full  = F_w;

    numNodesPerSlot              = derived.mec.numNodesPerSlot;
    rotorAngleMech_rad           = rotorPositionMecInput.rotorAngleMech_rad;
    initialRotorAngleMech_rad    = rotorPositionMecInput.initialRotorAngleMech_rad;

    %% Select the local air-gap calculation domain
    coupledAirGapColumns = find(any(P_ag_l, 1));

    if isempty(coupledAirGapColumns)
        error('solve_mec_equation:NoAirGapRotorCoupling', ...
              'P_ag_l does not contain any active air-gap-to-rotor coupling columns.');
    end

    numPaddingBefore = min(min(coupledAirGapColumns) - 1, 2 * numNodesPerSlot);
    numPaddingAfter  = min(length(F_w) - max(coupledAirGapColumns), 2 * numNodesPerSlot);

    selectedAirGapNodeIndex = [ ...
        coupledAirGapColumns(1:numPaddingBefore) - numPaddingBefore, ...
        coupledAirGapColumns, ...
        coupledAirGapColumns(end - numPaddingAfter + 1:end) + numPaddingAfter ...
        ];

    % Rotor-frame mechanical air-gap angles used for the local calculation domain.
    airGapAngleRotorFrameAllMech_rad = derived.mec.airGapAngleVector_rad - ...
                                       rotorAngleMech_rad - ...
                                       initialRotorAngleMech_rad;
    airGapAngleRotorFrameMech_rad    = airGapAngleRotorFrameAllMech_rad(selectedAirGapNodeIndex);

    %% Crop stator and air-gap matrix blocks
    P_y       = P_y(selectedAirGapNodeIndex, selectedAirGapNodeIndex);
    P_s       = P_s(selectedAirGapNodeIndex, selectedAirGapNodeIndex);
    P_st      = P_st(selectedAirGapNodeIndex, selectedAirGapNodeIndex);
    P_ag_main = P_ag_main(selectedAirGapNodeIndex, selectedAirGapNodeIndex);
    P_ag_u    = P_ag_u(selectedAirGapNodeIndex, selectedAirGapNodeIndex);
    P_ag_l    = P_ag_l(:, selectedAirGapNodeIndex);
    F_w       = F_w(selectedAirGapNodeIndex, :);

    %% Assemble the full MEC matrix
    [numYokeRows, numYokeCols]       = size(P_y);
    [numSlotRows, numSlotCols]       = size(P_s);
    [numGapRows, numGapCols]         = size(P_ag_main);
    [numLayerRaRows, numLayerRaCols] = size(P_a);
    [numLayerRbRows, numLayerRbCols] = size(P_b);
    [numLayerRcRows, numLayerRcCols] = size(P_c);

    Z_yg  = zeros(numYokeRows, numGapCols);
    Z_ya  = zeros(numYokeRows, numLayerRaCols);
    Z_yb  = zeros(numYokeRows, numLayerRbCols);
    Z_yc  = zeros(numYokeRows, numLayerRcCols);
    Z_sa  = zeros(numSlotRows, numLayerRaCols);
    Z_sb  = zeros(numSlotRows, numLayerRbCols);
    Z_sc  = zeros(numSlotRows, numLayerRcCols);
    Z_gy  = zeros(numGapRows, numYokeCols);
    Z_gb  = zeros(numGapRows, numLayerRbCols);
    Z_gc  = zeros(numGapRows, numLayerRcCols);
    Z_ay  = zeros(numLayerRaRows, numYokeCols);
    Z_as  = zeros(numLayerRaRows, numSlotCols);
    Z_ac  = zeros(numLayerRaRows, numLayerRcCols);
    Z_by  = zeros(numLayerRbRows, numYokeCols);
    Z_bs  = zeros(numLayerRbRows, numSlotCols);
    Z_bg  = zeros(numLayerRbRows, numGapCols);
    Z_cy  = zeros(numLayerRcRows, numYokeCols);
    Z_cs  = zeros(numLayerRcRows, numSlotCols);
    Z_cg  = zeros(numLayerRcRows, numGapCols);
    Z_ca  = zeros(numLayerRcRows, numLayerRaCols);

    A = [P_y,   P_st,     Z_yg,                                      Z_ya,                       Z_yb, Z_yc;
         P_st,  P_s,      P_ag_u,                                    Z_sa,                       Z_sb, Z_sc;
         Z_gy,  P_ag_u.', P_ag_main - P_ag_u - diag(sum(P_ag_l, 1)), P_ag_l.',                   Z_gb, Z_gc;
         Z_ay,  Z_as,     P_ag_l,                                    P_a - diag(sum(P_ag_l, 2)), P_ab, Z_ac;
         Z_by,  Z_bs,     Z_bg,                                      P_ab,                       P_b,  P_bc;
         Z_cy,  Z_cs,     Z_cg,                                      Z_ca,                       P_bc, P_c];

    sourceVector = [ ...
        -P_st
         P_st
         zeros(numGapRows, numYokeCols)
         zeros(numLayerRaRows, numYokeCols)
         zeros(numLayerRbRows, numYokeCols)
         zeros(numLayerRcRows, numYokeCols) ...
        ] * F_w;

    %% Solve the linear MEC equation
    solverMethod = string(options.solver.linearSolveMethod);

    if solverMethod == "pinv"
        % Pseudoinverse solve path. This is robust for singular
        % or rank-deficient MEC matrices but is usually slower than direct solves.
        F_all = pinv(A) * sourceVector;

    elseif solverMethod == "backslash"
        % Dense direct solve selected by MATLAB for the current matrix type.
        F_all = A \ sourceVector;

    elseif solverMethod == "lsqminnorm"
        % Minimum-norm least-squares solve for rank-deficient or ill-conditioned systems.
        F_all = lsqminnorm(A, sourceVector);

    elseif solverMethod == "sparseBackslash"
        % Sparse direct solve for checking whether the MEC matrix benefits
        % from sparse storage and sparse factorization.
        F_all = sparse(A) \ sourceVector;

    elseif solverMethod == "decomposition"
        % Dense factorized solve for comparing solver behavior.
        A_decomposition = decomposition(A);
        F_all           = A_decomposition \ sourceVector;

    else
        error('solve_mec_equation:InvalidLinearSolveMethod', ...
              ['options.solver.linearSolveMethod must be "pinv", "backslash", ', ...
               '"lsqminnorm", "sparseBackslash", or "decomposition".']);
    end


    %% Split magnetic potentials by MEC layer
    iYokeEnd    = numYokeRows;
    iSlotEnd    = iYokeEnd + numSlotRows;
    iGapEnd     = iSlotEnd + numGapRows;
    iLayerRaEnd = iGapEnd + numLayerRaRows;
    iLayerRbEnd = iLayerRaEnd + numLayerRbRows;

    mecSolution                       = struct();
    mecSolution.F_y                   = F_all(1:iYokeEnd);
    mecSolution.F_s                   = F_all(iYokeEnd + 1:iSlotEnd);
    mecSolution.F_g                   = F_all(iSlotEnd + 1:iGapEnd);
    mecSolution.F_ra                  = F_all(iGapEnd + 1:iLayerRaEnd);
    mecSolution.F_rb                  = F_all(iLayerRaEnd + 1:iLayerRbEnd);
    mecSolution.F_rc                  = F_all(iLayerRbEnd + 1:end);
    mecSolution.F_w                   = F_w;
    mecSolution.F_w_full              = F_w_full;
    mecSolution.airGapAngleRotorFrameMech_rad         = airGapAngleRotorFrameMech_rad(:);
    mecSolution.selectedAirGapNodeIndex = selectedAirGapNodeIndex(:);
    mecSolution.solverMethod          = solverMethod;
end


