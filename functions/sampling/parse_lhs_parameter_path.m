function subscriptList = parse_lhs_parameter_path(variablePath)
%PARSE_LHS_PARAMETER_PATH Convert an LHS params path to MATLAB subscripts.
%
%   subscriptList = PARSE_LHS_PARAMETER_PATH(variablePath) converts paths
%   such as "params.stator.splitRatio" and
%   "params.rotor.barrierDistance_mm(1)" to the subscript structure used by
%   SUBSREF and SUBSASGN.
%
%   Supported path syntax:
%   - The path must start with "params.".
%   - Field names must be valid MATLAB identifiers.
%   - A field may optionally include one positive integer index, for example
%     barrierDistance_mm(1).

    %% Normalize path
    pathText = strtrim(string(variablePath));

    if ~startsWith(pathText, "params.")
        error('parse_lhs_parameter_path:InvalidPathPrefix', ...
              'LHS variable path must start with "params.".');
    end

    pathText = extractAfter(pathText, strlength("params."));
    pathParts = split(pathText, ".");

    %% Parse field and optional index tokens
    subscriptList = struct('type', {}, 'subs', {});

    for iPart = 1:numel(pathParts)
        pathPart = char(pathParts(iPart));
        indexedToken = regexp(pathPart, '^([A-Za-z]\w*)\((\d+)\)$', 'tokens', 'once');
        fieldToken   = regexp(pathPart, '^([A-Za-z]\w*)$', 'tokens', 'once');

        if ~isempty(indexedToken)
            fieldName = indexedToken{1};
            fieldIndex = str2double(indexedToken{2});
        elseif ~isempty(fieldToken)
            fieldName = fieldToken{1};
            fieldIndex = [];
        else
            error('parse_lhs_parameter_path:UnsupportedPathSyntax', ...
                  'Unsupported LHS variable path token: %s.', pathPart);
        end

        subscriptList(end + 1).type = '.'; %#ok<AGROW>
        subscriptList(end).subs = fieldName;

        if ~isempty(fieldIndex)
            subscriptList(end + 1).type = '()'; %#ok<AGROW>
            subscriptList(end).subs = {fieldIndex};
        end
    end
end