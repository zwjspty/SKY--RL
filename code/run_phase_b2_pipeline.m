function output = run_phase_b2_pipeline(varargin)
%RUN_PHASE_B2_PIPELINE End-to-end Phase B-2 training/evaluation pipeline.
%
% This entry runs a curriculum (2s -> 5s -> 10s by default), saves stage
% artifacts, and performs short/long multiseed robustness checks.
%
% Example:
%   output = run_phase_b2_pipeline;
%
%   output = run_phase_b2_pipeline( ...
%       'StageEpisodes', [10 100 300], ...
%       'ShortSeeds', [1234 2234 3234 4234 5234], ...
%       'LongSeeds', [1337 2337 3337], ...
%       'MakeTrainingPlots', true);

opts = default_options();
opts = parse_options(opts, varargin{:});
validate_options(opts);
opts.ShortEvalDisplayLabel = sanitize_eval_label(opts.ShortEvalDisplayLabel, 'Short Multiseed');
opts.LongEvalDisplayLabel = sanitize_eval_label(opts.LongEvalDisplayLabel, 'Long Multiseed');
warn_if_not_mainline(opts);

safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
commonOverrides = { ...
    'Mode', opts.Mode, ...
    'SupervisorPeriod', opts.SupervisorPeriod, ...
    'TdwellSec', opts.TdwellSec, ...
    'MinDwellDecisions', opts.MinDwellDecisions, ...
    'PaperAllowModeJump', opts.AllowModeJump, ...
    'NormalizerProfile', opts.NormalizerProfile, ...
    'RewardScalingProfile', opts.RewardScalingProfile, ...
    'UseJumpScaledSwitchPenalty', opts.UseJumpScaledSwitchPenalty, ...
    'PaperRlFilterMode', opts.FilterMode, ...
    'PaperRlModeTable', opts.ModeTable, ...
    'PaperBaselineFamilyTable', opts.ModeTable, ...
    'PaperModeNames', opts.ModeNames, ...
    'PaperNominalFixed', opts.NominalFixed, ...
    'DisturbanceType', opts.DisturbanceType, ...
    'DisturbanceDataPath', opts.DisturbanceDataPath, ...
    'DisturbanceBandHz', opts.DisturbanceBandHz, ...
    'OfflineBestMetric', 'vc_band_velocity', ...
    'OfflineBestPolicy', opts.OfflineBestPolicy, ...
    'OfflineBestFixedK', opts.OfflineBestFixedK, ...
    'OfflineBestFixedParams', opts.OfflineBestFixedParams};
if ~isempty(opts.CfgOverrides)
    commonOverrides = [commonOverrides, opts.CfgOverrides];
end

if opts.RebuildModel
    fprintf('\n[Phase B-2] Rebuilding supervisor model...\n');
    rebuild_supervisor_model(commonOverrides{:}, 'Tf', opts.StageTf(1));
end

numStages = numel(opts.StageTf);
stageRuns = repmat(struct( ...
    'index', 0, ...
    'tf', 0.0, ...
    'episodes', 0, ...
    'warmupEpisodes', 0, ...
    'trainOpts', struct(), ...
    'warmupStats', [], ...
    'trainingStats', [], ...
    'summaryTable', table(), ...
    'artifactSummary', struct()), numStages, 1);

agentBuildCfg = init_project(commonOverrides{:}, 'Tf', max(opts.StageTf));
agentBuildCfg = tune_agent_options_for_curriculum(agentBuildCfg);
[obsInfo, actInfo] = create_specs(agentBuildCfg);
agent = resolve_initial_agent(opts, agentBuildCfg, obsInfo, actInfo);

