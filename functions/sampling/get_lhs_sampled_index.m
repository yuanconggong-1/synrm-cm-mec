function sampledIndex = get_lhs_sampled_index(subscriptList)
%GET_LHS_SAMPLED_INDEX Return the sampled index from a parsed LHS path.
%
%   sampledIndex = GET_LHS_SAMPLED_INDEX(subscriptList) returns the explicit
%   positive integer index from a parsed LHS parameter path. Scalar paths
%   without an explicit index are recorded as column 1.
%
%   Inputs:
%   - subscriptList: subscript structure returned by PARSE_LHS_PARAMETER_PATH.
%
%   Outputs:
%   - sampledIndex: sampled column index used in the compact parameter record.

    %% Resolve explicit sampled index
    indexSubscript = subscriptList(strcmp({subscriptList.type}, '()'));

    if isempty(indexSubscript)
        sampledIndex = 1;
        return
    end

    if numel(indexSubscript) > 1
        error('get_lhs_sampled_index:MultipleIndices', ...
              'Only one explicit index is supported in an LHS parameter path.');
    end

    sampledIndex = indexSubscript.subs{1};
end
