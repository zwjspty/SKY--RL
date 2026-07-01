function results = run_paper_long_reproduction(varargin)
%RUN_PAPER_LONG_REPRODUCTION Long-duration paper-style frequency reproduction.
%
% Phase A-2 entry point. Compared with run_paper_transfer_reproduction, this
% uses a longer record and a random-phase band-limited excitation so the
% frequency-domain and 1/3-octave VC indicators are less dominated by the
% 2-second transient used for fast smoke checks.

opts = struct( ...
    'FilterMode', 'lowpass', ...
    'Tf', 100.0, ...
    'TransientSeconds', 10.0, ...
    'ExcitationType', 'normalized', ...
    'ExcitationBandHz', [1.0, 80.0], ...
    'PsdLevel', [], ...
    'RmsAccel', [], ...
    'MakePlots', true, ...
    'SaveArtifacts', true);

cfgArgs = {};
idx = 1;
while idx <= numel(varargin)
    name = varargin{idx};
    value = varargin{idx + 1};
    switch lower(char(string(name)))
        case 'filtermode'
            opts.FilterMode = char(string(value));
        case 'tf'
            opts.Tf = value;
        case 'transientseconds'
            opts.TransientSeconds = value;
        case 'excitationtype'
            opts.ExcitationType = lower(char(string(value)));
        case 'excitationbandhz'
            opts.ExcitationBandHz = value;
        case 'psdlevel'
            opts.PsdLevel = value;
        case 'rmsaccel'
            opts.RmsAccel = value;
        case 'makeplots'
            opts.MakePlots = logical(value);
        case 'saveartifacts'
            opts.SaveArtifacts = logical(value);
        otherwise
            cfgArgs = [cfgArgs, varargin(idx:idx + 1)]; %#ok<AGROW>
    end
    idx = idx + 2;
end

cfg = init_project(cfgArgs{:}, ...
    'Tf', opts.Tf, ...
    'EvaluationTransientSeconds', opts.TransientSeconds, ...
    'DisturbanceBandHz', opts.ExcitationBandHz);
cfg.paper.transferFilterMode = opts.FilterMode;
if ~isempty(opts.RmsAccel)
    cfg.disturbance.rmsAccel = opts.RmsAccel;
end

switch lower(opts.ExcitationType)
    case {'normalized', 'rms', 'legacy'}
        ground_disturbance = generate_paper_bandlimited_excitation( ...
            cfg, cfg.evaluation.seed, opts.ExcitationBandHz, cfg.disturbance.rmsAccel);
        excitationInfo = struct( ...
            'type', 'normalized', ...
            'seed', cfg.evaluation.seed, ...
            'bandHz', opts.ExcitationBandHz, ...
            'targetRms', cfg.disturbance.rmsAccel, ...
            'actualRms', rms(ground_disturbance(:, 2)));
    case {'paper_psd', 'psd', 'stox'}
        psdLevel = opts.PsdLevel;
        if isempty(psdLevel)
            psdLevel = cfg.disturbance.rmsAccel^2 / diff(opts.ExcitationBandHz);
        end
        [ground_disturbance, excitationInfo] = generate_paper_psd_excitation( ...
            cfg, cfg.evaluation.seed, opts.ExcitationBandHz, psdLevel);
        if isempty(opts.PsdLevel)
            excitationInfo.targetRms = cfg.disturbance.rmsAccel;
            excitationInfo.psdLevelSource = 'derived_from_target_rms';
        else
            excitationInfo.psdLevelSource = 'user_specified';
        end
    case {'real_data', 'measured', 'recording_mat', 'mat_file'}
        % Real-data excitation path (e.g., Recording231.mat) aligned with
        % the same disturbance generator used by Phase B/C/P evaluations.
        cfg.disturbance.type = 'real_data';
        [ground_disturbance, excitationInfo] = generate_evaluation_disturbance( ...
            cfg, cfg.evaluation.seed);
    otherwise
        error('Unsupported excitation type: %s', opts.ExcitationType);
end

