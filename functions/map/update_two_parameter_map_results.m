function mapResults = update_two_parameter_map_results(mapResults, iRow, iCol, results_i, diagnostics_i, errorInfo)
%UPDATE_TWO_PARAMETER_MAP_RESULTS Store one grid-point result.
%
%   mapResults = UPDATE_TWO_PARAMETER_MAP_RESULTS(mapResults, iRow, iCol,
%   results_i, diagnostics_i, errorInfo) updates the result
%   arrays for one two-parameter map grid point.
%
%   Inputs:
%   - mapResults: two-parameter map result structure.
%   - iRow: grid row index.
%   - iCol: grid column index.
%   - results_i: result structure from calc_synrm_cm_mec.
%   - diagnostics_i: diagnostics structure from calc_synrm_cm_mec.
%   - errorInfo: empty on success, or MException on failure.
%
%   Outputs:
%   - mapResults: updated map result structure.

    %% Resolve run state
    hasError = ~isempty(errorInfo);

    %% Store run status
    if isfield(mapResults, 'status')
        mapResults.status.isComplete(iRow, iCol) = ~hasError;
        mapResults.status.hasError(iRow, iCol)   = hasError;

        if hasError
            mapResults.status.errorMessage(iRow, iCol) = string(errorInfo.message);
        else
            mapResults.status.errorMessage(iRow, iCol) = "";
        end

        if ~hasError && isfield(diagnostics_i, 'warningList')
            mapResults.status.warningCount(iRow, iCol) = numel(diagnostics_i.warningList);
        elseif ~hasError
            mapResults.status.warningCount(iRow, iCol) = 0;
        end
    end


    if hasError
        return
    end

    %% Store torque records
    if isfield(results_i, 'torque') && isfield(mapResults, 'torque')
        if isfield(mapResults.torque, 'average_Nm') && isfield(results_i.torque, 'average_Nm')
            mapResults.torque.average_Nm(iRow, iCol) = results_i.torque.average_Nm;
        end

        if isfield(mapResults.torque, 'ripple_pct') && isfield(results_i.torque, 'ripple_pct')
            mapResults.torque.ripple_pct(iRow, iCol) = results_i.torque.ripple_pct;
        end

        if isfield(mapResults.torque, 'wave')
            if isfield(results_i.torque, 'method')
                mapResults.torque.wave(iRow, iCol).method = results_i.torque.method;
            end

            if isfield(results_i.torque, 'rotorPositionIndex')
                mapResults.torque.wave(iRow, iCol).rotorPositionIndex = results_i.torque.rotorPositionIndex;
            end

            if isfield(results_i.torque, 'rotorAngleMech_deg')
                mapResults.torque.wave(iRow, iCol).rotorAngleMech_deg = results_i.torque.rotorAngleMech_deg;
            end

            if isfield(results_i.torque, 'value_Nm')
                mapResults.torque.wave(iRow, iCol).value_Nm = results_i.torque.value_Nm;
            end
        end
    end

    %% Store flux-density records
    if isfield(results_i, 'fluxDensity') && isfield(mapResults, 'fluxDensity')
        currentFluxDensity = results_i.fluxDensity;

        mapResults.fluxDensity(iRow, iCol).rotorPositionIndex    = currentFluxDensity.rotorPositionIndex;
        mapResults.fluxDensity(iRow, iCol).rotorAngleMech_deg    = currentFluxDensity.rotorAngleMech_deg;
        mapResults.fluxDensity(iRow, iCol).spatialAngleMech_rad  = currentFluxDensity.spatialAngleMech_rad;

        if isfield(currentFluxDensity, 'final')
            mapResults.fluxDensity(iRow, iCol).B_r              = currentFluxDensity.final.B_r;
            mapResults.fluxDensity(iRow, iCol).B_t              = currentFluxDensity.final.B_t;
            mapResults.fluxDensity(iRow, iCol).finalDescription = currentFluxDensity.final.description;
        end
    end
end