for stageIdx = 1:numStages
    tfNow = opts.StageTf(stageIdx);
    epNow = opts.StageEpisodes(stageIdx);
    fprintf('\n[Phase B-2] Stage %d/%d | Tf=%.3g s | Episodes=%d\n', ...
        stageIdx, numStages, tfNow, epNow);

    cfg = init_project(commonOverrides{:}, 'Tf', tfNow);
    env = create_environment(cfg, obsInfo, actInfo);

    if stageIdx > 1 && opts.ResetOptimizerState
        agent = reset_optimizer_state(agent, cfg);
    end

    warmEpisodes = stage_value(opts.CriticWarmupEpisodes, stageIdx);
    warmupStats = [];
    if warmEpisodes > 0
        [agent, warmupStats] = run_critic_warmup(agent, env, cfg, warmEpisodes, opts.MakeTrainingPlots);
    end

    trainOpts = build_training_options(cfg, ...
        'MaxEpisodes', epNow, ...
        'SaveAgentEvery', opts.SaveAgentEvery, ...
        'Plots', plot_flag(opts.MakeTrainingPlots), ...
        'Verbose', opts.VerboseTraining);

    trainingStats = train(agent, env, trainOpts);

    compareResults = compare_baselines(agent, commonOverrides{:}, ...
        'Tf', tfNow, ...
        'FixedBaselineBackend', opts.FixedBaselineBackend, ...
        'MakePlots', opts.MakeEvalPlots);
    summaryTable = summarize_results(compareResults);

    stageTag = sprintf('%s_stage%d_tf%gs_ep%d', safeTag, stageIdx, tfNow, epNow);
    artifactSummary = struct();
    if opts.SaveArtifacts
        artifactSummary = save_phase_b_results(compareResults, ...
            'Cfg', cfg, ...
            'Agent', agent, ...
            'TrainingStats', trainingStats, ...
            'Tag', stageTag, ...
            'CloseFigure', opts.CloseFigures, ...
            'FigureVisible', false, ...
            'PrintMetrics', false);
    end

    stageRuns(stageIdx).index = stageIdx;
    stageRuns(stageIdx).tf = tfNow;
    stageRuns(stageIdx).episodes = epNow;
    stageRuns(stageIdx).warmupEpisodes = warmEpisodes;
    stageRuns(stageIdx).trainOpts = trainOpts;
    stageRuns(stageIdx).warmupStats = warmupStats;
    stageRuns(stageIdx).trainingStats = trainingStats;
    stageRuns(stageIdx).summaryTable = summaryTable;
    stageRuns(stageIdx).artifactSummary = artifactSummary;
end

fprintf('\n[Phase B-2] Multiseed (short horizon)...\n');
if opts.RunShortMultiseed
    shortReport = evaluate_phase_b_multiseed(agent, commonOverrides{:}, ...
        'Seeds', opts.ShortSeeds, ...
        'Tf', opts.ShortTf, ...
        'FixedBaselineBackend', opts.FixedBaselineBackend, ...
        'StrictCompositeGate', opts.StrictCompositeGate, ...
        'TargetVelGapPct', opts.TargetVelGapPct, ...
        'TargetBandGapPct', opts.TargetBandGapPct, ...
        'TargetForceReductionPct', opts.TargetForceReductionPct, ...
        'DisplayLabel', opts.ShortEvalDisplayLabel, ...
        'MakePlots', opts.MakeShortEvalPlots, ...
        'SaveArtifacts', opts.SaveArtifacts, ...
        'CloseFigure', opts.CloseFigures, ...
        'Tag', [safeTag, '_multiseed_short']);
else
    shortReport = empty_multiseed_report();
    fprintf('[Phase B-2] Multiseed (short horizon) skipped by config.\n');
end

fprintf('\n[Phase B-2] Multiseed (long horizon)...\n');
if opts.RunLongMultiseed
    longReport = evaluate_phase_b_multiseed(agent, commonOverrides{:}, ...
        'Seeds', opts.LongSeeds, ...
        'Tf', opts.LongTf, ...
        'FixedBaselineBackend', opts.FixedBaselineBackend, ...
        'StrictCompositeGate', opts.StrictCompositeGate, ...
        'TargetVelGapPct', opts.TargetVelGapPct, ...
        'TargetBandGapPct', opts.TargetBandGapPct, ...
        'TargetForceReductionPct', opts.TargetForceReductionPct, ...
        'DisplayLabel', opts.LongEvalDisplayLabel, ...
        'MakePlots', opts.MakeLongEvalPlots, ...
        'SaveArtifacts', opts.SaveArtifacts, ...
        'CloseFigure', opts.CloseFigures, ...
        'Tag', [safeTag, '_multiseed_long']);
else
    longReport = empty_multiseed_report();
    fprintf('[Phase B-2] Multiseed (long horizon) skipped by config.\n');
end

output = struct();
output.options = opts;
output.stageRuns = stageRuns;
output.shortReport = shortReport;
output.longReport = longReport;
output.agent = agent;
output.agentConfig = agentBuildCfg.agent;
output.pipelineArtifacts = struct();

