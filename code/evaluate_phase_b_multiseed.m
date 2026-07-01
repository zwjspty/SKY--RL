function report = evaluate_phase_b_multiseed(agent, varargin)
%EVALUATE_PHASE_B_MULTISEED Evaluate one RL-supervisor over multiple seeds.
%
% This is the robustness check after Phase B training. It compares
% Passive / Nominal Fixed / Offline Best / RL-Supervisor using the same
% paper_psd disturbance family across multiple random seeds.
%
% Example:
%   report = evaluate_phase_b_multiseed(agent);
%   report = evaluate_phase_b_multiseed(agent, 'Seeds', 1001:1005, 'Tf', 2);

if nargin < 1 || isempty(agent)
    if evalin('base', 'exist(''agent'', ''var'')')
        agent = evalin('base', 'agent');
    else
        error('evaluate_phase_b_multiseed requires an agent input or a base workspace variable named agent.');
    end
end

opts = struct( ...
    'Seeds', [1234 2234 3234 4234 5234], ...
    'Tf', 2.0, ...
    'FixedBaselineBackend', 'simulink', ...
    'StrictCompositeGate', true, ...
    'TargetVelGapPct', 15.0, ...
    'TargetBandGapPct', 15.0, ...
    'TargetForceReductionPct', 25.0, ...
    'DisplayLabel', '', ...
    'MakePlots', true, ...
    'SaveArtifacts', true, ...
    'CloseFigure', false, ...
    'Tag', 'phase_b_multiseed');

cfgArgs = {};
idx = 1;
while idx <= numel(varargin)
    name = varargin{idx};
    value = varargin{idx + 1};
    switch lower(char(string(name)))
        case 'seeds'
            opts.Seeds = value(:)';
        case 'tf'
            opts.Tf = value;
        case 'fixedbaselinebackend'
            opts.FixedBaselineBackend = lower(char(string(value)));
        case 'strictcompositegate'
            opts.StrictCompositeGate = logical(value);
        case 'targetvelgappct'
            opts.TargetVelGapPct = value;
        case 'targetbandgappct'
            opts.TargetBandGapPct = value;
        case 'targetvcgappct'
            opts.TargetBandGapPct = value;
        case 'targetforcereductionpct'
            opts.TargetForceReductionPct = value;
        case 'displaylabel'
            opts.DisplayLabel = char(string(value));
        case 'makeplots'
            opts.MakePlots = logical(value);
        case 'saveartifacts'
            opts.SaveArtifacts = logical(value);
        case 'closefigure'
            opts.CloseFigure = logical(value);
        case 'tag'
            opts.Tag = char(string(value));
        otherwise
            cfgArgs = [cfgArgs, varargin(idx:idx + 1)]; %#ok<AGROW>
    end
    idx = idx + 2;
end

cfg = init_project(cfgArgs{:}, 'Tf', opts.Tf);
evalArgs = [cfgArgs, {'Tf', opts.Tf}];
requestedBackend = normalize_fixed_backend(opts.FixedBaselineBackend);
useSimulinkFixed = strcmp(requestedBackend, 'simulink') && strcmpi(cfg.supervisor.actionType, 'discrete_modes');
effectiveBackend = requestedBackend;
if strcmp(requestedBackend, 'simulink') && ~useSimulinkFixed
    effectiveBackend = 'matlab';
    warning('evaluate_phase_b_multiseed:backendFallback', ...
        ['FixedBaselineBackend=simulink requested, but fallback to matlab ', ...
        '(non-discrete action mode).']);
end

caseOrder = {'passive', 'nominalFixed', 'offlineBest', 'rlSupervisor'};
caseLabels = {'Passive', 'Nominal Fixed', 'Offline Best', 'RL-Supervisor'};
numSeeds = numel(opts.Seeds);
numCases = numel(caseOrder);

detailRows = cell(numSeeds * numCases, 1);
row = 0;
seedResults = cell(numSeeds, 1);
disturbanceInfo = cell(numSeeds, 1);

