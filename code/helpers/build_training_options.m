function trainOpts = build_training_options(cfg, varargin)
%BUILD_TRAINING_OPTIONS Create training options with explicit stop criteria.

maxEpisodes = cfg.training.stopValue;
scoreWindow = cfg.training.scoreWindow;
saveAgentEvery = cfg.training.saveAgentEvery;
stopCriteria = cfg.training.stopCriteria;
stopValue = cfg.training.stopValue;
plots = 'training-progress';
verbose = false;

for idx = 1:2:numel(varargin)
    name = lower(varargin{idx});
    value = varargin{idx + 1};
    switch name
        case 'maxepisodes'
            maxEpisodes = value;
        case 'scorewindow'
            scoreWindow = value;
        case 'saveagentevery'
            saveAgentEvery = value;
        case 'stopcriteria'
            stopCriteria = value;
        case 'stopvalue'
            stopValue = value;
        case 'plots'
            plots = value;
        case 'verbose'
            verbose = value;
        otherwise
            error('Unknown training option override: %s', varargin{idx});
    end
end

if strcmpi(stopCriteria, 'EpisodeCount')
    stopValue = maxEpisodes;
end

trainOpts = rlTrainingOptions( ...
    'MaxEpisodes', maxEpisodes, ...
    'MaxStepsPerEpisode', cfg.supervisor.decisionCount, ...
    'ScoreAveragingWindowLength', scoreWindow, ...
    'StopTrainingCriteria', stopCriteria, ...
    'StopTrainingValue', stopValue, ...
    'Verbose', verbose, ...
    'Plots', plots, ...
    'SaveAgentCriteria', 'EpisodeCount', ...
    'SaveAgentValue', saveAgentEvery, ...
    'SaveAgentDirectory', cfg.savedAgentDir);
end
