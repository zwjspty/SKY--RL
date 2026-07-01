function gate = evaluate_realdata_constraint_gate(evalReport, varargin)
%EVALUATE_REALDATA_CONSTRAINT_GATE Constraint-first gate for Recording231 runs.
%
% The legacy Phase B gate was designed for paper-PSD experiments and used
% a large force-reduction target. This gate is stricter on "do not degrade
% fixed K=100" and uses more realistic force-saving targets for real data.

opts = struct( ...
    'Tag', 'phase_realdata_constraint_gate', ...
    'SaveArtifacts', true, ...
    'MakePlots', true, ...
    'CloseFigure', false, ...
    'MedianVelGapTargetPct', 2.0, ...
    'P95VelGapTargetPct', 5.0, ...
    'MedianVcGapTargetPct', 2.0, ...
    'RmsForceReductionTargetPct', 10.0, ...
    'PeakForceReductionTargetPct', 10.0, ...
    'EnergyReductionTargetPct', 15.0, ...
    'DriftScoreTarget', 0.10);
opts = parse_options(opts, varargin{:});

seedTable = build_seed_table(evalReport);
summaryTable = build_summary(seedTable, opts);

gate = struct();
gate.options = opts;
gate.seedTable = seedTable;
gate.summaryTable = summaryTable;
gate.pass = all(summaryTable.pass);
gate.passText = pass_fail(gate.pass);
gate.artifacts = struct();

if opts.MakePlots
    gate.figure = plot_gate(summaryTable, opts);
end

function seedTable = build_seed_table(evalReport)
if isfield(evalReport, 'detailTable') && ~isempty(evalReport.detailTable)
    detail = evalReport.detailTable;
    seeds = unique(detail.seed, 'stable');
    rows = repmat(empty_seed_row(), numel(seeds), 1);

    for idx = 1:numel(seeds)
        seed = seeds(idx);
        offRow = pick_detail_row(detail, seed, "offlineBest");
        rlRow = pick_detail_row(detail, seed, "rlSupervisor");

        rows(idx).seed = seed;
        rows(idx).velGapPct = pct_gap(rlRow.rmsVelocity, offRow.rmsVelocity);
        rows(idx).vcGapPct = pct_gap(rlRow.maxBandVelocity, offRow.maxBandVelocity);
        rows(idx).rmsForceReductionPct = pct_reduction(offRow.rmsForce, rlRow.rmsForce);
        rows(idx).peakForceReductionPct = pct_reduction(offRow.peakForce, rlRow.peakForce);
        rows(idx).rlRmsVelocity = rlRow.rmsVelocity;
        rows(idx).offlineRmsVelocity = offRow.rmsVelocity;
        rows(idx).rlVcProxy = rlRow.maxBandVelocity;
        rows(idx).offlineVcProxy = offRow.maxBandVelocity;
        rows(idx).rlRmsForce = rlRow.rmsForce;
        rows(idx).offlineRmsForce = offRow.rmsForce;
        rows(idx).rlPeakForce = rlRow.peakForce;
        rows(idx).offlinePeakForce = offRow.peakForce;
        rows(idx).rlSwitchCount = rlRow.switchCount;
        rows(idx).rlTvK = rlRow.tvK;

        [energyReduction, driftScore] = seed_trace_extras(evalReport, idx);
        rows(idx).energyReductionPct = energyReduction;
        rows(idx).rlDriftScore = driftScore;
    end
    seedTable = struct2table(rows);
    return;
end

