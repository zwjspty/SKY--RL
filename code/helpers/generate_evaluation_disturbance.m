function [ground_disturbance, info] = generate_evaluation_disturbance(cfg, seed)
%GENERATE_EVALUATION_DISTURBANCE Build the default evaluation disturbance.
%
% Phase A/B default is the paper-style PSD limited-band excitation. The
% legacy synthetic disturbance is kept only for explicit ablation checks.

if nargin < 2 || isempty(seed)
    seed = cfg.evaluation.seed;
end

switch lower(char(string(cfg.disturbance.type)))
    case {'paper_psd', 'psd', 'stox'}
        psdLevel = cfg.disturbance.psdLevel;
        if isempty(psdLevel)
            psdLevel = cfg.disturbance.rmsAccel^2 / diff(cfg.disturbance.bandHz);
        end
        [ground_disturbance, info] = generate_paper_psd_excitation( ...
            cfg, seed, cfg.disturbance.bandHz, psdLevel);
        info.targetRms = cfg.disturbance.rmsAccel;
    case {'synthetic', 'legacy'}
        ground_disturbance = generate_synthetic_disturbance(cfg, seed);
        info = struct( ...
            'type', 'synthetic', ...
            'seed', seed, ...
            'bandHz', cfg.disturbance.bandHz, ...
            'actualRms', rms(ground_disturbance(:, 2)));
    case {'real_data', 'measured', 'recording_mat', 'mat_file'}
        [ground_disturbance, info] = generate_real_disturbance_from_mat(cfg, seed);
    otherwise
        error('Unsupported disturbance type: %s', cfg.disturbance.type);
end
end
