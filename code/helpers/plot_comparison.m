function fig = plot_comparison(results, ~, varargin)
%PLOT_COMPARISON Plot baseline and optional RL comparison traces.

opts = struct( ...
    'Visible', true, ...
    'PrintMetrics', true);
opts = parse_opts(opts, varargin{:});

[series, displayLabels, colors] = collect_series(results);
if isempty(series)
    error('plot_comparison requires at least one trace in results.');
end

figVisible = 'on';
if ~opts.Visible
    figVisible = 'off';
end

fig = figure('Name', 'RL-Skyhook Comparison', ...
    'NumberTitle', 'off', ...
    'Visible', figVisible, ...
    'Color', 'w', ...
    'Position', [80 80 1380 860]);

subplot(2, 3, 1);
hold on;
for i = 1:numel(series)
    plot(series{i}.time, series{i}.acc, ...
        'Color', colors{i}, 'LineWidth', 1.1, 'DisplayName', displayLabels{i});
end
grid on;
xlabel('Time (s)');
ylabel('Acc (m/s^2)');
title('Absolute Acceleration');
legend('Location', 'best');
hold off;

subplot(2, 3, 2);
hold on;
for i = 1:numel(series)
    plot(series{i}.time, series{i}.absVelocity, ...
        'Color', colors{i}, 'LineWidth', 1.1, 'DisplayName', displayLabels{i});
end
grid on;
xlabel('Time (s)');
ylabel('Velocity (m/s)');
title('Absolute Velocity');
legend('Location', 'best');
hold off;

subplot(2, 3, 3);
hold on;
for i = 1:numel(series)
    plot(series{i}.time, series{i}.force, ...
        'Color', colors{i}, 'LineWidth', 1.1, 'DisplayName', displayLabels{i});
end
grid on;
xlabel('Time (s)');
ylabel('Force (N)');
title('Control Force');
legend('Location', 'best');
hold off;

subplot(2, 3, 4);
hold on;
for i = 1:numel(series)
    loglog(series{i}.freqHz, series{i}.accAsd, ...
        'Color', colors{i}, 'LineWidth', 1.2, 'DisplayName', displayLabels{i});
end
vcTrace = pick_vc_reference_trace(results, series);
plot_vc_curves(vcTrace.freqHz, vcTrace.vcCurves);
grid on;
xlabel('Frequency (Hz)');
ylabel('Acceleration ASD (m/s^2/\surdHz)');
title('1-80 Hz ASD + VC Reference');
legend('Location', 'best');
hold off;

subplot(2, 3, 5);
hold on;
for i = 1:numel(series)
    plot(series{i}.time, series{i}.kTrace, ...
        'Color', colors{i}, 'LineWidth', 1.1, 'DisplayName', displayLabels{i});
end
grid on;
xlabel('Time (s)');
ylabel('K');
title('Mode / K Trajectory');
legend('Location', 'best');
hold off;

subplot(2, 3, 6);
axis off;
text(0.0, 1.0, 'Metrics Summary', ...
    'FontWeight', 'bold', 'FontSize', 11, 'VerticalAlignment', 'top');
for i = 1:numel(series)
    metrics = series{i}.metrics;
    summaryLine = sprintf('%s | VC %s | acc %.3e | vel %.3e | force %.3e | peak %.3e | switches %d | TV(K) %.3e', ...
        displayLabels{i}, series{i}.vcMetrics.grade, metrics.rmsAcc, ...
        metrics.rmsVelocity, metrics.rmsForce, metrics.peakForce, ...
        metrics.switchCount, metrics.tvK);
    text(0.0, 0.88 - 0.16 * (i - 1), summaryLine, ...
        'Interpreter', 'none', 'FontSize', 9, 'VerticalAlignment', 'top');
end

backendLineY = 0.88 - 0.16 * numel(series);
if isfield(results, 'comparisonMeta') && isfield(results.comparisonMeta, 'fixedBaselineBackend')
    backendLine = sprintf('Baseline backend: %s-aligned', ...
        char(string(results.comparisonMeta.fixedBaselineBackend)));
    text(0.0, backendLineY, backendLine, ...
        'Interpreter', 'none', 'FontSize', 9, 'VerticalAlignment', 'top', 'FontAngle', 'italic');
    backendLineY = backendLineY - 0.10;
end

if isfield(results, 'equivalenceCheck') && isstruct(results.equivalenceCheck) && ...
        isfield(results.equivalenceCheck, 'triggered') && results.equivalenceCheck.triggered
    tag = 'WARN';
    if isfield(results.equivalenceCheck, 'pass') && results.equivalenceCheck.pass
        tag = 'PASS';
    end
    eqLine = sprintf('Same-K equivalence: %s', tag);
    text(0.0, backendLineY, eqLine, ...
        'Interpreter', 'none', 'FontSize', 10, 'VerticalAlignment', 'top', 'FontWeight', 'bold');
end

if opts.PrintMetrics
    disp('================ RL-Skyhook Metrics ================');
    for i = 1:numel(series)
        metrics = series{i}.metrics;
        fprintf('%-24s | VC: %-8s | RMS acc: %.6e | RMS vel: %.6e | RMS force: %.6e | Peak force: %.6e | Switches: %d | TV(K): %.6e\n', ...
            displayLabels{i}, series{i}.vcMetrics.grade, metrics.rmsAcc, ...
            metrics.rmsVelocity, metrics.rmsForce, metrics.peakForce, ...
            metrics.switchCount, metrics.tvK);
    end
    if isfield(results, 'comparisonMeta') && isfield(results.comparisonMeta, 'fixedBaselineBackend')
        fprintf('Baseline backend: %s-aligned\n', ...
            char(string(results.comparisonMeta.fixedBaselineBackend)));
    end
    if isfield(results, 'equivalenceCheck') && isstruct(results.equivalenceCheck) && ...
            isfield(results.equivalenceCheck, 'message')
        fprintf('Same-K equivalence: %s\n', char(string(results.equivalenceCheck.message)));
    end
    disp('====================================================');
