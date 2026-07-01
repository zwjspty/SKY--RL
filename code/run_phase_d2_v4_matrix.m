function report = run_phase_d2_v4_matrix(varargin)
%RUN_PHASE_D2_V4_MATRIX Run the D2-v4 low-cost policy matrix (G1~G6).
%
% Mainline:
%   - real data: Recording231.mat
%   - paper + lowpass
%   - fixed K=100 as the only baseline lens
%   - actions constrained to {50,100}
%
% Run modes:
%   - g1_first (default): run G1 first, then route to a small follow-up set
%   - g1_only           : run only G1
%   - all               : run all G1~G6
%
% Output:
%   report.summaryTable and per-group pipeline artifacts under
%   artifacts/10_真实数据约束主线.

opts = default_options();
opts = parse_options(opts, varargin{:});
opts = validate_options(opts);

groups = build_groups();
groupMap = containers.Map('KeyType', 'char', 'ValueType', 'any');
for i = 1:numel(groups)
    groupMap(groups(i).id) = groups(i);
end

if ~isempty(opts.SelectedGroups)
    executionQueue = opts.SelectedGroups;
elseif strcmpi(opts.RunMode, 'all')
    executionQueue = {groups.id};
elseif strcmpi(opts.RunMode, 'g1_only')
    executionQueue = {'G1_base'};
else
    executionQueue = {'G1_base'};
end

rows = {};
runs = {};
executedGroupIds = {};

idx = 1;
while idx <= numel(executionQueue)
    groupId = executionQueue{idx};
    if ~isKey(groupMap, groupId)
        error('Unknown group id in execution queue: %s', groupId);
    end
    g = groupMap(groupId);

    runTag = sprintf('%s_%s', opts.Tag, g.id);
    fprintf('\n[D2-v4 matrix] Group %d/%d: %s\n', idx, numel(executionQueue), g.id);

    cfgOverrides = { ...
        'RewardAccWeight', g.weights(1), ...
        'RewardBandLowWeight', g.weights(2), ...
        'RewardBandMidWeight', g.weights(3), ...
        'RewardBandHighWeight', g.weights(4), ...
        'RewardForceWeight', g.weights(5), ...
        'RewardSwitchWeight', g.weights(6), ...
        'RewardDwellWeight', g.weights(7), ...
        'RewardTrendWeight', g.weights(8), ...
        'DisturbanceMatchRmsAccel', false};

    out = run_phase_d2_migration_training( ...
        'DisturbanceDataPath', opts.DisturbanceDataPath, ...
        'StageTf', opts.StageTf, ...
        'StageEpisodes', opts.StageEpisodes, ...
        'CriticWarmupEpisodes', opts.CriticWarmupEpisodes, ...
        'ModeTable', [50 3.0 1.5; 100 2.1 1.5], ...
        'ModeNames', {'K=50', 'K=100'}, ...
        'NominalFixed', [100; 2.1; 1.5], ...
        'OfflineBestPolicy', 'fixed_k', ...
        'OfflineBestFixedK', 100, ...
        'SupervisorPeriod', opts.SupervisorPeriod, ...
        'NormalDwellSec', g.normalDwellSec, ...
        'RescueDwellSec', g.rescueDwellSec, ...
        'UseGatePenalty', g.useGatePenalty, ...
        'GateLowLambda', g.gateLowLambda, ...
        'GateMidLambda', g.gateMidLambda, ...
        'GateBothBonus', g.gateBothBonus, ...
        'GateThreshold', g.gateThreshold, ...
        'GateCap', g.gateCap, ...
        'RescueEnabled', true, ...
        'RescueTriggerSteps', g.rescueTriggerSteps, ...
        'SafeSteps', g.safeSteps, ...
        'SafeMargin', g.safeMargin, ...
        'ForceRatioThreshold', g.forceRatioThreshold, ...
        'SwitchPenaltyRescueMultiplier', g.switchRescueMultiplier, ...
        'SwitchPenaltyDropMultiplier', g.switchDropMultiplier, ...
        'NormalizerProfile', 'realdata_constraint_v2', ...
        'RewardScalingProfile', 'realdata_constraint_v2', ...
        'LongSeeds', opts.LongSeeds, ...
        'HoldoutSeeds', opts.HoldoutSeeds, ...
        'TargetVelGapPct', opts.TargetVelGapPct, ...
        'TargetBandGapPct', opts.TargetBandGapPct, ...
        'TargetForceReductionPct', opts.TargetForceReductionPct, ...
        'MakeTrainingPlots', opts.MakeTrainingPlots, ...
        'MakeLongEvalPlots', opts.MakeLongEvalPlots, ...
        'CfgOverrides', cfgOverrides, ...
        'Tag', runTag);

    oneRow = to_summary_row(g, out);
    rows{end + 1, 1} = oneRow; %#ok<AGROW>
    runs{end + 1, 1} = out; %#ok<AGROW>
    executedGroupIds{end + 1, 1} = g.id; %#ok<AGROW>

    % g1_first routing
    if strcmpi(opts.RunMode, 'g1_first') && strcmp(g.id, 'G1_base') && isempty(opts.SelectedGroups)
        followups = route_after_g1(oneRow, opts);
        followups = setdiff(followups, executedGroupIds, 'stable');
        executionQueue = [executionQueue, followups]; %#ok<AGROW>
        if isempty(followups)
            fprintf('[D2-v4 matrix] G1 route: stop (G1 already acceptable).\n');
        else
            fprintf('[D2-v4 matrix] G1 route: append %s\n', strjoin(followups, ', '));
        end
    end

    idx = idx + 1;
