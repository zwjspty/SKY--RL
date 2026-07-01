function report = run_phase_d3_candidate_compare(varargin)
%RUN_PHASE_D3_CANDIDATE_COMPARE Compare baseline vs candidate with replacement gate.

opts = struct( ...
    'BaselineAgentPath', '', ...
    'CandidateAgentPath', '', ...
    'BaselineAgent', [], ...
    'CandidateAgent', [], ...
    'Seeds', [4441 4442 4443 4444 4445], ...
    'Tf', 10, ...
    'ModeTable', [50 3.0 1.5; 100 2.1 1.5], ...
    'ModeNames', {{'K=50', 'K=100'}}, ...
    'NominalFixed', [100; 2.1; 1.5], ...
    'OfflineBestPolicy', 'fixed_k', ...
    'OfflineBestFixedK', 100, ...
    'DisturbanceType', 'real_data', ...
    'DisturbanceDataPath', 'C:\Users\Administrator\Desktop\RL+SKY\Recording231.mat', ...
    'NormalizerProfile', 'realdata_constraint_v2', ...
    'RewardScalingProfile', 'realdata_constraint_v2', ...
    'VelTolPct', 5.0, ...
    'ForceTolPct', 3.0, ...
    'MakePlots', true, ...
    'Tag', 'phase_d3_candidate_compare');
opts = parse_options(opts, varargin{:});

baselineAgent = resolve_agent(opts.BaselineAgent, opts.BaselineAgentPath, 'baseline');
candidateAgent = resolve_agent(opts.CandidateAgent, opts.CandidateAgentPath, 'candidate');

commonArgs = { ...
    'Mode', 'paper', ...
    'PaperRlFilterMode', 'lowpass', ...
    'FixedBaselineBackend', 'simulink', ...
    'PaperRlModeTable', opts.ModeTable, ...
    'PaperModeNames', opts.ModeNames, ...
    'PaperNominalFixed', opts.NominalFixed, ...
    'OfflineBestPolicy', opts.OfflineBestPolicy, ...
    'OfflineBestFixedK', opts.OfflineBestFixedK, ...
    'DisturbanceType', opts.DisturbanceType, ...
    'DisturbanceDataPath', opts.DisturbanceDataPath, ...
    'NormalizerProfile', opts.NormalizerProfile, ...
    'RewardScalingProfile', opts.RewardScalingProfile, ...
    'CfgOverrides', {'ArtifactSubdir', '10_真实数据约束主线'}, ...
    'StrictCompositeGate', true, ...
    'Seeds', opts.Seeds, ...
    'Tf', opts.Tf, ...
    'MakePlots', false, ...
    'SaveArtifacts', true};

baselineReport = evaluate_phase_b_multiseed(baselineAgent, commonArgs{:}, 'Tag', [opts.Tag, '_baseline']);
candidateReport = evaluate_phase_b_multiseed(candidateAgent, commonArgs{:}, 'Tag', [opts.Tag, '_candidate']);

a = baselineReport.acceptanceSummary;
b = candidateReport.acceptanceSummary;
velDegrade = b.rlVelGapVsOfflinePct - a.rlVelGapVsOfflinePct;
forceDegrade = a.rlForceReductionVsOfflinePct - b.rlForceReductionVsOfflinePct;
vcImproved = b.rlBandGapVsOfflinePct < a.rlBandGapVsOfflinePct;
passReplace = vcImproved && (velDegrade <= opts.VelTolPct) && (forceDegrade <= opts.ForceTolPct);

summary = table( ...
    ["baseline"; "candidate"], ...
    [a.rlVelGapVsOfflinePct; b.rlVelGapVsOfflinePct], ...
    [a.rlBandGapVsOfflinePct; b.rlBandGapVsOfflinePct], ...
    [a.rlForceReductionVsOfflinePct; b.rlForceReductionVsOfflinePct], ...
    [a.passComposite; b.passComposite], ...
    'VariableNames', {'caseName', 'velGapPct', 'vcGapPct', 'forceReductionPct', 'passComposite'});