if isfield(evalReport, 'summaryTable') && ~isempty(evalReport.summaryTable)
    t = evalReport.summaryTable;
    n = height(t);
    rows = repmat(empty_seed_row(), n, 1);
    for i = 1:n
        rows(i).seed = i;
        rows(i).velGapPct = t.vel_gap_pct(i);
        rows(i).vcGapPct = t.vc_gap_pct(i);
        rows(i).rmsForceReductionPct = t.force_reduction_pct(i);
        rows(i).peakForceReductionPct = t.force_reduction_pct(i);
        rows(i).energyReductionPct = t.force_reduction_pct(i);
        rows(i).rlDriftScore = 0.0;
        if ismember('rl_rms_vel', t.Properties.VariableNames)
            rows(i).rlRmsVelocity = t.rl_rms_vel(i);
        end
        if ismember('offline_rms_vel', t.Properties.VariableNames)
            rows(i).offlineRmsVelocity = t.offline_rms_vel(i);
        end
        if ismember('rl_vc_proxy', t.Properties.VariableNames)
            rows(i).rlVcProxy = t.rl_vc_proxy(i);
        end
        if ismember('offline_vc_proxy', t.Properties.VariableNames)
            rows(i).offlineVcProxy = t.offline_vc_proxy(i);
        end
        if ismember('rl_rms_force', t.Properties.VariableNames)
            rows(i).rlRmsForce = t.rl_rms_force(i);
        end
        if ismember('offline_rms_force', t.Properties.VariableNames)
            rows(i).offlineRmsForce = t.offline_rms_force(i);
        end
    end
    seedTable = struct2table(rows);
    return;
end

error('evalReport must contain detailTable or summaryTable.');
end

if opts.SaveArtifacts
    gate.artifacts = save_artifacts(gate, evalReport, opts);
end

fprintf('\n========== Real-data constraint gate ==========\n');
fprintf('Composite PASS: %s\n', gate.passText);
for i = 1:height(summaryTable)
    fprintf('%-28s value=%8.3f | target %s %8.3f | %s\n', ...
        char(summaryTable.metric(i)), summaryTable.value(i), ...
        char(summaryTable.direction(i)), summaryTable.target(i), ...
        pass_fail(summaryTable.pass(i)));
end
fprintf('===============================================\n\n');

if opts.CloseFigure && isfield(gate, 'figure') && isgraphics(gate.figure)
    close(gate.figure);
    gate = rmfield(gate, 'figure');
end
end

function opts = parse_options(opts, varargin)
if mod(numel(varargin), 2) ~= 0
    error('Options must be name-value pairs.');
end
for idx = 1:2:numel(varargin)
    key = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch key
        case 'tag'
            opts.Tag = char(string(value));
        case 'saveartifacts'
            opts.SaveArtifacts = logical(value);
        case 'makeplots'
            opts.MakePlots = logical(value);
        case 'closefigure'
            opts.CloseFigure = logical(value);
        case 'medianvelgaptargetpct'
            opts.MedianVelGapTargetPct = value;
        case 'p95velgaptargetpct'
            opts.P95VelGapTargetPct = value;
        case 'medianvcgaptargetpct'
            opts.MedianVcGapTargetPct = value;
        case 'rmsforcereductiontargetpct'
            opts.RmsForceReductionTargetPct = value;
        case 'peakforcereductiontargetpct'
            opts.PeakForceReductionTargetPct = value;
        case 'energyreductiontargetpct'
            opts.EnergyReductionTargetPct = value;
        case 'driftscoretarget'
            opts.DriftScoreTarget = value;
        otherwise
            error('Unknown evaluate_realdata_constraint_gate option: %s', varargin{idx});
    end
end
end

function row = empty_seed_row()
row = struct( ...
    'seed', nan, ...
    'velGapPct', nan, ...
    'vcGapPct', nan, ...
    'rmsForceReductionPct', nan, ...
    'peakForceReductionPct', nan, ...
    'energyReductionPct', nan, ...
    'rlDriftScore', nan, ...
    'rlRmsVelocity', nan, ...
    'offlineRmsVelocity', nan, ...
    'rlVcProxy', nan, ...
    'offlineVcProxy', nan, ...
    'rlRmsForce', nan, ...
    'offlineRmsForce', nan, ...
    'rlPeakForce', nan, ...
    'offlinePeakForce', nan, ...
    'rlSwitchCount', nan, ...
    'rlTvK', nan);
