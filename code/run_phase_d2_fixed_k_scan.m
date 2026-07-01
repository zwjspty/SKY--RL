function report = run_phase_d2_fixed_k_scan(varargin)
%RUN_PHASE_D2_FIXED_K_SCAN Fixed-K family scan on real-data mainline.
%
% Purpose:
%   1) Evaluate K-family candidates on the exact same Simulink chain.
%   2) Build a Pareto view before RL training in D2-v5.
%   3) Rebuild by default so the embedded Simulink mode table matches KList.
%
% Mainline mouth (locked):
%   Recording231.mat + paper + lowpass + Simulink-aligned + fixed K=100 lens.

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
    'PaperNominalFixed', [100; interp_lpf(100, opts.ModeAnchors); 1.5], ...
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

if opts.RebuildModel
    fprintf('\n[D2-v5 fixed-scan] Rebuilding supervisor model...\n');
    rebuild_supervisor_model(cfgArgs{:});
end

cfg = init_project(cfgArgs{:});
[obsInfo, actInfo] = create_specs(cfg);
placeholderAgent = build_agent(cfg, obsInfo, actInfo);

datasets = { ...
    struct('name', 'long', 'seeds', opts.LongSeeds), ...
    struct('name', 'holdout', 'seeds', opts.HoldoutSeeds)};

allDetailTables = cell(numel(datasets), 1);
allAggTables = cell(numel(datasets), 1);
for d = 1:numel(datasets)
    one = evaluate_one_dataset(cfg, cfgArgs, placeholderAgent, modeTable, opts.KList, datasets{d}, opts);
    allDetailTables{d} = one.detailTable;
    allAggTables{d} = one.aggregateTable;
end

detailTable = vertcat(allDetailTables{:});
aggregateTable = vertcat(allAggTables{:});

fig = [];
if opts.MakePlots
    fig = plot_fixed_k_pareto(aggregateTable, opts);
end

report = struct();
report.options = opts;
report.modeTable = modeTable;
report.modeNames = {modeNames{:}};
report.detailTable = detailTable;
report.aggregateTable = aggregateTable;
report.artifacts = struct();

if opts.SaveArtifacts
    timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
    safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
    baseName = sprintf('%s_%s', safeTag, timestamp);

    matPath = fullfile(cfg.artifactDir, [baseName, '.mat']);
    detailCsvPath = fullfile(cfg.artifactDir, [baseName, '_detail.csv']);
    aggCsvPath = fullfile(cfg.artifactDir, [baseName, '_aggregate.csv']);
    mdPath = fullfile(cfg.artifactDir, [baseName, '_summary.md']);
    pngPath = fullfile(cfg.artifactDir, [baseName, '_pareto.png']);
    figPath = fullfile(cfg.artifactDir, [baseName, '_pareto.fig']);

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

    report.artifacts = struct( ...
        'matPath', matPath, ...
        'detailCsvPath', detailCsvPath, ...
        'aggregateCsvPath', aggCsvPath, ...
        'markdownPath', mdPath, ...
        'pngPath', pngPath, ...
        'figPath', figPath);

    fprintf('\n================ D2-v5 fixed-K scan saved ================\n');
    fprintf('MAT       : %s\n', matPath);
    fprintf('Detail CSV: %s\n', detailCsvPath);
    fprintf('Agg CSV   : %s\n', aggCsvPath);
    fprintf('MD        : %s\n', mdPath);
    fprintf('PNG       : %s\n', pngPath);
    fprintf('===========================================================\n\n');
end
end

function opts = default_options()
opts = struct( ...
    'DisturbanceDataPath', 'C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat', ...
    'KList', [50 60 70 75 85 90 100], ...
    'ModeAnchors', [50 3.0 1.5; 100 2.1 1.5], ...
    'SupervisorPeriod', 0.05, ...
    'Tf', 10.0, ...
    'LongSeeds', [1337 2337 3337], ...
    'HoldoutSeeds', [4441 4442 4443 4444 4445], ...
    'ScreenVelGapPct', 10.0, ...
    'ScreenVcGapPct', 10.0, ...
    'ScreenForceReductionPct', 8.0, ...
    'FinalVelGapPct', 10.0, ...
    'FinalVcGapPct', 10.0, ...
    'FinalForceReductionPct', 8.0, ...
    'NormalizerProfile', 'realdata_constraint_v2', ...
    'RewardScalingProfile', 'realdata_constraint_v2', ...
    'RebuildModel', true, ...
    'ForceActionStrictFixed', true, ...
    'MakePlots', true, ...
    'SaveArtifacts', true, ...
    'CloseFigure', false, ...
    'Tag', 'phase_d2_v5_fixed_k_scan_d2v5_minloop_simaligned');
