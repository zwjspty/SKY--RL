function fig = plot_paper_family(results, cfg)
%PLOT_PAPER_FAMILY Plot passive and all fixed-K paper reproduction traces.

series = [{results.passive}; results.paperFamily(:)];
labels = cell(numel(series), 1);
for idx = 1:numel(series)
    labels{idx} = series{idx}.label;
end

colors = [
    0.85 0.20 0.20
    0.20 0.45 0.85
    0.10 0.62 0.35
    0.93 0.55 0.12
    0.55 0.30 0.72
    0.05 0.05 0.05];
if size(colors, 1) < numel(series)
    colors = lines(numel(series));
    colors(1, :) = [0.85 0.20 0.20];
end

kValues = zeros(numel(results.paperFamily), 1);
rmsAcc = zeros(numel(results.paperFamily), 1);
rmsVel = zeros(numel(results.paperFamily), 1);
bandVel = zeros(numel(results.paperFamily), 1);
for idx = 1:numel(results.paperFamily)
    trace = results.paperFamily{idx};
    kValues(idx) = trace.fixedParams(1);
    rmsAcc(idx) = trace.metrics.rmsAcc;
    rmsVel(idx) = trace.metrics.rmsVelocity;
    bandVel(idx) = trace.vcMetrics.maxBandRmsVelocity;
end

fig = figure('Name', 'Paper Fixed-K Family Reproduction', ...
    'Color', 'w', 'Position', [60 60 1480 920]);

subplot(2, 3, 1);
hold on;
for idx = 1:numel(series)
    [plotTime, plotAcc] = decimate_for_plot(series{idx}.time, series{idx}.acc);
    plot(plotTime, plotAcc, ...
        'Color', colors(idx, :), 'LineWidth', 1.05, 'DisplayName', labels{idx});
end
grid on;
xlabel('Time (s)');
ylabel('Acceleration (m/s^2)');
title('Absolute Acceleration');
legend('Location', 'best', 'Interpreter', 'none');
hold off;

subplot(2, 3, 2);
hold on;
for idx = 1:numel(series)
    [plotTime, plotVelocity] = decimate_for_plot(series{idx}.time, series{idx}.absVelocity);
    plot(plotTime, plotVelocity, ...
        'Color', colors(idx, :), 'LineWidth', 1.05, 'DisplayName', labels{idx});
end
grid on;
xlabel('Time (s)');
ylabel('Velocity (m/s)');
title('Absolute Velocity');
legend('Location', 'best', 'Interpreter', 'none');
hold off;

subplot(2, 3, 3);
hold on;
for idx = 1:numel(series)
    loglog(series{idx}.freqHz, series{idx}.accAsd, ...
        'Color', colors(idx, :), 'LineWidth', 1.20, 'DisplayName', labels{idx});
end
plot_vc_curves(results.passive.freqHz, results.passive.vcCurves);
grid on;
xlabel('Frequency (Hz)');
ylabel('Acceleration ASD (m/s^2/\surdHz)');
title('1-80 Hz ASD + VC Reference');
legend('Location', 'best', 'Interpreter', 'none');
hold off;

subplot(2, 3, 4);
hold on;
centerFreq = results.passive.vcMetrics.centerFreqHz;
for idx = 1:numel(series)
    bandVelocityUm = 1e6 * series{idx}.vcMetrics.bandRmsVelocity;
    validBand = isfinite(centerFreq) & isfinite(bandVelocityUm) & bandVelocityUm > 0;
    loglog(centerFreq(validBand), bandVelocityUm(validBand), ...
        '-o', 'Color', colors(idx, :), 'LineWidth', 1.10, ...
        'MarkerSize', 3.8, 'DisplayName', labels{idx});
end
vcNames = fieldnames(cfg.vcLevels);
for idx = 1:numel(vcNames)
    yline(1e6 * cfg.vcLevels.(vcNames{idx}), '--', strrep(vcNames{idx}, '_', '-'), ...
        'HandleVisibility', 'off', 'LineWidth', 0.7);
end
set(gca, ...
    'XScale', 'log', ...
    'YScale', 'log', ...
    'XLim', [1, 100], ...
    'YLim', [1e-2, 1e2], ...
    'XTick', [1, 10, 100], ...
    'YTick', [1e-2, 1e-1, 1, 10, 100]);
grid on;
xlabel('Frequency [Hz]');
ylabel('RMS Velocity [\mum/s]');
title('1/3 Octave VC Evaluation');
legend('Location', 'best', 'Interpreter', 'none');
hold off;

subplot(2, 3, 5);
yyaxis left;
plot(kValues, rmsAcc, '-o', 'LineWidth', 1.5, 'MarkerSize', 5, ...
    'Color', [0.10 0.35 0.80], 'DisplayName', 'RMS acceleration');
ylabel('RMS Acceleration (m/s^2)');
yyaxis right;
plot(kValues, bandVel, '-s', 'LineWidth', 1.5, 'MarkerSize', 5, ...
    'Color', [0.20 0.60 0.25], 'DisplayName', 'Max 1/3 octave velocity');
ylabel('Max Band RMS Velocity (m/s)');
grid on;
xlabel('Skyhook Gain K');
title('K Trend');
legend('Location', 'best');

subplot(2, 3, 6);
axis off;
text(0.0, 1.0, 'Paper Reproduction Summary', ...
    'FontWeight', 'bold', 'FontSize', 11, 'VerticalAlignment', 'top');
text(0.0, 0.91, sprintf('Variant: %s', results.variant), ...
    'Interpreter', 'none', 'FontSize', 9, 'VerticalAlignment', 'top');
for idx = 1:numel(series)
    metrics = series{idx}.metrics;
    vc = series{idx}.vcMetrics;
    summaryLine = sprintf('%s | VC %s | band %.2e | acc %.2e | vel %.2e', ...
        labels{idx}, vc.grade, vc.maxBandRmsVelocity, ...
        metrics.rmsAcc, metrics.rmsVelocity);
    text(0.0, 0.82 - 0.105 * (idx - 1), summaryLine, ...
        'Interpreter', 'none', 'FontSize', 8.7, 'VerticalAlignment', 'top');
end
end

function [xPlot, yPlot] = decimate_for_plot(x, y)
maxPoints = 20000;
x = x(:);
y = y(:);
if numel(x) <= maxPoints
    xPlot = x;
    yPlot = y;
    return;
end

plotIdx = unique(round(linspace(1, numel(x), maxPoints)));
xPlot = x(plotIdx);
yPlot = y(plotIdx);
end
