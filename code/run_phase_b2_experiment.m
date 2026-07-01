function output = run_phase_b2_experiment(profile, varargin)
%RUN_PHASE_B2_EXPERIMENT Convenience entry for Phase B-2 experiments.
%
% Usage:
%   output = run_phase_b2_experiment;          % default: single-stage 300
%   output = run_phase_b2_experiment('300');
%   output = run_phase_b2_experiment('500');
%   output = run_phase_b2_experiment('300_curriculum');
%   output = run_phase_b2_experiment('500_curriculum');
%   output = run_phase_b2_experiment('300', 'OfflineBestPolicy', 'fixed_k', 'OfflineBestFixedK', 100);
%
% The function runs either a single-stage or curriculum pipeline and
% prints the multiseed acceptance summary in command window.

if nargin < 1 || isempty(profile)
    profile = '300';
end

profile = lower(char(string(profile)));
profilePipelineOverrides = {};
switch profile
    case {'300', 'ep300', 'main', '300_single', 'single300'}
        stageEpisodes = 300;
        stageTf = 10;
        tag = 'phase_b2_ep300_single';
        runLabel = 'single-stage';
    case {'300_perf', '300_b2perf', 'ep300_perf'}
        stageEpisodes = 300;
        stageTf = 10;
        tag = 'phase_b2_ep300_perf_single';
        runLabel = 'single-stage-perf';
        profilePipelineOverrides = { ...
            'OfflineBestPolicy', 'fixed_k', ...
            'OfflineBestFixedK', 100, ...
            'CfgOverrides', { ...
                'RewardAccWeight', 0.20, ...
                'RewardBandLowWeight', 0.20, ...
                'RewardBandMidWeight', 0.55, ...
                'RewardBandHighWeight', 0.20, ...
                'RewardForceWeight', 0.03, ...
                'RewardSwitchWeight', 0.03, ...
                'RewardDwellWeight', 0.08, ...
                'RewardTrendWeight', 0.12, ...
                'MinDwellDecisions', 6}};
    case {'500', 'ep500', 'final', '500_single', 'single500'}
        stageEpisodes = 500;
        stageTf = 10;
        tag = 'phase_b2_ep500_single';
        runLabel = 'single-stage';
    case {'300_curriculum', 'ep300_curriculum', 'main_curriculum'}
        stageEpisodes = [10, 100, 300];
        stageTf = [2, 5, 10];
        tag = 'phase_b2_ep300';
        runLabel = 'curriculum';
    case {'300_curriculum_k50up', 'ep300_curriculum_k50up', 'k50up'}
        stageEpisodes = [20, 120, 300];
        stageTf = [2, 5, 10];
        tag = 'phase_b2_ep300_curriculum_k50up';
        runLabel = 'curriculum-k50up';
        profilePipelineOverrides = { ...
            'OfflineBestPolicy', 'fixed_k', ...
            'OfflineBestFixedK', 100, ...
            'ModeTable', [ ...
                50.0, 3.0, 1.5; ...
                100.0, 2.1, 1.5], ...
            'ModeNames', {'K=50', 'K=100'}, ...
            'NominalFixed', [100.0; 2.1; 1.5], ...
            'MinDwellDecisions', 6, ...
            'AllowModeJump', false, ...
            'CfgOverrides', { ...
                'RewardAccWeight', 0.25, ...
                'RewardBandLowWeight', 0.30, ...
                'RewardBandMidWeight', 0.90, ...
                'RewardBandHighWeight', 0.30, ...
                'RewardForceWeight', 0.012, ...
                'RewardSwitchWeight', 0.03, ...
                'RewardDwellWeight', 0.10, ...
                'RewardTrendWeight', 0.06, ...
                'MinDwellDecisions', 6}};
    case {'500_curriculum', 'ep500_curriculum', 'final_curriculum'}
        % Keep curriculum shape while extending the final stage.
        stageEpisodes = [10, 190, 500];
        stageTf = [2, 5, 10];
        tag = 'phase_b2_ep500';
        runLabel = 'curriculum';
    otherwise
        error(['Unsupported profile: %s. Use one of: ', ...
            '''300'', ''300_perf'', ''500'', ''300_curriculum'', ''300_curriculum_k50up'', ''500_curriculum''.'], profile);
end

fprintf('\n[Phase B-2] profile=%s | mode=%s\n', profile, runLabel);
fprintf('[Phase B-2] StageTf=%s | StageEpisodes=%s\n\n', mat2str(stageTf), mat2str(stageEpisodes));
fprintf('[Phase B-2] Expected train() calls in this run: %d\n\n', numel(stageEpisodes));
close_stale_phase_b2_figures();

output = run_phase_b2_pipeline( ...
    'RebuildModel', true, ...
    'StageTf', stageTf, ...
    'StageEpisodes', stageEpisodes, ...
    'MakeTrainingPlots', true, ...
    'MakeEvalPlots', false, ...
    'RunShortMultiseed', false, ...
    'RunLongMultiseed', true, ...
    'MakeShortEvalPlots', false, ...
    'MakeLongEvalPlots', true, ...
    'SaveArtifacts', true, ...
    'CloseFigures', true, ...
    'MinDwellDecisions', 4, ...
    'AllowModeJump', false, ...
    'Tag', tag, ...
    profilePipelineOverrides{:}, ...
    varargin{:});

fprintf('\n[Phase B-2] Actual train() calls executed: %d\n', numel(output.stageRuns));
fprintf('[Phase B-2] Short multiseed executed: %s\n', yesno(has_acceptance(output.shortReport)));
fprintf('[Phase B-2] Long multiseed executed : %s\n', yesno(has_acceptance(output.longReport)));

fprintf('\n========== Phase B-2 acceptance (short horizon) ==========\n');
print_acceptance(output.shortReport);
fprintf('========== Phase B-2 acceptance (long horizon) ==========\n');
print_acceptance(output.longReport);
fprintf('==========================================================\n');
end

function close_stale_phase_b2_figures()
% Reduce confusion from stale windows when rerunning experiments.
namedFigures = { ...
    'RL-Skyhook Comparison', ...
    'Reinforcement Learning Episode Manager'};
for i = 1:numel(namedFigures)
    figs = findall(0, 'Type', 'figure', 'Name', namedFigures{i});
    if ~isempty(figs)
        close(figs);
    end
end

allFigs = findall(0, 'Type', 'figure');
for i = 1:numel(allFigs)
    figName = get(allFigs(i), 'Name');
    if contains(figName, 'Phase B Multiseed Summary')
        close(allFigs(i));
    end
end
end

function print_acceptance(report)
if ~has_acceptance(report)
    fprintf('Skipped\n\n');
    return;
end
s = report.acceptanceSummary;
fprintf('Composite PASS: %s\n', pass_str(s.passComposite));
fprintf('RL vel gap vs Offline Best    : %.2f%% (target <= %.2f%%)\n', ...
    s.rlVelGapVsOfflinePct, s.targetVelGapPct);
fprintf('RL VC proxy gap vs Offline    : %.2f%% (target <= %.2f%%)\n', ...
    s.rlBandGapVsOfflinePct, s.targetBandGapPct);
fprintf('RL force reduction vs Offline : %.2f%% (target >= %.2f%%)\n', ...
    s.rlForceReductionVsOfflinePct, s.targetForceReductionPct);
fprintf('\n');
end

function ok = has_acceptance(report)
ok = isstruct(report) && isfield(report, 'acceptanceSummary') && ...
    isstruct(report.acceptanceSummary) && isfield(report.acceptanceSummary, 'passComposite');
end

function out = yesno(flag)
if flag
    out = 'yes';
else
    out = 'no';
end
end

function out = pass_str(flag)
if flag
    out = 'PASS';
else
    out = 'FAIL';
end
end
