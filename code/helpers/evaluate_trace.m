function result = evaluate_trace(acc, force, disturbance, cfg, label, kTrace)
%EVALUATE_TRACE Compute time-domain and frequency-domain metrics.

if nargin < 5
    label = 'trace';
end
if nargin < 6 || isempty(kTrace)
    kTrace = zeros(size(acc));
end

acc = acc(:);
force = force(:);
disturbance = disturbance(:);
kTrace = kTrace(:);

time = (0:numel(acc) - 1)' * cfg.simulation.Ts;
cropStart = max(1, round(cfg.evaluation.transientSeconds / cfg.simulation.Ts));

accCropped = acc(cropStart:end);
forceCropped = force(cropStart:end);
disturbanceCropped = disturbance(cropStart:end);
timeCropped = time(cropStart:end) - time(cropStart);
kCropped = kTrace(cropStart:end);

absVelocity = estimate_absolute_velocity(acc, cfg.simulation.Ts, cfg.evaluation.velocityHighpassHz);
velCropped = absVelocity(cropStart:end);

[freq, accAsd] = compute_asd(accCropped, cfg);
[~, velAsd] = compute_asd(velCropped, cfg);
vcCurves = build_vc_curves(freq, cfg);
vcMetrics = compute_vc_metrics(freq, velAsd, cfg);

deltaK = diff(kCropped);
switchMask = abs(deltaK) > 1.0e-9;
switchCount = sum(switchMask);
switchRate = switchCount / max(timeCropped(end), eps);

result = struct();
result.label = label;
result.time = timeCropped;
result.acc = accCropped;
result.absVelocity = velCropped;
result.force = forceCropped;
result.disturbance = disturbanceCropped;
result.kTrace = kCropped;
result.metrics = struct( ...
    'rmsAcc', rms(accCropped), ...
    'rmsVelocity', rms(velCropped), ...
    'rmsForce', rms(forceCropped), ...
    'peakForce', max(abs(forceCropped)), ...
    'tvK', sum(abs(deltaK)), ...
    'switchCount', switchCount, ...
    'switchRate', switchRate);
result.freqHz = freq;
result.accAsd = accAsd;
result.velAsd = velAsd;
result.vcCurves = vcCurves;
result.vcMetrics = vcMetrics;
end