decision = struct();
decision.vcImproved = vcImproved;
decision.velDegradePct = velDegrade;
decision.forceDegradePct = forceDegrade;
decision.velTolPct = opts.VelTolPct;
decision.forceTolPct = opts.ForceTolPct;
decision.passReplaceGate = passReplace;

cfg = init_project('Mode', 'paper', 'Tf', opts.Tf, 'ArtifactSubdir', '10_真实数据约束主线');
phaseDir = cfg.artifactDir;
if ~exist(phaseDir, 'dir')
    mkdir(phaseDir);
end
timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
safeTag = regexprep(opts.Tag, '[^a-zA-Z0-9_]+', '_');
baseName = sprintf('%s_%s', safeTag, timestamp);

csvPath = fullfile(phaseDir, [baseName, '_summary.csv']);
mdPath = fullfile(phaseDir, [baseName, '_summary.md']);
matPath = fullfile(phaseDir, [baseName, '.mat']);
pngPath = fullfile(phaseDir, [baseName, '_figure.png']);
figPath = fullfile(phaseDir, [baseName, '_figure.fig']);

writetable(summary, csvPath);
write_markdown(mdPath, summary, decision, opts);
fig = [];
if opts.MakePlots
    fig = make_plot(summary, decision, opts);
    savefig(fig, figPath);
    saveas(fig, pngPath);
    close(fig);
end

report = struct();
report.options = opts;
report.baseline = baselineReport;
report.candidate = candidateReport;
report.summaryTable = summary;
report.decision = decision;
save(matPath, 'report', '-v7.3');

report.artifactSummary = struct( ...
    'matPath', matPath, ...
    'csvPath', csvPath, ...
    'markdownPath', mdPath, ...
    'pngPath', pngPath);

fprintf('\n================ Phase D3 candidate compare saved ================\n');
fprintf('MAT: %s\n', matPath);
fprintf('CSV: %s\n', csvPath);
fprintf('MD : %s\n', mdPath);
if opts.MakePlots
    fprintf('PNG: %s\n', pngPath);
end
fprintf('Replacement gate: %s\n', pass_fail(passReplace));
fprintf('==================================================================\n\n');
end

function opts = parse_options(opts, varargin)
idx = 1;
while idx <= numel(varargin)
    name = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch name
        case 'baselineagentpath'
            opts.BaselineAgentPath = char(string(value));
        case 'candidateagentpath'
            opts.CandidateAgentPath = char(string(value));
        case 'baselineagent'
            opts.BaselineAgent = value;
        case 'candidateagent'
            opts.CandidateAgent = value;
        case 'seeds'
            opts.Seeds = value(:)';
        case 'tf'
            opts.Tf = value;
        case 'modetable'
            opts.ModeTable = value;
        case 'modenames'
            opts.ModeNames = value;
        case 'nominalfixed'
            opts.NominalFixed = value(:);
        case 'offlinebestpolicy'
            opts.OfflineBestPolicy = char(string(value));
        case 'offlinebestfixedk'
            opts.OfflineBestFixedK = value;
        case 'disturbancetype'
            opts.DisturbanceType = char(string(value));
        case 'disturbancedatapath'
            opts.DisturbanceDataPath = char(string(value));
        case 'normalizerprofile'
            opts.NormalizerProfile = char(string(value));
        case 'rewardscalingprofile'
            opts.RewardScalingProfile = char(string(value));
        case 'veltolpct'
            opts.VelTolPct = value;
        case 'forcetolpct'
            opts.ForceTolPct = value;
        case 'makeplots'
            opts.MakePlots = logical(value);
        case 'tag'
            opts.Tag = char(string(value));
        otherwise
            error('Unknown run_phase_d3_candidate_compare option: %s', varargin{idx});
    end
    idx = idx + 2;