if opts.SaveArtifacts
    cfgFinal = init_project(commonOverrides{:}, 'Tf', opts.LongTf);
    timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
    matPath = fullfile(cfgFinal.artifactDir, sprintf('%s_pipeline_%s.mat', safeTag, timestamp));
    latestMatPath = fullfile(cfgFinal.artifactDir, sprintf('%s_pipeline_latest.mat', safeTag));
    mdPath = fullfile(cfgFinal.artifactDir, sprintf('%s_pipeline_%s.md', safeTag, timestamp));
    latestMdPath = fullfile(cfgFinal.artifactDir, sprintf('%s_pipeline_latest.md', safeTag));
    agentPath = fullfile(cfgFinal.artifactDir, sprintf('%s_agent_%s.mat', safeTag, timestamp));
    latestAgentPath = fullfile(cfgFinal.artifactDir, sprintf('%s_agent_latest.mat', safeTag));

    pipelineSummary = struct();
    pipelineSummary.options = opts;
    pipelineSummary.stageRuns = strip_stage_runs(stageRuns);
    pipelineSummary.shortAggregate = shortReport.aggregateTable;
    pipelineSummary.longAggregate = longReport.aggregateTable;
    pipelineSummary.shortArtifacts = safe_artifacts(shortReport);
    pipelineSummary.longArtifacts = safe_artifacts(longReport);

    save(matPath, 'pipelineSummary', '-v7.3');
    save(latestMatPath, 'pipelineSummary', '-v7.3');
    save(agentPath, 'agent', 'cfgFinal', '-v7.3');
    save(latestAgentPath, 'agent', 'cfgFinal', '-v7.3');
    write_pipeline_markdown(mdPath, pipelineSummary);
    write_pipeline_markdown(latestMdPath, pipelineSummary);

    output.pipelineArtifacts.matPath = matPath;
    output.pipelineArtifacts.markdownPath = mdPath;
    output.pipelineArtifacts.agentPath = agentPath;
    output.pipelineArtifacts.latestMatPath = latestMatPath;
    output.pipelineArtifacts.latestMarkdownPath = latestMdPath;
    output.pipelineArtifacts.latestAgentPath = latestAgentPath;

    fprintf('\n================ Phase B-2 pipeline saved ================\n');
    fprintf('MAT : %s\n', matPath);
    fprintf('MD  : %s\n', mdPath);
    fprintf('AGT : %s\n', agentPath);
    fprintf('===========================================================\n\n');
end
end

function opts = default_options()
opts = struct( ...
    'RebuildModel', true, ...
    'Mode', 'paper', ...
    'FilterMode', 'lowpass', ...
    'SupervisorPeriod', 0.05, ...
    'TdwellSec', nan, ...
    'NormalizerProfile', 'post_drift_v1', ...
    'RewardScalingProfile', 'post_drift_v1', ...
    'UseJumpScaledSwitchPenalty', false, ...
    'DisturbanceType', 'paper_psd', ...
    'DisturbanceDataPath', '', ...
    'DisturbanceBandHz', [1.0, 80.0], ...
    'OfflineBestPolicy', 'fixed_k', ...
    'OfflineBestFixedK', 100.0, ...
    'OfflineBestFixedParams', [], ...
    'FixedBaselineBackend', 'simulink', ...
    'CfgOverrides', {{}}, ...
    'ModeTable', [ ...
        10.0, 8.0, 1.5; ...
        30.0, 4.1, 1.5; ...
        50.0, 3.0, 1.5; ...
        100.0, 2.1, 1.5], ...
    'ModeNames', {{'K=10', 'K=30', 'K=50', 'K=100'}}, ...
    'NominalFixed', [100.0; 2.1; 1.5], ...
    'MinDwellDecisions', 4, ...
    'AllowModeJump', false, ...
    'StageTf', [2.0, 5.0, 10.0], ...
    'StageEpisodes', [10, 100, 300], ...
    'ResetOptimizerState', false, ...
    'CriticWarmupEpisodes', 0, ...
    'StrictCompositeGate', true, ...
    'TargetVelGapPct', 15.0, ...
    'TargetBandGapPct', 15.0, ...
    'TargetForceReductionPct', 25.0, ...
    'RunShortMultiseed', true, ...
    'RunLongMultiseed', true, ...
    'SaveAgentEvery', 25, ...
    'ShortTf', 2.0, ...
    'LongTf', 10.0, ...
    'ShortSeeds', [1234, 2234, 3234, 4234, 5234], ...
    'LongSeeds', [1337, 2337, 3337], ...
    'InitialAgent', [], ...
    'InitialAgentPath', '', ...
    'MakeTrainingPlots', false, ...
    'MakeEvalPlots', true, ...
    'MakeShortEvalPlots', false, ...
    'MakeLongEvalPlots', true, ...
    'ShortEvalDisplayLabel', 'Short Multiseed', ...
    'LongEvalDisplayLabel', 'Long Multiseed', ...
    'VerboseTraining', false, ...
    'SaveArtifacts', true, ...
    'CloseFigures', false, ...
    'Tag', 'phase_b2');
