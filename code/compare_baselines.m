function results = compare_baselines(agent, varargin)
%COMPARE_BASELINES Compare passive, nominal fixed, offline-best, and RL supervisor.

opts = struct( ...
    'MakePlots', true, ...
    'FixedBaselineBackend', 'simulink', ...
    'EquivalenceCheckMode', 'warn');
cfgArgs = {};
for idx = 1:2:numel(varargin)
    name = varargin{idx};
    value = varargin{idx + 1};
    switch lower(char(string(name)))
        case 'makeplots'
            opts.MakePlots = logical(value);
        case 'fixedbaselinebackend'
            opts.FixedBaselineBackend = lower(char(string(value)));
        case 'equivalencecheckmode'
            opts.EquivalenceCheckMode = lower(char(string(value)));
        otherwise
            cfgArgs = [cfgArgs, varargin(idx:idx + 1)]; %#ok<AGROW>
    end
end

cfg = init_project(cfgArgs{:});
[ground_disturbance, disturbanceInfo] = generate_evaluation_disturbance(cfg, cfg.evaluation.seed);

results = struct();
results.disturbanceInfo = disturbanceInfo;
results.passive = simulate_baseline(cfg, ground_disturbance, 'passive');

requestedBackend = lower(char(string(opts.FixedBaselineBackend)));
if ~ismember(requestedBackend, {'simulink', 'matlab'})
    error('FixedBaselineBackend must be ''simulink'' or ''matlab''.');
end

useSimulinkFixed = strcmp(requestedBackend, 'simulink') && ...
    nargin >= 1 && ~isempty(agent) && strcmpi(cfg.supervisor.actionType, 'discrete_modes');
effectiveBackend = requestedBackend;
if strcmp(requestedBackend, 'simulink') && ~useSimulinkFixed
    effectiveBackend = 'matlab';
    warning('compare_baselines:backendFallback', ...
        ['FixedBaselineBackend=simulink requested, but fallback to matlab ', ...
        '(agent missing or non-discrete action type).']);
end

if useSimulinkFixed
    nominalModeIdx = resolve_mode_index(cfg.paper.rlModeTable, cfg.controller.nominalFixedSkyhook);
    results.nominalFixed = evaluate_agent(agent, ground_disturbance, false, cfgArgs{:}, ...
        'ForceActionMode', nominalModeIdx, ...
        'LabelOverride', 'Nominal Fixed Skyhook');

    offlineBestMatlab = find_offline_best_skyhook(cfg, ground_disturbance);
    offlineModeIdx = resolve_mode_index(cfg.paper.rlModeTable, offlineBestMatlab.bestParams);
    results.offlineBest = evaluate_agent(agent, ground_disturbance, false, cfgArgs{:}, ...
        'ForceActionMode', offlineModeIdx, ...
        'LabelOverride', sprintf('Offline Best Fixed (K=%.2f)', cfg.paper.rlModeTable(offlineModeIdx, 1)));
    results.offlineBest.bestParams = cfg.paper.rlModeTable(offlineModeIdx, :)';
    results.offlineBest.selectionPolicy = offlineBestMatlab.selectionPolicy;
else
    results.nominalFixed = simulate_baseline(cfg, ground_disturbance, 'nominal_fixed');
    results.offlineBest = find_offline_best_skyhook(cfg, ground_disturbance);
end

if nargin < 1 || isempty(agent)
    agent = [];
end
if ~isempty(agent)
    results.rlSupervisor = evaluate_agent(agent, ground_disturbance, false, cfgArgs{:});
end

results.comparisonMeta = struct();
results.comparisonMeta.fixedBaselineBackendRequested = requestedBackend;
results.comparisonMeta.fixedBaselineBackend = effectiveBackend;
results.comparisonMeta.fixedBaselineSimulinkAligned = strcmp(effectiveBackend, 'simulink');
results.comparisonMeta.equivalenceCheckMode = opts.EquivalenceCheckMode;

results.equivalenceCheck = build_equivalence_check(results, opts.EquivalenceCheckMode);
if strcmpi(results.equivalenceCheck.mode, 'warn') && ...
        results.equivalenceCheck.triggered && ~results.equivalenceCheck.pass
    warning('compare_baselines:equivalenceWarn', '%s', results.equivalenceCheck.message);
