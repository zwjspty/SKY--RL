function report = run_phase_d4_lowcost_matrix(varargin)
%RUN_PHASE_D4_LOWCOST_MATRIX Run the prioritized robustness matrix first.
%
% Deep-research preferred low-cost group:
% G1-G6 via reduced RMS/Band combinations before full grid expansion.

opts = struct( ...
    'Agent', [], ...
    'AgentPath', '', ...
    'Tf', 10, ...
    'Seeds', [4441 4442 4443 4444 4445], ...
    'RunFullAfterPass', true, ...
    'FullRmsScales', [0.8 1.0 1.2], ...
    'FullBandSet', [1 60; 1 80; 1 100], ...
    'DisturbanceDataPath', 'C:\\Users\\Administrator\\Desktop\\RL+SKY\\Recording231.mat', ...
    'NormalizerProfile', 'realdata_constraint_v2', ...
    'RewardScalingProfile', 'realdata_constraint_v2', ...
    'Tag', 'phase_d4_realdata_lowcost_matrix');
opts = parse_options(opts, varargin{:});
validate_options(opts);

agent = resolve_agent(opts.Agent, opts.AgentPath);

% Priority set (G1-G6): small matrix first.
lowCostReport = run_phase_c2_robustness_matrix( ...
    'Agent', agent, ...
    'FixedBaselineBackend', 'simulink', ...
    'DisturbanceType', 'real_data', ...
    'RmsScales', [0.8 1.0 1.2], ...
    'BandSet', [1 60; 1 80], ...
    'Seeds', opts.Seeds, ...
    'Tf', opts.Tf, ...
    'CfgOverrides', {'ArtifactSubdir', '10_真实数据约束主线', ...
        'DisturbanceType', 'real_data', ...
        'DisturbanceDataPath', opts.DisturbanceDataPath, ...
        'DisturbanceMatchRmsAccel', true, ...
        'NormalizerProfile', opts.NormalizerProfile, ...
        'RewardScalingProfile', opts.RewardScalingProfile}, ...
    'Tag', opts.Tag);

report = struct();
report.options = opts;
report.lowCostReport = lowCostReport;
report.lowCostPass = (lowCostReport.passCount == lowCostReport.totalCount);
report.lowCostConstraintGate = evaluate_realdata_constraint_gate(lowCostReport, ...
    'Tag', [opts.Tag, '_constraint_lowcost'], ...
    'MakePlots', false, ...
    'SaveArtifacts', true);
report.fullReport = struct();
report.fullRunExecuted = false;
report.fullPass = false;
report.fullConstraintGate = struct();

if opts.RunFullAfterPass && report.lowCostPass
    fprintf('\n[Phase D4] Low-cost matrix passed, expanding to full matrix...\n');
    fullTag = [opts.Tag, '_full'];
    fullReport = run_phase_c2_robustness_matrix( ...
        'Agent', agent, ...
        'FixedBaselineBackend', 'simulink', ...
        'DisturbanceType', 'real_data', ...
        'RmsScales', opts.FullRmsScales, ...
        'BandSet', opts.FullBandSet, ...
        'Seeds', opts.Seeds, ...
        'Tf', opts.Tf, ...
        'CfgOverrides', {'ArtifactSubdir', '10_真实数据约束主线', ...
            'DisturbanceType', 'real_data', ...
            'DisturbanceDataPath', opts.DisturbanceDataPath, ...
            'DisturbanceMatchRmsAccel', true, ...
        'NormalizerProfile', opts.NormalizerProfile, ...
        'RewardScalingProfile', opts.RewardScalingProfile}, ...
        'Tag', fullTag);
    report.fullReport = fullReport;
    report.fullRunExecuted = true;
    report.fullPass = (fullReport.passCount == fullReport.totalCount);
    report.fullConstraintGate = evaluate_realdata_constraint_gate(fullReport, ...
        'Tag', [fullTag, '_constraint'], ...
        'MakePlots', false, ...
        'SaveArtifacts', true);
elseif opts.RunFullAfterPass
    fprintf('\n[Phase D4] Low-cost matrix failed, skip full matrix expansion.\n');
end
end

function opts = parse_options(opts, varargin)
if mod(numel(varargin), 2) ~= 0
    error('run_phase_d4_lowcost_matrix options must be name-value pairs.');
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
        case 'tf'
            opts.Tf = value;
        case 'seeds'
            opts.Seeds = value(:)';
        case 'runfullafterpass'
            opts.RunFullAfterPass = logical(value);
        case 'fullrmsscales'
            opts.FullRmsScales = value(:)';
        case 'fullbandset'
            opts.FullBandSet = value;
        case 'tag'
            opts.Tag = char(string(value));
        case 'disturbancedatapath'
            opts.DisturbanceDataPath = char(string(value));
        case 'normalizerprofile'
            opts.NormalizerProfile = char(string(value));
        case 'rewardscalingprofile'
            opts.RewardScalingProfile = char(string(value));
        otherwise
            error('Unknown run_phase_d4_lowcost_matrix option: %s', varargin{idx});
    end
    idx = idx + 2;
end
end

function validate_options(opts)
if opts.Tf <= 0
    error('Tf must be positive.');
end
if isempty(opts.Seeds)
    error('Seeds cannot be empty.');
end
if any(opts.FullRmsScales <= 0)
    error('FullRmsScales must be positive.');
end
if size(opts.FullBandSet, 2) ~= 2
    error('FullBandSet must be an [N x 2] matrix [f_low, f_high].');
end
if any(opts.FullBandSet(:, 1) <= 0) || any(opts.FullBandSet(:, 2) <= opts.FullBandSet(:, 1))
    error('Each FullBandSet row must satisfy 0 < f_low < f_high.');
end
if ~isfile(opts.DisturbanceDataPath)
    error('DisturbanceDataPath not found: %s', opts.DisturbanceDataPath);
end
end

function agent = resolve_agent(agentObj, agentPath)
if ~isempty(agentObj)
    agent = agentObj;
    return;
end
if ~isempty(agentPath)
    loaded = load(agentPath, 'agent');
    if ~isfield(loaded, 'agent')
        error('AgentPath does not contain variable `agent`: %s', agentPath);
    end
    agent = loaded.agent;
    return;
end
if evalin('base', 'exist(''agent'', ''var'')')
    agent = evalin('base', 'agent');
    return;
end
error('No agent provided. Use Agent / AgentPath / base workspace agent.');
end