end

function warn_if_not_mainline(opts)
% Warn when the run drifts away from the locked primary line.
% Supported primary lines:
%   A) paper_psd line: post_drift_v1 profiles
%   B) real_data line: realdata_constraint_v1/v2 profiles
isMainlineMode = strcmpi(opts.Mode, 'paper');
isMainlineFilter = strcmpi(opts.FilterMode, 'lowpass');
isMainlineLens = strcmpi(opts.OfflineBestPolicy, 'fixed_k') && abs(opts.OfflineBestFixedK - 100.0) < 1.0e-9;
isMainlineBackend = strcmpi(opts.FixedBaselineBackend, 'simulink');
distType = lower(char(string(opts.DisturbanceType)));
isPaperPsdLine = strcmp(distType, 'paper_psd') && ...
    strcmpi(opts.NormalizerProfile, 'post_drift_v1') && ...
    strcmpi(opts.RewardScalingProfile, 'post_drift_v1');
isRealDataLine = ismember(distType, {'real_data', 'measured', 'recording_mat', 'mat_file'}) && ...
    ismember(lower(char(string(opts.NormalizerProfile))), ...
        {'realdata_constraint_v1', 'real_data_constraint_v1', 'realdata_constraint_v2', 'real_data_constraint_v2'}) && ...
    ismember(lower(char(string(opts.RewardScalingProfile))), ...
        {'realdata_constraint_v1', 'real_data_constraint_v1', 'realdata_constraint_v2', 'real_data_constraint_v2'});

if ~(isMainlineMode && isMainlineFilter && isMainlineLens && isMainlineBackend && (isPaperPsdLine || isRealDataLine))
    warning('run_phase_b2_pipeline:nonMainlineMouth', ...
        ['This run is not using the locked primary mouth ', ...
        '(paper + lowpass + fixed_k=100 + {post_drift_v1 or realdata_constraint_v1/v2} + simulink fixed backend). ', ...
        'Use current settings intentionally for ablation/diagnostic runs.']);
end
end

function cfg = tune_agent_options_for_curriculum(cfg)
% Build PPO options against the longest episode horizon used in the run.
% This avoids a "short-horizon agent" when curriculum eventually reaches
% 10 s episodes.
minHorizon = max(80, 2 * cfg.supervisor.decisionCount);
cfg.agent.experienceHorizon = max(cfg.agent.experienceHorizon, minHorizon);
cfg.agent.miniBatchSize = min( ...
    cfg.agent.experienceHorizon, ...
    max(20, round(cfg.agent.experienceHorizon / 4)));
end

