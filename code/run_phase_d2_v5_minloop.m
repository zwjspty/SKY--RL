function report = run_phase_d2_v5_minloop(varargin)
%RUN_PHASE_D2_V5_MINLOOP D2-v5 minimal closed-loop mainline.
%
% Locked mainline:
%   Recording231.mat + paper+lowpass + Simulink aligned + K=100 baseline lens
%
% Workflow:
%   1) Fixed-K family scan (evaluation only)
%   2) Main RL training with action set {75,85,100}
%   3) Single fallback branch if holdout fails screening gate
%   4) Two-level gate summary:
%      - screening gate: vel/VC <= 10%, force reduction >= 6%
%      - final gate: vel/VC <= 10%, force reduction >= 8%

opts = default_options();
opts = parse_options(opts, varargin{:});
validate_options(opts);

safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
if ~contains(lower(safeTag), 'd2v5_minloop_simaligned')
    safeTag = [safeTag, '_d2v5_minloop_simaligned'];
end

if opts.SkipFixedKScan
    fprintf('\n[D2-v5] Step 1/3: fixed-K family scan skipped by option.\n');
    scanReport = struct();
else
    fprintf('\n[D2-v5] Step 1/3: fixed-K family scan...\n');
    scanReport = run_phase_d2_fixed_k_scan( ...
        'DisturbanceDataPath', opts.DisturbanceDataPath, ...
        'KList', opts.KScanList, ...
        'ModeAnchors', opts.ModeAnchors, ...
        'SupervisorPeriod', opts.SupervisorPeriod, ...
        'Tf', opts.StageTf(end), ...
        'LongSeeds', opts.LongSeeds, ...
        'HoldoutSeeds', opts.HoldoutSeeds, ...
        'ScreenVelGapPct', opts.ScreenVelGapPct, ...
        'ScreenVcGapPct', opts.ScreenVcGapPct, ...
        'ScreenForceReductionPct', opts.ScreenForceReductionPct, ...
        'FinalVelGapPct', opts.FinalVelGapPct, ...
        'FinalVcGapPct', opts.FinalVcGapPct, ...
        'FinalForceReductionPct', opts.FinalForceReductionPct, ...
        'NormalizerProfile', opts.NormalizerProfile, ...
        'RewardScalingProfile', opts.RewardScalingProfile, ...
        'RebuildModel', opts.RebuildModelOnScan, ...
        'ForceActionStrictFixed', opts.ScanForceActionStrictFixed, ...
        'MakePlots', opts.MakeScanPlots, ...
        'SaveArtifacts', opts.SaveArtifacts, ...
        'CloseFigure', true, ...
        'Tag', [safeTag, '_fixedk_scan']);
end

fprintf('\n[D2-v5] Step 2/3: main training with action set [%s]...\n', num_list_text(opts.MainKList));
mainRun = run_one_training(opts, opts.MainKList, [safeTag, '_main']);
mainEval = extract_gate_metrics(mainRun);

fallbackTriggered = opts.EnableFallback && ( ...
    isnan(mainEval.holdoutVelGapPct) || ...
    isnan(mainEval.holdoutVcGapPct) || ...
    isnan(mainEval.holdoutForceReductionPct) || ...
    mainEval.holdoutVelGapPct > opts.ScreenVelGapPct || ...
    mainEval.holdoutVcGapPct > opts.ScreenVcGapPct || ...
    mainEval.holdoutForceReductionPct < opts.ScreenForceReductionPct);

fallbackRun = [];
fallbackEval = empty_gate_metrics();
if fallbackTriggered
    fprintf('\n[D2-v5] Step 3/3: fallback training with action set [%s] (triggered)\n', num_list_text(opts.FallbackKList));
    fallbackRun = run_one_training(opts, opts.FallbackKList, [safeTag, '_fallback']);
    fallbackEval = extract_gate_metrics(fallbackRun);
else
    fprintf('\n[D2-v5] Step 3/3: fallback skipped (main holdout passes screening trigger).\n');
end

if fallbackTriggered
    selectedLabel = "fallback";
    selectedRun = fallbackRun;
    selectedEval = fallbackEval;
else
    selectedLabel = "main";
    selectedRun = mainRun;
    selectedEval = mainEval;
end

