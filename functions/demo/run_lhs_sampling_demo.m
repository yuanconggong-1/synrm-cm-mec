function [lhsDemoResults, lhsDemoDiagnostics] = run_lhs_sampling_demo(paramsBase, optionsBase, requestBase, demoData)
%RUN_LHS_SAMPLING_DEMO Run LHS demo workflow from precomputed data.
%
%   [lhsDemoResults, lhsDemoDiagnostics] = RUN_LHS_SAMPLING_DEMO(
%   paramsBase, optionsBase, requestBase, demoData) applies stored LHS samples,
%   reconstructs sample-specific params and derived quantities, and evaluates
%   each sample using CALC_SYNRM_CM_MEC_DEMO with precomputed intermediate data.
%
%   Inputs:
%   - paramsBase: baseline physical parameter structure from the case config.
%   - optionsBase: baseline model option structure from the case config.
%   - requestBase: baseline calculation request structure from the case config.
%   - demoData: LHS demo data package with samples and precomputed data.
%
%   Outputs:
%   - lhsDemoResults: data produced by the LHS demo workflow.
%   - lhsDemoDiagnostics: metadata describing how the demo workflow ran.

    %% Prepare sampled variables and sample matrix
    totalTimer = tic;

    lhsDefinition  = demoData.definition;
    variableTable  = demoData.samples.variableTable;
    sampleMatrix   = demoData.samples.valid;
    numSamples     = size(sampleMatrix, 1);
    numCasesStored = numel(demoData.case);

    if string(requestBase.calculationTarget) ~= "torque"
        error('run_lhs_sampling_demo:UnsupportedCalculationTarget', ...
              'The current LHS demo supports torque calculation only.');
    end

    if numCasesStored < numSamples
        error('run_lhs_sampling_demo:MissingPrecomputedCases', ...
              'demoData.case must contain one precomputed package for each stored LHS sample.');
    end

    %% Apply samples and record variable updates
    variableRecord = struct();
    [variableRecord.parameter, parameterRecordPlan] = ...
        create_lhs_parameter_record(numSamples, paramsBase, lhsDefinition);

    derivedBase = calc_derived_parameters(paramsBase, optionsBase, requestBase);
    numDerivedDetectionSamples = min(lhsDefinition.variableRecord.numDerivedDetectionSamples, numSamples);
    derivedReferenceList = cell(numDerivedDetectionSamples, 1);

    for iReferenceSample = 1:numDerivedDetectionSamples
        referenceSampleRow = sampleMatrix(iReferenceSample, :);
        paramsReference    = apply_lhs_sample(paramsBase, referenceSampleRow, lhsDefinition);
        derivedReferenceList{iReferenceSample} = calc_derived_parameters(paramsReference, optionsBase, requestBase);
    end

    [variableRecord.derived, derivedRecordPlan] = ...
        build_lhs_derived_record_plan(numSamples, derivedBase, derivedReferenceList, lhsDefinition);

    %% Initialize result and timing records
    resultRecordEnabled = lhsDefinition.resultRecord.enabled;

    if resultRecordEnabled
        resultRecord = initialize_lhs_result_record(numSamples, lhsDefinition);
    else
        resultRecord = struct();
    end

    timingFieldNames = ["geometry_s", "rotorMapping_s", "statorMapping_s", ...
                        "statorSlotting_s", "rotorBarrierOpening_s", ...
                        "individualPermeance_s", "permeanceMatrix_s", ...
                        "rotorPositionCalculation_s", "total_s"];
    perSampleTiming = initialize_lhs_timing_record(numSamples, timingFieldNames);

    numModelRunsCompleted = 0;
    numModelRunErrors     = 0;

    %% Run demo LHS loop
    for iSample = 1:numSamples
        sampleRow = sampleMatrix(iSample, :);

        % Rebuild sample-specific public parameters from the stored LHS row.`r`n        % Offline-generated intermediate data are read from demoData.case(iSample).
        params_i      = apply_lhs_sample(paramsBase, sampleRow, lhsDefinition);
        derived_i     = calc_derived_parameters(params_i, optionsBase, requestBase);
        precomputed_i = demoData.case(iSample).precomputed;

        variableRecord.parameter = update_lhs_parameter_record(variableRecord.parameter, ...
                                                               iSample, params_i, parameterRecordPlan);
        variableRecord.derived = update_lhs_derived_record(variableRecord.derived, ...
                                                           iSample, derived_i, derivedRecordPlan);

        try
            [results_i, diagnostics_i] = calc_synrm_cm_mec_demo(params_i, optionsBase, requestBase, derived_i, precomputed_i);
            numModelRunsCompleted = numModelRunsCompleted + 1;

            if resultRecordEnabled
                resultRecord = update_lhs_result_record(resultRecord, iSample, results_i, diagnostics_i, [], lhsDefinition);
            end

            perSampleTiming = update_lhs_timing_record(perSampleTiming, iSample, diagnostics_i);
        catch errorInfo
            numModelRunErrors = numModelRunErrors + 1;

            if resultRecordEnabled
                resultRecord = update_lhs_result_record(resultRecord, iSample, struct(), struct(), errorInfo, lhsDefinition);
            end
        end
    end

    %% Summarize execution status
    executionStatus = struct();
    executionStatus.runModel            = true;
    executionStatus.resultRecordEnabled = resultRecordEnabled;
    executionStatus.numSamplesAvailable = numSamples;
    executionStatus.numSamplesPrepared  = numSamples;
    executionStatus.numSamplesCompleted = numModelRunsCompleted;
    executionStatus.numSamplesFailed    = numModelRunErrors;
    executionStatus.status              = "demoRunComplete";

    if numModelRunErrors > 0
        executionStatus.status = "demoRunCompleteWithErrors";
    end

    %% Build run-level model configuration summary
    modelConfig = struct();
    modelConfig.slotting.useStatorSlotting                = optionsBase.slotting.useStatorSlotting;
    modelConfig.slotting.useRotorSlotting                 = optionsBase.slotting.useRotorSlotting;
    modelConfig.slotting.rotor.useRelativePermeanceTuning = optionsBase.slotting.rotor.useRelativePermeanceTuning;
    modelConfig.slotting.rotor.lambdaACorrection          = optionsBase.slotting.rotor.lambdaACorrection;
    modelConfig.slotting.rotor.lambdaBCorrection          = optionsBase.slotting.rotor.lambdaBCorrection;

    %% Store outputs
    lhsDemoResults                = struct();
    lhsDemoResults.definition     = lhsDefinition;
    lhsDemoResults.variableTable  = variableTable;
    lhsDemoResults.samples.valid  = sampleMatrix;
    lhsDemoResults.samples.numSamples = numSamples;
    lhsDemoResults.variableRecord = variableRecord;

    if resultRecordEnabled
        lhsDemoResults.resultRecord = resultRecord;
    end

    lhsDemoDiagnostics                           = struct();
    lhsDemoDiagnostics.execution                 = executionStatus;
    lhsDemoDiagnostics.modelConfig               = modelConfig;
    lhsDemoDiagnostics.summary.numVariables      = height(variableTable);
    lhsDemoDiagnostics.summary.numSamples        = numSamples;
    lhsDemoDiagnostics.summary.matlabVersion     = string(version);
    lhsDemoDiagnostics.summary.matlabRelease     = string(version('-release'));
    lhsDemoDiagnostics.timing.totalElapsedTime_s = toc(totalTimer);
    lhsDemoDiagnostics.timing.perSample          = perSampleTiming;
end