function opts = parse_options(opts, varargin)
idx = 1;
while idx <= numel(varargin)
    name = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch name
        case 'rebuildmodel'
            opts.RebuildModel = logical(value);
        case 'mode'
            opts.Mode = char(string(value));
        case 'filtermode'
            opts.FilterMode = char(string(value));
        case 'supervisorperiod'
            opts.SupervisorPeriod = value;
        case 'tdwellsec'
            opts.TdwellSec = value;
        case 'normalizerprofile'
            opts.NormalizerProfile = char(string(value));
        case 'rewardscalingprofile'
            opts.RewardScalingProfile = char(string(value));
        case 'usejumpscaledswitchpenalty'
            opts.UseJumpScaledSwitchPenalty = logical(value);
        case 'disturbancetype'
            opts.DisturbanceType = char(string(value));
        case 'disturbancedatapath'
            opts.DisturbanceDataPath = char(string(value));
        case 'disturbancebandhz'
            opts.DisturbanceBandHz = value;
        case 'offlinebestpolicy'
            opts.OfflineBestPolicy = char(string(value));
        case 'offlinebestfixedk'
            opts.OfflineBestFixedK = value;
        case 'offlinebestfixedparams'
            opts.OfflineBestFixedParams = value(:);
        case 'fixedbaselinebackend'
            opts.FixedBaselineBackend = lower(char(string(value)));
        case 'cfgoverrides'
            if iscell(value)
                opts.CfgOverrides = value;
            else
                error('CfgOverrides must be a cell array of init_project name-value pairs.');
            end
        case 'modetable'
            opts.ModeTable = value;
        case 'modenames'
            opts.ModeNames = normalize_mode_names(value);
        case 'nominalfixed'
            opts.NominalFixed = value(:);
        case 'mindwelldecisions'
            opts.MinDwellDecisions = value;
        case 'allowmodejump'
            opts.AllowModeJump = logical(value);
        case 'stagetf'
            opts.StageTf = value(:)';
        case 'stageepisodes'
            opts.StageEpisodes = value(:)';
        case 'resetoptimizerstate'
            opts.ResetOptimizerState = logical(value);
        case 'criticwarmupepisodes'
            opts.CriticWarmupEpisodes = value(:)';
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
        case 'runshortmultiseed'
            opts.RunShortMultiseed = logical(value);
        case 'runlongmultiseed'
            opts.RunLongMultiseed = logical(value);
        case 'saveagentevery'
            opts.SaveAgentEvery = value;
        case 'shorttf'
            opts.ShortTf = value;
        case 'longtf'
            opts.LongTf = value;
        case 'shortseeds'
            opts.ShortSeeds = value(:)';
        case 'longseeds'
            opts.LongSeeds = value(:)';
        case 'initialagent'
            opts.InitialAgent = value;
        case 'initialagentpath'
            opts.InitialAgentPath = char(string(value));
        case 'maketrainingplots'
            opts.MakeTrainingPlots = logical(value);
        case 'makeevalplots'
            opts.MakeEvalPlots = logical(value);
            opts.MakeShortEvalPlots = logical(value);
            opts.MakeLongEvalPlots = logical(value);
        case 'makeshortevalplots'
            opts.MakeShortEvalPlots = logical(value);
        case 'makelongevalplots'
            opts.MakeLongEvalPlots = logical(value);
        case 'shortevaldisplaylabel'
            opts.ShortEvalDisplayLabel = char(string(value));
        case 'longevaldisplaylabel'
            opts.LongEvalDisplayLabel = char(string(value));
        case 'verbosetraining'
            opts.VerboseTraining = logical(value);
        case 'saveartifacts'
            opts.SaveArtifacts = logical(value);
        case 'closefigures'
            opts.CloseFigures = logical(value);
        case 'tag'
            opts.Tag = char(string(value));
        otherwise
            error('Unknown run_phase_b2_pipeline option: %s', varargin{idx});
    end
    idx = idx + 2;
end
end

function validate_options(opts)
if numel(opts.StageTf) ~= numel(opts.StageEpisodes)
    error('StageTf and StageEpisodes must have the same length.');
end
if opts.MinDwellDecisions < 1
    error('MinDwellDecisions must be >= 1.');
end
if ~(isnan(opts.TdwellSec) || opts.TdwellSec > 0)
    error('TdwellSec must be NaN (disabled) or > 0.');
end
if size(opts.ModeTable, 2) ~= 3
    error('ModeTable must be [N x 3] with columns [K, f_lp, f_hp].');
end
if numel(opts.ModeNames) ~= size(opts.ModeTable, 1)
    error('ModeNames length must match ModeTable row count.');
end
if numel(opts.NominalFixed) ~= 3
    error('NominalFixed must be a 3-element vector [K; f_lp; f_hp].');
end
if ~ismember(lower(char(string(opts.OfflineBestPolicy))), {'auto_scan', 'fixed_k', 'locked_k', 'paper_k100', 'fixed_params', 'locked_params'})
    error('OfflineBestPolicy must be auto_scan/fixed_k/fixed_params (or aliases).');
end
if ~ismember(lower(char(string(opts.FixedBaselineBackend))), {'simulink', 'matlab'})
    error('FixedBaselineBackend must be ''simulink'' or ''matlab''.');
end
if ismember(lower(char(string(opts.OfflineBestPolicy))), {'fixed_params', 'locked_params'}) && numel(opts.OfflineBestFixedParams) ~= 3
    error('OfflineBestFixedParams must be a 3-element vector when OfflineBestPolicy is fixed_params.');
end
if ~isempty(opts.CfgOverrides) && mod(numel(opts.CfgOverrides), 2) ~= 0
    error('CfgOverrides must contain name-value pairs.');
end
if ~(isscalar(opts.CriticWarmupEpisodes) || numel(opts.CriticWarmupEpisodes) == numel(opts.StageTf))
    error('CriticWarmupEpisodes must be scalar or match StageTf length.');
