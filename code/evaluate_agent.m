function result = evaluate_agent(agent, ground_disturbance, makePlots, varargin)
%EVALUATE_AGENT Evaluate a trained supervisor agent on one disturbance.

if nargin < 1 || isempty(agent)
    if evalin('base', 'exist(''agent'', ''var'')')
        agent = evalin('base', 'agent');
    else
        error('evaluate_agent requires an agent input or a base workspace variable named agent.');
    end
end

[evalOpts, cfgArgs] = parse_eval_options(varargin{:});

cfg = init_project(cfgArgs{:});
if nargin < 2 || isempty(ground_disturbance)
    ground_disturbance = generate_evaluation_disturbance(cfg, cfg.evaluation.seed);
end
if nargin < 3
    makePlots = true;
end

assignin('base', 'agent', agent);
assignin('base', 'ground_disturbance', ground_disturbance);
forcedCleanup = setup_forced_action_eval(evalOpts); %#ok<NASGU>
ensure_mainline_model_loaded(cfg);

agentBlk = [cfg.modelName '/RL Agent'];
prevExploration = '';
restoreObj = []; %#ok<NASGU>
try
    prevExploration = get_param(agentBlk, 'UseExplorationPolicy');
    set_param(agentBlk, 'UseExplorationPolicy', 'off');
    restoreObj = onCleanup(@() restore_exploration(agentBlk, prevExploration)); %#ok<NASGU>
catch
    % Keep compatibility across toolbox versions where this parameter may differ.
end

[simOut, agent] = run_sim_with_agent_recovery(cfg, agent);

accData = extractSignal(simOut, 'acc_data');
forceData = extractSignal(simOut, 'force_data');
kData = extractSignal(simOut, 'k_data');

result = evaluate_trace(accData / cfg.scale.acc, forceData, ground_disturbance(:, 2), cfg, 'RL-Supervisor', kData);
if ~isempty(evalOpts.LabelOverride)
    result.label = char(string(evalOpts.LabelOverride));
elseif strcmpi(cfg.mode, 'C')
    result.label = 'RL-C';
elseif strcmpi(cfg.mode, 'C+')
    result.label = 'RL-C+';
else
    result.label = 'RL-Supervisor';
end

if makePlots
    plot_single_result(result, cfg);
end
end

function [simOut, agent] = run_sim_with_agent_recovery(cfg, agent)
assignin('base', 'agent', agent);
try
    simOut = sim(cfg.modelName, ...
        'StopTime', num2str(cfg.simulation.Tf - cfg.simulation.Ts), ...
        'ReturnWorkspaceOutputs', 'on');
catch ME
    if ~is_function_model_handle_error(ME)
        rethrow(ME);
    end

    % clear functions can invalidate inmem deep-learning handles.
    % Refresh the agent object via save/load and retry once.
    agent = refresh_agent_object(agent);
    assignin('base', 'agent', agent);
    simOut = sim(cfg.modelName, ...
        'StopTime', num2str(cfg.simulation.Tf - cfg.simulation.Ts), ...
        'ReturnWorkspaceOutputs', 'on');
end
end

function tf = is_function_model_handle_error(ME)
txt = lower(getReport(ME, 'extended', 'hyperlinks', 'off'));
tf = contains(txt, 'unable to evaluate function model') || ...
    contains(txt, 'inmem:///deep_learning') || ...
    contains(txt, 'now inaccessible');
end

function agentOut = refresh_agent_object(agentIn)
tmpPath = [tempname, '_agent_refresh.mat'];
agentTmp = agentIn; %#ok<NASGU>
save(tmpPath, 'agentTmp', '-v7.3');
loaded = load(tmpPath, 'agentTmp');
if exist(tmpPath, 'file')
    delete(tmpPath);
end
agentOut = loaded.agentTmp;
end

function restore_exploration(agentBlk, prevExploration)
try
    set_param(agentBlk, 'UseExplorationPolicy', prevExploration);
catch
end
end

function [evalOpts, cfgArgs] = parse_eval_options(varargin)
evalOpts = struct( ...
    'ForceActionMode', [], ...
    'ForceActionStrictFixed', false, ...
    'LabelOverride', '');
cfgArgs = {};

if mod(numel(varargin), 2) ~= 0
    error('evaluate_agent options must be name-value pairs.');
end

for idx = 1:2:numel(varargin)
    name = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch name
        case 'forceactionmode'
            evalOpts.ForceActionMode = value;
        case 'forceactionstrictfixed'
            evalOpts.ForceActionStrictFixed = logical(value);
        case 'labeloverride'
            evalOpts.LabelOverride = value;
        otherwise
            cfgArgs = [cfgArgs, varargin(idx:idx + 1)]; %#ok<AGROW>
    end
end
end

function cleanupObj = setup_forced_action_eval(evalOpts)
cleanupObj = [];
if isempty(evalOpts.ForceActionMode)
    return;
end

forceMode = double(evalOpts.ForceActionMode);
if ~isscalar(forceMode) || ~isfinite(forceMode)
    error('ForceActionMode must be a finite scalar.');
end

hadFlag = evalin('base', 'exist(''paper_force_action_eval'', ''var'')');
hadValue = evalin('base', 'exist(''paper_force_action_value'', ''var'')');
hadStrict = evalin('base', 'exist(''paper_force_action_strict_fixed'', ''var'')');
prevFlag = [];
prevValue = [];
prevStrict = [];
if hadFlag
    prevFlag = evalin('base', 'paper_force_action_eval');
end
if hadValue
    prevValue = evalin('base', 'paper_force_action_value');
end
if hadStrict
    prevStrict = evalin('base', 'paper_force_action_strict_fixed');
end

assignin('base', 'paper_force_action_eval', 1);
assignin('base', 'paper_force_action_value', forceMode);
assignin('base', 'paper_force_action_strict_fixed', double(evalOpts.ForceActionStrictFixed));
cleanupObj = onCleanup(@() restore_forced_action_eval(hadFlag, hadValue, hadStrict, prevFlag, prevValue, prevStrict));
end

function restore_forced_action_eval(hadFlag, hadValue, hadStrict, prevFlag, prevValue, prevStrict)
if hadFlag
    assignin('base', 'paper_force_action_eval', prevFlag);
else
    evalin('base', 'clear(''paper_force_action_eval'')');
end

if hadValue
    assignin('base', 'paper_force_action_value', prevValue);
else
    evalin('base', 'clear(''paper_force_action_value'')');
end

if hadStrict
    assignin('base', 'paper_force_action_strict_fixed', prevStrict);
else
    evalin('base', 'clear(''paper_force_action_strict_fixed'')');
end
end
