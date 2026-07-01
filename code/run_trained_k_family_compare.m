function out = run_trained_k_family_compare(varargin)
%RUN_TRAINED_K_FAMILY_COMPARE
% Post-training comparison under one unified Simulink chain:
% Passive + Fixed K family + RL supervisor.
%
% Mainline mouth (locked):
%   Recording231.mat + paper + lowpass + Simulink aligned + Fixed K=100 lens.

opts = parse_opts(varargin{:});

projectRoot = fileparts(mfilename('fullpath'));
addpath(projectRoot);
addpath(fullfile(projectRoot, 'helpers'));

if isempty(opts.AgentPath)
    opts.AgentPath = resolve_default_agent_path(projectRoot);
end
if ~exist(opts.AgentPath, 'file')
    error('AgentPath not found: %s', opts.AgentPath);
end

loaded = load(opts.AgentPath, 'agent');
if ~isfield(loaded, 'agent') || isempty(loaded.agent)
    error('No variable named ''agent'' in file: %s', opts.AgentPath);
end
agent = loaded.agent;

[modeTable, modeNames] = build_mode_table(opts.KList, opts.ModeAnchors);
nominalFixed = [100; interp_lpf(100, opts.ModeAnchors); interp_hpf(100, opts.ModeAnchors)];

cfgArgs = { ...
    'Mode', 'paper', ...
    'PaperRlFilterMode', opts.FilterMode, ...
    'PaperRlModeTable', modeTable, ...
    'PaperBaselineFamilyTable', modeTable, ...
    'PaperModeNames', modeNames, ...
    'PaperNominalFixed', nominalFixed, ...
    'OfflineBestPolicy', 'fixed_k', ...
    'OfflineBestFixedK', 100.0, ...
    'DisturbanceType', 'real_data', ...
    'DisturbanceDataPath', opts.DisturbanceDataPath, ...
    'DisturbanceMatchRmsAccel', false, ...
    'SupervisorPeriod', opts.SupervisorPeriod, ...
    'NormalizerProfile', opts.NormalizerProfile, ...
    'RewardScalingProfile', opts.RewardScalingProfile, ...
    'ArtifactSubdir', opts.ArtifactSubdir, ...
    'Tf', opts.Tf, ...
    'EvaluationTransientSeconds', opts.TransientSeconds};
if ~isempty(opts.Seed)
    cfgArgs = [cfgArgs, {'EvaluationSeed', opts.Seed}]; %#ok<AGROW>
end

if opts.RebuildModel
    rebuild_supervisor_model(cfgArgs{:});
end
cfg = init_project(cfgArgs{:});
[groundDisturbance, disturbanceInfo] = generate_evaluation_disturbance(cfg, cfg.evaluation.seed);

series = cell(0, 1);

passive = simulate_baseline(cfg, groundDisturbance, 'passive');
passive.label = passive_label(opts);
series{end + 1, 1} = passive; %#ok<AGROW>

for idx = 1:size(modeTable, 1)
    kVal = modeTable(idx, 1);
    tr = evaluate_agent(agent, groundDisturbance, false, cfgArgs{:}, ...
        'ForceActionMode', idx, ...
        'ForceActionStrictFixed', opts.ForceActionStrictFixed, ...
        'LabelOverride', fixed_k_label(opts, kVal));
    series{end + 1, 1} = tr; %#ok<AGROW>
end

rlTrace = evaluate_agent(agent, groundDisturbance, false, cfgArgs{:}, ...
    'LabelOverride', 'RL supervisor');
series{end + 1, 1} = rlTrace;

results = struct();
results.seriesList = series;
results.vcReferenceTrace = series{1};
results.disturbanceInfo = disturbanceInfo;
results.comparisonMeta = struct( ...
    'fixedBaselineBackendRequested', lower(char(string(opts.FixedBaselineBackend))), ...
    'fixedBaselineBackend', lower(char(string(opts.FixedBaselineBackend))), ...
    'fixedBaselineSimulinkAligned', true);

