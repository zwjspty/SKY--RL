function report = run_phase_d5_freeze_decision(varargin)
%RUN_PHASE_D5_FREEZE_DECISION Freeze/replace decision for drift-fix candidate.
%
% The decision compares two candidates under the same holdout mouth:
%   - baseline (current frozen candidate)
%   - candidate (new drift-fix candidate)
%
% Replacement gate:
%   1) both pass composite gate
%   2) candidate has better VC (lower VC gap)
%   3) candidate vel degradation <= VelTolerancePct
%   4) candidate force degradation <= ForceTolerancePct
%
% Example:
%   report = run_phase_d5_freeze_decision( ...
%       'CompareSummaryCsv', 'artifacts\phase_d3_candidate_compare_xxx_summary.csv', ...
%       'BaselineName', 'candidateA_50ms', ...
%       'CandidateName', 'candidateB_driftfix', ...
%       'Tag', 'phase_d5_candidateB_driftfix');

opts = default_options();
opts = parse_options(opts, varargin{:});

cfg = init_project('Mode', 'paper', 'ArtifactSubdir', '10_真实数据约束主线');
safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
compareCsv = resolve_compare_csv(opts.CompareSummaryCsv, cfg.artifactDir, cfg.projectRoot);
tbl = readtable(compareCsv);

[baselineRow, candidateRow] = pick_rows(tbl);
[baseMetrics, candMetrics] = extract_metrics(baselineRow, candidateRow);

decision = make_decision(baseMetrics, candMetrics, opts);

summaryTable = table( ...
    [string(opts.BaselineName); string(opts.CandidateName)], ...
    [baseMetrics.passComposite; candMetrics.passComposite], ...
    [baseMetrics.velGapPct; candMetrics.velGapPct], ...
    [baseMetrics.vcGapPct; candMetrics.vcGapPct], ...
    [baseMetrics.forceReductionPct; candMetrics.forceReductionPct], ...
    'VariableNames', {'candidate', 'passComposite', 'velGapPct', 'vcGapPct', 'forceReductionPct'});

phaseDir = cfg.artifactDir;
if ~exist(phaseDir, 'dir')
    mkdir(phaseDir);
end
timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
baseName = sprintf('%s_%s', safeTag, timestamp);

matPath = fullfile(phaseDir, [baseName, '.mat']);
csvPath = fullfile(phaseDir, [baseName, '_summary.csv']);
mdPath = fullfile(phaseDir, [baseName, '_summary.md']);
pngPath = fullfile(phaseDir, [baseName, '_figure.png']);
figPath = fullfile(phaseDir, [baseName, '_figure.fig']);

latestMatPath = fullfile(phaseDir, sprintf('%s_latest.mat', safeTag));
latestCsvPath = fullfile(phaseDir, sprintf('%s_latest_summary.csv', safeTag));
latestMdPath = fullfile(phaseDir, sprintf('%s_latest_summary.md', safeTag));
latestPngPath = fullfile(phaseDir, sprintf('%s_latest_figure.png', safeTag));
latestFigPath = fullfile(phaseDir, sprintf('%s_latest_figure.fig', safeTag));

writetable(summaryTable, csvPath);
writetable(summaryTable, latestCsvPath);
write_markdown(mdPath, opts, compareCsv, summaryTable, decision);
write_markdown(latestMdPath, opts, compareCsv, summaryTable, decision);

fig = make_plot(summaryTable, decision, safeTag);
saveas(fig, pngPath);
saveas(fig, latestPngPath);
savefig(fig, figPath);
savefig(fig, latestFigPath);
close(fig);

report = struct();
report.options = opts;
report.inputs = struct('compareSummaryCsv', compareCsv);
report.summaryTable = summaryTable;
report.decision = decision;
save(matPath, 'report', '-v7.3');
save(latestMatPath, 'report', '-v7.3');

report.artifactSummary = struct( ...
    'matPath', matPath, ...
    'csvPath', csvPath, ...
    'markdownPath', mdPath, ...
    'pngPath', pngPath, ...
    'figPath', figPath, ...
    'latestMatPath', latestMatPath, ...
    'latestCsvPath', latestCsvPath, ...
    'latestMarkdownPath', latestMdPath, ...
    'latestPngPath', latestPngPath, ...
    'latestFigPath', latestFigPath);

fprintf('\n================ Phase D5 freeze decision saved ================\n');
fprintf('Input compare CSV : %s\n', compareCsv);
fprintf('Recommended primary: %s\n', decision.recommendedPrimary);
fprintf('Decision reason    : %s\n', decision.reason);
fprintf('MAT: %s\n', matPath);
fprintf('CSV: %s\n', csvPath);
fprintf('MD : %s\n', mdPath);
fprintf('PNG: %s\n', pngPath);
fprintf('================================================================\n\n');
end

