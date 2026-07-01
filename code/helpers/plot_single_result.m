function fig = plot_single_result(result, ~)
%PLOT_SINGLE_RESULT Plot time- and frequency-domain views for one run.

fig = figure('Name', result.label, ...
    'NumberTitle', 'off', ...
    'Color', 'w', ...
    'Position', [100 100 1200 880]);

subplot(3, 2, 1);
plot(result.time, result.acc, 'k', 'LineWidth', 1.1);
grid on;
xlabel('Time (s)');
ylabel('Acc (m/s^2)');
title(sprintf('%s | RMS_{acc}=%.4g m/s^2', result.label, result.metrics.rmsAcc));

subplot(3, 2, 2);
plot(result.time, result.absVelocity, 'b', 'LineWidth', 1.1);
grid on;
xlabel('Time (s)');
ylabel('Velocity (m/s)');
title(sprintf('Absolute Velocity | RMS_{vel}=%.4g m/s', result.metrics.rmsVelocity));

subplot(3, 2, 3);
plot(result.time, result.force, 'Color', [0.2 0.2 0.2], 'LineWidth', 1.0);
grid on;
xlabel('Time (s)');
ylabel('Force (N)');
title(sprintf('Control Force | RMS=%.4g N | Peak=%.4g N', result.metrics.rmsForce, result.metrics.peakForce));

subplot(3, 2, 4);
plot(result.time, result.kTrace, 'Color', [0.15 0.45 0.15], 'LineWidth', 1.0);
grid on;
xlabel('Time (s)');
ylabel('K');
title(sprintf('Mode / K Trajectory | Switches=%d | TV(K)=%.4g', result.metrics.switchCount, result.metrics.tvK));

subplot(3, 2, 5);
loglog(result.freqHz, result.accAsd, 'k', 'LineWidth', 1.2, 'DisplayName', result.label);
hold on;
plot_vc_curves(result.freqHz, result.vcCurves);
grid on;
xlabel('Frequency (Hz)');
ylabel('Acceleration ASD (m/s^2/\surdHz)');
title(sprintf('1-80 Hz ASD with VC Reference | TV(K)=%.4g', result.metrics.tvK));
legend('Location', 'best');
hold off;

subplot(3, 2, 6);
axis off;
text(0.0, 1.0, 'Run Summary', 'FontWeight', 'bold', 'FontSize', 11, 'VerticalAlignment', 'top');
text(0.0, 0.82, sprintf('RMS acc: %.6e m/s^2', result.metrics.rmsAcc), 'FontSize', 10, 'VerticalAlignment', 'top');
text(0.0, 0.66, sprintf('RMS vel: %.6e m/s', result.metrics.rmsVelocity), 'FontSize', 10, 'VerticalAlignment', 'top');
text(0.0, 0.50, sprintf('RMS force: %.6e N', result.metrics.rmsForce), 'FontSize', 10, 'VerticalAlignment', 'top');
text(0.0, 0.34, sprintf('Peak force: %.6e N', result.metrics.peakForce), 'FontSize', 10, 'VerticalAlignment', 'top');
text(0.0, 0.18, sprintf('VC grade: %s | Peak 1/3 octave vel: %.3e m/s @ %.1f Hz', ...
    result.vcMetrics.grade, result.vcMetrics.peakBandRmsVelocity, result.vcMetrics.peakBandCenterHz), ...
    'FontSize', 10, 'VerticalAlignment', 'top');
text(0.0, 0.02, sprintf('Switch count: %d | Switch rate: %.4f 1/s', result.metrics.switchCount, result.metrics.switchRate), 'FontSize', 10, 'VerticalAlignment', 'top');
end