for seedIdx = 1:numSeeds
    seed = opts.Seeds(seedIdx);
    fprintf('Phase B multiseed evaluation %d/%d | seed %d\n', seedIdx, numSeeds, seed);
    [groundDisturbance, info] = generate_evaluation_disturbance(cfg, seed);
    disturbanceInfo{seedIdx} = info;

    one = struct();
    one.seed = seed;
    one.passive = simulate_baseline(cfg, groundDisturbance, 'passive');
    if useSimulinkFixed
        nominalModeIdx = resolve_mode_index(cfg.paper.rlModeTable, cfg.controller.nominalFixedSkyhook);
        one.nominalFixed = evaluate_agent(agent, groundDisturbance, false, evalArgs{:}, ...
            'ForceActionMode', nominalModeIdx, ...
            'LabelOverride', sprintf('Nominal Fixed Skyhook (K=%.2f)', cfg.paper.rlModeTable(nominalModeIdx, 1)));

        offlineBestMatlab = find_offline_best_skyhook(cfg, groundDisturbance);
        offlineModeIdx = resolve_mode_index(cfg.paper.rlModeTable, offlineBestMatlab.bestParams);
        one.offlineBest = evaluate_agent(agent, groundDisturbance, false, evalArgs{:}, ...
            'ForceActionMode', offlineModeIdx, ...
            'LabelOverride', sprintf('Offline Best Fixed (K=%.2f)', cfg.paper.rlModeTable(offlineModeIdx, 1)));
        one.offlineBest.bestParams = cfg.paper.rlModeTable(offlineModeIdx, :)';
        one.offlineBest.selectionPolicy = offlineBestMatlab.selectionPolicy;
    else
        one.nominalFixed = simulate_baseline(cfg, groundDisturbance, 'nominal_fixed');
        one.offlineBest = find_offline_best_skyhook(cfg, groundDisturbance);
    end
    one.rlSupervisor = evaluate_agent(agent, groundDisturbance, false, evalArgs{:});
    seedResults{seedIdx} = one;

    for caseIdx = 1:numCases
        trace = one.(caseOrder{caseIdx});
        row = row + 1;
        detailRows{row} = trace_to_row(seed, caseOrder{caseIdx}, caseLabels{caseIdx}, trace);
    end
end

detailRows = detailRows(1:row);
detailTable = rows_to_table(detailRows);
aggregateTable = aggregate_detail_table(detailTable, caseOrder, caseLabels);
acceptanceSummary = build_acceptance_summary(aggregateTable, opts);

report = struct();
report.options = opts;
report.cfg = cfg;
report.comparisonMeta = struct( ...
    'fixedBaselineBackendRequested', requestedBackend, ...
    'fixedBaselineBackend', effectiveBackend, ...
    'fixedBaselineSimulinkAligned', strcmp(effectiveBackend, 'simulink'));
report.seedResults = seedResults;
report.disturbanceInfo = disturbanceInfo;
report.detailTable = detailTable;
report.aggregateTable = aggregateTable;
report.acceptanceSummary = acceptanceSummary;

fprintf('\nPhase B-2 acceptance gate (multiseed):\n');
fprintf('  RL vel gap vs Offline Best   : %.2f%% (<= %.2f%% target)\n', ...
    acceptanceSummary.rlVelGapVsOfflinePct, acceptanceSummary.targetVelGapPct);
fprintf('  RL VC proxy gap vs Offline   : %.2f%% (<= %.2f%% target)\n', ...
    acceptanceSummary.rlBandGapVsOfflinePct, acceptanceSummary.targetBandGapPct);
fprintf('  RL force reduction vs Offline: %.2f%% (>= %.2f%% target)\n', ...
    acceptanceSummary.rlForceReductionVsOfflinePct, acceptanceSummary.targetForceReductionPct);
fprintf('  Composite gate               : %s\n', ternary_str(acceptanceSummary.passComposite));
fprintf('  Fixed baseline backend       : %s\n', effectiveBackend);

if opts.MakePlots
    report.figure = plot_multiseed_summary(aggregateTable, opts);
end

if opts.SaveArtifacts
    report.artifactSummary = save_multiseed_artifacts(report, agent, opts);
