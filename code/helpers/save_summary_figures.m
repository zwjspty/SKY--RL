function save_summary_figures(cfg, result, comparison, stageName)
%SAVE_SUMMARY_FIGURES Save key result figures into the artifact directory.

if nargin < 4 || isempty(stageName)
    stageName = cfg.training.defaultStage;
end

timestamp = datestr(now, 'yyyymmdd_HHMMSS');
singleFig = plot_single_result(result, cfg);
saveas(singleFig, fullfile(cfg.artifactDir, sprintf('%s_single_%s.png', lower(stageName), timestamp)));
savefig(singleFig, fullfile(cfg.artifactDir, sprintf('%s_single_%s.fig', lower(stageName), timestamp)));
close(singleFig);

comparisonFig = plot_comparison(comparison, cfg);
saveas(comparisonFig, fullfile(cfg.artifactDir, sprintf('%s_compare_%s.png', lower(stageName), timestamp)));
savefig(comparisonFig, fullfile(cfg.artifactDir, sprintf('%s_compare_%s.fig', lower(stageName), timestamp)));
close(comparisonFig);
end
