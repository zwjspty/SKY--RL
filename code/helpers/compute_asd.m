function [freq, asd] = compute_asd(signal, cfg)
%COMPUTE_ASD Compute the amplitude spectral density over the target band.

signal = signal(:);
windowLength = min(cfg.evaluation.psdWindowLength, numel(signal));
windowLength = max(windowLength, 256);
overlap = min(cfg.evaluation.psdOverlap, windowLength - 1);

[psdVals, freq] = pwelch(signal, hamming(windowLength), overlap, windowLength, 1 / cfg.simulation.Ts);
bandMask = freq >= cfg.evaluation.psdBandHz(1) & freq <= cfg.evaluation.psdBandHz(2);
freq = freq(bandMask);
asd = sqrt(psdVals(bandMask));
end