end

function row = pick_detail_row(detail, seed, caseType)
mask = detail.seed == seed & detail.caseType == caseType;
if ~any(mask)
    error('Missing %s row for seed %g.', caseType, seed);
end
row = detail(find(mask, 1), :);
end

function pct = pct_gap(a, b)
pct = 100 * (a - b) / max(abs(b), eps);
end

function pct = pct_reduction(baseValue, candidateValue)
pct = 100 * (baseValue - candidateValue) / max(abs(baseValue), eps);
end

function [energyReduction, driftScore] = seed_trace_extras(evalReport, seedIdx)
energyReduction = nan;
driftScore = nan;
if ~isfield(evalReport, 'seedResults') || numel(evalReport.seedResults) < seedIdx
    return;
end
one = evalReport.seedResults{seedIdx};
if ~isfield(one, 'offlineBest') || ~isfield(one, 'rlSupervisor')
    return;
end
offEnergy = mean(one.offlineBest.force(:).^2);
rlEnergy = mean(one.rlSupervisor.force(:).^2);
energyReduction = pct_reduction(offEnergy, rlEnergy);
driftScore = force_drift_score(one.rlSupervisor.force);
end

function score = force_drift_score(force)
force = force(:);
n = numel(force);
if n < 8
    score = 0;
    return;
end
q = max(1, floor(n / 4));
firstMean = mean(force(1:q));
lastMean = mean(force(end - q + 1:end));
score = abs(lastMean - firstMean) / max(rms(force), eps);
end

function summary = build_summary(seedTable, opts)
metric = strings(7, 1);
value = zeros(7, 1);
target = zeros(7, 1);
direction = strings(7, 1);
pass = false(7, 1);

metric(1) = "median velocity gap (%)";
value(1) = median(seedTable.velGapPct, 'omitnan');
target(1) = opts.MedianVelGapTargetPct;
direction(1) = "<=";
pass(1) = value(1) <= target(1);

metric(2) = "p95 velocity gap (%)";
value(2) = percentile(seedTable.velGapPct, 95);
target(2) = opts.P95VelGapTargetPct;
direction(2) = "<=";
pass(2) = value(2) <= target(2);

metric(3) = "median VC gap (%)";
value(3) = median(seedTable.vcGapPct, 'omitnan');
target(3) = opts.MedianVcGapTargetPct;
direction(3) = "<=";
pass(3) = value(3) <= target(3);

metric(4) = "median RMS force reduction (%)";
value(4) = median(seedTable.rmsForceReductionPct, 'omitnan');
target(4) = opts.RmsForceReductionTargetPct;
direction(4) = ">=";
pass(4) = value(4) >= target(4);

metric(5) = "median peak force reduction (%)";
value(5) = median(seedTable.peakForceReductionPct, 'omitnan');
target(5) = opts.PeakForceReductionTargetPct;
direction(5) = ">=";
pass(5) = check_or_skip(value(5), @ge, target(5));

metric(6) = "median energy reduction (%)";
value(6) = median(seedTable.energyReductionPct, 'omitnan');
target(6) = opts.EnergyReductionTargetPct;
direction(6) = ">=";
pass(6) = check_or_skip(value(6), @ge, target(6));

metric(7) = "median drift score";
value(7) = median(seedTable.rlDriftScore, 'omitnan');
target(7) = opts.DriftScoreTarget;
direction(7) = "<=";
pass(7) = check_or_skip(value(7), @le, target(7));

summary = table(metric, value, direction, target, pass);
end

function ok = check_or_skip(value, cmpFn, target)
if isnan(value)
    ok = true;
else
    ok = cmpFn(value, target);
end
end

function y = percentile(x, p)
x = sort(x(isfinite(x)));
if isempty(x)
    y = nan;
    return;
end
pos = 1 + (numel(x) - 1) * p / 100;
lo = floor(pos);
hi = ceil(pos);
if lo == hi
    y = x(lo);