function opts = default_options()
opts = struct( ...
    'CompareSummaryCsv', '', ...
    'BaselineName', 'candidateA_50ms', ...
    'CandidateName', 'candidateB_driftfix', ...
    'VelTolerancePct', 5.0, ...
    'ForceTolerancePct', 3.0, ...
    'Tag', 'phase_d5_freeze_decision');
end

function opts = parse_options(opts, varargin)
if mod(numel(varargin), 2) ~= 0
    error('run_phase_d5_freeze_decision options must be name-value pairs.');
end
for idx = 1:2:numel(varargin)
    name = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch name
        case 'comparesummarycsv'
            opts.CompareSummaryCsv = char(string(value));
        case 'baselinename'
            opts.BaselineName = char(string(value));
        case 'candidatename'
            opts.CandidateName = char(string(value));
        case 'veltolerancepct'
            opts.VelTolerancePct = value;
        case 'forcetolerancepct'
            opts.ForceTolerancePct = value;
        case 'tag'
            opts.Tag = char(string(value));
        otherwise
            error('Unknown option: %s', varargin{idx});
    end
end
end

function compareCsv = resolve_compare_csv(csvArg, artifactDir, projectRoot)
if ~isempty(csvArg)
    if isfile(csvArg)
        compareCsv = csvArg;
        return;
    end
    alt = fullfile(artifactDir, csvArg);
    if isfile(alt)
        compareCsv = alt;
        return;
    end
    alt = fullfile(projectRoot, csvArg);
    if isfile(alt)
        compareCsv = alt;
        return;
    end
    [~, baseName, ext] = fileparts(csvArg);
    if isempty(ext)
        ext = '.csv';
    end
    hit = dir(fullfile(artifactDir, '**', [baseName, ext]));
    if ~isempty(hit)
        [~, idx] = max([hit.datenum]);
        compareCsv = fullfile(hit(idx).folder, hit(idx).name);
        return;
    end
    error(['CompareSummaryCsv not found: %s\n', ...
        'Please pass an existing summary CSV from D3/P1 to avoid accidental fallback.'], csvArg);
end

patterns = { ...
    'phase_d3_candidate_compare*_summary.csv', ...
    'phase_p1_cplus*_summary.csv'};
for i = 1:numel(patterns)
    files = dir(fullfile(artifactDir, '**', patterns{i}));
    if ~isempty(files)
        [~, idx] = max([files.datenum]);
        compareCsv = fullfile(files(idx).folder, files(idx).name);
        return;
    end
end
error('No compare summary CSV found (D3 or P1).');
end

function [baselineRow, candidateRow] = pick_rows(tbl)
names = tbl.Properties.VariableNames;

if ismember('caseName', names)
    key = lower(string(tbl.caseName));
else
    key = lower(string(tbl.variant));
end