end
if ~isempty(opts.InitialAgentPath) && ~isfile(opts.InitialAgentPath)
    error('InitialAgentPath not found: %s', opts.InitialAgentPath);
end
if strcmpi(opts.DisturbanceType, 'real_data')
    if isempty(strtrim(opts.DisturbanceDataPath))
        error('DisturbanceDataPath must be provided when DisturbanceType is real_data.');
    end
    if ~isfile(opts.DisturbanceDataPath)
        error('DisturbanceDataPath not found: %s', opts.DisturbanceDataPath);
    end
end
if ~opts.RunShortMultiseed && ~opts.RunLongMultiseed
    error('At least one of RunShortMultiseed or RunLongMultiseed must be true.');
end
end

function names = normalize_mode_names(value)
% Accept {'K=30','K=50','K=100'} and also nested {{...}} forms.
if isstring(value)
    names = cellstr(value(:)');
    return;
end

if ischar(value)
    names = {char(value)};
    return;
end

if ~iscell(value)
    error('ModeNames must be a cell array, string array, or char.');
end

if numel(value) == 1 && iscell(value{1})
    value = value{1};
end

names = value(:)';
for idx = 1:numel(names)
    names{idx} = char(string(names{idx}));
end
end

function text = plot_flag(makePlots)
if makePlots
    text = 'training-progress';
else
    text = 'none';
end
end

function value = stage_value(inputValue, stageIdx)
if isscalar(inputValue)
    value = inputValue;
else
    value = inputValue(stageIdx);
end
value = max(0, round(double(value)));
end

function agentOut = reset_optimizer_state(agentIn, cfg)
% Rebuild PPO optimizer state while preserving actor/critic weights.
agentOut = agentIn;
try
    actor = getActor(agentIn);
    critic = getCritic(agentIn);
    opts = rlPPOAgentOptions( ...
        'SampleTime', cfg.supervisor.sampleTime, ...
        'ExperienceHorizon', cfg.agent.experienceHorizon, ...
        'MiniBatchSize', cfg.agent.miniBatchSize, ...
        'ClipFactor', cfg.agent.clipFactor, ...
        'EntropyLossWeight', cfg.agent.entropyWeight);
    opts.ActorOptimizerOptions.LearnRate = cfg.agent.actorLearnRate;
    opts.CriticOptimizerOptions.LearnRate = cfg.agent.criticLearnRate;
    agentOut = rlPPOAgent(actor, critic, opts);
catch ME
    warning(ME.identifier, 'Failed to reset optimizer state, fallback to existing agent: %s', ME.message);
end
end

function [agent, warmupStats] = run_critic_warmup(agent, env, cfg, warmEpisodes, makeTrainingPlots)
% Critic-first warmup: freeze actor LR near zero for a few episodes.
warmupStats = [];
if warmEpisodes <= 0
    return;
end

canTuneActor = true;
origActorLR = [];
origEntropy = [];
try
    origActorLR = agent.AgentOptions.ActorOptimizerOptions.LearnRate;
    origEntropy = agent.AgentOptions.EntropyLossWeight;
    agent.AgentOptions.ActorOptimizerOptions.LearnRate = 1.0e-12;
    agent.AgentOptions.EntropyLossWeight = 0.0;
catch
    canTuneActor = false;
end
if ~canTuneActor
    warning('Critic warmup skipped: agent options are not writable in current MATLAB version.');
    return;
end

warmOpts = build_training_options(cfg, ...
    'MaxEpisodes', warmEpisodes, ...
    'SaveAgentEvery', 1e9, ...
    'Plots', plot_flag(makeTrainingPlots), ...
    'Verbose', false);
warmupStats = train(agent, env, warmOpts);

agent.AgentOptions.ActorOptimizerOptions.LearnRate = origActorLR;
agent.AgentOptions.EntropyLossWeight = origEntropy;
end

function agent = resolve_initial_agent(opts, cfg, obsInfo, actInfo)
% Resolve initial PPO agent:
%   1) explicit InitialAgent object
%   2) load from InitialAgentPath (supports `agent` or `output.agent`)
%   3) fallback build_agent(cfg, obsInfo, actInfo)
if ~isempty(opts.InitialAgent)
    agent = unwrap_agent_like(opts.InitialAgent);
    return;
