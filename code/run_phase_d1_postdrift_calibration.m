function report = run_phase_d1_postdrift_calibration(varargin)
%RUN_PHASE_D1_POSTDRIFT_CALIBRATION Real-data D1-v2 calibration.
%
% D1-v2 is calibration only. It does not train an agent and does not use an
% old agent as the pass/fail criterion. The pass/fail gate checks whether
% the real-data feature scales, reward balance, and profile wiring are
% trustworthy enough for D2-v2 training.

opts = default_options();
opts = parse_options(opts, varargin{:});

cfgArgs = build_cfg_args(opts);
cfg = init_project(cfgArgs{:});
phaseDir = cfg.artifactDir;
if ~exist(phaseDir, 'dir')
    mkdir(phaseDir);
end

if opts.RebuildModel
    rebuild_supervisor_model();
end

fprintf('\n[Phase D1-v2] Real-data calibration only. No training will be run.\n');
fprintf('[Phase D1-v2] Fixed baseline backend: %s\n', opts.CalibrationBackend);
fprintf('[Phase D1-v2] Normalizer profile: %s\n', cfg.normalizer.profile);
fprintf('[Phase D1-v2] Reward profile: %s\n\n', cfg.reward.scalingProfile);

placeholderAgent = [];
if strcmpi(opts.CalibrationBackend, 'simulink')
    placeholderAgent = resolve_placeholder_agent(cfg, opts);
end

[featureTable, sliceTable, psdExample] = collect_realdata_calibration_stats( ...
    cfg, cfgArgs, opts, placeholderAgent);
[profileTable, rewardProfileTable] = profile_tables_from_cfg(cfg);
normStatsTable = build_normalized_feature_stats(featureTable, profileTable);
rewardBalanceTable = build_reward_balance_table(featureTable, profileTable, rewardProfileTable);
gateSummary = build_d1_gate_summary(featureTable, sliceTable, normStatsTable, ...
    rewardBalanceTable, profileTable, rewardProfileTable, cfg, cfgArgs, opts);

diagnosticReport = [];
if opts.RunDiagnosticAgent
    diagnosticReport = run_agent_diagnostic(opts, cfgArgs);
end

timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
baseName = sprintf('%s_%s', safeTag, timestamp);

paths = struct();
paths.matPath = fullfile(phaseDir, [baseName, '.mat']);
paths.featureStatsCsvPath = fullfile(phaseDir, [baseName, '_feature_stats.csv']);
paths.sliceStatsCsvPath = fullfile(phaseDir, [baseName, '_slice_stats.csv']);
paths.rewardBalanceCsvPath = fullfile(phaseDir, [baseName, '_reward_balance.csv']);
paths.markdownPath = fullfile(phaseDir, [baseName, '_summary.md']);
paths.pngPath = fullfile(phaseDir, [baseName, '_figure.png']);
paths.figPath = fullfile(phaseDir, [baseName, '_figure.fig']);
paths.profileMatPath = fullfile(phaseDir, 'normalizer_realdata_constraint_v2.mat');

writetable(featureTable, paths.featureStatsCsvPath);
writetable(sliceTable, paths.sliceStatsCsvPath);
writetable(rewardBalanceTable, paths.rewardBalanceCsvPath);

fig = plot_d1_v2_summary(psdExample, normStatsTable, rewardBalanceTable, gateSummary, opts);
savefig(fig, paths.figPath);
saveas(fig, paths.pngPath);
if opts.CloseFigure
    close(fig);
end

write_d1_markdown(paths.markdownPath, opts, cfg, profileTable, rewardProfileTable, ...
    normStatsTable, rewardBalanceTable, gateSummary, paths, diagnosticReport);

report = struct();
report.options = opts;
report.cfg = cfg;
report.profileTable = profileTable;
report.rewardProfileTable = rewardProfileTable;
report.featureTable = featureTable;
report.sliceTable = sliceTable;
report.normalizedFeatureStats = normStatsTable;
report.rewardBalanceTable = rewardBalanceTable;
report.gateSummary = gateSummary;
report.diagnosticReport = diagnosticReport;
report.artifactSummary = paths;

save(paths.matPath, 'report', '-v7.3');
profileRec = table_to_profile_struct(profileTable); %#ok<NASGU>
rewardRec = table_to_reward_struct(rewardProfileTable); %#ok<NASGU>
save(paths.profileMatPath, 'profileRec', 'rewardRec', 'normStatsTable', ...
    'rewardBalanceTable', 'sliceTable', 'gateSummary', '-v7.3');

