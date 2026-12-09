function subscriptList = parse_map_parameter_path(parameterPath)
%PARSE_MAP_PARAMETER_PATH Convert a map parameter path to MATLAB subscripts.
%
%   subscriptList = PARSE_MAP_PARAMETER_PATH(parameterPath) converts paths
%   such as "params.stator.splitRatio" and
%   "params.rotor.barrierThickness_mm" to the subscript structure used by
%   SUBSREF and SUBSASGN.
%
%   Inputs:
%   - parameterPath: full parameter path string starting with "params.".
%
%   Outputs:
%   - subscriptList: MATLAB subscript structure for subsref/subsasgn.

    %% Normalize path
    pathText = strtrim(string(parameterPath));

    if ~startsWith(pathText, "params.")
        error('parse_map_parameter_path:InvalidPathPrefix', ...
              'Map parameter path must start with "params.".');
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
            fieldName  = indexedToken{1};
            fieldIndex = str2double(indexedToken{2});
        elseif ~isempty(fieldToken)
            fieldName  = fieldToken{1};
            fieldIndex = [];
        else
            error('parse_map_parameter_path:UnsupportedPathSyntax', ...
                  'Unsupported map parameter path token: %s.', pathPart);
        end

        subscriptList(end + 1).type = '.'; %#ok<AGROW>
        subscriptList(end).subs = fieldName;

        if ~isempty(fieldIndex)
            subscriptList(end + 1).type = '()'; %#ok<AGROW>
            subscriptList(end).subs = {fieldIndex};
        end
    end
end