end
if ~isempty(opts.InitialAgentPath)
    data = load(opts.InitialAgentPath);
    if isfield(data, 'agent')
        agent = unwrap_agent_like(data.agent);
        return;
    end
    if isfield(data, 'output') && isstruct(data.output) && isfield(data.output, 'agent')
        agent = unwrap_agent_like(data.output.agent);
        return;
    end
    error('InitialAgentPath does not contain `agent` or `output.agent`: %s', opts.InitialAgentPath);
end
agent = build_agent(cfg, obsInfo, actInfo);
end

function agent = unwrap_agent_like(value)
agent = value;
if isstruct(value) && isfield(value, 'agent')
    agent = value.agent;
end
end

function summaryTable = summarize_results(results)
fieldOrder = {'passive', 'nominalFixed', 'offlineBest', 'rlSupervisor'};
caseType = strings(0, 1);
caseName = strings(0, 1);
vcGrade = strings(0, 1);
rmsAcc = zeros(0, 1);
rmsVelocity = zeros(0, 1);
rmsForce = zeros(0, 1);
maxBandVelocity = zeros(0, 1);

for idx = 1:numel(fieldOrder)
    key = fieldOrder{idx};
    if ~isfield(results, key)
        continue;
    end
    trace = results.(key);
    caseType(end + 1, 1) = string(key); %#ok<AGROW>
    caseName(end + 1, 1) = string(trace.label); %#ok<AGROW>
    vcGrade(end + 1, 1) = string(trace.vcMetrics.grade); %#ok<AGROW>
    rmsAcc(end + 1, 1) = trace.metrics.rmsAcc; %#ok<AGROW>
    rmsVelocity(end + 1, 1) = trace.metrics.rmsVelocity; %#ok<AGROW>
    rmsForce(end + 1, 1) = trace.metrics.rmsForce; %#ok<AGROW>
    maxBandVelocity(end + 1, 1) = trace.vcMetrics.maxBandRmsVelocity; %#ok<AGROW>
end

summaryTable = table(caseType, caseName, vcGrade, rmsAcc, rmsVelocity, rmsForce, maxBandVelocity);
end

function stageLight = strip_stage_runs(stageRuns)
stageCount = numel(stageRuns);
stageLight = repmat(struct( ...
    'index', 0, ...
    'tf', 0.0, ...
    'episodes', 0, ...
    'warmupEpisodes', 0, ...
    'summaryTable', table(), ...
    'artifactSummary', struct()), stageCount, 1);

for idx = 1:stageCount
    stageLight(idx).index = stageRuns(idx).index;
    stageLight(idx).tf = stageRuns(idx).tf;
    stageLight(idx).episodes = stageRuns(idx).episodes;
    stageLight(idx).warmupEpisodes = stageRuns(idx).warmupEpisodes;
    stageLight(idx).summaryTable = stageRuns(idx).summaryTable;
    stageLight(idx).artifactSummary = stageRuns(idx).artifactSummary;
end
end

function out = safe_artifacts(report)
out = struct();
if ~isempty(report) && isfield(report, 'artifactSummary')
    out = report.artifactSummary;
end
end

function out = sanitize_eval_label(in, fallback)
raw = strtrim(char(string(in)));
if isempty(raw)
    out = fallback;
    return;
end
isPrintableAscii = all(raw >= 32 & raw <= 126);
if isPrintableAscii
    out = raw;
else
    out = fallback;
end
end

function report = empty_multiseed_report()
report = struct();
report.options = struct();
report.cfg = struct();
report.seedResults = {};
report.disturbanceInfo = {};
report.detailTable = table();
report.aggregateTable = table();
report.acceptanceSummary = struct();
report.artifactSummary = struct();
end

function write_pipeline_markdown(path, summary)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to open Phase B-2 markdown summary for writing: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# Phase B-2 Pipeline Summary\n\n');
fprintf(fid, '- Mode: `%s`\n', summary.options.Mode);
fprintf(fid, '- Supervisor period: `%.3g s`\n', summary.options.SupervisorPeriod);
fprintf(fid, '- Dwell seconds: `%.3g s`\n', summary.options.TdwellSec);
fprintf(fid, '- Filter mode: `%s`\n', summary.options.FilterMode);
fprintf(fid, '- Normalizer profile: `%s`\n', summary.options.NormalizerProfile);
fprintf(fid, '- Reward scaling profile: `%s`\n', summary.options.RewardScalingProfile);
fprintf(fid, '- Offline best policy: `%s`\n', summary.options.OfflineBestPolicy);
fprintf(fid, '- Fixed baseline backend: `%s`\n', summary.options.FixedBaselineBackend);
if strcmpi(summary.options.OfflineBestPolicy, 'fixed_k') || strcmpi(summary.options.OfflineBestPolicy, 'locked_k') || strcmpi(summary.options.OfflineBestPolicy, 'paper_k100')
    fprintf(fid, '- Offline best locked K: `%.3g`\n', summary.options.OfflineBestFixedK);