end

function opts = parse_options(opts, varargin)
if mod(numel(varargin), 2) ~= 0
    error('run_phase_d2_fixed_k_scan options must be name-value pairs.');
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
        case 'longseeds'
            opts.LongSeeds = val(:)';
        case 'holdoutseeds'
            opts.HoldoutSeeds = val(:)';
        case 'screenvelgappct'
            opts.ScreenVelGapPct = val;
        case 'screenvcgappct'
            opts.ScreenVcGapPct = val;
        case 'screenforcereductionpct'
            opts.ScreenForceReductionPct = val;
        case 'finalvelgappct'
            opts.FinalVelGapPct = val;
        case 'finalvcgappct'
            opts.FinalVcGapPct = val;
        case 'finalforcereductionpct'
            opts.FinalForceReductionPct = val;
        case 'normalizerprofile'
            opts.NormalizerProfile = char(string(val));
        case 'rewardscalingprofile'
            opts.RewardScalingProfile = char(string(val));
        case 'rebuildmodel'
            opts.RebuildModel = logical(val);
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
            error('Unknown run_phase_d2_fixed_k_scan option: %s', varargin{i});
    end
end
end

function validate_options(opts)
if ~isfile(opts.DisturbanceDataPath)
    error('DisturbanceDataPath not found: %s', opts.DisturbanceDataPath);
end
if any(opts.KList <= 0)
    error('KList must be positive.');
end
if ~any(abs(opts.KList - 100.0) <= 1e-9)
    error('KList must include K=100 as baseline.');
end
if size(opts.ModeAnchors, 2) ~= 3
    error('ModeAnchors must be Nx3: [K LPF_Hz HPF_Hz].');
end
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

function out = evaluate_one_dataset(cfg, cfgArgs, agent, modeTable, kList, dataset, opts)
rows = {};
r = 0;
for s = 1:numel(dataset.seeds)
    seed = dataset.seeds(s);
    fprintf('D2-v5 fixed-K scan | %s %d/%d | seed %d\n', ...
        dataset.name, s, numel(dataset.seeds), seed);
    [dist, ~] = generate_evaluation_disturbance(cfg, seed);
    passive = simulate_baseline(cfg, dist, 'passive');
    r = r + 1;
    rows{r} = trace_row(dataset.name, seed, 0, passive); %#ok<AGROW>

    for i = 1:numel(kList)
        kVal = kList(i);
        tr = evaluate_agent(agent, dist, false, cfgArgs{:}, ...
            'ForceActionMode', i, ...
            'ForceActionStrictFixed', opts.ForceActionStrictFixed, ...
            'LabelOverride', sprintf('Fixed K=%.0f', kVal));
        r = r + 1;
        rows{r} = trace_row(dataset.name, seed, kVal, tr); %#ok<AGROW>
    end
end

rows = rows(:);
detailTable = rows_to_table(rows);

fixedRows = detailTable(detailTable.kValue > 0, :);
uK = unique(fixedRows.kValue, 'stable');
n = numel(uK);
aggDataset = strings(n, 1);
aggK = zeros(n, 1);
meanRmsAcc = zeros(n, 1);
stdRmsAcc = zeros(n, 1);
meanRmsVel = zeros(n, 1);
stdRmsVel = zeros(n, 1);
meanBandVel = zeros(n, 1);
stdBandVel = zeros(n, 1);
meanRmsForce = zeros(n, 1);
stdRmsForce = zeros(n, 1);
meanSwitchCount = zeros(n, 1);
meanTvK = zeros(n, 1);
meanK50DutyPct = zeros(n, 1);
meanK100DutyPct = zeros(n, 1);