end
end

function row = trace_to_row(seed, caseType, caseLabel, trace)
row = struct();
row.seed = seed;
row.caseType = string(caseType);
row.caseLabel = string(caseLabel);
row.traceLabel = string(trace.label);
row.vcGrade = string(trace.vcMetrics.grade);
row.maxBandVelocity = trace.vcMetrics.maxBandRmsVelocity;
row.peakBandCenterHz = trace.vcMetrics.peakBandCenterHz;
row.rmsAcc = trace.metrics.rmsAcc;
row.rmsVelocity = trace.metrics.rmsVelocity;
row.rmsForce = trace.metrics.rmsForce;
row.peakForce = trace.metrics.peakForce;
row.switchCount = trace.metrics.switchCount;
row.switchRate = trace.metrics.switchRate;
row.tvK = trace.metrics.tvK;
row.k50DutyPct = duty_ratio_pct(trace, 50.0);
row.k100DutyPct = duty_ratio_pct(trace, 100.0);
if isfield(trace, 'fixedParams') && ~isempty(trace.fixedParams)
    row.kRepresentative = trace.fixedParams(1);
elseif isfield(trace, 'kTrace') && ~isempty(trace.kTrace)
    activeK = trace.kTrace(trace.kTrace > 0);
    if isempty(activeK)
        row.kRepresentative = nan;
    else
        row.kRepresentative = median(activeK);
    end
else
    row.kRepresentative = nan;
end
end

function tbl = rows_to_table(rows)
numRows = numel(rows);
seed = zeros(numRows, 1);
caseType = strings(numRows, 1);
caseLabel = strings(numRows, 1);
traceLabel = strings(numRows, 1);
vcGrade = strings(numRows, 1);
maxBandVelocity = zeros(numRows, 1);
peakBandCenterHz = zeros(numRows, 1);
rmsAcc = zeros(numRows, 1);
rmsVelocity = zeros(numRows, 1);
rmsForce = zeros(numRows, 1);
peakForce = zeros(numRows, 1);
switchCount = zeros(numRows, 1);
switchRate = zeros(numRows, 1);
tvK = zeros(numRows, 1);
kRepresentative = zeros(numRows, 1);
k50DutyPct = zeros(numRows, 1);
k100DutyPct = zeros(numRows, 1);

for idx = 1:numRows
    r = rows{idx};
    seed(idx) = r.seed;
    caseType(idx) = r.caseType;
    caseLabel(idx) = r.caseLabel;
    traceLabel(idx) = r.traceLabel;
    vcGrade(idx) = r.vcGrade;
    maxBandVelocity(idx) = r.maxBandVelocity;
    peakBandCenterHz(idx) = r.peakBandCenterHz;
    rmsAcc(idx) = r.rmsAcc;
    rmsVelocity(idx) = r.rmsVelocity;
    rmsForce(idx) = r.rmsForce;
    peakForce(idx) = r.peakForce;
    switchCount(idx) = r.switchCount;
    switchRate(idx) = r.switchRate;
    tvK(idx) = r.tvK;
    kRepresentative(idx) = r.kRepresentative;
    k50DutyPct(idx) = r.k50DutyPct;
    k100DutyPct(idx) = r.k100DutyPct;
end

tbl = table(seed, caseType, caseLabel, traceLabel, vcGrade, ...
    maxBandVelocity, peakBandCenterHz, rmsAcc, rmsVelocity, ...
    rmsForce, peakForce, switchCount, switchRate, tvK, ...
    k50DutyPct, k100DutyPct, kRepresentative);
end