end
end

function [series, displayLabels, colors] = collect_series(results)
series = {};
displayLabels = {};
colors = {};

if isfield(results, 'seriesList') && ~isempty(results.seriesList)
    series = results.seriesList(:)';
    displayLabels = cell(1, numel(series));
    for i = 1:numel(series)
        displayLabels{i} = trace_label_or_default(series{i}, sprintf('Series %d', i));
    end
    colors = palette_colors(numel(series));
    return;
end

fieldOrder = {'passive', 'nominalFixed', 'offlineBest', 'rlSupervisor'};
colorMap = containers.Map( ...
    fieldOrder, ...
    {[0.85 0.2 0.2], [0.1 0.4 0.85], [0.15 0.65 0.35], [0.05 0.05 0.05]});

for idx = 1:numel(fieldOrder)
    fieldName = fieldOrder{idx};
    if isfield(results, fieldName)
        trace = results.(fieldName);
        series{end + 1} = trace; %#ok<AGROW>
        displayLabels{end + 1} = friendly_display_label(fieldName, trace); %#ok<AGROW>
        colors{end + 1} = colorMap(fieldName); %#ok<AGROW>
    end
end

% When nominalFixed and offlineBest are the same fixed-K baseline, keep one
% line only to avoid duplicated legend entries in report figures.
[series, displayLabels, colors] = deduplicate_fixed_baselines(series, displayLabels, colors);

if isfield(results, 'extraSeries') && ~isempty(results.extraSeries)
    extraSeries = results.extraSeries;
    if ~iscell(extraSeries)
        extraSeries = {extraSeries};
    end
    extraColors = palette_colors(numel(extraSeries));
    for idx = 1:numel(extraSeries)
        trace = extraSeries{idx};
        series{end + 1} = trace; %#ok<AGROW>
        displayLabels{end + 1} = trace_label_or_default(trace, sprintf('Extra %d', idx)); %#ok<AGROW>
        colors{end + 1} = extraColors{idx}; %#ok<AGROW>
    end
end

function [series, labels, colors] = deduplicate_fixed_baselines(series, labels, colors)
if numel(series) < 3
    return;
end

idxNominal = find(strcmp(labels, 'Fixed K=100') | contains(labels, 'Nominal Fixed', 'IgnoreCase', true), 1);
idxOffline = find(contains(labels, 'Offline Best Fixed', 'IgnoreCase', true), 1);
if isempty(idxNominal) || isempty(idxOffline)
    return;
end

kNominal = extract_trace_k(series{idxNominal});
kOffline = extract_trace_k(series{idxOffline});
if isnan(kNominal) || isnan(kOffline) || abs(kNominal - kOffline) > 1.0e-9
    return;
end

labels{idxOffline} = sprintf('Fixed K=%.0f', kOffline);
series(idxNominal) = [];
labels(idxNominal) = [];
colors(idxNominal) = [];
end
end

function vcTrace = pick_vc_reference_trace(results, series)
if isfield(results, 'vcReferenceTrace') && ~isempty(results.vcReferenceTrace)
    vcTrace = results.vcReferenceTrace;
    return;
end
if isfield(results, 'rlSupervisor')
    vcTrace = results.rlSupervisor;
    return;
end
if isfield(results, 'offlineBest')
    vcTrace = results.offlineBest;
    return;
end
vcTrace = series{1};
end

function opts = parse_opts(opts, varargin)
if mod(numel(varargin), 2) ~= 0
    error('plot_comparison options must be name-value pairs.');
end

for idx = 1:2:numel(varargin)
    key = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch key
        case 'visible'
            opts.Visible = logical(value);
        case 'printmetrics'
            opts.PrintMetrics = logical(value);
        otherwise
            error('Unknown plot_comparison option: %s', varargin{idx});
    end
end
end

function label = friendly_display_label(fieldName, trace)
kVal = extract_trace_k(trace);
switch lower(char(string(fieldName)))
    case 'passive'
        label = 'Passive';
    case 'nominalfixed'
        if ~isnan(kVal)
            label = sprintf('Fixed K=%.0f', kVal);
        else
            label = trace_label_or_default(trace, 'Nominal Fixed Skyhook');
        end
    case 'offlinebest'
        if ~isnan(kVal)
            label = sprintf('Offline Best Fixed (K=%.0f)', kVal);
        else
            label = trace_label_or_default(trace, 'Offline Best Fixed');
        end
    case 'rlsupervisor'
        label = 'RL supervisor';
    otherwise
        label = trace_label_or_default(trace, char(string(fieldName)));
end
end

function label = trace_label_or_default(trace, defaultLabel)
label = defaultLabel;
if isstruct(trace) && isfield(trace, 'label') && ~isempty(trace.label)
    label = char(string(trace.label));
end
end

function kVal = extract_trace_k(trace)
kVal = nan;
if isfield(trace, 'fixedParams') && ~isempty(trace.fixedParams)
    kVal = trace.fixedParams(1);
    return;
end
if isfield(trace, 'kTrace') && ~isempty(trace.kTrace)
    kVec = trace.kTrace(:);
    if ~isempty(kVec)
        kVal = median(kVec);
    end
end
end

function colors = palette_colors(n)
if n <= 0
    colors = {};
    return;
end
palette = lines(max(n, 7));
colors = cell(1, n);
for i = 1:n
    colors{i} = palette(i, :);
end
end