for i = 1:n
    mask = fixedRows.kValue == uK(i);
    aggDataset(i) = string(dataset.name);
    aggK(i) = uK(i);
    meanRmsAcc(i) = mean(fixedRows.rmsAcc(mask));
    stdRmsAcc(i) = std(fixedRows.rmsAcc(mask));
    meanRmsVel(i) = mean(fixedRows.rmsVelocity(mask));
    stdRmsVel(i) = std(fixedRows.rmsVelocity(mask));
    meanBandVel(i) = mean(fixedRows.maxBandVelocity(mask));
    stdBandVel(i) = std(fixedRows.maxBandVelocity(mask));
    meanRmsForce(i) = mean(fixedRows.rmsForce(mask));
    stdRmsForce(i) = std(fixedRows.rmsForce(mask));
    meanSwitchCount(i) = mean(fixedRows.switchCount(mask));
    meanTvK(i) = mean(fixedRows.tvK(mask));
    meanK50DutyPct(i) = mean(fixedRows.k50DutyPct(mask));
    meanK100DutyPct(i) = mean(fixedRows.k100DutyPct(mask));
end

baseIdx = find(abs(aggK - 100.0) <= 1e-9, 1);
baseVel = meanRmsVel(baseIdx);
baseBand = meanBandVel(baseIdx);
baseForce = meanRmsForce(baseIdx);

velGapPct = 100.0 * (meanRmsVel - baseVel) ./ max(baseVel, eps);
vcGapPct = 100.0 * (meanBandVel - baseBand) ./ max(baseBand, eps);
forceReductionPct = 100.0 * (baseForce - meanRmsForce) ./ max(baseForce, eps);

screenPass = velGapPct <= opts.ScreenVelGapPct & ...
    vcGapPct <= opts.ScreenVcGapPct & ...
    forceReductionPct >= opts.ScreenForceReductionPct;
finalPass = velGapPct <= opts.FinalVelGapPct & ...
    vcGapPct <= opts.FinalVcGapPct & ...
    forceReductionPct >= opts.FinalForceReductionPct;

aggregateTable = table(aggDataset, aggK, meanRmsAcc, stdRmsAcc, ...
    meanRmsVel, stdRmsVel, meanBandVel, stdBandVel, meanRmsForce, stdRmsForce, ...
    meanSwitchCount, meanTvK, meanK50DutyPct, meanK100DutyPct, ...
    velGapPct, vcGapPct, forceReductionPct, screenPass, finalPass);

out = struct('detailTable', detailTable, 'aggregateTable', aggregateTable);
end

function row = trace_row(datasetName, seed, kValue, trace)
row = struct();
row.dataset = string(datasetName);
row.seed = seed;
row.kValue = kValue;
row.caseLabel = string(trace.label);
row.vcGrade = string(trace.vcMetrics.grade);
row.maxBandVelocity = trace.vcMetrics.maxBandRmsVelocity;
row.rmsAcc = trace.metrics.rmsAcc;
row.rmsVelocity = trace.metrics.rmsVelocity;
row.rmsForce = trace.metrics.rmsForce;
row.peakForce = trace.metrics.peakForce;
row.switchCount = trace.metrics.switchCount;
row.switchRate = trace.metrics.switchRate;
row.tvK = trace.metrics.tvK;
row.k50DutyPct = duty_ratio_pct(trace, 50.0);
row.k100DutyPct = duty_ratio_pct(trace, 100.0);
end

function tbl = rows_to_table(rows)
n = numel(rows);
dataset = strings(n, 1);
seed = zeros(n, 1);
kValue = zeros(n, 1);
caseLabel = strings(n, 1);
vcGrade = strings(n, 1);
maxBandVelocity = zeros(n, 1);
rmsAcc = zeros(n, 1);
rmsVelocity = zeros(n, 1);
rmsForce = zeros(n, 1);
peakForce = zeros(n, 1);
switchCount = zeros(n, 1);
switchRate = zeros(n, 1);
tvK = zeros(n, 1);
k50DutyPct = zeros(n, 1);
k100DutyPct = zeros(n, 1);
for i = 1:n
    r = rows{i};
    dataset(i) = r.dataset;
    seed(i) = r.seed;
    kValue(i) = r.kValue;
    caseLabel(i) = r.caseLabel;
    vcGrade(i) = r.vcGrade;
    maxBandVelocity(i) = r.maxBandVelocity;
    rmsAcc(i) = r.rmsAcc;
    rmsVelocity(i) = r.rmsVelocity;
    rmsForce(i) = r.rmsForce;
    peakForce(i) = r.peakForce;
    switchCount(i) = r.switchCount;
    switchRate(i) = r.switchRate;
    tvK(i) = r.tvK;
    k50DutyPct(i) = r.k50DutyPct;
    k100DutyPct(i) = r.k100DutyPct;