fprintf('\n================ Phase D1-v2 real-data calibration saved ================\n');
fprintf('MAT          : %s\n', paths.matPath);
fprintf('Feature CSV  : %s\n', paths.featureStatsCsvPath);
fprintf('Slice CSV    : %s\n', paths.sliceStatsCsvPath);
fprintf('Reward CSV   : %s\n', paths.rewardBalanceCsvPath);
fprintf('MD           : %s\n', paths.markdownPath);
fprintf('PNG          : %s\n', paths.pngPath);
fprintf('Profile pack : %s\n', paths.profileMatPath);
fprintf('D1 gate      : %s\n', pass_fail(gateSummary.passOverall));
fprintf('==========================================================================\n\n');
end

function opts = default_options()
opts = struct( ...
    'Agent', [], ...
    'AgentPath', '', ...
    'RunDiagnosticAgent', false, ...
    'TrainSeeds', 2001:2020, ...
    'ValSeeds', [3001 3002 3003 3004 3005], ...
    'HoldoutSeeds', [4441 4442 4443 4444 4445], ...
    'Tf', 10, ...
    'ModeTable', [50 3.0 1.5; 100 2.1 1.5], ...
    'ModeNames', {{'K=50', 'K=100'}}, ...
    'NominalFixed', [100; 2.1; 1.5], ...
    'OfflineBestPolicy', 'fixed_k', ...
    'OfflineBestFixedK', 100, ...
    'DisturbanceDataPath', 'C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat', ...
    'CalibrationBackend', 'simulink', ...
    'NormalizerProfile', 'realdata_constraint_v2', ...
    'RewardScalingProfile', 'realdata_constraint_v2', ...
    'RebuildModel', false, ...
    'MakePlots', true, ...
    'CloseFigure', false, ...
    'Tag', 'phase_d1_v2_realdata_calibration');
end

function opts = parse_options(opts, varargin)
if mod(numel(varargin), 2) ~= 0
    error('run_phase_d1_postdrift_calibration options must be name-value pairs.');
end

idx = 1;
while idx <= numel(varargin)
    name = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch name
        case 'agent'
            opts.Agent = value;
        case 'agentpath'
            opts.AgentPath = char(string(value));
        case 'rundiagnosticagent'
            opts.RunDiagnosticAgent = logical(value);
        case 'trainseeds'
            opts.TrainSeeds = value(:)';
        case 'valseeds'
            opts.ValSeeds = value(:)';
        case 'holdoutseeds'
            opts.HoldoutSeeds = value(:)';
        case 'tf'
            opts.Tf = value;
        case 'modetable'
            opts.ModeTable = value;
        case 'modenames'
            opts.ModeNames = normalize_mode_names(value);
        case 'nominalfixed'
            opts.NominalFixed = value(:);
        case 'offlinebestpolicy'
            opts.OfflineBestPolicy = char(string(value));
        case 'offlinebestfixedk'
            opts.OfflineBestFixedK = value;
        case 'disturbancedatapath'
            opts.DisturbanceDataPath = char(string(value));
        case 'calibrationbackend'
            opts.CalibrationBackend = lower(char(string(value)));
        case 'normalizerprofile'
            opts.NormalizerProfile = char(string(value));
        case 'rewardscalingprofile'
            opts.RewardScalingProfile = char(string(value));
        case 'rebuildmodel'
            opts.RebuildModel = logical(value);
        case 'makeplots'
            opts.MakePlots = logical(value);
        case 'closefigure'
            opts.CloseFigure = logical(value);
        case 'tag'
            opts.Tag = char(string(value));
        otherwise
            error('Unknown run_phase_d1_postdrift_calibration option: %s', varargin{idx});
    end
    idx = idx + 2;
end

if ~isfile(opts.DisturbanceDataPath)
    error('DisturbanceDataPath not found: %s', opts.DisturbanceDataPath);
end
if ~ismember(opts.CalibrationBackend, {'simulink', 'matlab'})
    error('CalibrationBackend must be ''simulink'' or ''matlab''.');
end
if size(opts.ModeTable, 2) ~= 3
    error('ModeTable must have columns [K, LPF_Hz, HPF_Hz].');
end
if numel(opts.ModeNames) ~= size(opts.ModeTable, 1)
    error('ModeNames length must match ModeTable row count.');
end
end