function agg = aggregate_detail_table(detail, caseOrder, caseLabels)
numCases = numel(caseOrder);
caseType = strings(numCases, 1);
caseLabel = strings(numCases, 1);
meanBandVelocity = zeros(numCases, 1);
stdBandVelocity = zeros(numCases, 1);
meanRmsAcc = zeros(numCases, 1);
stdRmsAcc = zeros(numCases, 1);
meanRmsVelocity = zeros(numCases, 1);
stdRmsVelocity = zeros(numCases, 1);
meanRmsForce = zeros(numCases, 1);
stdRmsForce = zeros(numCases, 1);
meanPeakForce = zeros(numCases, 1);
meanSwitchCount = zeros(numCases, 1);
meanTvK = zeros(numCases, 1);
meanK50DutyPct = zeros(numCases, 1);
meanK100DutyPct = zeros(numCases, 1);
velImproveVsPassivePct = zeros(numCases, 1);
forceVsOfflineBestPct = zeros(numCases, 1);
accVsOfflineBestPct = zeros(numCases, 1);

for idx = 1:numCases
    mask = detail.caseType == string(caseOrder{idx});
    caseType(idx) = string(caseOrder{idx});
    caseLabel(idx) = string(caseLabels{idx});
    meanBandVelocity(idx) = mean(detail.maxBandVelocity(mask));
    stdBandVelocity(idx) = std(detail.maxBandVelocity(mask));
    meanRmsAcc(idx) = mean(detail.rmsAcc(mask));
    stdRmsAcc(idx) = std(detail.rmsAcc(mask));
    meanRmsVelocity(idx) = mean(detail.rmsVelocity(mask));
    stdRmsVelocity(idx) = std(detail.rmsVelocity(mask));
    meanRmsForce(idx) = mean(detail.rmsForce(mask));
    stdRmsForce(idx) = std(detail.rmsForce(mask));
    meanPeakForce(idx) = mean(detail.peakForce(mask));
    meanSwitchCount(idx) = mean(detail.switchCount(mask));
    meanTvK(idx) = mean(detail.tvK(mask));
    meanK50DutyPct(idx) = mean(detail.k50DutyPct(mask));
    meanK100DutyPct(idx) = mean(detail.k100DutyPct(mask));
end

passiveIdx = find(caseType == "passive", 1);
offlineIdx = find(caseType == "offlineBest", 1);
passiveVel = meanRmsVelocity(passiveIdx);
offlineForce = meanRmsForce(offlineIdx);
offlineAcc = meanRmsAcc(offlineIdx);

for idx = 1:numCases
    velImproveVsPassivePct(idx) = 100 * (passiveVel - meanRmsVelocity(idx)) / max(passiveVel, eps);
    forceVsOfflineBestPct(idx) = 100 * meanRmsForce(idx) / max(offlineForce, eps);
    accVsOfflineBestPct(idx) = 100 * (meanRmsAcc(idx) - offlineAcc) / max(offlineAcc, eps);
end

agg = table(caseType, caseLabel, meanBandVelocity, stdBandVelocity, ...
    meanRmsAcc, stdRmsAcc, meanRmsVelocity, stdRmsVelocity, ...
    meanRmsForce, stdRmsForce, meanPeakForce, meanSwitchCount, ...
    meanTvK, meanK50DutyPct, meanK100DutyPct, ...
    velImproveVsPassivePct, forceVsOfflineBestPct, ...
    accVsOfflineBestPct);
end

function fig = plot_multiseed_summary(aggregateTable, opts)
labels = cellstr(aggregateTable.caseLabel);
x = 1:height(aggregateTable);
displayLabel = resolve_display_label(opts);
displayTag = strrep(displayLabel, '_', '\_');
figureName = sprintf('Phase B Multiseed Summary | %s | Tf=%.3g s | seeds=%d', ...
    displayLabel, opts.Tf, numel(opts.Seeds));
fig = figure('Name', figureName, ...
    'NumberTitle', 'off', ...
    'Color', 'w', 'Position', [80 80 1280 760]);

subplot(2, 2, 1);
bar(x, aggregateTable.meanRmsAcc);
hold on;
errorbar(x, aggregateTable.meanRmsAcc, aggregateTable.stdRmsAcc, 'k.', 'LineWidth', 1.0);
hold off;
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
xtickangle(20);
ylabel('RMS acc (m/s^2)');
title(sprintf('Acceleration | %s', displayTag));

