function vcMetrics = compute_vc_metrics(freq, velAsd, cfg)
%COMPUTE_VC_METRICS Compute one-third octave VC metrics from velocity ASD.

freq = freq(:);
velAsd = velAsd(:);

centerFreqHz = [ ...
    1.0; 1.25; 1.6; 2.0; 2.5; 3.15; 4.0; 5.0; 6.3; 8.0; ...
    10.0; 12.5; 16.0; 20.0; 25.0; 31.5; 40.0; 50.0; 63.0; 80.0];

bandRmsVel = nan(size(centerFreqHz));
for idx = 1:numel(centerFreqHz)
    fc = centerFreqHz(idx);
    bandMask = freq >= 0.89 * fc & freq <= 1.12 * fc;
    if nnz(bandMask) >= 2
        bandRmsVel(idx) = sqrt(trapz(freq(bandMask), velAsd(bandMask).^2));
    elseif nnz(bandMask) == 1
        df = max(median(diff(freq)), eps);
        bandRmsVel(idx) = sqrt(velAsd(bandMask).^2 * df);
    end
end

vcNames = fieldnames(cfg.vcLevels);
vcThresholds = zeros(numel(vcNames), 1);
for idx = 1:numel(vcNames)
    vcThresholds(idx) = cfg.vcLevels.(vcNames{idx});
end

[vcThresholds, sortIdx] = sort(vcThresholds, 'descend');
vcNames = vcNames(sortIdx);

maxBandRmsVel = max(bandRmsVel, [], 'omitnan');
if isempty(maxBandRmsVel) || ~isfinite(maxBandRmsVel)
    maxBandRmsVel = NaN;
end

vcGrade = 'Unrated';
for idx = 1:numel(vcNames)
    if maxBandRmsVel <= vcThresholds(idx)
        vcGrade = strrep(vcNames{idx}, '_', '-');
    end
end
if strcmp(vcGrade, 'Unrated')
    vcGrade = 'Above VC-A';
end

[peakBandRmsVel, peakIdx] = max(bandRmsVel, [], 'omitnan');
if isempty(peakBandRmsVel) || ~isfinite(peakBandRmsVel)
    peakBandRmsVel = NaN;
    peakIdx = 1;
end

vcMetrics = struct();
vcMetrics.centerFreqHz = centerFreqHz;
vcMetrics.bandRmsVelocity = bandRmsVel;
vcMetrics.maxBandRmsVelocity = maxBandRmsVel;
vcMetrics.peakBandRmsVelocity = peakBandRmsVel;
vcMetrics.peakBandCenterHz = centerFreqHz(peakIdx);
vcMetrics.grade = vcGrade;
vcMetrics.thresholds = cell2struct(num2cell(vcThresholds), vcNames);
end
