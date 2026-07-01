function report = run_phase_d2_action_gear_check(varargin)
%RUN_PHASE_D2_ACTION_GEAR_CHECK Verify that forced action gears are effective.
%
% This diagnostic answers a simple but important question:
% when we request action index i, does the Simulink controller actually use
% the intended K/LPF/HPF row from the mode table?

opts = default_options();
opts = parse_options(opts, varargin{:});
validate_options(opts);

modeTable = build_mode_table(opts.KList, opts.ModeAnchors);
modeNames = arrayfun(@(k) sprintf('K=%.0f', k), opts.KList, 'UniformOutput', false);

cfgArgs = { ...
    'Mode', 'paper', ...
    'PaperRlFilterMode', 'lowpass', ...
    'PaperRlModeTable', modeTable, ...
    'PaperBaselineFamilyTable', modeTable, ...
    'PaperModeNames', modeNames, ...
    'PaperNominalFixed', [100; interp_lpf(100, opts.ModeAnchors); interp_hpf(100, opts.ModeAnchors)], ...
    'OfflineBestPolicy', 'fixed_k', ...
    'OfflineBestFixedK', 100, ...
    'DisturbanceType', 'real_data', ...
    'DisturbanceDataPath', opts.DisturbanceDataPath, ...
    'DisturbanceMatchRmsAccel', false, ...
    'SupervisorPeriod', opts.SupervisorPeriod, ...
    'NormalizerProfile', opts.NormalizerProfile, ...
    'RewardScalingProfile', opts.RewardScalingProfile, ...
    'ArtifactSubdir', '10_真实数据约束主线', ...
    'Tf', opts.Tf};

fprintf('\n[D2 action check] Rebuilding model with K list [%s]...\n', num_list_text(opts.KList));
rebuild_supervisor_model(cfgArgs{:});

cfg = init_project(cfgArgs{:});
[obsInfo, actInfo] = create_specs(cfg);
agent = build_agent(cfg, obsInfo, actInfo);

rows = {};
r = 0;
for s = 1:numel(opts.Seeds)
    seed = opts.Seeds(s);
    fprintf('[D2 action check] seed %d (%d/%d)\n', seed, s, numel(opts.Seeds));
    [dist, ~] = generate_evaluation_disturbance(cfg, seed);
    for i = 1:numel(opts.KList)
        requestedK = opts.KList(i);
        tr = evaluate_agent(agent, dist, false, cfgArgs{:}, ...
            'ForceActionMode', i, ...
            'ForceActionStrictFixed', opts.ForceActionStrictFixed, ...
            'LabelOverride', sprintf('Forced action %d | K=%.0f', i, requestedK));
        r = r + 1;
        rows{r, 1} = trace_row(seed, i, requestedK, modeTable(i, 2), modeTable(i, 3), tr, opts); %#ok<AGROW>
    end
end