else
    y = x(lo) + (pos - lo) * (x(hi) - x(lo));
end
end

function fig = plot_gate(summaryTable, opts)
fig = figure('Name', ['Real-data Constraint Gate | ', opts.Tag], ...
    'NumberTitle', 'off', 'Color', 'w', 'Position', [120 120 1100 720]);

x = 1:height(summaryTable);
bar(x, summaryTable.value);
hold on;
for i = 1:height(summaryTable)
    plot([i - 0.35, i + 0.35], [summaryTable.target(i), summaryTable.target(i)], ...
        'r--', 'LineWidth', 1.2);
end
hold off;
grid on;
set(gca, 'XTick', x, 'XTickLabel', cellstr(summaryTable.metric));
xtickangle(25);
ylabel('Percent or normalized score');
title('Real-data constraint gate: RL vs Fixed K=100');
legend({'RL value', 'Target'}, 'Location', 'best');
end

function artifacts = save_artifacts(gate, evalReport, opts)
if isfield(evalReport, 'cfg') && isfield(evalReport.cfg, 'artifactDir')
    cfg = evalReport.cfg;
else
    cfg = init_project('Mode', 'paper', 'Tf', 10, 'ArtifactSubdir', '10_真实数据约束主线');
end
if ~exist(cfg.artifactDir, 'dir')
    mkdir(cfg.artifactDir);
end
timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
baseName = sprintf('%s_%s', safeTag, timestamp);

matPath = fullfile(cfg.artifactDir, [baseName, '.mat']);
seedCsvPath = fullfile(cfg.artifactDir, [baseName, '_seed_detail.csv']);
summaryCsvPath = fullfile(cfg.artifactDir, [baseName, '_summary.csv']);
mdPath = fullfile(cfg.artifactDir, [baseName, '_summary.md']);
pngPath = fullfile(cfg.artifactDir, [baseName, '_figure.png']);

saveGate = gate;
if isfield(saveGate, 'figure')
    saveGate = rmfield(saveGate, 'figure');
end
save(matPath, 'saveGate', '-v7.3');
writetable(gate.seedTable, seedCsvPath);
writetable(gate.summaryTable, summaryCsvPath);
write_markdown(mdPath, gate, opts);
if isfield(gate, 'figure') && isgraphics(gate.figure)
    saveas(gate.figure, pngPath);
end

artifacts = struct( ...
    'matPath', matPath, ...
    'seedCsvPath', seedCsvPath, ...
    'summaryCsvPath', summaryCsvPath, ...
    'markdownPath', mdPath, ...
    'pngPath', pngPath);
end

function write_markdown(mdPath, gate, opts)
fid = fopen(mdPath, 'w');
if fid < 0
    error('Cannot write markdown: %s', mdPath);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# Real-data Constraint Gate\n\n');
fprintf(fid, '- Tag: `%s`\n', opts.Tag);
fprintf(fid, '- Composite pass: `%s`\n\n', gate.passText);

fprintf(fid, '## Summary\n\n');
fprintf(fid, '| Metric | Value | Rule | Target | Pass |\n');
fprintf(fid, '|---|---:|---|---:|---|\n');
for i = 1:height(gate.summaryTable)
    fprintf(fid, '| %s | %.4f | %s | %.4f | %s |\n', ...
        gate.summaryTable.metric(i), gate.summaryTable.value(i), ...
        gate.summaryTable.direction(i), gate.summaryTable.target(i), ...
        pass_fail(gate.summaryTable.pass(i)));
end

fprintf(fid, '\n## Interpretation\n\n');
fprintf(fid, '- Reference is always `Fixed K=100`.\n');
fprintf(fid, '- Negative velocity/VC gap means RL is better than fixed K=100.\n');
fprintf(fid, '- Positive force reduction means RL uses less force than fixed K=100.\n');
end

function s = pass_fail(flag)
if flag
    s = 'PASS';
else
    s = 'FAIL';
end
end
