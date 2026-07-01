function save_run_artifacts(cfg, agent, trainingStats, summary, stageName)
%SAVE_RUN_ARTIFACTS Persist training outputs and summary metrics.

if nargin < 5 || isempty(stageName)
    stageName = cfg.training.defaultStage;
end

timestamp = datestr(now, 'yyyymmdd_HHMMSS');
artifactPath = fullfile(cfg.artifactDir, sprintf('training_%s_%s.mat', lower(stageName), timestamp));
save(artifactPath, 'agent', 'trainingStats', 'summary', 'cfg', '-v7.3');

latestPath = fullfile(cfg.artifactDir, 'training_session.mat');
save(latestPath, 'agent', 'trainingStats', 'summary', 'cfg', '-v7.3');
end