fig = [];
if opts.MakePlots
    fig = plot_comparison(results, cfg, ...
        'Visible', opts.Visible, ...
        'PrintMetrics', true);
end

timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
artifactDir = fullfile(cfg.artifactDir);
if ~exist(artifactDir, 'dir')
    mkdir(artifactDir);
end
baseName = sprintf('%s_%s', opts.Tag, timestamp);
pngPath = fullfile(artifactDir, [baseName, '.png']);
figPath = fullfile(artifactDir, [baseName, '.fig']);
csvPath = fullfile(artifactDir, [baseName, '.csv']);
mdPath = fullfile(artifactDir, [baseName, '.md']);
matPath = fullfile(artifactDir, [baseName, '.mat']);

summaryTable = build_summary_table(series);
writetable(summaryTable, csvPath);
write_md_summary(mdPath, opts, modeTable, summaryTable, opts.AgentPath, pngPath, csvPath);

if opts.MakePlots && ~isempty(fig) && isgraphics(fig)
    saveas(fig, pngPath);
    savefig(fig, figPath);
    if opts.CloseFigure
        close(fig);
    end
end

save(matPath, 'results', 'cfg', 'opts', 'modeTable', 'modeNames', 'summaryTable', ...
    'pngPath', 'csvPath', 'mdPath', 'matPath', '-v7.3');

out = struct();
out.agentPath = opts.AgentPath;
out.modeTable = modeTable;
out.modeNames = modeNames;
out.summaryTable = summaryTable;
out.paths = struct( ...
    'png', pngPath, ...
    'fig', figPath, ...
    'csv', csvPath, ...
    'md', mdPath, ...
    'mat', matPath);

fprintf('\n================ Trained K-Family Compare saved ================\n');
fprintf('PNG: %s\n', pngPath);
fprintf('FIG: %s\n', figPath);
fprintf('CSV: %s\n', csvPath);
fprintf('MD : %s\n', mdPath);
fprintf('MAT: %s\n', matPath);
fprintf('=================================================================\n\n');
end

function opts = parse_opts(varargin)
opts = struct( ...
    'AgentPath', '', ...
    'KList', [5 10 30 50 75 85 100], ...
    'ModeAnchors', [50 3.0 1.5; 100 2.1 1.5], ...
    'LabelStyle', 'en', ...
    'FilterMode', 'lowpass', ...
    'Tf', 2.0, ...
    'TransientSeconds', 0.1, ...
    'Seed', [], ...
    'DisturbanceDataPath', 'C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat', ...
    'SupervisorPeriod', 0.05, ...
    'NormalizerProfile', 'realdata_constraint_v2', ...
    'RewardScalingProfile', 'realdata_constraint_v2', ...
    'FixedBaselineBackend', 'simulink', ...
    'ForceActionStrictFixed', true, ...
    'RebuildModel', true, ...
    'ArtifactSubdir', '10_真实数据约束主线', ...
    'MakePlots', true, ...
    'Visible', true, ...
    'CloseFigure', true, ...
    'Tag', 'trained_k_family_with_rl_simaligned');

if mod(numel(varargin), 2) ~= 0
    error('Options must be name-value pairs.');
end