function names = normalize_mode_names(value)
if isstring(value)
    names = cellstr(value(:)');
    return;
end
if ischar(value)
    names = {value};
    return;
end
if ~iscell(value)
    error('ModeNames must be cell/string/char.');
end
if numel(value) == 1 && iscell(value{1})
    value = value{1};
end
names = value(:)';
for i = 1:numel(names)
    names{i} = char(string(names{i}));
end
end

function cfgArgs = build_cfg_args(opts)
cfgArgs = { ...
    'Mode', 'paper', ...
    'ArtifactSubdir', '10_真实数据约束主线', ...
    'PaperRlFilterMode', 'lowpass', ...
    'PaperRlModeTable', opts.ModeTable, ...
    'PaperBaselineFamilyTable', opts.ModeTable, ...
    'PaperModeNames', opts.ModeNames, ...
    'PaperNominalFixed', opts.NominalFixed, ...
    'OfflineBestPolicy', opts.OfflineBestPolicy, ...
    'OfflineBestFixedK', opts.OfflineBestFixedK, ...
    'DisturbanceType', 'real_data', ...
    'DisturbanceDataPath', opts.DisturbanceDataPath, ...
    'DisturbanceMatchRmsAccel', false, ...
    'NormalizerProfile', opts.NormalizerProfile, ...
    'RewardScalingProfile', opts.RewardScalingProfile, ...
    'Tf', opts.Tf};
end

function agent = resolve_placeholder_agent(cfg, opts)
if ~isempty(opts.Agent)
    agent = opts.Agent;
    return;
end
if ~isempty(opts.AgentPath)
    loaded = load(opts.AgentPath, 'agent');
    if ~isfield(loaded, 'agent')
        error('AgentPath does not contain variable `agent`: %s', opts.AgentPath);
    end
    agent = loaded.agent;
    return;
end

% Forced-action Simulink evaluation still needs an RL agent object to make
% the RL Agent block compile. Its policy is ignored by ForceActionMode.
[obsInfo, actInfo] = create_specs(cfg);
agent = build_agent(cfg, obsInfo, actInfo);
end

function [featureTable, sliceTable, psdExample] = collect_realdata_calibration_stats(cfg, cfgArgs, opts, agent)
seedGroups = { ...
    'train', opts.TrainSeeds; ...
    'validation', opts.ValSeeds; ...
    'holdout', opts.HoldoutSeeds};

featureRows = {};
sliceRows = {};
psdExample = [];
row = 0;
sliceRow = 0;
totalEval = sum(cellfun(@numel, seedGroups(:, 2))) * size(opts.ModeTable, 1);
evalIdx = 0;

for groupIdx = 1:size(seedGroups, 1)
    setName = seedGroups{groupIdx, 1};
    seeds = seedGroups{groupIdx, 2};
    for seedIdx = 1:numel(seeds)
        seed = seeds(seedIdx);
        [groundDisturbance, info] = generate_evaluation_disturbance(cfg, seed);
        if isempty(psdExample)
            psdExample = build_psd_example(groundDisturbance, cfg, info, seed);
        end

        stats = series_stats(groundDisturbance(:, 2), 1 / cfg.simulation.Ts);
        sliceRow = sliceRow + 1;
        sliceRows(sliceRow, :) = {setName, seed, stats.rms, stats.peak, stats.crest, ...
            stats.lowRatio, stats.midRatio, stats.highRatio, info.segmentStartSec}; %#ok<AGROW>

        for modeIdx = 1:size(opts.ModeTable, 1)
            evalIdx = evalIdx + 1;
            fprintf('[Phase D1-v2] Fixed-K calibration %d/%d | %s seed %d | K=%.0f\n', ...
                evalIdx, totalEval, setName, seed, opts.ModeTable(modeIdx, 1));
            trace = run_fixed_trace(cfg, cfgArgs, opts, agent, groundDisturbance, modeIdx);
            bands = band_rms_from_trace_asd(trace);
            row = row + 1;
            featureRows(row, :) = {setName, seed, 'fixedK', opts.ModeTable(modeIdx, 1), ...
                opts.CalibrationBackend, trace.metrics.rmsAcc, trace.metrics.rmsVelocity, ...
                trace.metrics.rmsForce, trace.metrics.peakForce, bands.low, bands.mid, ...
                bands.high, trace.vcMetrics.maxBandRmsVelocity, trace.vcMetrics.grade, ...
                trace.metrics.switchCount, trace.metrics.switchRate, trace.metrics.tvK}; %#ok<AGROW>
        end
    end
end

featureTable = cell2table(featureRows, 'VariableNames', { ...
    'setName', 'seed', 'caseType', 'K', 'backend', 'rmsAcc', 'rmsVelocity', ...
    'rmsForce', 'peakForce', 'bandLowRms', 'bandMidRms', 'bandHighRms', ...
    'maxBandVelocity', 'vcGrade', 'switchCount', 'switchRate', 'tvK'});

sliceTable = cell2table(sliceRows, 'VariableNames', { ...
    'setName', 'seed', 'rmsAccel', 'peakAccel', 'crestFactor', ...
    'ratio1to10Hz', 'ratio10to40Hz', 'ratio40to80Hz', 'segmentStartSec'});
end

function trace = run_fixed_trace(cfg, cfgArgs, opts, agent, groundDisturbance, modeIdx)
params = opts.ModeTable(modeIdx, :)';
switch opts.CalibrationBackend
    case 'simulink'
        trace = evaluate_agent(agent, groundDisturbance, false, cfgArgs{:}, ...
            'ForceActionMode', modeIdx, ...
            'LabelOverride', sprintf('Fixed K=%.0f', params(1)));
    case 'matlab'
        trace = simulate_baseline(cfg, groundDisturbance, 'offline_best', params);
        trace.label = sprintf('Fixed K=%.0f', params(1));
end
trace.fixedParams = params;
end

function [profileTable, rewardProfileTable] = profile_tables_from_cfg(cfg)
fs = cfg.supervisor.featureScales;
profileTable = table( ...
    ["accRms"; "velRms"; "forceRms"; "bandLowRms"; "bandMidRms"; "bandHighRms"], ...
    [fs.accRms; fs.velRms; fs.forceRms; fs.bandLowRms; fs.bandMidRms; fs.bandHighRms], ...
    'VariableNames', {'metric', 'scale'});

rw = cfg.reward;
rewardProfileTable = table( ...
    ["acc"; "bandLow"; "bandMid"; "bandHigh"; "force"; "switch"; "dwell"; "trend"], ...
    [rw.accWeight; rw.bandLowWeight; rw.bandMidWeight; rw.bandHighWeight; ...
        rw.forceWeight; rw.deltaWeight; rw.dwellWeight; rw.trendWeight], ...
    ["vibration"; "vibration"; "vibration"; "vibration"; "effort"; "effort"; "effort"; "effort"], ...
    'VariableNames', {'component', 'weight', 'class'});
end

function normStatsTable = build_normalized_feature_stats(featureTable, profileTable)
metrics = ["rmsAcc"; "rmsVelocity"; "rmsForce"; "bandLowRms"; "bandMidRms"; "bandHighRms"];
scales = [
    scale_for(profileTable, "accRms");
    scale_for(profileTable, "velRms");
    scale_for(profileTable, "forceRms");
    scale_for(profileTable, "bandLowRms");
    scale_for(profileTable, "bandMidRms");
    scale_for(profileTable, "bandHighRms")];

p50Raw = zeros(numel(metrics), 1);
p95Raw = zeros(numel(metrics), 1);
p50Norm = zeros(numel(metrics), 1);
p95Norm = zeros(numel(metrics), 1);
gateMetric = false(numel(metrics), 1);

for i = 1:numel(metrics)
    values = featureTable.(metrics(i));
    p50Raw(i) = prctile(values, 50);
    p95Raw(i) = prctile(values, 95);
    p50Norm(i) = p50Raw(i) / max(scales(i), eps);
    p95Norm(i) = p95Raw(i) / max(scales(i), eps);
    gateMetric(i) = metrics(i) ~= "bandHighRms";
end

normStatsTable = table(metrics, scales, p50Raw, p95Raw, p50Norm, p95Norm, gateMetric);
end

function rewardBalanceTable = build_reward_balance_table(featureTable, profileTable, rewardProfileTable)
meanSq = struct();
meanSq.acc = mean((featureTable.rmsAcc ./ scale_for(profileTable, "accRms")).^2);
meanSq.bandLow = mean((featureTable.bandLowRms ./ scale_for(profileTable, "bandLowRms")).^2);
meanSq.bandMid = mean((featureTable.bandMidRms ./ scale_for(profileTable, "bandMidRms")).^2);
meanSq.bandHigh = mean((featureTable.bandHighRms ./ scale_for(profileTable, "bandHighRms")).^2);
meanSq.force = mean((featureTable.rmsForce ./ scale_for(profileTable, "forceRms")).^2);
meanSq.switch = mean(featureTable.switchRate.^2);
meanSq.dwell = 0;
meanSq.trend = 0;

component = rewardProfileTable.component;
weight = rewardProfileTable.weight;
class = rewardProfileTable.class;
meanNormalizedSq = zeros(height(rewardProfileTable), 1);
contribution = zeros(height(rewardProfileTable), 1);
for i = 1:height(rewardProfileTable)
    field = char(component(i));
    meanNormalizedSq(i) = meanSq.(field);
    contribution(i) = weight(i) * meanNormalizedSq(i);
end

rewardBalanceTable = table(component, class, weight, meanNormalizedSq, contribution);
end

function gateSummary = build_d1_gate_summary(featureTable, sliceTable, normStatsTable, ...
    rewardBalanceTable, profileTable, rewardProfileTable, cfg, cfgArgs, opts)
gateSummary = struct();
gateSummary.profileConnected = check_profile_connected(profileTable, rewardProfileTable, cfgArgs);
gateSummary.noNan = table_numeric_isfinite(featureTable) && table_numeric_isfinite(sliceTable) && ...
    table_numeric_isfinite(normStatsTable) && table_numeric_isfinite(rewardBalanceTable);
gateSummary.featureScaleGate = check_feature_scale_gate(normStatsTable);
gateSummary.rewardBalanceGate = check_reward_balance_gate(rewardBalanceTable);
gateSummary.baselineBackendGate = strcmpi(opts.CalibrationBackend, 'simulink') && ...
    all(strcmpi(cellstr(string(featureTable.backend)), 'simulink'));
gateSummary.profileName = cfg.normalizer.profile;
gateSummary.rewardProfileName = cfg.reward.scalingProfile;
gateSummary.passOverall = gateSummary.profileConnected && gateSummary.noNan && ...
    gateSummary.featureScaleGate && gateSummary.rewardBalanceGate && ...
    gateSummary.baselineBackendGate;
gateSummary.note = 'D1-v2 gate is calibration-only. It does not judge old agent performance.';
end

function ok = check_profile_connected(profileTable, rewardProfileTable, cfgArgs)
cfgCheck = init_project(cfgArgs{:});
[profileCheck, rewardCheck] = profile_tables_from_cfg(cfgCheck);
ok = max(abs(profileTable.scale - profileCheck.scale)) <= 1.0e-14 && ...
    max(abs(rewardProfileTable.weight - rewardCheck.weight)) <= 1.0e-14;
end

function ok = check_feature_scale_gate(normStatsTable)
ok = true;
for i = 1:height(normStatsTable)
    if ~normStatsTable.gateMetric(i)
        continue;
    end
    p50 = normStatsTable.p50Norm(i);
    p95 = normStatsTable.p95Norm(i);
    ok = ok && p50 >= 0.2 && p50 <= 2.0 && p95 >= 0.5 && p95 <= 5.0;
end
end

function ok = check_reward_balance_gate(rewardBalanceTable)
vibration = sum(rewardBalanceTable.contribution(rewardBalanceTable.class == "vibration"));
effort = sum(rewardBalanceTable.contribution(rewardBalanceTable.class == "effort"));
force = rewardBalanceTable.contribution(rewardBalanceTable.component == "force");
ok = vibration > effort && ~isempty(force) && force > 0;
end

function tf = table_numeric_isfinite(tbl)
tf = true;
for i = 1:width(tbl)
    val = tbl.(i);
    if isnumeric(val) || islogical(val)
        tf = tf && all(isfinite(double(val(:))));
    end
end
end

function diagnosticReport = run_agent_diagnostic(opts, cfgArgs)
agent = resolve_diagnostic_agent(opts);
fprintf('[Phase D1-v2] Running optional old-agent diagnostic.\n');
diagnosticReport = evaluate_phase_b_multiseed(agent, ...
    'Mode', 'paper', ...
    'PaperRlFilterMode', 'lowpass', ...
    'FixedBaselineBackend', 'simulink', ...
    'PaperRlModeTable', opts.ModeTable, ...
    'PaperModeNames', opts.ModeNames, ...
    'PaperNominalFixed', opts.NominalFixed, ...
    'OfflineBestPolicy', opts.OfflineBestPolicy, ...
    'OfflineBestFixedK', opts.OfflineBestFixedK, ...
    'DisturbanceType', 'real_data', ...
    'DisturbanceDataPath', opts.DisturbanceDataPath, ...
    'DisturbanceMatchRmsAccel', false, ...
    'NormalizerProfile', opts.NormalizerProfile, ...
    'RewardScalingProfile', opts.RewardScalingProfile, ...
    'StrictCompositeGate', true, ...
    'Seeds', opts.ValSeeds, ...
    'Tf', opts.Tf, ...
    'MakePlots', false, ...
    'SaveArtifacts', false); %#ok<NASGU>

% Keep cfgArgs referenced so static analysis knows the diagnostic shares the
% same profile; evaluate_phase_b_multiseed receives explicit values above.
if isempty(cfgArgs)
    diagnosticReport.cfgArgs = {};
end
end

function agent = resolve_diagnostic_agent(opts)
if ~isempty(opts.Agent)
    agent = opts.Agent;
    return;
end
if ~isempty(opts.AgentPath)
    loaded = load(opts.AgentPath, 'agent');
    if ~isfield(loaded, 'agent')
        error('AgentPath does not contain variable `agent`: %s', opts.AgentPath);
    end
    agent = loaded.agent;
    return;
end
if evalin('base', 'exist(''agent'', ''var'')')
    agent = evalin('base', 'agent');
    return;
end
error('RunDiagnosticAgent=true requires Agent, AgentPath, or base workspace agent.');
end

function bands = band_rms_from_trace_asd(trace)
bands = struct();
bands.low = band_rms_from_asd(trace.freqHz, trace.velAsd, 1, 10);
bands.mid = band_rms_from_asd(trace.freqHz, trace.velAsd, 10, 40);
bands.high = band_rms_from_asd(trace.freqHz, trace.velAsd, 40, 80);
end

function y = band_rms_from_asd(freqHz, asd, f1, f2)
freqHz = freqHz(:);
asd = asd(:);
mask = freqHz >= f1 & freqHz < f2 & isfinite(asd);
if nnz(mask) < 2
    y = 1.0e-10;
    return;
end
y = sqrt(trapz(freqHz(mask), asd(mask).^2));
y = max(y, 1.0e-10);
end

function stats = series_stats(x, fs)
x = x(:);
x = x - mean(x, 'omitnan');
stats = struct();
stats.rms = rms(x);
stats.peak = max(abs(x));
stats.crest = stats.peak / max(stats.rms, eps);

[f, pxx] = one_sided_psd(x, fs);
eTotal = band_energy(f, pxx, 1, 80);
stats.lowRatio = band_energy(f, pxx, 1, 10) / max(eTotal, eps);
stats.midRatio = band_energy(f, pxx, 10, 40) / max(eTotal, eps);
stats.highRatio = band_energy(f, pxx, 40, 80) / max(eTotal, eps);
end

function psdExample = build_psd_example(groundDisturbance, cfg, info, seed)
x = groundDisturbance(:, 2);
[f, pxx] = one_sided_psd(x - mean(x, 'omitnan'), 1 / cfg.simulation.Ts);
psdExample = struct();
psdExample.freqHz = f;
psdExample.psd = pxx;
psdExample.seed = seed;
psdExample.info = info;
stats = series_stats(x, 1 / cfg.simulation.Ts);
psdExample.lowRatio = stats.lowRatio;
psdExample.midRatio = stats.midRatio;
psdExample.highRatio = stats.highRatio;
end

function [f, pxx] = one_sided_psd(x, fs)
n = numel(x);
w = hann_local(n);
xw = x(:) .* w;
X = fft(xw);
half = floor(n / 2) + 1;
X = X(1:half);
pxx = (abs(X).^2) / (fs * sum(w.^2));
f = (0:half - 1)' * (fs / n);
end

function e = band_energy(f, pxx, f1, f2)
mask = (f >= f1) & (f < f2);
if nnz(mask) < 2
    e = 0;
    return;
end
e = trapz(f(mask), pxx(mask));
end

function fig = plot_d1_v2_summary(psdExample, normStatsTable, rewardBalanceTable, gateSummary, opts)
visible = 'on';
if ~opts.MakePlots
    visible = 'off';
end
fig = figure('Name', 'Phase D1-v2 Real-data Calibration', ...
    'NumberTitle', 'off', 'Color', 'w', 'Visible', visible, ...
    'Position', [80 80 1320 820]);

subplot(2, 2, 1);
semilogy(psdExample.freqHz, psdExample.psd, 'LineWidth', 1.1);
grid on;
xlim([0 100]);
xlabel('Frequency (Hz)');
ylabel('PSD ((m/s^2)^2/Hz)');
title(sprintf('Recording231 PSD | seed %d', psdExample.seed));
yl = ylim;
hold on;
plot([1 1], yl, 'k:');
plot([10 10], yl, 'k:');
plot([40 40], yl, 'k:');
plot([80 80], yl, 'k:');
hold off;

subplot(2, 2, 2);
barData = [normStatsTable.p50Norm, normStatsTable.p95Norm];
bar(barData);
grid on;
set(gca, 'XTick', 1:height(normStatsTable), ...
    'XTickLabel', cellstr(normStatsTable.metrics));
xtickangle(25);
ylabel('Normalized value');
legend({'P50', 'P95'}, 'Location', 'best');
title('Fixed K=50/100 normalized feature scale');

subplot(2, 2, 3);
bar(categorical(cellstr(rewardBalanceTable.component)), rewardBalanceTable.contribution);
grid on;
ylabel('Weight x mean(norm^2)');
title('Reward contribution audit');

subplot(2, 2, 4);
axis off;
text(0.0, 1.0, 'D1-v2 Calibration Gate', 'FontWeight', 'bold', ...
    'FontSize', 12, 'VerticalAlignment', 'top');
lines = {
    sprintf('profile connected: %s', pass_fail(gateSummary.profileConnected));
    sprintf('no NaN/Inf: %s', pass_fail(gateSummary.noNan));
    sprintf('feature scale gate: %s', pass_fail(gateSummary.featureScaleGate));
    sprintf('reward balance gate: %s', pass_fail(gateSummary.rewardBalanceGate));
    sprintf('baseline backend gate: %s', pass_fail(gateSummary.baselineBackendGate));
    sprintf('overall: %s', pass_fail(gateSummary.passOverall));
    '';
    sprintf('1-10 Hz energy ratio: %.3f', psdExample.lowRatio);
    sprintf('10-40 Hz energy ratio: %.3f', psdExample.midRatio);
    sprintf('40-80 Hz energy ratio: %.3f', psdExample.highRatio)};
for i = 1:numel(lines)
    text(0.0, 0.88 - 0.075 * (i - 1), lines{i}, ...
        'Interpreter', 'none', 'FontSize', 10, 'VerticalAlignment', 'top');
end
end

function write_d1_markdown(path, opts, cfg, profileTable, rewardProfileTable, ...
    normStatsTable, rewardBalanceTable, gateSummary, paths, diagnosticReport)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to write D1-v2 markdown: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# Phase D1-v2 Real-data Calibration\n\n');
fprintf(fid, 'D1-v2 is a calibration/induction step, not a training step. It fixes the real-data scale profile before D2-v2 training.\n\n');
fprintf(fid, '## Scope\n\n');
fprintf(fid, '- Data: `%s`\n', opts.DisturbanceDataPath);
fprintf(fid, '- Model line: `paper + lowpass`\n');
fprintf(fid, '- Fixed baseline backend: `%s`\n', opts.CalibrationBackend);
fprintf(fid, '- Main fixed baseline: `K=100`\n');
fprintf(fid, '- Calibration fixed family: `%s`\n', mat2str(opts.ModeTable(:, 1)'));
fprintf(fid, '- Train seeds: `%s`\n', mat2str(opts.TrainSeeds));
fprintf(fid, '- Validation seeds: `%s`\n', mat2str(opts.ValSeeds));
fprintf(fid, '- Holdout seeds: `%s`\n', mat2str(opts.HoldoutSeeds));
fprintf(fid, '- Tf: `%.3g s`\n\n', opts.Tf);

fprintf(fid, '## D1-v2 Gate\n\n');
fprintf(fid, '| gate | result |\n');
fprintf(fid, '|---|---|\n');
fprintf(fid, '| profile connected | %s |\n', pass_fail(gateSummary.profileConnected));
fprintf(fid, '| no NaN / Inf | %s |\n', pass_fail(gateSummary.noNan));
fprintf(fid, '| feature scale | %s |\n', pass_fail(gateSummary.featureScaleGate));
fprintf(fid, '| reward balance | %s |\n', pass_fail(gateSummary.rewardBalanceGate));
fprintf(fid, '| Simulink backend | %s |\n', pass_fail(gateSummary.baselineBackendGate));
fprintf(fid, '| overall | **%s** |\n\n', pass_fail(gateSummary.passOverall));

fprintf(fid, '## Active Normalizer Profile\n\n');
fprintf(fid, '- Profile loaded by `init_project`: `%s`\n\n', cfg.normalizer.profile);
fprintf(fid, '| feature | scale |\n');
fprintf(fid, '|---|---:|\n');
for i = 1:height(profileTable)
    fprintf(fid, '| %s | %.6e |\n', profileTable.metric(i), profileTable.scale(i));
end

fprintf(fid, '\n## Active Reward Profile\n\n');
fprintf(fid, '- Profile loaded by `init_project`: `%s`\n\n', cfg.reward.scalingProfile);
fprintf(fid, '| component | class | weight |\n');
fprintf(fid, '|---|---|---:|\n');
for i = 1:height(rewardProfileTable)
    fprintf(fid, '| %s | %s | %.6g |\n', rewardProfileTable.component(i), ...
        rewardProfileTable.class(i), rewardProfileTable.weight(i));
end

fprintf(fid, '\n## Normalized Feature Audit\n\n');
fprintf(fid, '| metric | scale | raw P50 | raw P95 | norm P50 | norm P95 | gate metric |\n');
fprintf(fid, '|---|---:|---:|---:|---:|---:|---|\n');
for i = 1:height(normStatsTable)
    fprintf(fid, '| %s | %.6e | %.6e | %.6e | %.3f | %.3f | %s |\n', ...
        normStatsTable.metrics(i), normStatsTable.scales(i), ...
        normStatsTable.p50Raw(i), normStatsTable.p95Raw(i), ...
        normStatsTable.p50Norm(i), normStatsTable.p95Norm(i), ...
        yes_no(normStatsTable.gateMetric(i)));
end
fprintf(fid, '\nNote: `bandHighRms` is reported but not allowed to fail D1 because Recording231 is dominated by 1-10 Hz energy.\n\n');

fprintf(fid, '## Reward Contribution Audit\n\n');
fprintf(fid, '| component | class | weight | mean norm^2 | contribution |\n');
fprintf(fid, '|---|---|---:|---:|---:|\n');
for i = 1:height(rewardBalanceTable)
    fprintf(fid, '| %s | %s | %.6g | %.6e | %.6e |\n', ...
        rewardBalanceTable.component(i), rewardBalanceTable.class(i), ...
        rewardBalanceTable.weight(i), rewardBalanceTable.meanNormalizedSq(i), ...
        rewardBalanceTable.contribution(i));
end

vibration = sum(rewardBalanceTable.contribution(rewardBalanceTable.class == "vibration"));
effort = sum(rewardBalanceTable.contribution(rewardBalanceTable.class == "effort"));
fprintf(fid, '\n- Vibration/VC contribution total: `%.6e`\n', vibration);
fprintf(fid, '- Effort/switch/dwell contribution total: `%.6e`\n', effort);
fprintf(fid, '- Interpretation: vibration/VC must dominate, while force remains nonzero.\n\n');

if ~isempty(diagnosticReport)
    a = diagnosticReport.acceptanceSummary;
    fprintf(fid, '## Optional Old-Agent Diagnostic\n\n');
    fprintf(fid, '- This diagnostic is not part of D1-v2 pass/fail.\n');
    fprintf(fid, '- vel gap: `%.2f%%`\n', a.rlVelGapVsOfflinePct);
    fprintf(fid, '- VC gap: `%.2f%%`\n', a.rlBandGapVsOfflinePct);
    fprintf(fid, '- force reduction: `%.2f%%`\n', a.rlForceReductionVsOfflinePct);
    fprintf(fid, '- composite: `%s`\n\n', pass_fail(a.passComposite));
end

fprintf(fid, '## Artifacts\n\n');
fprintf(fid, '- MAT: `%s`\n', paths.matPath);
fprintf(fid, '- Feature stats CSV: `%s`\n', paths.featureStatsCsvPath);
fprintf(fid, '- Slice stats CSV: `%s`\n', paths.sliceStatsCsvPath);
fprintf(fid, '- Reward balance CSV: `%s`\n', paths.rewardBalanceCsvPath);
fprintf(fid, '- Figure PNG: `%s`\n', paths.pngPath);
fprintf(fid, '- Profile audit pack: `%s`\n\n', paths.profileMatPath);

fprintf(fid, '## Decision\n\n');
if gateSummary.passOverall
    fprintf(fid, 'D1-v2 calibration passed. D2-v2 training may start using `realdata_constraint_v2`.\n');
else
    fprintf(fid, 'D1-v2 calibration failed. Do not start D2-v2 until the failing gate is fixed.\n');
end
fprintf(fid, '\nOld D2-D5 results produced from D1-v1 are exploratory failure results and should not be used as the current mainline.\n');
end

function val = scale_for(profileTable, metric)
idx = find(profileTable.metric == metric, 1);
if isempty(idx)
    error('Scale metric not found: %s', metric);
end
val = profileTable.scale(idx);
end

function profileRec = table_to_profile_struct(profileTable)
profileRec = struct();
for i = 1:height(profileTable)
    profileRec.(char(profileTable.metric(i))) = profileTable.scale(i);
end
profileRec.profile = 'realdata_constraint_v2';
end

function rewardRec = table_to_reward_struct(rewardProfileTable)
rewardRec = struct();
for i = 1:height(rewardProfileTable)
    rewardRec.([char(rewardProfileTable.component(i)), 'Weight']) = rewardProfileTable.weight(i);
end
rewardRec.profile = 'realdata_constraint_v2';
end

function txt = pass_fail(flag)
if flag
    txt = 'PASS';
else
    txt = 'FAIL';
end
end

function txt = yes_no(flag)
if flag
    txt = 'yes';
else
    txt = 'no';
end
end

function w = hann_local(n)
if n <= 1
    w = ones(n, 1);
    return;
end
k = (0:n-1)';
w = 0.5 - 0.5 * cos(2 * pi * k / (n - 1));
end