elseif strcmpi(results.equivalenceCheck.mode, 'error') && ...
        results.equivalenceCheck.triggered && ~results.equivalenceCheck.pass
    error('compare_baselines:equivalenceError', '%s', results.equivalenceCheck.message);
end

if opts.MakePlots
    plot_comparison(results, cfg);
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

function eq = build_equivalence_check(results, modeName)
eq = struct();
eq.mode = lower(char(string(modeName)));
if isempty(eq.mode)
    eq.mode = 'warn';
end
if ~ismember(eq.mode, {'off', 'warn', 'error'})
    eq.mode = 'warn';
end
eq.enabled = ~strcmp(eq.mode, 'off');
eq.triggered = false;
eq.pass = true;
eq.deltaAcc = nan;
eq.deltaVel = nan;
eq.deltaForce = nan;
eq.deltaAccPct = nan;
eq.deltaVelPct = nan;
eq.deltaForcePct = nan;
eq.kRl = nan;
eq.kNominal = nan;
eq.message = 'Equivalence check skipped.';

if ~eq.enabled
    eq.message = 'Equivalence check disabled.';
    return;
end
if ~isfield(results, 'rlSupervisor') || ~isfield(results, 'nominalFixed')
    eq.message = 'Equivalence check skipped (missing rlSupervisor or nominalFixed trace).';
    return;
end

rl = results.rlSupervisor;
nom = results.nominalFixed;
[rlConst, rlK] = constant_k_value(rl.kTrace);
[nomConst, nomK] = constant_k_value(nom.kTrace);
eq.kRl = rlK;
eq.kNominal = nomK;

if ~(rlConst && nomConst)
    eq.message = 'Equivalence check skipped (K is not constant on RL or nominal trace).';
    return;
end
if ~(rl.metrics.switchCount == 0 && rl.metrics.tvK == 0 && ...
        nom.metrics.switchCount == 0 && nom.metrics.tvK == 0)
    eq.message = 'Equivalence check skipped (switchCount/TV(K) not zero).';
    return;
end
if abs(rlK - nomK) > 1.0e-9
    eq.message = sprintf('Equivalence check skipped (K mismatch: RL %.6g vs nominal %.6g).', rlK, nomK);
    return;
end

eq.triggered = true;
eq.deltaAcc = abs(rl.metrics.rmsAcc - nom.metrics.rmsAcc);
eq.deltaVel = abs(rl.metrics.rmsVelocity - nom.metrics.rmsVelocity);
eq.deltaForce = abs(rl.metrics.rmsForce - nom.metrics.rmsForce);
eq.deltaAccPct = 100 * eq.deltaAcc / max(abs(nom.metrics.rmsAcc), eps);
eq.deltaVelPct = 100 * eq.deltaVel / max(abs(nom.metrics.rmsVelocity), eps);
eq.deltaForcePct = 100 * eq.deltaForce / max(abs(nom.metrics.rmsForce), eps);

tolPct = 0.5;
eq.pass = (eq.deltaAccPct <= tolPct) && (eq.deltaVelPct <= tolPct) && (eq.deltaForcePct <= tolPct);
if eq.pass
    eq.message = sprintf(['Same-K equivalence PASS: K=%.6g, ', ...
        'dAcc=%.3e (%.4f%%), dVel=%.3e (%.4f%%), dForce=%.3e (%.4f%%).'], ...
        rlK, eq.deltaAcc, eq.deltaAccPct, eq.deltaVel, eq.deltaVelPct, eq.deltaForce, eq.deltaForcePct);
else
    eq.message = sprintf(['Same-K equivalence WARN: K=%.6g, ', ...
        'dAcc=%.3e (%.4f%%), dVel=%.3e (%.4f%%), dForce=%.3e (%.4f%%). ', ...
        'Check backend/seed/normalizer consistency.'], ...
        rlK, eq.deltaAcc, eq.deltaAccPct, eq.deltaVel, eq.deltaVelPct, eq.deltaForce, eq.deltaForcePct);
end
end

function [isConst, kVal] = constant_k_value(kTrace)
kVal = nan;
isConst = false;
if isempty(kTrace)
    return;
end
kVec = kTrace(:);
if all(isnan(kVec))
    return;
end
isConst = max(kVec) - min(kVec) <= 1.0e-9;
if isConst
    kVal = median(kVec);
end
end
