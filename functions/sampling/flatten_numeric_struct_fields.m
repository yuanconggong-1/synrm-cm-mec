function numericFieldList = flatten_numeric_struct_fields(rootStruct, rootName, maxVectorLength)
%FLATTEN_NUMERIC_STRUCT_FIELDS Flatten scalar/vector numeric fields in a struct.
%
%   numericFieldList = FLATTEN_NUMERIC_STRUCT_FIELDS(rootStruct, rootName,
%   maxVectorLength) recursively scans rootStruct and returns numeric scalar
%   and vector fields with no more than maxVectorLength elements.
%
%   Inputs:
%   - rootStruct: structure to scan.
%   - rootName: displayed root name used in returned paths, for example
%     "derived".
%   - maxVectorLength: maximum numeric vector length to include.
%
%   Outputs:
%   - numericFieldList: structure array with path, fieldName, subscriptList,
%     valueSize, numColumns, and value.

    %% Initialize traversal state
    numericFieldList = struct('path', {}, 'fieldName', {}, 'subscriptList', {}, ...
                              'valueSize', {}, 'numColumns', {}, 'value', {});

    stack = struct('value', {}, 'path', {}, 'subscriptList', {});
    stack(1).value = rootStruct;
    stack(1).path = string(rootName);
    stack(1).subscriptList = struct('type', {}, 'subs', {});

    %% Traverse structure fields
    while ~isempty(stack)
        currentValue = stack(end).value;
        currentPath = stack(end).path;
        currentSubscriptList = stack(end).subscriptList;
        stack(end) = [];

        if isstruct(currentValue) && isscalar(currentValue)
            fieldNames = fieldnames(currentValue);

            for iField = numel(fieldNames):-1:1
                childFieldName = fieldNames{iField};
                childSubscriptList = currentSubscriptList;
                childSubscriptList(end + 1).type = '.'; %#ok<AGROW>
                childSubscriptList(end).subs = childFieldName;

                stack(end + 1).value = currentValue.(childFieldName); %#ok<AGROW>
                stack(end).path = currentPath + "." + string(childFieldName);
                stack(end).subscriptList = childSubscriptList;
            end

        elseif isnumeric(currentValue) && isvector(currentValue) && numel(currentValue) <= maxVectorLength
            pathParts = split(currentPath, ".");
            iEntry = numel(numericFieldList) + 1;
            numericFieldList(iEntry).path = currentPath;
            numericFieldList(iEntry).fieldName = char(pathParts(end));
            numericFieldList(iEntry).subscriptList = currentSubscriptList;
            numericFieldList(iEntry).valueSize = size(currentValue);
            numericFieldList(iEntry).numColumns = numel(currentValue);
            numericFieldList(iEntry).value = currentValue(:).';
        end
    end
end
