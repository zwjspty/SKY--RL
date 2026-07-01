function artifactSummary = save_phase_b_results(results, varargin)
%SAVE_PHASE_B_RESULTS Save Phase B RL-supervisor comparison artifacts.
%
% Usage:
%   artifactSummary = save_phase_b_results(results)
%   artifactSummary = save_phase_b_results(results, 'Cfg', cfg, ...
%       'Agent', agent, 'TrainingStats', trainingStats)

opts = struct( ...
    'Cfg', [], ...
    'Agent', [], ...
    'TrainingStats', [], ...
    'Timestamp', '', ...
    'Tag', 'phase_b_rl_supervisor', ...
    'CloseFigure', false, ...
    'FigureVisible', true, ...
    'PrintMetrics', true);

idx = 1;
while idx <= numel(varargin)
    name = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch name
        case 'cfg'
            opts.Cfg = value;
        case 'agent'
            opts.Agent = value;
        case 'trainingstats'
            opts.TrainingStats = value;
        case 'timestamp'
            opts.Timestamp = char(string(value));
        case 'tag'
            opts.Tag = char(string(value));
        case 'closefigure'
            opts.CloseFigure = logical(value);
        case 'figurevisible'
            opts.FigureVisible = logical(value);
        case 'printmetrics'
            opts.PrintMetrics = logical(value);
        otherwise
            error('Unknown save_phase_b_results option: %s', varargin{idx});
    end
    idx = idx + 2;
end

if isempty(opts.Cfg)
    cfg = init_project;
else
    cfg = opts.Cfg;
end

if isempty(opts.Timestamp)
    timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
else
    timestamp = opts.Timestamp;
end

if ~exist(cfg.artifactDir, 'dir')
    mkdir(cfg.artifactDir);
end

safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
baseName = sprintf('%s_%s', safeTag, timestamp);

summaryTable = build_phase_b_summary_table(results);
results.phaseBSummaryTable = summaryTable;

matPath = fullfile(cfg.artifactDir, [baseName, '.mat']);
csvPath = fullfile(cfg.artifactDir, [baseName, '_summary.csv']);
mdPath = fullfile(cfg.artifactDir, [baseName, '_summary.md']);
figPath = fullfile(cfg.artifactDir, [baseName, '_figure.fig']);
pngPath = fullfile(cfg.artifactDir, [baseName, '_figure.png']);

agent = opts.Agent; %#ok<NASGU>
trainingStats = opts.TrainingStats; %#ok<NASGU>
save(matPath, 'results', 'cfg', 'agent', 'trainingStats', 'summaryTable', '-v7.3');
save(fullfile(cfg.artifactDir, [safeTag, '_latest.mat']), ...
    'results', 'cfg', 'agent', 'trainingStats', 'summaryTable', '-v7.3');

writetable(summaryTable, csvPath);
writetable(summaryTable, fullfile(cfg.artifactDir, [safeTag, '_latest_summary.csv']));
write_phase_b_markdown(mdPath, results, summaryTable);
write_phase_b_markdown(fullfile(cfg.artifactDir, [safeTag, '_latest_summary.md']), results, summaryTable);

fig = plot_comparison(results, cfg, ...
    'Visible', opts.FigureVisible, ...
    'PrintMetrics', opts.PrintMetrics);
savefig(fig, figPath);
saveas(fig, pngPath);
savefig(fig, fullfile(cfg.artifactDir, [safeTag, '_latest_figure.fig']));
saveas(fig, fullfile(cfg.artifactDir, [safeTag, '_latest_figure.png']));
if opts.CloseFigure
    close(fig);
end

artifactSummary = struct();
artifactSummary.matPath = matPath;
artifactSummary.csvPath = csvPath;
artifactSummary.markdownPath = mdPath;
artifactSummary.figurePath = figPath;
artifactSummary.pngPath = pngPath;
artifactSummary.summaryTable = summaryTable;

fprintf('\n================ Phase B artifacts saved ================\n');
fprintf('MAT: %s\n', matPath);
fprintf('CSV: %s\n', csvPath);
fprintf('MD : %s\n', mdPath);
fprintf('PNG: %s\n', pngPath);
fprintf('=========================================================\n\n');
end

function summaryTable = build_phase_b_summary_table(results)
fieldOrder = {'passive', 'nominalFixed', 'offlineBest', 'rlSupervisor'};
series = {};
caseType = strings(0, 1);
for idx = 1:numel(fieldOrder)
    fieldName = fieldOrder{idx};
    if isfield(results, fieldName)
        series{end + 1} = results.(fieldName); %#ok<AGROW>
        caseType(end + 1, 1) = string(fieldName); %#ok<AGROW>
    end
end

