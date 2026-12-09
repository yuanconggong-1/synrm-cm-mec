function precomputed = get_demo_map_precomputed_case(demoData, iRow, iCol, fallbackLinearIndex)
%GET_DEMO_MAP_PRECOMPUTED_CASE Get one precomputed map grid point.
%
%   precomputed = GET_DEMO_MAP_PRECOMPUTED_CASE(demoData, iRow, iCol,
%   fallbackLinearIndex) returns the precomputed package whose caseIndex row
%   and column match the requested map grid point. If explicit row/column
%   indices are absent, fallbackLinearIndex is used for sequential demo data.
%
%   Inputs:
%   - demoData: two-parameter map demo data package.
%   - iRow: requested map grid row index.
%   - iCol: requested map grid column index.
%   - fallbackLinearIndex: sequential index used when explicit grid indices are absent.
%
%   Output:
%   - precomputed: stored intermediate data for one grid point.

    %% Search explicit grid-point index
    for iCase = 1:numel(demoData.case)
        if isfield(demoData.case(iCase), 'caseIndex') && ...
           isfield(demoData.case(iCase).caseIndex, 'row') && ...
           isfield(demoData.case(iCase).caseIndex, 'col')
            if demoData.case(iCase).caseIndex.row == iRow && ...
               demoData.case(iCase).caseIndex.col == iCol
                precomputed = demoData.case(iCase).precomputed;
                return
            end
        end
    end

    %% Fall back to sequential case order
    if fallbackLinearIndex <= numel(demoData.case)
        precomputed = demoData.case(fallbackLinearIndex).precomputed;
        return
    end

    error('get_demo_map_precomputed_case:MissingPrecomputedCase', ...
          'No precomputed demo data found for map grid point (%d, %d).', iRow, iCol);
end

