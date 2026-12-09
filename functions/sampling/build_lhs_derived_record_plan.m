function [derivedRecord, derivedRecordPlan] = build_lhs_derived_record_plan(numSamples, derivedBase, derivedReferenceList, lhsDefinition)
%BUILD_LHS_DERIVED_RECORD_PLAN Create storage for changed derived fields.
%
%   [derivedRecord, derivedRecordPlan] = BUILD_LHS_DERIVED_RECORD_PLAN(
%   numSamples, derivedBase, derivedReferenceList, lhsDefinition) compares a
%   baseline derived structure with one or more sampled derived structures and
%   records numeric scalar/vector fields that changed in any reference sample.
%
%   Inputs:
%   - numSamples: number of valid samples to prepare.
%   - derivedBase: derived parameters for the baseline parameter set.
%   - derivedReferenceList: cell array of reference sampled derived structures.
%     A single structure is also accepted for lightweight direct testing.
%   - lhsDefinition: LHS workflow definition with record settings.
%
%   Outputs:
%   - derivedRecord: preallocated changed-derived-parameter record structure.
%   - derivedRecordPlan: field paths and output names used during updates.

    %% Resolve record settings
    maxVectorLength = lhsDefinition.variableRecord.maxDerivedVectorLength;

    if isstruct(derivedReferenceList)
        derivedReferenceList = {derivedReferenceList};
    end

    %% Flatten baseline and reference derived structures
    baseFieldList = flatten_numeric_struct_fields(derivedBase, "derived", maxVectorLength);
    referenceFieldList = cell(numel(derivedReferenceList), 1);

    for iReference = 1:numel(derivedReferenceList)
        referenceFieldList{iReference} = flatten_numeric_struct_fields(derivedReferenceList{iReference}, ...
                                                                       "derived", maxVectorLength);
    end

    %% Detect changed numeric derived fields
    changedFieldList = struct('path', {}, 'fieldName', {}, 'subscriptList', {}, 'numColumns', {});

    for iBaseField = 1:numel(baseFieldList)
        baseValue = baseFieldList(iBaseField).value;
        hasChanged = false;

        for iReference = 1:numel(referenceFieldList)
            currentReferenceList = referenceFieldList{iReference};
            referenceIndex = find(strcmp(string({currentReferenceList.path}), baseFieldList(iBaseField).path), 1);

            if isempty(referenceIndex)
                continue
            end

            referenceValue = currentReferenceList(referenceIndex).value;

            if numel(baseValue) ~= numel(referenceValue)
                continue
            end

            if ~isequaln(baseValue, referenceValue)
                hasChanged = true;
                break
            end
        end

        if hasChanged
            iChanged = numel(changedFieldList) + 1;
            changedFieldList(iChanged).path = baseFieldList(iBaseField).path;
            changedFieldList(iChanged).fieldName = baseFieldList(iBaseField).fieldName;
            changedFieldList(iChanged).subscriptList = baseFieldList(iBaseField).subscriptList;
            changedFieldList(iChanged).numColumns = baseFieldList(iBaseField).numColumns;
        end
    end

    %% Resolve output field names
    derivedRecord = struct();
    derivedRecordPlan = changedFieldList;
    fieldNames = string({derivedRecordPlan.fieldName});

    for iField = 1:numel(derivedRecordPlan)
        hasDuplicateName = sum(fieldNames == fieldNames(iField)) > 1;

        if hasDuplicateName
            outputFieldName = erase(string(derivedRecordPlan(iField).path), "derived.");
            outputFieldName = matlab.lang.makeValidName(strrep(outputFieldName, ".", "_"));
        else
            outputFieldName = matlab.lang.makeValidName(derivedRecordPlan(iField).fieldName);
        end

        derivedRecordPlan(iField).fieldName = char(outputFieldName);
        derivedRecord.(derivedRecordPlan(iField).fieldName) = zeros(numSamples, derivedRecordPlan(iField).numColumns);
    end
end