subplot(2, 2, 2);
bar(x, aggregateTable.meanRmsVelocity);
hold on;
errorbar(x, aggregateTable.meanRmsVelocity, aggregateTable.stdRmsVelocity, 'k.', 'LineWidth', 1.0);
hold off;
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
xtickangle(20);
ylabel('RMS velocity (m/s)');
title(sprintf('Velocity | %s', displayTag));

subplot(2, 2, 3);
bar(x, aggregateTable.meanRmsForce);
hold on;
errorbar(x, aggregateTable.meanRmsForce, aggregateTable.stdRmsForce, 'k.', 'LineWidth', 1.0);
hold off;
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
xtickangle(20);
ylabel('RMS force (N)');
title(sprintf('Control Effort | %s', displayTag));

subplot(2, 2, 4);
bar(x, aggregateTable.meanBandVelocity);
hold on;
errorbar(x, aggregateTable.meanBandVelocity, aggregateTable.stdBandVelocity, 'k.', 'LineWidth', 1.0);
hold off;
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
xtickangle(20);
ylabel('Max 1/3 octave velocity (m/s)');
title(sprintf('VC Proxy | %s', displayTag));
end

function artifactSummary = save_multiseed_artifacts(report, agent, opts)
cfg = report.cfg;
timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
baseName = sprintf('%s_%s', safeTag, timestamp);

matPath = fullfile(cfg.artifactDir, [baseName, '.mat']);
detailCsvPath = fullfile(cfg.artifactDir, [baseName, '_detail.csv']);
aggregateCsvPath = fullfile(cfg.artifactDir, [baseName, '_aggregate.csv']);
mdPath = fullfile(cfg.artifactDir, [baseName, '_summary.md']);
pngPath = fullfile(cfg.artifactDir, [baseName, '_figure.png']);
figPath = fullfile(cfg.artifactDir, [baseName, '_figure.fig']);

reportFigure = [];
if isfield(report, 'figure')
    reportFigure = report.figure;
    report = rmfield(report, 'figure');
end

save(matPath, 'report', 'agent', '-v7.3');
save(fullfile(cfg.artifactDir, [safeTag, '_latest.mat']), 'report', 'agent', '-v7.3');
writetable(report.detailTable, detailCsvPath);
writetable(report.aggregateTable, aggregateCsvPath);
writetable(report.detailTable, fullfile(cfg.artifactDir, [safeTag, '_latest_detail.csv']));
writetable(report.aggregateTable, fullfile(cfg.artifactDir, [safeTag, '_latest_aggregate.csv']));
write_multiseed_markdown(mdPath, report);
write_multiseed_markdown(fullfile(cfg.artifactDir, [safeTag, '_latest_summary.md']), report);

if ~isempty(reportFigure) && isgraphics(reportFigure)
    savefig(reportFigure, figPath);
    saveas(reportFigure, pngPath);
    savefig(reportFigure, fullfile(cfg.artifactDir, [safeTag, '_latest_figure.fig']));
    saveas(reportFigure, fullfile(cfg.artifactDir, [safeTag, '_latest_figure.png']));
    if opts.CloseFigure
        close(reportFigure);
    end
end

artifactSummary = struct();
artifactSummary.matPath = matPath;
artifactSummary.detailCsvPath = detailCsvPath;
artifactSummary.aggregateCsvPath = aggregateCsvPath;
artifactSummary.markdownPath = mdPath;
artifactSummary.pngPath = pngPath;

fprintf('\n================ Phase B multiseed artifacts saved ================\n');
fprintf('MAT       : %s\n', matPath);
fprintf('Detail CSV: %s\n', detailCsvPath);
fprintf('Agg CSV   : %s\n', aggregateCsvPath);
fprintf('MD        : %s\n', mdPath);
fprintf('PNG       : %s\n', pngPath);
fprintf('===================================================================\n\n');
end

function write_multiseed_markdown(path, report)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to open multiseed markdown summary for writing: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid));

