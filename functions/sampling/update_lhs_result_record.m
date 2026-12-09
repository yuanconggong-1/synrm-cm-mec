function resultRecord = update_lhs_result_record(resultRecord, iSample, results_i, diagnostics_i, errorInfo, lhsDefinition)
%UPDATE_LHS_RESULT_RECORD Store requested model outputs for one LHS sample.
%
%   resultRecord = UPDATE_LHS_RESULT_RECORD(resultRecord, iSample, results_i,
%   diagnostics_i, errorInfo, lhsDefinition) updates the requested scalar and
%   waveform result fields for one sampled model evaluation.
%
%   Inputs:
%   - resultRecord: preallocated LHS result-record structure.
%   - iSample: row index of the current prepared sample.
%   - results_i: model result structure returned by calc_synrm_cm_mec.
%   - diagnostics_i: model diagnostics returned by calc_synrm_cm_mec.
%   - errorInfo: empty on success, or the caught MException on failure.
%   - lhsDefinition: LHS workflow definition.
%
%   Outputs:
%   - resultRecord: updated result-record structure.

    %% Resolve result-record modes and run state
    modes    = string(lhsDefinition.resultRecord.modes);
    hasError = ~isempty(errorInfo);

    %% Store torque summary
    if ~hasError && any(modes == "averageTorque") && isfield(results_i, 'torque')
        if isfield(results_i.torque, 'average_Nm')
            resultRecord.torque.average_Nm(iSample) = results_i.torque.average_Nm;
        end
    end

    if ~hasError && any(modes == "torqueRipple") && isfield(results_i, 'torque')
        if isfield(results_i.torque, 'ripple_pct')
            resultRecord.torque.ripple_pct(iSample) = results_i.torque.ripple_pct;
        end
    end

    %% Store torque waveform
    if ~hasError && any(modes == "torqueWave") && isfield(results_i, 'torque')
        resultRecord.torque.wave(iSample).rotorPositionIndex = results_i.torque.rotorPositionIndex;
        resultRecord.torque.wave(iSample).rotorAngleMech_deg = results_i.torque.rotorAngleMech_deg;
        resultRecord.torque.wave(iSample).value_Nm           = results_i.torque.value_Nm;
    end

    %% Store flux-density waveforms
    if ~hasError && any(modes == "fluxDensity") && isfield(results_i, 'fluxDensity')
        currentFluxDensity = results_i.fluxDensity;

        resultRecord.fluxDensity(iSample).rotorPositionIndex    = currentFluxDensity.rotorPositionIndex;
        resultRecord.fluxDensity(iSample).rotorAngleMech_deg    = currentFluxDensity.rotorAngleMech_deg;
        resultRecord.fluxDensity(iSample).spatialAngleMech_rad  = currentFluxDensity.spatialAngleMech_rad;

        if isfield(currentFluxDensity, 'final')
            resultRecord.fluxDensity(iSample).B_r              = currentFluxDensity.final.B_r;
            resultRecord.fluxDensity(iSample).B_t              = currentFluxDensity.final.B_t;
            resultRecord.fluxDensity(iSample).finalDescription = currentFluxDensity.final.description;
        end
    end

    %% Store run status
    if any(modes == "runStatus")
        resultRecord.status.isComplete(iSample) = ~hasError;
        resultRecord.status.hasError(iSample)   = hasError;

        if hasError
            resultRecord.status.errorMessage(iSample) = string(errorInfo.message);
        else
            resultRecord.status.errorMessage(iSample) = "";
        end

        if ~hasError && isfield(diagnostics_i, 'warningList')
            resultRecord.status.warningCount(iSample) = numel(diagnostics_i.warningList);
        elseif ~hasError
            resultRecord.status.warningCount(iSample) = 0;
        end
    end
end