report = struct();
report.options = opts;
report.safeTag = safeTag;
report.fixedKScan = scanReport;
report.mainRun = mainRun;
report.mainEval = mainEval;
report.fallbackTriggered = fallbackTriggered;
report.fallbackRun = fallbackRun;
report.fallbackEval = fallbackEval;
report.selectedLabel = selectedLabel;
report.selectedRun = selectedRun;
report.selectedEval = selectedEval;
report.summaryTable = build_summary_table(mainEval, fallbackEval, fallbackTriggered, selectedLabel, opts);
report.artifacts = struct();

if opts.SaveArtifacts
    cfgArtifact = init_project('ArtifactSubdir', '10_真实数据约束主线');
    timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
    baseName = sprintf('%s_%s', safeTag, timestamp);

    matPath = fullfile(cfgArtifact.artifactDir, [baseName, '.mat']);
    csvPath = fullfile(cfgArtifact.artifactDir, [baseName, '_summary.csv']);
    mdPath = fullfile(cfgArtifact.artifactDir, [baseName, '_summary.md']);
    pngPath = fullfile(cfgArtifact.artifactDir, [baseName, '_summary.png']);
    figPath = fullfile(cfgArtifact.artifactDir, [baseName, '_summary.fig']);

    save(matPath, 'report', '-v7.3');
    writetable(report.summaryTable, csvPath);
    write_summary_markdown(mdPath, report);

    fig = plot_summary(report);
    saveas(fig, pngPath);
    savefig(fig, figPath);
    if opts.CloseFigures
        close(fig);
    end

    latestMat = fullfile(cfgArtifact.artifactDir, [safeTag, '_latest.mat']);
    latestCsv = fullfile(cfgArtifact.artifactDir, [safeTag, '_latest_summary.csv']);
    latestMd = fullfile(cfgArtifact.artifactDir, [safeTag, '_latest_summary.md']);
    latestPng = fullfile(cfgArtifact.artifactDir, [safeTag, '_latest_summary.png']);
    latestFig = fullfile(cfgArtifact.artifactDir, [safeTag, '_latest_summary.fig']);
    save(latestMat, 'report', '-v7.3');
    writetable(report.summaryTable, latestCsv);
    write_summary_markdown(latestMd, report);
    if isgraphics(fig)
        saveas(fig, latestPng);
        savefig(fig, latestFig);
    end

    report.artifacts = struct( ...
        'matPath', matPath, ...
        'csvPath', csvPath, ...
        'markdownPath', mdPath, ...
        'pngPath', pngPath, ...
        'figPath', figPath, ...
        'latestMatPath', latestMat, ...
        'latestCsvPath', latestCsv, ...
        'latestMarkdownPath', latestMd, ...
        'latestPngPath', latestPng, ...
        'latestFigPath', latestFig);

    fprintf('\n================ D2-v5 minloop saved ================\n');
    fprintf('MAT : %s\n', matPath);
    fprintf('CSV : %s\n', csvPath);
    fprintf('MD  : %s\n', mdPath);
    fprintf('PNG : %s\n', pngPath);
    fprintf('======================================================\n\n');
end
end

function opts = default_options()
opts = struct( ...
    'DisturbanceDataPath', 'C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat', ...
    'ModeAnchors', [50 3.0 1.5; 100 2.1 1.5], ...
    'KScanList', [50 60 70 75 85 90 100], ...
    'MainKList', [75 85 100], ...
    'FallbackKList', [60 75 90 100], ...
    'StageTf', [2 5 10], ...
    'StageEpisodes', [30 100 240], ...
    'CriticWarmupEpisodes', [10 25 40], ...
    'SupervisorPeriod', 0.05, ...
    'NormalDwellSec', 0.30, ...
    'RescueDwellSec', 0.10, ...
    'UseGatePenalty', true, ...
    'GateLowLambda', 6.0, ...
    'GateMidLambda', 8.0, ...
    'GateBothBonus', 0.5, ...
    'GateThreshold', 1.12, ...
    'GateCap', 2.5, ...
    'GateEps', 1.0e-12, ...
    'RescueEnabled', true, ...
    'RescueTriggerSteps', 2, ...
    'SafeSteps', 4, ...
    'SafeMargin', 1.08, ...
    'ForceRatioThreshold', 0.72, ...
    'SwitchPenaltyRescueMultiplier', 0.25, ...
    'SwitchPenaltyDropMultiplier', 1.20, ...
    'LongSeeds', [1337 2337 3337], ...
    'HoldoutSeeds', [4441 4442 4443 4444 4445], ...
    'ScreenVelGapPct', 10.0, ...
    'ScreenVcGapPct', 10.0, ...
    'ScreenForceReductionPct', 6.0, ...
    'FinalVelGapPct', 10.0, ...
    'FinalVcGapPct', 10.0, ...
    'FinalForceReductionPct', 8.0, ...
    'NormalizerProfile', 'realdata_constraint_v2', ...
    'RewardScalingProfile', 'realdata_constraint_v2', ...
    'CfgOverrides', {{}}, ...
    'FixedBaselineBackend', 'simulink', ...
    'EnableFallback', true, ...
    'SkipFixedKScan', false, ...
    'ScanForceActionStrictFixed', true, ...
    'RebuildModelOnScan', true, ...
    'MakeTrainingPlots', false, ...
    'MakeLongEvalPlots', false, ...
    'MakeScanPlots', true, ...
    'SaveAgentEvery', 1000000000, ...
    'SaveArtifacts', true, ...
    'CloseFigures', true, ...
    'Tag', 'phase_d2_v5_minloop');