elseif strcmpi(summary.options.OfflineBestPolicy, 'fixed_params') || strcmpi(summary.options.OfflineBestPolicy, 'locked_params')
    fprintf(fid, '- Offline best locked params: `%s`\n', mat2str(summary.options.OfflineBestFixedParams(:)'));
end
fprintf(fid, '- Min dwell decisions: `%d`\n', summary.options.MinDwellDecisions);
fprintf(fid, '- Allow mode jump: `%d`\n', summary.options.AllowModeJump);
fprintf(fid, '- Jump-scaled switch penalty: `%d`\n', summary.options.UseJumpScaledSwitchPenalty);
fprintf(fid, '- Reset optimizer state between stages: `%d`\n', summary.options.ResetOptimizerState);
fprintf(fid, '- Critic warmup episodes: `%s`\n', mat2str(summary.options.CriticWarmupEpisodes));
fprintf(fid, '- Strict composite gate(vel+VC+force): `%d`\n', summary.options.StrictCompositeGate);
fprintf(fid, '- Disturbance: `%s` in [%.1f, %.1f] Hz\n\n', ...
    summary.options.DisturbanceType, ...
    summary.options.DisturbanceBandHz(1), summary.options.DisturbanceBandHz(2));

fprintf(fid, '## Curriculum Stages\n\n');
fprintf(fid, '| Stage | Tf (s) | Episodes |\n');
fprintf(fid, '|---:|---:|---:|\n');
for idx = 1:numel(summary.stageRuns)
    fprintf(fid, '| %d | %.3g | %d |\n', ...
        summary.stageRuns(idx).index, ...
        summary.stageRuns(idx).tf, ...
        summary.stageRuns(idx).episodes);
end
fprintf(fid, '\n');

fprintf(fid, '## Stage Baseline Snapshot\n\n');
for idx = 1:numel(summary.stageRuns)
    tbl = summary.stageRuns(idx).summaryTable;
    fprintf(fid, '### Stage %d (Tf=%.3g s)\n\n', summary.stageRuns(idx).index, summary.stageRuns(idx).tf);
    fprintf(fid, '| Case | VC | RMS acc | RMS vel | RMS force | Max 1/3 octave vel |\n');
    fprintf(fid, '|---|---|---:|---:|---:|---:|\n');
    for row = 1:height(tbl)
        fprintf(fid, '| %s | %s | %.6e | %.6e | %.6e | %.6e |\n', ...
            char(tbl.caseName(row)), char(tbl.vcGrade(row)), ...
            tbl.rmsAcc(row), tbl.rmsVelocity(row), ...
            tbl.rmsForce(row), tbl.maxBandVelocity(row));
    end
    fprintf(fid, '\n');
end

fprintf(fid, '## Multiseed Short Horizon\n\n');
write_aggregate_table(fid, summary.shortAggregate, 'Skipped');
fprintf(fid, '\n## Multiseed Long Horizon\n\n');
write_aggregate_table(fid, summary.longAggregate, 'Skipped');
fprintf(fid, '\n');
end

function write_aggregate_table(fid, tbl, emptyText)
if nargin < 3
    emptyText = 'Skipped';
end
if isempty(tbl) || height(tbl) == 0
    fprintf(fid, '_%s_\n', emptyText);
    return;
end
fprintf(fid, '| Case | Band vel mean | RMS acc mean | RMS vel mean | RMS force mean | Vel improve vs passive | Force vs Offline Best | Acc delta vs Offline Best |\n');
fprintf(fid, '|---|---:|---:|---:|---:|---:|---:|---:|\n');
for idx = 1:height(tbl)
    fprintf(fid, '| %s | %.6e | %.6e | %.6e | %.6e | %.2f%% | %.2f%% | %.2f%% |\n', ...
        char(tbl.caseLabel(idx)), ...
        tbl.meanBandVelocity(idx), ...
        tbl.meanRmsAcc(idx), ...
        tbl.meanRmsVelocity(idx), ...
        tbl.meanRmsForce(idx), ...
        tbl.velImproveVsPassivePct(idx), ...
        tbl.forceVsOfflineBestPct(idx), ...
        tbl.accVsOfflineBestPct(idx));
end
end