fprintf(fid, '# Phase B Multiseed Evaluation\n\n');
fprintf(fid, '- Seeds: `%s`\n', mat2str(report.options.Seeds));
fprintf(fid, '- Tf: `%.3g s`\n\n', report.options.Tf);
fprintf(fid, '- Display label: `%s`\n\n', resolve_display_label(report.options));
fprintf(fid, '- Strict composite gate (vel+VC+force): `%d`\n\n', report.options.StrictCompositeGate);
if isfield(report, 'comparisonMeta') && isfield(report.comparisonMeta, 'fixedBaselineBackend')
    fprintf(fid, '- Fixed baseline backend: `%s`\n\n', report.comparisonMeta.fixedBaselineBackend);
end

tbl = report.aggregateTable;
fprintf(fid, '| Case | Band velocity mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |\n');
fprintf(fid, '|---|---:|---:|---:|---:|---:|---:|---:|\n');
for idx = 1:height(tbl)
    fprintf(fid, '| %s | %.6e | %.6e | %.6e | %.6e | %.2f%% | %.2f%% | %.2f%% |\n', ...
        char(tbl.caseLabel(idx)), tbl.meanBandVelocity(idx), ...
        tbl.meanRmsAcc(idx), tbl.meanRmsVelocity(idx), ...
        tbl.meanRmsForce(idx), tbl.velImproveVsPassivePct(idx), ...
        tbl.forceVsOfflineBestPct(idx), tbl.accVsOfflineBestPct(idx));
end
fprintf(fid, '\n| Case | Switch count mean | TV(K) mean | K=50 duty %% | K=100 duty %% |\n');
fprintf(fid, '|---|---:|---:|---:|---:|\n');
for idx = 1:height(tbl)
    fprintf(fid, '| %s | %.2f | %.6e | %.2f | %.2f |\n', ...
        char(tbl.caseLabel(idx)), tbl.meanSwitchCount(idx), tbl.meanTvK(idx), ...
        tbl.meanK50DutyPct(idx), tbl.meanK100DutyPct(idx));
end

if isfield(report, 'acceptanceSummary') && ~isempty(report.acceptanceSummary)
    a = report.acceptanceSummary;
    fprintf(fid, '\n## Phase B-2 Acceptance (Force-efficient near-best)\n\n');
    fprintf(fid, '- RL velocity gap vs Offline Best: `%.2f%%` (target `<= %.2f%%`) -> `%s`\n', ...
        a.rlVelGapVsOfflinePct, a.targetVelGapPct, pass_fail(a.passVelocityNearBest));
    fprintf(fid, '- RL VC-proxy gap vs Offline Best: `%.2f%%` (target `<= %.2f%%`) -> `%s`\n', ...
        a.rlBandGapVsOfflinePct, a.targetBandGapPct, pass_fail(a.passBandNearBest));
    fprintf(fid, '- RL force reduction vs Offline Best: `%.2f%%` (target `>= %.2f%%`) -> `%s`\n', ...
        a.rlForceReductionVsOfflinePct, a.targetForceReductionPct, pass_fail(a.passForceReduction));
    if isfield(a, 'strictCompositeGate') && a.strictCompositeGate
        fprintf(fid, '- Composite gate mode: `Strict (velocity + VC + force)`\n');
    else
        fprintf(fid, '- Composite gate mode: `Legacy (VC + force)`\n');
    end
    fprintf(fid, '- Composite gate -> `%s`\n', pass_fail(a.passComposite));
end

fprintf(fid, '\n## Interpretation Checklist\n\n');
fprintf(fid, '- If RL has lower `meanRmsVelocity` than Passive and is close to or better than the strongest fixed baseline, the velocity/VC proxy objective is working.\n');
fprintf(fid, '- If RL has much lower `meanRmsForce` than the strongest fixed baseline, the supervisor has a meaningful control-effort advantage.\n');
fprintf(fid, '- If RL has higher `meanRmsAcc` than the strongest fixed baseline, this is not automatic failure; interpret it as a multi-objective tradeoff that must be reported explicitly.\n');
end

function out = resolve_display_label(opts)
out = '';
if isfield(opts, 'DisplayLabel')
    out = strtrim(char(string(opts.DisplayLabel)));
end
if isempty(out)
    out = simplify_tag(char(string(opts.Tag)));
