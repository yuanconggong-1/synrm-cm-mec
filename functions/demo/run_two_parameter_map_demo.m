function [mapDemoResults, mapDemoDiagnostics] = run_two_parameter_map_demo(paramsBase, optionsBase, requestBase, demoData)
%RUN_TWO_PARAMETER_MAP_DEMO Run two-parameter map demo workflow.
%
%   [mapDemoResults, mapDemoDiagnostics] = RUN_TWO_PARAMETER_MAP_DEMO(
%   paramsBase, optionsBase, requestBase, demoData) rebuilds the public
%   grid-point parameters from the stored map definition and evaluates each
%   grid point using CALC_SYNRM_CM_MEC_DEMO with precomputed intermediate data.
%
%   Inputs:
%   - paramsBase: baseline physical parameter structure from the case config.
%   - optionsBase: baseline model option structure from the case config.
%   - requestBase: baseline calculation request structure from the case config.
%   - demoData: two-parameter map demo data package.
%
%   Outputs:
%   - mapDemoResults: grid data and requested map demo results.
%   - mapDemoDiagnostics: execution metadata for the map demo workflow.

    %% Build grid
    totalTimer = tic;

    mapDefinition = demoData.definition;
    mapGrid       = build_two_parameter_grid(mapDefinition);

    if string(requestBase.calculationTarget) ~= "torque"
        error('run_two_parameter_map_demo:UnsupportedCalculationTarget', ...
              'The current torque-map demo supports torque calculation only.');
    end

    %% Initialize result containers
    mapDemoResults = initialize_two_parameter_map_results(mapDefinition, mapGrid);

    runModel        = mapDefinition.execution.runModel;
    continueOnError = mapDefinition.execution.continueOnError;
    maxGridPoints   = mapDefinition.execution.maxGridPoints;

    numCompletedPoints = 0;
    numFailedPoints    = 0;
    numVisitedPoints   = 0;
    warningList        = strings(0, 1);
    resultSize         = [mapGrid.numRows, mapGrid.numCols];

    % Small map demo packages may contain only selected grid points. When
    % explicit row/column indices are available, visit only those points and
    % keep the original full-grid result shape.
    hasExplicitCaseIndex = isfield(demoData.case, 'caseIndex');

    if hasExplicitCaseIndex
        numDemoCases = numel(demoData.case);
        visitRows    = zeros(numDemoCases, 1);
        visitCols    = zeros(numDemoCases, 1);

        for iCase = 1:numDemoCases
            visitRows(iCase) = demoData.case(iCase).caseIndex.row;
            visitCols(iCase) = demoData.case(iCase).caseIndex.col;
        end
    else
        [visitRowsGrid, visitColsGrid] = ndgrid(1:mapGrid.numRows, 1:mapGrid.numCols);
        visitRows = visitRowsGrid(:);
        visitCols = visitColsGrid(:);
    end

    numGridPointsToVisit = numel(visitRows);

    pointStatus = struct();
    pointStatus.isComputed   = false(resultSize);
    pointStatus.hasError     = false(resultSize);
    pointStatus.errorMessage = strings(resultSize);

    timingFieldNames = ["geometry_s", "rotorMapping_s", "statorMapping_s", ...
                        "statorSlotting_s", "rotorBarrierOpening_s", ...
                        "individualPermeance_s", "permeanceMatrix_s", ...
                        "rotorPositionCalculation_s", "total_s"];
    perGridPointTiming = initialize_two_parameter_map_timing_record(resultSize, timingFieldNames);

    %% Run map loop
    for iVisit = 1:numGridPointsToVisit
        if ~isempty(maxGridPoints) && numVisitedPoints >= maxGridPoints
            continue
        end

        iRow = visitRows(iVisit);
        iCol = visitCols(iVisit);
        numVisitedPoints = numVisitedPoints + 1;

        % Build the public parameter set for the current grid point. Stored`r`n        % intermediate data are read from the matching demoData.case entry.
        params_i = paramsBase;
        params_i = apply_map_variable(params_i, mapDefinition.variables(1), mapGrid.variable1Value(iRow, iCol));
        params_i = apply_map_variable(params_i, mapDefinition.variables(2), mapGrid.variable2Value(iRow, iCol));

        if ~runModel
            pointStatus.isComputed(iRow, iCol) = true;
            continue
        end

        modelTimer = tic;

        try
            derived_i     = calc_derived_parameters(params_i, optionsBase, requestBase);
            precomputed_i = get_demo_map_precomputed_case(demoData, iRow, iCol, iVisit);

            [results_i, diagnostics_i] = calc_synrm_cm_mec_demo(params_i, optionsBase, requestBase, derived_i, precomputed_i);
            modelElapsedTime_s = toc(modelTimer);

            mapDemoResults = update_two_parameter_map_results(mapDemoResults, iRow, iCol, results_i, diagnostics_i, []);
            perGridPointTiming = update_two_parameter_map_timing_record(perGridPointTiming, iRow, iCol, ...
                                                                         diagnostics_i, modelElapsedTime_s);
            pointStatus.isComputed(iRow, iCol) = true;
            numCompletedPoints = numCompletedPoints + 1;

            if isfield(diagnostics_i, 'warningList') && ~isempty(diagnostics_i.warningList)
                warningList = [warningList; string(diagnostics_i.warningList(:))];
            end
        catch errorInfo
            modelElapsedTime_s = toc(modelTimer);
            pointStatus.hasError(iRow, iCol) = true;
            pointStatus.errorMessage(iRow, iCol) = string(errorInfo.message);
            numFailedPoints = numFailedPoints + 1;

            mapDemoResults = update_two_parameter_map_results(mapDemoResults, iRow, iCol, struct(), struct(), errorInfo);
            perGridPointTiming = update_two_parameter_map_timing_record(perGridPointTiming, iRow, iCol, ...
                                                                         struct(), modelElapsedTime_s);

            if ~continueOnError
                rethrow(errorInfo)
            end
        end
    end

    %% Build diagnostics
    mapDemoDiagnostics = struct();
    mapDemoDiagnostics.execution.runModel           = runModel;
    mapDemoDiagnostics.execution.numGridPoints        = mapGrid.numRows * mapGrid.numCols;
    mapDemoDiagnostics.execution.numGridPointsToVisit = numGridPointsToVisit;
    mapDemoDiagnostics.execution.numVisitedPoints   = numVisitedPoints;
    mapDemoDiagnostics.execution.numCompletedPoints = numCompletedPoints;
    mapDemoDiagnostics.execution.numFailedPoints    = numFailedPoints;
    mapDemoDiagnostics.execution.status             = "demoMapPrepared";

    if runModel && numFailedPoints == 0
        mapDemoDiagnostics.execution.status = "demoRunComplete";
    elseif runModel
        mapDemoDiagnostics.execution.status = "demoRunCompleteWithErrors";
    end

    mapDemoDiagnostics.pointStatus               = pointStatus;
    mapDemoDiagnostics.warningList               = warningList;
    mapDemoDiagnostics.summary.matlabVersion     = string(version);
    mapDemoDiagnostics.summary.matlabRelease     = string(version('-release'));
    mapDemoDiagnostics.timing.totalElapsedTime_s = toc(totalTimer);
    mapDemoDiagnostics.timing.perGridPoint       = perGridPointTiming;
end