end

function opts = parse_options(opts, varargin)
if mod(numel(varargin), 2) ~= 0
    error('run_phase_d2_v5_minloop options must be name-value pairs.');
end
for i = 1:2:numel(varargin)
    key = lower(char(string(varargin{i})));
    val = varargin{i + 1};
    switch key
        case 'disturbancedatapath'
            opts.DisturbanceDataPath = char(string(val));
        case 'modeanchors'
            opts.ModeAnchors = val;
        case 'kscanlist'
            opts.KScanList = unique(val(:)', 'stable');
        case 'mainklist'
            opts.MainKList = unique(val(:)', 'stable');
        case 'fallbackklist'
            opts.FallbackKList = unique(val(:)', 'stable');
        case 'stagetf'
            opts.StageTf = val(:)';
        case 'stageepisodes'
            opts.StageEpisodes = val(:)';
        case 'criticwarmupepisodes'
            opts.CriticWarmupEpisodes = val(:)';
        case 'supervisorperiod'
            opts.SupervisorPeriod = val;
        case {'normaldwellsec', 'tdwellsec'}
            opts.NormalDwellSec = val;
        case 'rescuedwellsec'
            opts.RescueDwellSec = val;
        case 'usegatepenalty'
            opts.UseGatePenalty = logical(val);
        case 'gatelowlambda'
            opts.GateLowLambda = val;
        case 'gatemidlambda'
            opts.GateMidLambda = val;
        case 'gatebothbonus'
            opts.GateBothBonus = val;
        case 'gatethreshold'
            opts.GateThreshold = val;
        case 'gatecap'
            opts.GateCap = val;
        case 'gateeps'
            opts.GateEps = val;
        case 'rescueenabled'
            opts.RescueEnabled = logical(val);
        case 'rescuetriggersteps'
            opts.RescueTriggerSteps = val;
        case 'safesteps'
            opts.SafeSteps = val;
        case 'safemargin'
            opts.SafeMargin = val;
        case 'forceratiothreshold'
            opts.ForceRatioThreshold = val;
        case 'switchpenaltyrescuemultiplier'
            opts.SwitchPenaltyRescueMultiplier = val;
        case 'switchpenaltydropmultiplier'
            opts.SwitchPenaltyDropMultiplier = val;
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
        case 'cfgoverrides'
            opts.CfgOverrides = val;
        case 'fixedbaselinebackend'
            opts.FixedBaselineBackend = lower(char(string(val)));
        case 'enablefallback'
            opts.EnableFallback = logical(val);
        case 'skipfixedkscan'
            opts.SkipFixedKScan = logical(val);
        case 'scanforceactionstrictfixed'
            opts.ScanForceActionStrictFixed = logical(val);
        case 'rebuildmodelonscan'
            opts.RebuildModelOnScan = logical(val);
        case 'maketrainingplots'
            opts.MakeTrainingPlots = logical(val);
        case 'makelongevalplots'
            opts.MakeLongEvalPlots = logical(val);
        case 'makescanplots'
            opts.MakeScanPlots = logical(val);
        case 'saveagentevery'
            opts.SaveAgentEvery = val;
        case 'saveartifacts'
            opts.SaveArtifacts = logical(val);
        case 'closefigures'
            opts.CloseFigures = logical(val);
        case 'tag'
            opts.Tag = char(string(val));
        otherwise
            error('Unknown run_phase_d2_v5_minloop option: %s', varargin{i});
    end
end
end

function validate_options(opts)
if ~isfile(opts.DisturbanceDataPath)
    error('DisturbanceDataPath not found: %s', opts.DisturbanceDataPath);
end
if numel(opts.StageTf) ~= numel(opts.StageEpisodes)
    error('StageTf and StageEpisodes must have the same length.');
end
if ~(isscalar(opts.CriticWarmupEpisodes) || numel(opts.CriticWarmupEpisodes) == numel(opts.StageTf))
    error('CriticWarmupEpisodes must be scalar or match StageTf length.');
end
if any(opts.MainKList <= 0) || any(opts.FallbackKList <= 0) || any(opts.KScanList <= 0)
    error('K lists must contain positive values.');
end
if ~any(abs(opts.MainKList - 100.0) <= 1.0e-9)
    error('MainKList must include K=100.');
end
if ~any(abs(opts.FallbackKList - 100.0) <= 1.0e-9)
    error('FallbackKList must include K=100.');
end
if ~ismember(lower(char(string(opts.FixedBaselineBackend))), {'simulink', 'matlab'})
    error('FixedBaselineBackend must be ''simulink'' or ''matlab''.');
end
if ~iscell(opts.CfgOverrides)
    error('CfgOverrides must be a cell array.');
end
end

function runOut = run_one_training(opts, kList, tag)
modeTable = build_mode_table(kList, opts.ModeAnchors);
modeNames = arrayfun(@(k) sprintf('K=%.0f', k), kList, 'UniformOutput', false);
nominalFixed = [100; interp_lpf(100, opts.ModeAnchors); interp_hpf(100, opts.ModeAnchors)];

runOut = run_phase_d2_migration_training( ...
    'DisturbanceDataPath', opts.DisturbanceDataPath, ...
    'StageTf', opts.StageTf, ...
    'StageEpisodes', opts.StageEpisodes, ...
    'CriticWarmupEpisodes', opts.CriticWarmupEpisodes, ...
    'ModeTable', modeTable, ...
    'ModeNames', modeNames, ...
    'NominalFixed', nominalFixed, ...
    'OfflineBestPolicy', 'fixed_k', ...
    'OfflineBestFixedK', 100, ...
    'SupervisorPeriod', opts.SupervisorPeriod, ...
    'NormalDwellSec', opts.NormalDwellSec, ...
    'RescueDwellSec', opts.RescueDwellSec, ...
    'UseGatePenalty', opts.UseGatePenalty, ...
    'GateLowLambda', opts.GateLowLambda, ...
    'GateMidLambda', opts.GateMidLambda, ...
    'GateBothBonus', opts.GateBothBonus, ...
    'GateThreshold', opts.GateThreshold, ...
    'GateCap', opts.GateCap, ...
    'GateEps', opts.GateEps, ...
    'RescueEnabled', opts.RescueEnabled, ...
    'RescueTriggerSteps', opts.RescueTriggerSteps, ...
    'SafeSteps', opts.SafeSteps, ...
    'SafeMargin', opts.SafeMargin, ...
    'ForceRatioThreshold', opts.ForceRatioThreshold, ...
    'SwitchPenaltyRescueMultiplier', opts.SwitchPenaltyRescueMultiplier, ...
    'SwitchPenaltyDropMultiplier', opts.SwitchPenaltyDropMultiplier, ...
    'NormalizerProfile', opts.NormalizerProfile, ...
    'RewardScalingProfile', opts.RewardScalingProfile, ...
    'FixedBaselineBackend', opts.FixedBaselineBackend, ...
    'LongSeeds', opts.LongSeeds, ...
    'HoldoutSeeds', opts.HoldoutSeeds, ...
    'TargetVelGapPct', opts.ScreenVelGapPct, ...
    'TargetBandGapPct', opts.ScreenVcGapPct, ...
    'TargetForceReductionPct', opts.ScreenForceReductionPct, ...
    'SaveAgentEvery', opts.SaveAgentEvery, ...
    'SaveArtifacts', opts.SaveArtifacts, ...
    'CloseFigures', opts.CloseFigures, ...
    'MakeTrainingPlots', opts.MakeTrainingPlots, ...
    'MakeLongEvalPlots', opts.MakeLongEvalPlots, ...
    'CfgOverrides', opts.CfgOverrides, ...
    'Tag', tag);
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

function e = extract_gate_metrics(out)
e = empty_gate_metrics();
if isfield(out, 'longReport') && isfield(out.longReport, 'acceptanceSummary') && ~isempty(out.longReport.acceptanceSummary)
    a = out.longReport.acceptanceSummary;
    e.longVelGapPct = a.rlVelGapVsOfflinePct;
    e.longVcGapPct = a.rlBandGapVsOfflinePct;
    e.longForceReductionPct = a.rlForceReductionVsOfflinePct;
end
if isfield(out, 'holdoutReport') && isfield(out.holdoutReport, 'acceptanceSummary') && ~isempty(out.holdoutReport.acceptanceSummary)
    a = out.holdoutReport.acceptanceSummary;
    e.holdoutVelGapPct = a.rlVelGapVsOfflinePct;
    e.holdoutVcGapPct = a.rlBandGapVsOfflinePct;
    e.holdoutForceReductionPct = a.rlForceReductionVsOfflinePct;
end
end

function e = empty_gate_metrics()
e = struct( ...
    'longVelGapPct', nan, ...
    'longVcGapPct', nan, ...
    'longForceReductionPct', nan, ...
    'holdoutVelGapPct', nan, ...
    'holdoutVcGapPct', nan, ...
    'holdoutForceReductionPct', nan);
end

function tbl = build_summary_table(mainEval, fallbackEval, fallbackTriggered, selectedLabel, opts)
rows = {};
rows{end + 1, 1} = one_row("main", mainEval, opts); %#ok<AGROW>
if fallbackTriggered
    rows{end + 1, 1} = one_row("fallback", fallbackEval, opts); %#ok<AGROW>
end
tbl = struct2table([rows{:}]');
tbl.fallbackTriggered = repmat(logical(fallbackTriggered), height(tbl), 1);
tbl.selected = tbl.runLabel == selectedLabel;
end

function row = one_row(label, e, opts)
row = struct();
row.runLabel = string(label);
row.longVelGapPct = e.longVelGapPct;
row.longVcGapPct = e.longVcGapPct;
row.longForceReductionPct = e.longForceReductionPct;
row.holdoutVelGapPct = e.holdoutVelGapPct;
row.holdoutVcGapPct = e.holdoutVcGapPct;
row.holdoutForceReductionPct = e.holdoutForceReductionPct;
row.longScreenPass = gate_pass(e.longVelGapPct, e.longVcGapPct, e.longForceReductionPct, ...
    opts.ScreenVelGapPct, opts.ScreenVcGapPct, opts.ScreenForceReductionPct);
row.holdoutScreenPass = gate_pass(e.holdoutVelGapPct, e.holdoutVcGapPct, e.holdoutForceReductionPct, ...
    opts.ScreenVelGapPct, opts.ScreenVcGapPct, opts.ScreenForceReductionPct);
row.longFinalPass = gate_pass(e.longVelGapPct, e.longVcGapPct, e.longForceReductionPct, ...
    opts.FinalVelGapPct, opts.FinalVcGapPct, opts.FinalForceReductionPct);
row.holdoutFinalPass = gate_pass(e.holdoutVelGapPct, e.holdoutVcGapPct, e.holdoutForceReductionPct, ...
    opts.FinalVelGapPct, opts.FinalVcGapPct, opts.FinalForceReductionPct);
row.compositeScreenPass = logical(row.longScreenPass && row.holdoutScreenPass);
row.compositeFinalPass = logical(row.longFinalPass && row.holdoutFinalPass);
end

function tf = gate_pass(velGap, vcGap, forceReduction, velTh, vcTh, forceTh)
tf = ~isnan(velGap) && ~isnan(vcGap) && ~isnan(forceReduction) && ...
    (velGap <= velTh) && (vcGap <= vcTh) && (forceReduction >= forceTh);
end

function fig = plot_summary(report)
tbl = report.summaryTable;
labels = cellstr(tbl.runLabel);
x = 1:height(tbl);

fig = figure('Name', 'D2-v5 Minloop Summary', ...
    'NumberTitle', 'off', ...
    'Color', 'w', ...
    'Position', [100 80 1320 760]);

subplot(2, 2, 1);
bar(x, tbl.holdoutVelGapPct);
hold on;
yline(report.options.ScreenVelGapPct, '--', 'screen');
yline(report.options.FinalVelGapPct, '-.', 'final');
hold off;
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
ylabel('Holdout vel gap (%)');
title('Holdout velocity gap');

subplot(2, 2, 2);
bar(x, tbl.holdoutVcGapPct);
hold on;
yline(report.options.ScreenVcGapPct, '--', 'screen');
yline(report.options.FinalVcGapPct, '-.', 'final');
hold off;
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
ylabel('Holdout VC gap (%)');
title('Holdout VC gap');

subplot(2, 2, 3);
bar(x, tbl.holdoutForceReductionPct);
hold on;
yline(report.options.ScreenForceReductionPct, '--', 'screen');
yline(report.options.FinalForceReductionPct, '-.', 'final');
hold off;
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
ylabel('Holdout force reduction (%)');
title('Holdout force reduction');

subplot(2, 2, 4);
axis off;
text(0.0, 1.0, 'D2-v5 Decision', 'FontWeight', 'bold', 'FontSize', 12, 'VerticalAlignment', 'top');
text(0.0, 0.82, sprintf('Selected run: %s', char(report.selectedLabel)), 'FontSize', 11, 'VerticalAlignment', 'top');
text(0.0, 0.68, sprintf('Fallback triggered: %s', pass_fail(report.fallbackTriggered)), 'FontSize', 11, 'VerticalAlignment', 'top');
text(0.0, 0.54, sprintf('Mainline mouth: Recording231 + paper/lowpass + %s', report.options.FixedBaselineBackend), ...
    'FontSize', 10, 'VerticalAlignment', 'top');
text(0.0, 0.40, sprintf('Screen gate: vel/VC<=%.1f%%, force>=%.1f%%', ...
    report.options.ScreenVelGapPct, report.options.ScreenForceReductionPct), ...
    'FontSize', 10, 'VerticalAlignment', 'top');
text(0.0, 0.28, sprintf('Final gate: vel/VC<=%.1f%%, force>=%.1f%%', ...
    report.options.FinalVelGapPct, report.options.FinalForceReductionPct), ...
    'FontSize', 10, 'VerticalAlignment', 'top');
end

function write_summary_markdown(path, report)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to write markdown: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# D2-v5 最小闭环结果\n\n');
fprintf(fid, '- 主线口径: `Recording231.mat + paper+lowpass + %s + K=100主基准`\n', report.options.FixedBaselineBackend);
fprintf(fid, '- 固定K扫描: `%s`\n', mat2str(report.options.KScanList));
fprintf(fid, '- 主训练动作: `%s`\n', mat2str(report.options.MainKList));
fprintf(fid, '- 回退动作: `%s`\n', mat2str(report.options.FallbackKList));
fprintf(fid, '- 是否触发回退: `%s`\n', pass_fail(report.fallbackTriggered));
fprintf(fid, '- 选用分支: `%s`\n\n', char(report.selectedLabel));

fprintf(fid, '## Gate 阈值\n\n');
fprintf(fid, '- 筛选门: vel/VC <= %.2f%%, force reduction >= %.2f%%\n', ...
    report.options.ScreenVelGapPct, report.options.ScreenForceReductionPct);
fprintf(fid, '- 最终门: vel/VC <= %.2f%%, force reduction >= %.2f%%\n\n', ...
    report.options.FinalVelGapPct, report.options.FinalForceReductionPct);

tbl = report.summaryTable;
fprintf(fid, '## 结果汇总\n\n');
fprintf(fid, '| Run | long vel gap %% | long VC gap %% | long force red %% | holdout vel gap %% | holdout VC gap %% | holdout force red %% | selected |\n');
fprintf(fid, '|---|---:|---:|---:|---:|---:|---:|---|\n');
for i = 1:height(tbl)
    fprintf(fid, '| %s | %.2f | %.2f | %.2f | %.2f | %.2f | %.2f | %s |\n', ...
        char(tbl.runLabel(i)), ...
        tbl.longVelGapPct(i), tbl.longVcGapPct(i), tbl.longForceReductionPct(i), ...
        tbl.holdoutVelGapPct(i), tbl.holdoutVcGapPct(i), tbl.holdoutForceReductionPct(i), ...
        pass_fail(tbl.selected(i)));
end

fprintf(fid, '\n## 扫描产物\n\n');
if isfield(report.fixedKScan, 'artifacts') && isfield(report.fixedKScan.artifacts, 'aggregateCsvPath')
    fprintf(fid, '- Fixed-K aggregate CSV: `%s`\n', report.fixedKScan.artifacts.aggregateCsvPath);
end
if isfield(report.fixedKScan, 'artifacts') && isfield(report.fixedKScan.artifacts, 'markdownPath')
    fprintf(fid, '- Fixed-K summary MD: `%s`\n', report.fixedKScan.artifacts.markdownPath);
end
end

function out = pass_fail(flag)
if flag
    out = 'PASS';
else
    out = 'FAIL';
end
end

function s = num_list_text(v)
if isempty(v)
    s = '';
    return;
end
s = strjoin(arrayfun(@(x) sprintf('%.0f', x), v, 'UniformOutput', false), ',');
end