end
tbl = table(dataset, seed, kValue, caseLabel, vcGrade, maxBandVelocity, ...
    rmsAcc, rmsVelocity, rmsForce, peakForce, switchCount, switchRate, ...
    tvK, k50DutyPct, k100DutyPct);
end

function pct = duty_ratio_pct(trace, targetK)
pct = 0.0;
if ~isfield(trace, 'kTrace') || isempty(trace.kTrace)
    return;
end
tol = 1.0e-9;
pct = 100.0 * mean(abs(trace.kTrace(:) - targetK) <= tol);
end

function fig = plot_fixed_k_pareto(aggregateTable, opts)
fig = figure('Name', 'D2-v5 Fixed-K Pareto', ...
    'NumberTitle', 'off', 'Color', 'w', ...
    'Position', [100 80 1320 560]);

datasets = {'long', 'holdout'};
for i = 1:numel(datasets)
    ds = datasets{i};
    subplot(1, 2, i);
    mask = aggregateTable.aggDataset == string(ds);
    tbl = aggregateTable(mask, :);
    scatter(tbl.velGapPct, tbl.forceReductionPct, 80, tbl.vcGapPct, 'filled');
    hold on;
    for j = 1:height(tbl)
        text(tbl.velGapPct(j) + 0.3, tbl.forceReductionPct(j), sprintf('K=%.0f', tbl.aggK(j)), ...
            'FontSize', 9, 'Color', [0.1 0.1 0.1]);
    end
    xline(opts.ScreenVelGapPct, '--', 'screen vel');
    yline(opts.ScreenForceReductionPct, '--', 'screen force');
    xlabel('vel gap vs K=100 (%)');
    ylabel('force reduction vs K=100 (%)');
    title(sprintf('Fixed-K Pareto | %s', ds));
    grid on;
    c = colorbar;
    ylabel(c, 'VC gap vs K=100 (%)');
    hold off;
end
end

function write_summary_markdown(path, report)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to write markdown: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# D2-v5 Fixed-K Family Scan\n\n');
fprintf(fid, '- Disturbance: `%s`\n', report.options.DisturbanceDataPath);
fprintf(fid, '- K list: `%s`\n', mat2str(report.options.KList));
fprintf(fid, '- Tf: `%.3g s`\n', report.options.Tf);
fprintf(fid, '- Long seeds: `%s`\n', mat2str(report.options.LongSeeds));
fprintf(fid, '- Holdout seeds: `%s`\n', mat2str(report.options.HoldoutSeeds));
fprintf(fid, '- ForceActionStrictFixed: `%d`\n\n', double(report.options.ForceActionStrictFixed));

datasets = unique(report.aggregateTable.aggDataset, 'stable');
for d = 1:numel(datasets)
    ds = datasets(d);
    tbl = report.aggregateTable(report.aggregateTable.aggDataset == ds, :);
    fprintf(fid, '## %s\n\n', upper(char(ds)));
    fprintf(fid, '| K | vel gap %% | VC gap %% | force reduction %% | screen pass | final pass |\n');
    fprintf(fid, '|---:|---:|---:|---:|---|---|\n');
    for i = 1:height(tbl)
        fprintf(fid, '| %.0f | %.2f | %.2f | %.2f | %s | %s |\n', ...
            tbl.aggK(i), tbl.velGapPct(i), tbl.vcGapPct(i), tbl.forceReductionPct(i), ...
            pass_fail(tbl.screenPass(i)), pass_fail(tbl.finalPass(i)));
    end
    fprintf(fid, '\n');
end
end

function text = pass_fail(flag)
if flag
    text = 'PASS';
else
    text = 'FAIL';
end
end