for idx = 1:2:numel(varargin)
    key = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch key
        case 'agentpath'
            opts.AgentPath = char(string(value));
        case 'klist'
            opts.KList = unique(value(:)', 'stable');
        case 'modeanchors'
            opts.ModeAnchors = value;
        case 'labelstyle'
            opts.LabelStyle = lower(char(string(value)));
        case 'filtermode'
            opts.FilterMode = char(string(value));
        case 'tf'
            opts.Tf = value;
        case 'transientseconds'
            opts.TransientSeconds = value;
        case 'seed'
            opts.Seed = value;
        case 'disturbancedatapath'
            opts.DisturbanceDataPath = char(string(value));
        case 'supervisorperiod'
            opts.SupervisorPeriod = value;
        case 'normalizerprofile'
            opts.NormalizerProfile = char(string(value));
        case 'rewardscalingprofile'
            opts.RewardScalingProfile = char(string(value));
        case 'fixedbaselinebackend'
            opts.FixedBaselineBackend = lower(char(string(value)));
        case 'forceactionstrictfixed'
            opts.ForceActionStrictFixed = logical(value);
        case 'rebuildmodel'
            opts.RebuildModel = logical(value);
        case 'artifactsubdir'
            opts.ArtifactSubdir = char(string(value));
        case 'makeplots'
            opts.MakePlots = logical(value);
        case 'visible'
            opts.Visible = logical(value);
        case 'closefigure'
            opts.CloseFigure = logical(value);
        case 'tag'
            opts.Tag = char(string(value));
        otherwise
            error('Unknown option: %s', varargin{idx});
    end
end

if ~ismember(opts.FixedBaselineBackend, {'simulink', 'matlab'})
    error('FixedBaselineBackend must be simulink/matlab.');
end
if ~strcmp(opts.FixedBaselineBackend, 'simulink')
    warning('run_trained_k_family_compare enforces Simulink-aligned fixed baselines; override ignored.');
    opts.FixedBaselineBackend = 'simulink';
end
if ~isfile(opts.DisturbanceDataPath)
    error('DisturbanceDataPath not found: %s', opts.DisturbanceDataPath);
end
end

function label = passive_label(opts)
if strcmpi(opts.LabelStyle, 'cn')
    label = '被动';
else
    label = 'Passive';
end
end

function label = fixed_k_label(opts, kVal)
if strcmpi(opts.LabelStyle, 'cn')
    label = sprintf('固定 K=%.0f', kVal);
else
    label = sprintf('Fixed K=%.0f', kVal);
end
end

function agentPath = resolve_default_agent_path(projectRoot)
cand = dir(fullfile(projectRoot, 'artifacts', '**', '*_agent_latest.mat'));
if isempty(cand)
    cand = dir(fullfile(projectRoot, 'artifacts', '**', '*_agent_*.mat'));
end
if isempty(cand)
    error('No agent artifact found under artifacts/.');
end
[~, idx] = max([cand.datenum]);
agentPath = fullfile(cand(idx).folder, cand(idx).name);
end

function [modeTable, modeNames] = build_mode_table(kList, anchors)
kList = unique(kList(:)', 'stable');
modeTable = zeros(numel(kList), 3);
modeNames = cell(1, numel(kList));
for idx = 1:numel(kList)
    k = kList(idx);
    modeTable(idx, :) = [k, interp_lpf(k, anchors), interp_hpf(k, anchors)];
    modeNames{idx} = sprintf('K=%.0f', k);
end
end

function fLp = interp_lpf(k, anchors)
knownK = [1 5 10 30 50 100];
knownLp = [20.0 9.0 8.0 4.1 3.0 2.1];
if any(abs(knownK - k) <= 1.0e-9)
    fLp = knownLp(find(abs(knownK - k) <= 1.0e-9, 1));
    return;
end
if nargin < 2 || isempty(anchors)
    anchors = [50 3.0 1.5; 100 2.1 1.5];
end
kRef = unique([knownK(:); anchors(:, 1)]);
fRef = zeros(size(kRef));
for i = 1:numel(kRef)
    kk = kRef(i);
    m = find(abs(knownK - kk) <= 1.0e-9, 1);
    if ~isempty(m)
        fRef(i) = knownLp(m);
    else
        m2 = find(abs(anchors(:, 1) - kk) <= 1.0e-9, 1);
        fRef(i) = anchors(m2, 2);
    end
end
[kRef, order] = sort(kRef);
fRef = fRef(order);
fLp = exp(interp1(log(kRef), log(fRef), log(max(k, min(kRef))), 'linear', 'extrap'));
fLp = max(min(fLp, max(fRef)), min(fRef));
end

function fHp = interp_hpf(k, anchors)
if nargin < 2 || isempty(anchors)
    fHp = 1.5;
    return;
end
fHp = interp1(anchors(:, 1), anchors(:, 3), k, 'linear', 'extrap');
if ~isfinite(fHp)
    fHp = 1.5;
end
end

function tbl = build_summary_table(series)
n = numel(series);
caseId = strings(n, 1);
label = strings(n, 1);
kMedian = zeros(n, 1);
vcGrade = strings(n, 1);
bandVel = zeros(n, 1);
rmsAcc = zeros(n, 1);
rmsVel = zeros(n, 1);
rmsForce = zeros(n, 1);
peakForce = zeros(n, 1);
switchCount = zeros(n, 1);
tvK = zeros(n, 1);

for i = 1:n
    tr = series{i};
    caseId(i) = string(sprintf('case_%02d', i));
    label(i) = string(tr.label);
    kMedian(i) = median(tr.kTrace);
    vcGrade(i) = string(tr.vcMetrics.grade);
    bandVel(i) = tr.vcMetrics.maxBandRmsVelocity;
    rmsAcc(i) = tr.metrics.rmsAcc;
    rmsVel(i) = tr.metrics.rmsVelocity;
    rmsForce(i) = tr.metrics.rmsForce;
    peakForce(i) = tr.metrics.peakForce;
    switchCount(i) = tr.metrics.switchCount;
    tvK(i) = tr.metrics.tvK;
end

tbl = table(caseId, label, kMedian, vcGrade, bandVel, rmsAcc, rmsVel, rmsForce, peakForce, switchCount, tvK);
end

function write_md_summary(mdPath, opts, modeTable, summaryTable, agentPath, pngPath, csvPath)
fid = fopen(mdPath, 'w');
if fid < 0
    error('Cannot write markdown summary: %s', mdPath);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# Trained K-Family + RL Supervisor Compare\n\n');
fprintf(fid, '- Agent: `%s`\n', strrep(agentPath, '\', '/'));
fprintf(fid, '- FilterMode: `%s`\n', opts.FilterMode);
fprintf(fid, '- Tf: `%.3f s`\n', opts.Tf);
fprintf(fid, '- TransientSeconds: `%.3f s`\n', opts.TransientSeconds);
fprintf(fid, '- Disturbance: `%s`\n', strrep(opts.DisturbanceDataPath, '\', '/'));
fprintf(fid, '- FixedBaselineBackend: `%s`\n', opts.FixedBaselineBackend);
fprintf(fid, '- ForceActionStrictFixed: `%d`\n', double(opts.ForceActionStrictFixed));
if ~isempty(opts.Seed)
    fprintf(fid, '- Seed: `%d`\n', opts.Seed);
end

fprintf(fid, '\n## Mode Table\n\n');
fprintf(fid, '| K | fLp (Hz) | fHp (Hz) |\n');
fprintf(fid, '|---:|---:|---:|\n');
for i = 1:size(modeTable, 1)
    fprintf(fid, '| %.0f | %.3f | %.3f |\n', modeTable(i, 1), modeTable(i, 2), modeTable(i, 3));
end

fprintf(fid, '\n## Summary\n\n');
fprintf(fid, '| Label | K median | VC | Band vel | RMS acc | RMS vel | RMS force | Switches | TV(K) |\n');
fprintf(fid, '|---|---:|---|---:|---:|---:|---:|---:|---:|\n');
for i = 1:height(summaryTable)
    fprintf(fid, '| %s | %.3f | %s | %.6e | %.6e | %.6e | %.6e | %d | %.6e |\n', ...
        summaryTable.label(i), summaryTable.kMedian(i), summaryTable.vcGrade(i), ...
        summaryTable.bandVel(i), summaryTable.rmsAcc(i), summaryTable.rmsVel(i), ...
        summaryTable.rmsForce(i), summaryTable.switchCount(i), summaryTable.tvK(i));
end

fprintf(fid, '\n## Artifacts\n\n');
fprintf(fid, '- Figure PNG: `%s`\n', strrep(pngPath, '\', '/'));
fprintf(fid, '- Summary CSV: `%s`\n', strrep(csvPath, '\', '/'));
end
