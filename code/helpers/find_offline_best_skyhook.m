function result = find_offline_best_skyhook(cfg, ground_disturbance)
%FIND_OFFLINE_BEST_SKYHOOK Scan fixed K values and return the best baseline.

policy = resolve_offline_best_policy(cfg);
if ~strcmp(policy, 'auto_scan')
    lockedParams = resolve_locked_params(cfg, policy);
    result = simulate_baseline(cfg, ground_disturbance, 'offline_best', lockedParams);
    result.label = sprintf('Offline Best Fixed (K=%.2f)', lockedParams(1));
    result.bestParams = lockedParams;
    result.selectionPolicy = policy;
    return;
end

bestScore = inf;
bestParams = cfg.controller.nominalFixedSkyhook;
bestResult = [];

if strcmpi(cfg.supervisor.actionType, 'discrete_modes')
    candidateTable = cfg.paper.baselineFamilyTable;
else
    kCandidates = linspace(cfg.supervisor.kMin, cfg.supervisor.kMax, 30);
    candidateTable = zeros(numel(kCandidates), 3);
    for idx = 1:numel(kCandidates)
        kGain = kCandidates(idx);
        candidateTable(idx, :) = [kGain, lookup_flp_from_k(kGain, cfg), cfg.supervisor.fHpFixed];
    end
end

for idx = 1:size(candidateTable, 1)
    params = candidateTable(idx, :)';
    candidate = simulate_baseline(cfg, ground_disturbance, 'offline_best', params);
    score = score_offline_candidate(candidate, cfg);
    if score < bestScore
        bestScore = score;
        bestParams = params;
        bestResult = candidate;
    end
end

result = bestResult;
result.label = sprintf('Offline Best Fixed (K=%.2f)', bestParams(1));
result.bestParams = bestParams;
result.selectionPolicy = policy;
end

function score = score_offline_candidate(candidate, cfg)
metric = 'vc_band_velocity';
if isfield(cfg, 'evaluation') && isfield(cfg.evaluation, 'offlineBestMetric')
    metric = lower(char(string(cfg.evaluation.offlineBestMetric)));
end

switch metric
    case {'vc_band_velocity', 'vc', 'band_velocity'}
        score = candidate.vcMetrics.maxBandRmsVelocity;
    case {'acc_rms', 'rms_acc'}
        score = candidate.metrics.rmsAcc;
    case {'phase_b_reward_proxy', 'reward_proxy'}
        score = candidate.metrics.rmsVelocity / max(cfg.supervisor.featureScales.velRms, eps) + ...
            0.4 * candidate.metrics.rmsAcc / max(cfg.supervisor.featureScales.accRms, eps) + ...
            0.2 * candidate.metrics.rmsForce / max(cfg.supervisor.featureScales.forceRms, eps);
    otherwise
        error('Unsupported offline best metric: %s', metric);
end
end

function policy = resolve_offline_best_policy(cfg)
policy = 'auto_scan';
if isfield(cfg, 'evaluation') && isfield(cfg.evaluation, 'offlineBestPolicy')
    policy = lower(char(string(cfg.evaluation.offlineBestPolicy)));
end
end

function params = resolve_locked_params(cfg, policy)
switch policy
    case {'fixed_k', 'locked_k', 'paper_k100'}
        targetK = cfg.controller.nominalFixedSkyhook(1);
        if isfield(cfg, 'evaluation') && isfield(cfg.evaluation, 'offlineBestFixedK') && ~isempty(cfg.evaluation.offlineBestFixedK)
            targetK = cfg.evaluation.offlineBestFixedK;
        end
        params = params_from_k(cfg, targetK);
    case {'fixed_params', 'locked_params'}
        if ~isfield(cfg, 'evaluation') || ~isfield(cfg.evaluation, 'offlineBestFixedParams') || numel(cfg.evaluation.offlineBestFixedParams) ~= 3
            error('offlineBestPolicy=fixed_params requires cfg.evaluation.offlineBestFixedParams with 3 elements.');
        end
        params = cfg.evaluation.offlineBestFixedParams(:);
    otherwise
        error('Unsupported offline best policy: %s', policy);
end
end

function params = params_from_k(cfg, targetK)
if strcmpi(cfg.supervisor.actionType, 'discrete_modes')
    tableK = cfg.paper.baselineFamilyTable(:, 1);
    [~, idx] = min(abs(tableK - targetK));
    params = cfg.paper.baselineFamilyTable(idx, :)';
else
    params = [targetK; lookup_flp_from_k(targetK, cfg); cfg.supervisor.fHpFixed];
end
end
