function demoCase = resolve_demo_case_files(demoCase, projectRoot)
%RESOLVE_DEMO_CASE_FILES Resolve demo-release case files from caseId.
%
%   demoCase = RESOLVE_DEMO_CASE_FILES(demoCase, projectRoot) fills the
%   task, data folder, file names, and full file paths for one released demo
%   case from a compact caseId.
%
%   Inputs:
%   - demoCase.caseId: compact released-case identifier.
%   - demoCase.dataSize: optional data-size selector for LHS and map cases,
%     either "small" or "full". Single-point cases ignore this field.
%   - projectRoot: demo-release project root folder.
%
%   Output:
%   - demoCase: input structure augmented with task, data folder, file names,
%     and full file paths.
%
%   Naming convention:
%   - case_config_<caseId>.mat stores params, options, request, and derived.
%   - demo_data_<caseId>.mat stores precomputed intermediate data.
%   - LHS small-data cases use n20 data with n1000 baseline configuration.
%   - Map small-data cases use the same map configuration and n20 data.

    %% Validate compact case identifier
    if ~isfield(demoCase, 'caseId')
        error('resolve_demo_case_files:MissingCaseId', ...
              'demoCase.caseId must be specified.');
    end

    caseId = string(demoCase.caseId);

    % Replace this placeholder after the GitHub Release is published.
    fullDatasetReleaseUrl = "https://github.com/yuanconggong-1/synrm-cm-mec/releases/tag/v0.1.0-demo";

    if strlength(caseId) == 0
        error('resolve_demo_case_files:EmptyCaseId', ...
              'demoCase.caseId must not be empty.');
    end

    %% Resolve task and demo data folder
    if startsWith(caseId, "flux_")
        task       = "fluxDensity";
        dataFolder = "single_point";
    elseif startsWith(caseId, "torque_")
        task       = "torqueWave";
        dataFolder = "single_point";
    elseif startsWith(caseId, "map_")
        task       = "torqueMap";
        dataFolder = "torque_map";
    elseif startsWith(caseId, "lhs_")
        task       = "lhs";
        dataFolder = "lhs_runs";
    else
        error('resolve_demo_case_files:UnknownCasePrefix', ...
              'caseId must start with flux_, torque_, map_, or lhs_.');
    end

    %% Resolve data-size selector
    if isfield(demoCase, 'dataSize')
        dataSize = string(demoCase.dataSize);
    else
        dataSize = "full";
    end

    if dataSize ~= "small" && dataSize ~= "full"
        error('resolve_demo_case_files:InvalidDataSize', ...
              'demoCase.dataSize must be "small" or "full".');
    end

    %% Build file names
    switch task
        case {"fluxDensity", "torqueWave"}
            % Single-point cases have only one released data size.
            configCaseId      = caseId;
            precomputedCaseId = caseId;

        case "lhs"
            % Compact LHS case IDs omit the sample count. The full data set
            % uses n1000, while the small public data set uses n20_small.
            lhsBaseCaseId = erase(caseId, "_n1000");
            lhsBaseCaseId = erase(lhsBaseCaseId, "_n20_small");
            configCaseId  = lhsBaseCaseId + "_n1000";

            if dataSize == "small"
                precomputedCaseId = lhsBaseCaseId + "_n20_small";
            else
                precomputedCaseId = configCaseId;
            end

        case "torqueMap"
            % Map small-data files keep the same configuration and append an
            % n20_small suffix only to the precomputed data file.
            configCaseId = caseId;

            if dataSize == "small"
                precomputedCaseId = caseId + "_n20_small";
            else
                precomputedCaseId = caseId;
            end
    end

    configFileName      = "case_config_" + configCaseId + ".mat";
    precomputedFileName = "demo_data_" + precomputedCaseId + ".mat";

    %% Attach resolved fields
    demoCase.task                = task;
    demoCase.dataSize            = dataSize;
    demoCase.dataFolder          = dataFolder;
    demoCase.configFileName      = configFileName;
    demoCase.precomputedFileName = precomputedFileName;
    demoCase.configFile = fullfile(projectRoot, 'data', 'demo_precomputed', 'case_config', char(configFileName));

    if dataSize == "full" && (task == "lhs" || task == "torqueMap")
        demoCase.precomputedFile = fullfile(projectRoot, 'data', 'demo_precomputed_full', char(precomputedFileName));
    else
        demoCase.precomputedFile = fullfile(projectRoot, 'data', 'demo_precomputed', char(dataFolder), char(precomputedFileName));
    end

    %% Check full demo dataset availability
    if dataSize == "full" && (task == "lhs" || task == "torqueMap") && ~isfile(demoCase.precomputedFile)
        error('resolve_demo_case_files:FullDatasetNotFound', ...
              ['The selected full demo dataset is not included in the Git repository. ', ...
               'Please download the full dataset from the GitHub Release assets: ', ...
               char(fullDatasetReleaseUrl), newline, ...
               'Then place the extracted files under: %s'], ...
              fullfile(projectRoot, 'data', 'demo_precomputed_full'));
    end
end