detailTable = struct2table([rows{:}]');
aggregateTable = aggregate_rows(detailTable, opts);

report = struct();
report.options = opts;
report.modeTable = modeTable;
report.modeNames = {modeNames{:}};
report.detailTable = detailTable;
report.aggregateTable = aggregateTable;
report.rowConnectionPass = all(aggregateTable.rowConnectionPass);
report.strictFixedPass = all(aggregateTable.strictFixedPass);
report.pass = report.rowConnectionPass;
report.artifacts = struct();

fig = [];
if opts.MakePlots
    fig = plot_action_check(report);
end

if opts.SaveArtifacts
    timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
    safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
    baseName = sprintf('%s_%s', safeTag, timestamp);

    matPath = fullfile(cfg.artifactDir, [baseName, '.mat']);
    detailCsvPath = fullfile(cfg.artifactDir, [baseName, '_detail.csv']);
    aggCsvPath = fullfile(cfg.artifactDir, [baseName, '_aggregate.csv']);
    mdPath = fullfile(cfg.artifactDir, [baseName, '_summary.md']);
    pngPath = fullfile(cfg.artifactDir, [baseName, '_figure.png']);
    figPath = fullfile(cfg.artifactDir, [baseName, '_figure.fig']);

    save(matPath, 'report', '-v7.3');
    writetable(detailTable, detailCsvPath);
    writetable(aggregateTable, aggCsvPath);
    write_summary_markdown(mdPath, report);
    if ~isempty(fig) && isgraphics(fig)
        saveas(fig, pngPath);
        savefig(fig, figPath);
        if opts.CloseFigure
            close(fig);
        end
    end

    latestMat = fullfile(cfg.artifactDir, [safeTag, '_latest.mat']);
    latestAgg = fullfile(cfg.artifactDir, [safeTag, '_latest_aggregate.csv']);
    latestMd = fullfile(cfg.artifactDir, [safeTag, '_latest_summary.md']);
    latestPng = fullfile(cfg.artifactDir, [safeTag, '_latest_figure.png']);
    save(latestMat, 'report', '-v7.3');
    writetable(aggregateTable, latestAgg);
    write_summary_markdown(latestMd, report);
    if ~isempty(fig) && isgraphics(fig)
        saveas(fig, latestPng);
    end

    report.artifacts = struct( ...
        'matPath', matPath, ...
        'detailCsvPath', detailCsvPath, ...
        'aggregateCsvPath', aggCsvPath, ...
        'markdownPath', mdPath, ...
        'pngPath', pngPath, ...
        'figPath', figPath, ...
        'latestMatPath', latestMat, ...
        'latestAggregateCsvPath', latestAgg, ...
        'latestMarkdownPath', latestMd, ...
        'latestPngPath', latestPng);

    fprintf('\n================ D2 action gear check saved ================\n');
    fprintf('MAT       : %s\n', matPath);
    fprintf('Detail CSV: %s\n', detailCsvPath);
    fprintf('Agg CSV   : %s\n', aggCsvPath);
    fprintf('MD        : %s\n', mdPath);
    fprintf('PNG       : %s\n', pngPath);
    fprintf('Row check : %s\n', pass_fail(report.rowConnectionPass));
    fprintf('Strict fix: %s\n', pass_fail(report.strictFixedPass));
    fprintf('=============================================================\n\n');
end
end

function opts = default_options()
opts = struct( ...
    'DisturbanceDataPath', 'C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat', ...
    'KList', [50 60 70 75 85 90 100], ...
    'ModeAnchors', [50 3.0 1.5; 100 2.1 1.5], ...
    'SupervisorPeriod', 0.05, ...
    'Tf', 10.0, ...
    'Seeds', [4441], ...
    'NormalizerProfile', 'realdata_constraint_v2', ...
    'RewardScalingProfile', 'realdata_constraint_v2', ...
    'TargetDutyPct', 95.0, ...
    'MeanKTolerance', 2.0, ...
    'ForceActionStrictFixed', true, ...
    'MakePlots', true, ...
    'SaveArtifacts', true, ...
    'CloseFigure', false, ...
    'Tag', 'phase_d2_action_gear_check_d2v5_minloop_simaligned');
end

function opts = parse_options(opts, varargin)
if mod(numel(varargin), 2) ~= 0
    error('run_phase_d2_action_gear_check options must be name-value pairs.');
end
for i = 1:2:numel(varargin)
    key = lower(char(string(varargin{i})));
    val = varargin{i + 1};
    switch key
        case 'disturbancedatapath'
            opts.DisturbanceDataPath = char(string(val));
        case 'klist'
            opts.KList = unique(val(:)', 'stable');
        case 'modeanchors'
            opts.ModeAnchors = val;
        case 'supervisorperiod'
            opts.SupervisorPeriod = val;
        case 'tf'
            opts.Tf = val;
        case 'seeds'
            opts.Seeds = val(:)';
        case 'normalizerprofile'
            opts.NormalizerProfile = char(string(val));
        case 'rewardscalingprofile'
            opts.RewardScalingProfile = char(string(val));
        case 'targetdutypct'
            opts.TargetDutyPct = val;
        case 'meanktolerance'
            opts.MeanKTolerance = val;
        case 'forceactionstrictfixed'
            opts.ForceActionStrictFixed = logical(val);
        case 'makeplots'
            opts.MakePlots = logical(val);
        case 'saveartifacts'
            opts.SaveArtifacts = logical(val);
        case 'closefigure'
            opts.CloseFigure = logical(val);
        case 'tag'
            opts.Tag = char(string(val));
        otherwise
            error('Unknown run_phase_d2_action_gear_check option: %s', varargin{i});
    end
end
end

function validate_options(opts)
if ~isfile(opts.DisturbanceDataPath)
    error('DisturbanceDataPath not found: %s', opts.DisturbanceDataPath);
end
if any(opts.KList <= 0)
    error('KList must contain positive values.');
end
if size(opts.ModeAnchors, 2) ~= 3
    error('ModeAnchors must be Nx3: [K LPF_Hz HPF_Hz].');
end
end

function row = trace_row(seed, actionIndex, requestedK, lpfHz, hpfHz, trace, opts)
kTrace = trace.kTrace(:);
targetDutyPct = 100.0 * mean(abs(kTrace - requestedK) <= 1.0e-9);
row = struct();
row.seed = seed;
row.actionIndex = actionIndex;
row.requestedK = requestedK;
row.lpfHz = lpfHz;
row.hpfHz = hpfHz;
row.actualMeanK = mean(kTrace);
row.actualMedianK = median(kTrace);
row.actualMinK = min(kTrace);
row.actualMaxK = max(kTrace);
row.targetDutyPct = targetDutyPct;
row.switchCount = trace.metrics.switchCount;
row.tvK = trace.metrics.tvK;
row.rmsAcc = trace.metrics.rmsAcc;
row.rmsVelocity = trace.metrics.rmsVelocity;
row.maxBandVelocity = trace.vcMetrics.maxBandRmsVelocity;
row.rmsForce = trace.metrics.rmsForce;
row.rowConnectionPass = abs(row.actualMedianK - requestedK) <= opts.MeanKTolerance;
row.strictFixedPass = row.rowConnectionPass && ...
    targetDutyPct >= opts.TargetDutyPct;
end

function agg = aggregate_rows(tbl, opts)
uK = unique(tbl.requestedK, 'stable');
n = numel(uK);
actionIndex = zeros(n, 1);
requestedK = zeros(n, 1);
lpfHz = zeros(n, 1);
hpfHz = zeros(n, 1);
meanActualK = zeros(n, 1);
medianActualK = zeros(n, 1);
meanTargetDutyPct = zeros(n, 1);
meanSwitchCount = zeros(n, 1);
meanTvK = zeros(n, 1);
meanRmsVelocity = zeros(n, 1);
meanMaxBandVelocity = zeros(n, 1);
meanRmsForce = zeros(n, 1);
rowConnectionPass = false(n, 1);
strictFixedPass = false(n, 1);
for i = 1:n
    mask = tbl.requestedK == uK(i);
    actionIndex(i) = tbl.actionIndex(find(mask, 1));
    requestedK(i) = uK(i);
    lpfHz(i) = tbl.lpfHz(find(mask, 1));
    hpfHz(i) = tbl.hpfHz(find(mask, 1));
    meanActualK(i) = mean(tbl.actualMeanK(mask));
    medianActualK(i) = median(tbl.actualMedianK(mask));
    meanTargetDutyPct(i) = mean(tbl.targetDutyPct(mask));
    meanSwitchCount(i) = mean(tbl.switchCount(mask));
    meanTvK(i) = mean(tbl.tvK(mask));
    meanRmsVelocity(i) = mean(tbl.rmsVelocity(mask));
    meanMaxBandVelocity(i) = mean(tbl.maxBandVelocity(mask));
    meanRmsForce(i) = mean(tbl.rmsForce(mask));
    rowConnectionPass(i) = abs(medianActualK(i) - requestedK(i)) <= opts.MeanKTolerance;
    strictFixedPass(i) = rowConnectionPass(i) && ...
        meanTargetDutyPct(i) >= opts.TargetDutyPct;
end
agg = table(actionIndex, requestedK, lpfHz, hpfHz, meanActualK, medianActualK, ...
    meanTargetDutyPct, meanSwitchCount, meanTvK, meanRmsVelocity, ...
    meanMaxBandVelocity, meanRmsForce, rowConnectionPass, strictFixedPass);
end

function fig = plot_action_check(report)
tbl = report.aggregateTable;
labels = arrayfun(@(k) sprintf('K=%.0f', k), tbl.requestedK, 'UniformOutput', false);

fig = figure('Name', 'D2 Action Gear Check', ...
    'NumberTitle', 'off', 'Color', 'w', ...
    'Position', [100 80 1320 760]);

subplot(2, 2, 1);
plot(tbl.requestedK, tbl.requestedK, 'k--', 'LineWidth', 1.0);
hold on;
plot(tbl.requestedK, tbl.medianActualK, 'o-', 'LineWidth', 1.5);
hold off;
grid on;
xlabel('Requested K');
ylabel('Actual median K');
title('Requested K vs actual K');
legend({'ideal', 'actual'}, 'Location', 'northwest');

subplot(2, 2, 2);
bar(tbl.meanTargetDutyPct);
grid on;
set(gca, 'XTick', 1:numel(labels), 'XTickLabel', labels, 'XTickLabelRotation', 25);
yline(report.options.TargetDutyPct, '--', 'pass line');
ylabel('Target K duty (%)');
title('Target gear duty');

subplot(2, 2, 3);
bar([tbl.lpfHz, tbl.hpfHz]);
grid on;
set(gca, 'XTick', 1:numel(labels), 'XTickLabel', labels, 'XTickLabelRotation', 25);
ylabel('Frequency (Hz)');
title('LPF / HPF assigned to each K');
legend({'LPF', 'HPF'}, 'Location', 'northeast');

subplot(2, 2, 4);
bar([tbl.meanSwitchCount, tbl.meanTvK]);
grid on;
set(gca, 'XTick', 1:numel(labels), 'XTickLabel', labels, 'XTickLabelRotation', 25);
title('Unexpected switching diagnostics');
legend({'switch count', 'TV(K)'}, 'Location', 'northwest');

sgtitle(sprintf('D2 action gear check | row %s | strict fixed %s', ...
    pass_fail(report.rowConnectionPass), pass_fail(report.strictFixedPass)));
end

function write_summary_markdown(path, report)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to write markdown: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# D2 Action Gear Effectiveness Check\n\n');
fprintf(fid, '- Disturbance: `%s`\n', report.options.DisturbanceDataPath);
fprintf(fid, '- K list: `%s`\n', mat2str(report.options.KList));
fprintf(fid, '- Seeds: `%s`\n', mat2str(report.options.Seeds));
fprintf(fid, '- Target duty pass line: `%.1f %%`\n', report.options.TargetDutyPct);
fprintf(fid, '- ForceActionStrictFixed: `%d`\n', double(report.options.ForceActionStrictFixed));
fprintf(fid, '- Row connection check: **%s**\n', pass_fail(report.rowConnectionPass));
fprintf(fid, '- Strict fixed-duty check: **%s**\n\n', pass_fail(report.strictFixedPass));
fprintf(fid, '## LPF / HPF Assignment\n\n');
fprintf(fid, '| Action | K | LPF Hz | HPF Hz |\n');
fprintf(fid, '|---:|---:|---:|---:|\n');
for i = 1:height(report.aggregateTable)
    fprintf(fid, '| %d | %.0f | %.3f | %.3f |\n', ...
        report.aggregateTable.actionIndex(i), report.aggregateTable.requestedK(i), ...
        report.aggregateTable.lpfHz(i), report.aggregateTable.hpfHz(i));
end
fprintf(fid, '\n## Effectiveness Summary\n\n');
fprintf(fid, '| Action | Requested K | Actual median K | Target duty %% | Switch count | TV(K) | Row connected | Strict fixed |\n');
fprintf(fid, '|---:|---:|---:|---:|---:|---:|---|---|\n');
for i = 1:height(report.aggregateTable)
    fprintf(fid, '| %d | %.0f | %.3f | %.2f | %.2f | %.2f | %s | %s |\n', ...
        report.aggregateTable.actionIndex(i), report.aggregateTable.requestedK(i), ...
        report.aggregateTable.medianActualK(i), report.aggregateTable.meanTargetDutyPct(i), ...
        report.aggregateTable.meanSwitchCount(i), report.aggregateTable.meanTvK(i), ...
        pass_fail(report.aggregateTable.rowConnectionPass(i)), ...
        pass_fail(report.aggregateTable.strictFixedPass(i)));
end
fprintf(fid, '\n');
fprintf(fid, 'Interpretation: row connection PASS means the requested action index reaches the intended K row. Strict fixed FAIL for lower K usually means the controller starts from K=100 and walks down through dwell/jump limits before settling.\n');
end

function modeTable = build_mode_table(kList, anchors)
modeTable = zeros(numel(kList), 3);
for i = 1:numel(kList)
    k = kList(i);
    modeTable(i, :) = [k, interp_lpf(k, anchors), interp_hpf(k, anchors)];
end
end

function val = interp_lpf(k, anchors)
val = interp1(anchors(:, 1), anchors(:, 2), k, 'linear', 'extrap');
end

function val = interp_hpf(k, anchors)
val = interp1(anchors(:, 1), anchors(:, 3), k, 'linear', 'extrap');
end

function s = num_list_text(values)
s = strjoin(arrayfun(@(v) sprintf('%.0f', v), values(:)', 'UniformOutput', false), ', ');
end

function text = pass_fail(flag)
if flag
    text = 'PASS';
else
    text = 'FAIL';
end
end