end
if isempty(out)
    out = 'Phase B Multiseed';
end
end

function out = simplify_tag(tag)
out = strtrim(char(string(tag)));
if isempty(out)
    return;
end
out = strrep(out, '_', ' ');
out = regexprep(out, '\s+', ' ');
end

function text = pass_fail(flag)
if flag
    text = 'PASS';
else
    text = 'FAIL';
end
end

function text = ternary_str(flag)
if flag
    text = 'PASS';
else
    text = 'FAIL';
end
end

function acceptance = build_acceptance_summary(aggregateTable, opts)
acceptance = struct();
acceptance.targetVelGapPct = opts.TargetVelGapPct;
acceptance.targetBandGapPct = opts.TargetBandGapPct;
acceptance.targetForceReductionPct = opts.TargetForceReductionPct;
acceptance.rlVelGapVsOfflinePct = nan;
acceptance.rlBandGapVsOfflinePct = nan;
acceptance.rlForceReductionVsOfflinePct = nan;
acceptance.passVelocityNearBest = false;
acceptance.passBandNearBest = false;
acceptance.passForceReduction = false;
acceptance.passComposite = false;

idxOffline = find(aggregateTable.caseType == "offlineBest", 1);
idxRl = find(aggregateTable.caseType == "rlSupervisor", 1);
if isempty(idxOffline) || isempty(idxRl)
    return;
end

offlineVel = aggregateTable.meanRmsVelocity(idxOffline);
offlineBand = aggregateTable.meanBandVelocity(idxOffline);
offlineForce = aggregateTable.meanRmsForce(idxOffline);
rlVel = aggregateTable.meanRmsVelocity(idxRl);
rlBand = aggregateTable.meanBandVelocity(idxRl);
rlForce = aggregateTable.meanRmsForce(idxRl);

acceptance.rlVelGapVsOfflinePct = 100 * (rlVel - offlineVel) / max(offlineVel, eps);
acceptance.rlBandGapVsOfflinePct = 100 * (rlBand - offlineBand) / max(offlineBand, eps);
acceptance.rlForceReductionVsOfflinePct = 100 * (offlineForce - rlForce) / max(offlineForce, eps);

acceptance.passVelocityNearBest = acceptance.rlVelGapVsOfflinePct <= acceptance.targetVelGapPct;
acceptance.passBandNearBest = acceptance.rlBandGapVsOfflinePct <= acceptance.targetBandGapPct;
acceptance.passForceReduction = acceptance.rlForceReductionVsOfflinePct >= acceptance.targetForceReductionPct;
if opts.StrictCompositeGate
    acceptance.passComposite = acceptance.passVelocityNearBest && acceptance.passBandNearBest && acceptance.passForceReduction;
else
    acceptance.passComposite = acceptance.passBandNearBest && acceptance.passForceReduction;
end
acceptance.strictCompositeGate = logical(opts.StrictCompositeGate);
end

function backend = normalize_fixed_backend(value)
backend = lower(strtrim(char(string(value))));
if isempty(backend)
    backend = 'simulink';
end
if ~ismember(backend, {'simulink', 'matlab'})
    error('FixedBaselineBackend must be ''simulink'' or ''matlab''.');
end
end

function idx = resolve_mode_index(modeTable, params)
if isempty(modeTable)
    idx = 1;
    return;
end

params = params(:)';
if numel(params) < 3
    params(3) = 0;
end

weights = [1.0, 0.05, 0.05];
dist = abs(modeTable(:, 1) - params(1)) * weights(1) + ...
    abs(modeTable(:, 2) - params(2)) * weights(2) + ...
    abs(modeTable(:, 3) - params(3)) * weights(3);
[~, idx] = min(dist);
end

function pct = duty_ratio_pct(trace, targetK)
pct = 0.0;
if ~isfield(trace, 'kTrace') || isempty(trace.kTrace)
    return;
end
kTrace = trace.kTrace(:);
tol = 1.0e-9;
mask = abs(kTrace - targetK) <= tol;
pct = 100.0 * mean(mask);
end