results = struct();
results.variant = ['paper_long_', opts.FilterMode];
results.options = opts;
results.excitationInfo = excitationInfo;
results.groundDisturbance = ground_disturbance;
results.passive = simulate_paper_transfer_baseline(cfg, ground_disturbance, 'passive', []);
results.paperFamily = cell(size(cfg.paper.baselineFamilyTable, 1), 1);

bestScore = inf;
bestIdx = 1;
for kIdx = 1:size(cfg.paper.baselineFamilyTable, 1)
    params = cfg.paper.baselineFamilyTable(kIdx, :)';
    trace = simulate_paper_transfer_baseline(cfg, ground_disturbance, 'active', params);
    trace.label = sprintf('Paper Long %s (K=%.2f)', opts.FilterMode, params(1));
    trace.fixedParams = params;
    results.paperFamily{kIdx} = trace;

    score = trace.vcMetrics.maxBandRmsVelocity;
    if score < bestScore
        bestScore = score;
        bestIdx = kIdx;
    end
end

results.offlineBest = results.paperFamily{bestIdx};
results.offlineBest.label = sprintf('Offline Best Long %s (K=%.2f)', ...
    opts.FilterMode, results.offlineBest.fixedParams(1));
results.offlineBest.bestParams = results.offlineBest.fixedParams;
results.nominalFixed = results.paperFamily{end};
results.nominalFixed.label = sprintf('Nominal Long %s (K=%.2f)', ...
    opts.FilterMode, results.nominalFixed.fixedParams(1));

if opts.MakePlots
    results.familyFigure = plot_paper_family(results, cfg);
end
print_long_reproduction_table(results);

timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
artifactPath = fullfile(cfg.artifactDir, sprintf('paper_long_reproduction_%s.mat', timestamp));
save(artifactPath, 'results', 'cfg', '-v7.3');
save(fullfile(cfg.artifactDir, 'paper_long_reproduction_latest.mat'), 'results', 'cfg', '-v7.3');

if opts.SaveArtifacts
    artifactSummary = save_phase_a_results(results, ...
        'Cfg', cfg, ...
        'Timestamp', timestamp, ...
        'Tag', 'phase_a_paper_reproduction');
    results.artifactSummary = artifactSummary;
    save(artifactPath, 'results', 'cfg', '-v7.3');
    save(fullfile(cfg.artifactDir, 'paper_long_reproduction_latest.mat'), 'results', 'cfg', '-v7.3');
end
end

function print_long_reproduction_table(results)
fprintf('\n================ Paper Long Reproduction ================\n');
fprintf('Variant: %s | Tf %.1f s | transient %.1f s | excitation [%.1f %.1f] Hz\n', ...
    results.variant, results.options.Tf, results.options.TransientSeconds, ...
    results.options.ExcitationBandHz(1), results.options.ExcitationBandHz(2));
fprintf('Excitation: %s | RMS %.3e', ...
    results.excitationInfo.type, results.excitationInfo.actualRms);
if isfield(results.excitationInfo, 'psdLevel')
    fprintf(' | PSD level %.3e | expected RMS %.3e', ...
        results.excitationInfo.psdLevel, results.excitationInfo.expectedRms);
    if isfield(results.excitationInfo, 'targetRms')
        fprintf(' | target RMS %.3e', results.excitationInfo.targetRms);
    end
elseif isfield(results.excitationInfo, 'targetRms')
    fprintf(' | target RMS %.3e', results.excitationInfo.targetRms);
end
fprintf('\n');
fprintf('%-34s | %-8s | %-10s | %-10s | %-10s | %-10s\n', ...
    'Case', 'VC', 'BandVel', 'RMS acc', 'RMS vel', 'RMS force');
fprintf('%s\n', repmat('-', 1, 102));
print_one(results.passive);
for idx = 1:numel(results.paperFamily)
    print_one(results.paperFamily{idx});
end
fprintf('Best by VC band velocity: %s\n', results.offlineBest.label);
fprintf('=========================================================\n\n');
end

function print_one(trace)
fprintf('%-34s | %-8s | %.3e  | %.3e  | %.3e  | %.3e\n', ...
    trace.label, trace.vcMetrics.grade, trace.vcMetrics.maxBandRmsVelocity, ...
    trace.metrics.rmsAcc, trace.metrics.rmsVelocity, trace.metrics.rmsForce);
end
