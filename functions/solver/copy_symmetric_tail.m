function values = copy_symmetric_tail(values, centerIndex, numCopiedValues)
%COPY_SYMMETRIC_TAIL Copy anti-symmetric boundary samples for interpolation.
%
%   values = COPY_SYMMETRIC_TAIL(values, centerIndex, numCopiedValues)
%   replaces the first and last numCopiedValues samples by anti-symmetric
%   samples around centerIndex. The helper is used before air-gap
%   flux-density interpolation so that the one-pole-pair waveform has stable
%   boundary values near the periodic edge.
%
%   Inputs:
%   - values: sampled waveform vector.
%   - centerIndex: symmetry-center index used by the one-pole-pair MEC domain.
%   - numCopiedValues: number of samples copied on each boundary.
%
%   Output:
%   - values: waveform with updated boundary samples.

    %% Validate inputs
    if centerIndex <= numCopiedValues
        error('copy_symmetric_tail:InvalidCenterIndex', ...
              'centerIndex must be greater than numCopiedValues.');
    end

    if numel(values) < centerIndex + numCopiedValues - 1
        error('copy_symmetric_tail:InvalidVectorLength', ...
              'values must contain the requested symmetric source samples.');
    end

    %% Copy anti-symmetric boundary samples
    values(end - numCopiedValues + 1:end) = -values(centerIndex - numCopiedValues + 1:centerIndex);
    values(1:numCopiedValues)             = -values(centerIndex:centerIndex + numCopiedValues - 1);
end