end
if ~isfile(opts.DisturbanceDataPath)
    error('DisturbanceDataPath not found: %s', opts.DisturbanceDataPath);
end
end

function agent = resolve_agent(agentObj, agentPath, label)
if ~isempty(agentObj)
    agent = agentObj;
    return;
end
if ~isempty(agentPath)
    loaded = load(agentPath, 'agent');
    if ~isfield(loaded, 'agent')
        error('The %s agent file does not contain `agent`: %s', label, agentPath);
    end
    agent = loaded.agent;
    return;
end
if evalin('base', sprintf('exist(''%s_agent'', ''var'')', label))
    agent = evalin('base', sprintf('%s_agent', label));
    return;
end
error('No %s agent provided (path or object).', label);
end

function write_markdown(path, summary, decision, opts)
fid = fopen(path, 'w');
if fid < 0
    error('Failed to write markdown: %s', path);
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# Phase D3 Candidate Replace Compare\n\n');
fprintf(fid, '- Seeds: `%s`\n', mat2str(opts.Seeds));
fprintf(fid, '- Tf: `%.3g s`\n\n', opts.Tf);

fprintf(fid, '| Case | vel gap %% | VC gap %% | force reduction %% | composite |\n');
fprintf(fid, '|---|---:|---:|---:|---|\n');
for i = 1:height(summary)
    fprintf(fid, '| %s | %.2f | %.2f | %.2f | %s |\n', ...
        summary.caseName(i), summary.velGapPct(i), summary.vcGapPct(i), ...
        summary.forceReductionPct(i), pass_fail(summary.passComposite(i)));
end

fprintf(fid, '\n## 鏇挎崲 gate\n\n');
fprintf(fid, '- VC 鏇翠紭: `%s`\n', pass_fail(decision.vcImproved));
fprintf(fid, '- vel degrade: `%.2f%%` (tol <= %.2f%%)\n', decision.velDegradePct, decision.velTolPct);
fprintf(fid, '- force degrade: `%.2f%%` (tol <= %.2f%%)\n', decision.forceDegradePct, decision.forceTolPct);
fprintf(fid, '- decision: `%s`\n', pass_fail(decision.passReplaceGate));
end

function fig = make_plot(summary, decision, opts)
fig = figure('Name', sprintf('Phase D3 Candidate Compare | %s', opts.Tag), ...
    'Color', 'w', 'Position', [100 100 1200 700]);
x = 1:height(summary);
labels = cellstr(summary.caseName);

subplot(2,2,1);
bar(x, summary.velGapPct);
grid on; xticks(x); xticklabels(labels); xtickangle(15);
ylabel('vel gap %'); title('Velocity gap');

subplot(2,2,2);
bar(x, summary.vcGapPct);
grid on; xticks(x); xticklabels(labels); xtickangle(15);
ylabel('VC gap %'); title('VC gap');

subplot(2,2,3);
bar(x, summary.forceReductionPct);
grid on; xticks(x); xticklabels(labels); xtickangle(15);
ylabel('force reduction %'); title('Force reduction');

subplot(2,2,4);
axis off;
text(0, 0.90, sprintf('VC improved: %s', pass_fail(decision.vcImproved)), 'FontSize', 13, 'FontWeight', 'bold');
text(0, 0.72, sprintf('vel degrade: %.2f%% (tol %.2f%%)', decision.velDegradePct, decision.velTolPct), 'FontSize', 12);
text(0, 0.56, sprintf('force degrade: %.2f%% (tol %.2f%%)', decision.forceDegradePct, decision.forceTolPct), 'FontSize', 12);
text(0, 0.38, sprintf('Replace gate: %s', pass_fail(decision.passReplaceGate)), 'FontSize', 13, 'FontWeight', 'bold');
end

function txt = pass_fail(flag)
if flag
    txt = 'PASS';
else
    txt = 'FAIL';
end
end