numRows = numel(series);
caseName = strings(numRows, 1);
kRepresentative = nan(numRows, 1);
vcGrade = strings(numRows, 1);
maxBandVelocity = nan(numRows, 1);
rmsAcc = nan(numRows, 1);
rmsVelocity = nan(numRows, 1);
rmsForce = nan(numRows, 1);
peakForce = nan(numRows, 1);
switchCount = nan(numRows, 1);
switchRate = nan(numRows, 1);
tvK = nan(numRows, 1);
velImproveVsPassivePct = nan(numRows, 1);
forceVsOfflineBestPct = nan(numRows, 1);
accVsOfflineBestPct = nan(numRows, 1);

passiveVel = get_metric(results, 'passive', 'rmsVelocity');
offlineForce = get_metric(results, 'offlineBest', 'rmsForce');
offlineAcc = get_metric(results, 'offlineBest', 'rmsAcc');

for row = 1:numRows
    trace = series{row};
    metrics = trace.metrics;
    vc = trace.vcMetrics;
    caseName(row) = string(trace.label);
    vcGrade(row) = string(vc.grade);
    maxBandVelocity(row) = vc.maxBandRmsVelocity;
    rmsAcc(row) = metrics.rmsAcc;
    rmsVelocity(row) = metrics.rmsVelocity;
    rmsForce(row) = metrics.rmsForce;
    peakForce(row) = metrics.peakForce;
    switchCount(row) = metrics.switchCount;
    switchRate(row) = metrics.switchRate;
    tvK(row) = metrics.tvK;
    if isfield(trace, 'fixedParams') && ~isempty(trace.fixedParams)
        kRepresentative(row) = trace.fixedParams(1);
    elseif isfield(trace, 'kTrace') && ~isempty(trace.kTrace)
        nonzeroK = trace.kTrace(trace.kTrace > 0);
        if ~isempty(nonzeroK)
            kRepresentative(row) = median(nonzeroK);
        end
    end
    velImproveVsPassivePct(row) = 100 * (passiveVel - metrics.rmsVelocity) / max(passiveVel, eps);
    forceVsOfflineBestPct(row) = 100 * metrics.rmsForce / max(offlineForce, eps);
    accVsOfflineBestPct(row) = 100 * (metrics.rmsAcc - offlineAcc) / max(offlineAcc, eps);
end

summaryTable = table(caseType, caseName, kRepresentative, vcGrade, ...
    maxBandVelocity, rmsAcc, rmsVelocity, rmsForce, peakForce, ...
    switchCount, switchRate, tvK, velImproveVsPassivePct, ...
    forceVsOfflineBestPct, accVsOfflineBestPct);
end

function value = get_metric(results, fieldName, metricName)
value = nan;
if isfield(results, fieldName)
    value = results.(fieldName).metrics.(metricName);
end
end

function write_phase_b_markdown(path, results, summaryTable)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to open markdown summary for writing: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# Phase B RL-Supervisor Summary\n\n');
if isfield(results, 'disturbanceInfo')
    info = results.disturbanceInfo;
    fprintf(fid, '- Disturbance: `%s`\n', info.type);
    fprintf(fid, '- Disturbance RMS: `%.6e`\n', info.actualRms);
    if isfield(info, 'bandHz')
        fprintf(fid, '- Band: `[%.3g %.3g] Hz`\n', info.bandHz(1), info.bandHz(2));
    end
end
fprintf(fid, '\n');

fprintf(fid, '| Case | VC | RMS acc | RMS vel | RMS force | Peak force | Switches | TV(K) | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |\n');
fprintf(fid, '|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|\n');
for row = 1:height(summaryTable)
    fprintf(fid, '| %s | %s | %.6e | %.6e | %.6e | %.6e | %.0f | %.6e | %.2f%% | %.2f%% | %.2f%% |\n', ...
        char(summaryTable.caseName(row)), char(summaryTable.vcGrade(row)), ...
        summaryTable.rmsAcc(row), summaryTable.rmsVelocity(row), ...
        summaryTable.rmsForce(row), summaryTable.peakForce(row), ...
        summaryTable.switchCount(row), summaryTable.tvK(row), ...
        summaryTable.velImproveVsPassivePct(row), ...
        summaryTable.forceVsOfflineBestPct(row), ...
        summaryTable.accVsOfflineBestPct(row));
end

fprintf(fid, '\n## Interpretation Notes\n\n');
fprintf(fid, '- Phase B does not require RL to beat fixed `K=100` on every metric.\n');
fprintf(fid, '- If RL achieves comparable velocity/VC performance with clearly lower control effort, it is a meaningful supervisor result.\n');
fprintf(fid, '- Always validate with multiseed and longer-horizon tests; do not conclude from a single short episode.\n');
end