end

summaryTable = struct2table([rows{:}]');

report = struct();
report.options = opts;
report.groups = groups;
report.summaryTable = summaryTable;
report.runs = runs;
report.executedGroupIds = executedGroupIds;

artifactCfg = init_project('ArtifactSubdir', '10_真实数据约束主线');
timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
baseName = sprintf('%s_%s', safeTag, timestamp);

matPath = fullfile(artifactCfg.artifactDir, [baseName, '.mat']);
csvPath = fullfile(artifactCfg.artifactDir, [baseName, '_summary.csv']);
mdPath = fullfile(artifactCfg.artifactDir, [baseName, '_summary.md']);

save(matPath, 'report', '-v7.3');
writetable(summaryTable, csvPath);
write_markdown(mdPath, summaryTable, opts, executedGroupIds);

report.artifacts = struct('matPath', matPath, 'csvPath', csvPath, 'markdownPath', mdPath);

fprintf('\n================ D2-v4 matrix saved ================\n');
fprintf('MAT: %s\n', matPath);
fprintf('CSV: %s\n', csvPath);
fprintf('MD : %s\n', mdPath);
fprintf('Groups executed: %s\n', strjoin(executedGroupIds, ', '));
fprintf('====================================================\n\n');
end

function opts = default_options()
opts = struct( ...
    'DisturbanceDataPath', 'C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat', ...
    'StageTf', [2 5 10], ...
    'StageEpisodes', [30 100 240], ...
    'CriticWarmupEpisodes', [10 25 40], ...
    'SupervisorPeriod', 0.05, ...
    'LongSeeds', [1337 2337 3337], ...
    'HoldoutSeeds', [4441 4442 4443 4444 4445], ...
    'TargetVelGapPct', 15.0, ...
    'TargetBandGapPct', 15.0, ...
    'TargetForceReductionPct', 25.0, ...
    'NearPassGapPct', 17.0, ...
    'NearPassHoldoutGapPct', 18.0, ...
    'StrongForceReductionPct', 28.0, ...
    'RunMode', 'g1_first', ...
    'SelectedGroups', {{}}, ...
    'MakeTrainingPlots', false, ...
    'MakeLongEvalPlots', false, ...
    'Tag', 'phase_d2_v4_matrix_simaligned_k100fix');
end

function opts = parse_options(opts, varargin)
if mod(numel(varargin), 2) ~= 0
    error('run_phase_d2_v4_matrix options must be name-value pairs.');
end
idx = 1;
while idx <= numel(varargin)
    name = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch name
        case 'disturbancedatapath'
            opts.DisturbanceDataPath = char(string(value));
        case 'stagetf'
            opts.StageTf = value(:)';
        case 'stageepisodes'
            opts.StageEpisodes = value(:)';
        case 'criticwarmupepisodes'
            opts.CriticWarmupEpisodes = value(:)';
        case 'supervisorperiod'
            opts.SupervisorPeriod = value;
        case 'longseeds'
            opts.LongSeeds = value(:)';
        case 'holdoutseeds'
            opts.HoldoutSeeds = value(:)';
        case 'targetvelgappct'
            opts.TargetVelGapPct = value;
        case 'targetbandgappct'
            opts.TargetBandGapPct = value;
        case 'targetvcgappct'
            opts.TargetBandGapPct = value;
        case 'targetforcereductionpct'
            opts.TargetForceReductionPct = value;
        case 'nearpassgappct'
            opts.NearPassGapPct = value;
        case 'nearpassholdoutgappct'
            opts.NearPassHoldoutGapPct = value;
        case 'strongforcereductionpct'
            opts.StrongForceReductionPct = value;
        case 'runmode'
            opts.RunMode = lower(char(string(value)));
        case 'selectedgroups'
            opts.SelectedGroups = normalize_group_ids(value);
        case 'groups'
            opts.SelectedGroups = normalize_group_ids(value);
        case 'maketrainingplots'
            opts.MakeTrainingPlots = logical(value);
        case 'makelongevalplots'
            opts.MakeLongEvalPlots = logical(value);
        case 'tag'
            opts.Tag = char(string(value));
        otherwise
            error('Unknown run_phase_d2_v4_matrix option: %s', varargin{idx});
    end
    idx = idx + 2;
end
end

function opts = validate_options(opts)
if ~isfile(opts.DisturbanceDataPath)
    error('DisturbanceDataPath not found: %s', opts.DisturbanceDataPath);
end
if numel(opts.StageTf) ~= numel(opts.StageEpisodes)
    error('StageTf and StageEpisodes must have same length.');
end
if ~(isscalar(opts.CriticWarmupEpisodes) || numel(opts.CriticWarmupEpisodes) == numel(opts.StageTf))
    error('CriticWarmupEpisodes must be scalar or match StageTf length.');
end
if ~ismember(opts.RunMode, {'all', 'g1_only', 'g1_first'})
    error('RunMode must be one of: all, g1_only, g1_first.');
end
end

function groups = build_groups()
groups(1) = make_group('G1_base', [0.12 1.05 2.10 0.15 0.0065 0.055 0.10 0.05], ...
    true, 6.0, 8.0, 0.5, 1.12, 2.5, 0.40, 0.15, 2, 4, 1.08, 0.72, 0.25, 1.20);
groups(2) = make_group('G2_vc_strong', [0.12 1.20 2.40 0.12 0.0068 0.050 0.09 0.05], ...
    true, 6.0, 10.0, 0.6, 1.12, 2.5, 0.40, 0.15, 2, 4, 1.06, 0.72, 0.25, 1.20);
groups(3) = make_group('G3_vel_response', [0.18 1.15 2.00 0.12 0.0063 0.045 0.08 0.04], ...
    true, 9.0, 7.0, 0.5, 1.12, 2.5, 0.35, 0.10, 2, 4, 1.08, 0.72, 0.25, 1.20);
groups(4) = make_group('G4_force_safe', [0.12 1.00 2.00 0.15 0.0078 0.060 0.11 0.06], ...
    true, 6.0, 8.0, 0.5, 1.12, 2.5, 0.45, 0.15, 2, 4, 1.08, 0.74, 0.25, 1.20);
groups(5) = make_group('G5_dwell_soft', [0.12 1.05 2.10 0.15 0.0065 0.040 0.07 0.04], ...
    true, 6.0, 8.0, 0.5, 1.12, 2.5, 0.30, 0.10, 2, 4, 1.08, 0.72, 0.25, 1.25);
groups(6) = make_group('G6_no_barrier', [0.12 1.05 2.10 0.15 0.0065 0.055 0.10 0.05], ...
    false, 0.0, 0.0, 0.0, 1.12, 0.0, 0.40, 0.15, 2, 4, 1.08, 0.72, 0.25, 1.20);
end

function g = make_group(id, weights, useGatePenalty, gateLowLambda, gateMidLambda, gateBothBonus, gateThreshold, gateCap, ...
    normalDwellSec, rescueDwellSec, rescueTriggerSteps, safeSteps, safeMargin, forceRatioThreshold, ...
    switchRescueMultiplier, switchDropMultiplier)
g = struct();
g.id = id;
g.weights = weights;
g.useGatePenalty = useGatePenalty;
g.gateLowLambda = gateLowLambda;
g.gateMidLambda = gateMidLambda;
g.gateBothBonus = gateBothBonus;
g.gateThreshold = gateThreshold;
g.gateCap = gateCap;
g.normalDwellSec = normalDwellSec;
g.rescueDwellSec = rescueDwellSec;
g.rescueTriggerSteps = rescueTriggerSteps;
g.safeSteps = safeSteps;
g.safeMargin = safeMargin;
g.forceRatioThreshold = forceRatioThreshold;
g.switchRescueMultiplier = switchRescueMultiplier;
g.switchDropMultiplier = switchDropMultiplier;
end

function row = to_summary_row(g, out)
row = struct();
row.group_id = string(g.id);
row.use_gate_penalty = logical(g.useGatePenalty);
row.normal_dwell_sec = g.normalDwellSec;
row.rescue_dwell_sec = g.rescueDwellSec;

row.long_vel_gap_pct = nan;
row.long_vc_gap_pct = nan;
row.long_force_reduction_pct = nan;
row.long_pass = false;
if isfield(out, 'longReport') && isfield(out.longReport, 'acceptanceSummary') && ~isempty(out.longReport.acceptanceSummary)
    a = out.longReport.acceptanceSummary;
    row.long_vel_gap_pct = a.rlVelGapVsOfflinePct;
    row.long_vc_gap_pct = a.rlBandGapVsOfflinePct;
    row.long_force_reduction_pct = a.rlForceReductionVsOfflinePct;
    row.long_pass = logical(a.passComposite);
end

row.holdout_vel_gap_pct = nan;
row.holdout_vc_gap_pct = nan;
row.holdout_force_reduction_pct = nan;
row.holdout_pass = false;
if isfield(out, 'holdoutReport') && isfield(out.holdoutReport, 'acceptanceSummary') && ~isempty(out.holdoutReport.acceptanceSummary)
    b = out.holdoutReport.acceptanceSummary;
    row.holdout_vel_gap_pct = b.rlVelGapVsOfflinePct;
    row.holdout_vc_gap_pct = b.rlBandGapVsOfflinePct;
    row.holdout_force_reduction_pct = b.rlForceReductionVsOfflinePct;
    row.holdout_pass = logical(b.passComposite);
end

row.pass_all = row.long_pass && row.holdout_pass;
end

function followups = route_after_g1(g1, opts)
followups = {};

longMax = max(g1.long_vel_gap_pct, g1.long_vc_gap_pct);
holdoutMax = max(g1.holdout_vel_gap_pct, g1.holdout_vc_gap_pct);

if g1.long_pass && g1.holdout_pass
    % G1 already passes strict gate.
    return;
end

if g1.long_pass && ~g1.holdout_pass
    followups = {'G3_vel_response', 'G5_dwell_soft'};
    return;
end

if g1.long_force_reduction_pct < opts.TargetForceReductionPct
    if longMax <= opts.NearPassGapPct && holdoutMax <= opts.NearPassHoldoutGapPct
        followups = {'G4_force_safe'};
    else
        followups = {'G3_vel_response', 'G4_force_safe'};
    end
    return;
end

if g1.long_vc_gap_pct > g1.long_vel_gap_pct && ...
        g1.long_force_reduction_pct >= opts.StrongForceReductionPct
    followups = {'G2_vc_strong'};
    return;
end

if g1.long_vel_gap_pct > g1.long_vc_gap_pct
    followups = {'G3_vel_response', 'G5_dwell_soft'};
    return;
end

followups = {'G6_no_barrier'};
end

function ids = normalize_group_ids(value)
if ischar(value) || (isstring(value) && isscalar(value))
    ids = {char(string(value))};
elseif isstring(value)
    ids = cellstr(value(:)');
elseif iscell(value)
    ids = cellfun(@(x) char(string(x)), value(:)', 'UniformOutput', false);
else
    error('SelectedGroups/Groups must be char, string, or cell array.');
end
end

function write_markdown(path, summaryTable, opts, executedGroupIds)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to open markdown path: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# D2-v4 Low-cost Matrix\n\n');
fprintf(fid, '- Data: `%s`\n', opts.DisturbanceDataPath);
fprintf(fid, '- RunMode: `%s`\n', opts.RunMode);
fprintf(fid, '- Groups executed: `%s`\n', strjoin(executedGroupIds, ', '));
fprintf(fid, '- StageTf: `%s`\n', mat2str(opts.StageTf));
fprintf(fid, '- StageEpisodes: `%s`\n', mat2str(opts.StageEpisodes));
fprintf(fid, '- LongSeeds: `%s`\n', mat2str(opts.LongSeeds));
fprintf(fid, '- HoldoutSeeds: `%s`\n\n', mat2str(opts.HoldoutSeeds));

fprintf(fid, '| Group | Long vel gap %% | Long VC gap %% | Long force red %% | Long pass | Holdout vel gap %% | Holdout VC gap %% | Holdout force red %% | Holdout pass | PASS all |\n');
fprintf(fid, '|---|---:|---:|---:|---|---:|---:|---:|---|---|\n');
for i = 1:height(summaryTable)
    fprintf(fid, '| %s | %.2f | %.2f | %.2f | %s | %.2f | %.2f | %.2f | %s | %s |\n', ...
        char(summaryTable.group_id(i)), ...
        summaryTable.long_vel_gap_pct(i), ...
        summaryTable.long_vc_gap_pct(i), ...
        summaryTable.long_force_reduction_pct(i), ...
        pass_fail(summaryTable.long_pass(i)), ...
        summaryTable.holdout_vel_gap_pct(i), ...
        summaryTable.holdout_vc_gap_pct(i), ...
        summaryTable.holdout_force_reduction_pct(i), ...
        pass_fail(summaryTable.holdout_pass(i)), ...
        pass_fail(summaryTable.pass_all(i)));
end
end

function txt = pass_fail(flag)
if flag
    txt = 'PASS';
else
    txt = 'FAIL';
end
end