idxBaseline = find(contains(key, "baseline") | contains(key, "frozen"), 1);
idxCandidate = find(~((1:height(tbl))' == idxBaseline), 1);

if isempty(idxBaseline)
    idxBaseline = 1;
end
if isempty(idxCandidate)
    idxCandidate = min(2, height(tbl));
end

baselineRow = tbl(idxBaseline, :);
candidateRow = tbl(idxCandidate, :);
end

function [base, cand] = extract_metrics(baseRow, candRow)
base = struct( ...
    'velGapPct', read_metric(baseRow, {'velGapPct', 'holdout_vel_gap_pct'}), ...
    'vcGapPct', read_metric(baseRow, {'vcGapPct', 'holdout_vc_gap_pct'}), ...
    'forceReductionPct', read_metric(baseRow, {'forceReductionPct', 'holdout_force_reduction_pct'}), ...
    'passComposite', logical(read_metric(baseRow, {'passComposite', 'holdout_pass'})));

cand = struct( ...
    'velGapPct', read_metric(candRow, {'velGapPct', 'holdout_vel_gap_pct'}), ...
    'vcGapPct', read_metric(candRow, {'vcGapPct', 'holdout_vc_gap_pct'}), ...
    'forceReductionPct', read_metric(candRow, {'forceReductionPct', 'holdout_force_reduction_pct'}), ...
    'passComposite', logical(read_metric(candRow, {'passComposite', 'holdout_pass'})));
end

function value = read_metric(row, candidates)
value = [];
for i = 1:numel(candidates)
    name = candidates{i};
    if ismember(name, row.Properties.VariableNames)
        value = row.(name)(1);
        return;
    end
end
error('Missing required metric column. Candidates: %s', strjoin(candidates, ', '));
end

function decision = make_decision(base, cand, opts)
decision = struct();
decision.basePass = base.passComposite;
decision.candidatePass = cand.passComposite;
decision.bothPass = base.passComposite && cand.passComposite;
decision.vcImproved = cand.vcGapPct < base.vcGapPct;
decision.velDegradePct = cand.velGapPct - base.velGapPct;
decision.forceDegradePct = base.forceReductionPct - cand.forceReductionPct;
decision.velTolerancePct = opts.VelTolerancePct;
decision.forceTolerancePct = opts.ForceTolerancePct;

decision.passReplaceGate = decision.bothPass && ...
    decision.vcImproved && ...
    (decision.velDegradePct <= opts.VelTolerancePct) && ...
    (decision.forceDegradePct <= opts.ForceTolerancePct);

if decision.passReplaceGate
    decision.recommendedPrimary = string(opts.CandidateName);
    decision.reason = sprintf(['Candidate improves VC and stays within replacement tolerances ', ...
        '(vel<=%.2f%%, force<=%.2f%%).'], opts.VelTolerancePct, opts.ForceTolerancePct);
else
    decision.recommendedPrimary = string(opts.BaselineName);
    if ~decision.bothPass
        decision.reason = 'At least one side fails composite gate; keep current frozen baseline.';
    elseif ~decision.vcImproved
        decision.reason = 'Candidate does not improve VC gap under holdout.';
    elseif decision.velDegradePct > opts.VelTolerancePct
        decision.reason = sprintf('Candidate vel degradation exceeds tolerance (%.2f%%).', opts.VelTolerancePct);
    else
        decision.reason = sprintf('Candidate force degradation exceeds tolerance (%.2f%%).', opts.ForceTolerancePct);
    end
end
end

function write_markdown(path, opts, compareCsv, tbl, decision)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to write markdown: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# Phase D5 Freeze and Replace Decision\n\n');
fprintf(fid, '- Compare source: `%s`\n', compareCsv);
fprintf(fid, '- Baseline: `%s`\n', opts.BaselineName);
fprintf(fid, '- Candidate: `%s`\n\n', opts.CandidateName);

fprintf(fid, '## Holdout Metrics\n\n');
fprintf(fid, '| Candidate | Composite | vel gap %% | VC gap %% | force reduction %% |\n');
fprintf(fid, '|---|---|---:|---:|---:|\n');
for i = 1:height(tbl)
    fprintf(fid, '| %s | %s | %.3f | %.3f | %.3f |\n', ...
        char(tbl.candidate(i)), pass_text(tbl.passComposite(i)), ...
        tbl.velGapPct(i), tbl.vcGapPct(i), tbl.forceReductionPct(i));
end

fprintf(fid, '\n## Replacement Gate\n\n');
fprintf(fid, '- both pass: `%s`\n', pass_text(decision.bothPass));
fprintf(fid, '- VC improved: `%s`\n', pass_text(decision.vcImproved));
fprintf(fid, '- vel degrade: `%.3f%%` (tol `<= %.3f%%`)\n', decision.velDegradePct, decision.velTolerancePct);
fprintf(fid, '- force degrade: `%.3f%%` (tol `<= %.3f%%`)\n', decision.forceDegradePct, decision.forceTolerancePct);
fprintf(fid, '- replace gate: `%s`\n\n', pass_text(decision.passReplaceGate));

fprintf(fid, '## Freeze Decision\n\n');
fprintf(fid, '- Recommended primary: `%s`\n', decision.recommendedPrimary);
fprintf(fid, '- Reason: %s\n', decision.reason);
end

function fig = make_plot(tbl, decision, safeTag)
fig = figure('Name', sprintf('Phase D5 Freeze Decision | %s', strrep(safeTag, '_', ' ')), ...
    'NumberTitle', 'off', 'Color', 'w', 'Position', [120 120 1200 740]);
x = 1:height(tbl);
labels = cellstr(tbl.candidate);

subplot(2,2,1);
bar(x, tbl.velGapPct);
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
xtickangle(15);
ylabel('vel gap %');
title('Holdout velocity gap');

subplot(2,2,2);
bar(x, tbl.vcGapPct);
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
xtickangle(15);
ylabel('VC gap %');
title('Holdout VC gap');

subplot(2,2,3);
bar(x, tbl.forceReductionPct);
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels);
xtickangle(15);
ylabel('force reduction %');
title('Holdout force reduction');

subplot(2,2,4);
axis off;
text(0.0, 0.85, sprintf('Replace gate: %s', pass_text(decision.passReplaceGate)), ...
    'FontWeight', 'bold', 'FontSize', 13);
text(0.0, 0.65, sprintf('both pass: %s', pass_text(decision.bothPass)), 'FontSize', 12);
text(0.0, 0.50, sprintf('VC improved: %s', pass_text(decision.vcImproved)), 'FontSize', 12);
text(0.0, 0.35, sprintf('vel degrade: %.2f%% (tol %.2f%%)', ...
    decision.velDegradePct, decision.velTolerancePct), 'FontSize', 12);
text(0.0, 0.20, sprintf('force degrade: %.2f%% (tol %.2f%%)', ...
    decision.forceDegradePct, decision.forceTolerancePct), 'FontSize', 12);
text(0.0, 0.05, sprintf('Recommended: %s', char(decision.recommendedPrimary)), ...
    'FontWeight', 'bold', 'FontSize', 12);
title('Decision');
end

function txt = pass_text(flag)
if flag
    txt = 'PASS';
else
    txt = 'FAIL';
end
end
