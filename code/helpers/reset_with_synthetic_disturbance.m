function in = reset_with_synthetic_disturbance(in, cfg)
%RESET_WITH_SYNTHETIC_DISTURBANCE Refresh disturbance each episode.
%
% Historical name kept for compatibility. The source is selected by
% cfg.disturbance.type so training and evaluation can share the same
% disturbance family (paper_psd by default in Phase A/B).

persistent resetCount

if isempty(resetCount)
    resetCount = 0;
end

resetCount = resetCount + 1;
seed = cfg.disturbance.seed + resetCount;
[ground_disturbance, disturbanceInfo] = generate_evaluation_disturbance(cfg, seed);

in = setVariable(in, 'ground_disturbance', ground_disturbance);
assignin('base', 'ground_disturbance', ground_disturbance);
assignin('base', 'disturbance_info', disturbanceInfo);
end
