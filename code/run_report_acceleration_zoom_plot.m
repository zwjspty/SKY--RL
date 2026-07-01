function out = run_report_acceleration_zoom_plot(varargin)
%RUN_REPORT_ACCELERATION_ZOOM_PLOT Create a report-ready local zoom acceleration plot.
%
% The left panel keeps the full acceleration comparison. The right panel
% zooms active controllers only, making small differences between fixed-K
% controllers and the RL supervisor easier to discuss.

opts = parse_opts(varargin{:});

projectRoot = fileparts(mfilename('fullpath'));
addpath(projectRoot);
addpath(fullfile(projectRoot, 'helpers'));

if isempty(opts.CompareMat)
    opts.CompareMat = find_latest_compare_mat(projectRoot);
end
if isempty(opts.CompareMat)
    source = run_trained_k_family_compare( ...
        'KList', opts.KList, ...
        'Tf', opts.Tf, ...
        'Seed', opts.Seed, ...
        'MakePlots', false, ...
        'Visible', false, ...
        'CloseFigure', true, ...
        'RebuildModel', opts.RebuildModel, ...
        'Tag', opts.SourceTag);
    opts.CompareMat = source.paths.mat;
end

loaded = load(opts.CompareMat, 'results');
if ~isfield(loaded, 'results') || ~isfield(loaded.results, 'seriesList')
    error('CompareMat must contain results.seriesList: %s', opts.CompareMat);
end
series = loaded.results.seriesList(:)';

[labels, colors] = local_labels_and_colors(series);
labelStrings = string(labels);
passiveMask = contains(lower(labelStrings), "passive") | contains(labelStrings, "被动");
zoomMask = ~passiveMask;

fig = figure('Name', 'Acceleration Local Zoom', ...
    'NumberTitle', 'off', ...
    'Visible', ternary(opts.Visible, 'on', 'off'), ...
    'Color', 'w', ...
    'Position', [80 120 1250 520]);

tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

nexttile;
hold on;
for idx = 1:numel(series)
    lw = 1.1;
    if contains(lower(labels{idx}), 'rl')
        lw = 1.8;
    end
    plot(series{idx}.time, series{idx}.acc, ...
        'Color', colors{idx}, ...
        'LineWidth', lw, ...
        'DisplayName', labels{idx});
end
[zoomY1, zoomY2] = zoom_ylim(series(zoomMask), opts.ZoomWindow);
rectangle('Position', [opts.ZoomWindow(1), zoomY1, diff(opts.ZoomWindow), zoomY2 - zoomY1], ...
    'EdgeColor', [0.75 0.05 0.05], ...
    'LineWidth', 1.4, ...
    'LineStyle', '--');
grid on;
xlabel('Time (s)');
ylabel('Acceleration (m/s^2)');
title('Absolute Acceleration: full view');
legend('Location', 'best');
hold off;

nexttile;
hold on;
for idx = find(zoomMask)
    lw = 1.3;
    if contains(lower(labels{idx}), 'rl')
        lw = 2.0;
    end
    plot(series{idx}.time, series{idx}.acc, ...
        'Color', colors{idx}, ...
        'LineWidth', lw, ...
        'DisplayName', labels{idx});
end
grid on;
xlabel('Time (s)');
ylabel('Acceleration (m/s^2)');
title(sprintf('Local zoom: %.2f-%.2f s (active controls)', ...
    opts.ZoomWindow(1), opts.ZoomWindow(2)));
xlim(opts.ZoomWindow);
ylim([zoomY1, zoomY2]);
legend('Location', 'best');
hold off;

if ~exist(fileparts(opts.OutputPath), 'dir')
    mkdir(fileparts(opts.OutputPath));
end
exportgraphics(fig, opts.OutputPath, 'Resolution', opts.Resolution);

[outDir, outBase] = fileparts(opts.OutputPath);
figPath = fullfile(outDir, [outBase, '.fig']);
savefig(fig, figPath);
if opts.CloseFigure
    close(fig);
end

mdPath = fullfile(outDir, [outBase, '_说明.md']);
write_summary(mdPath, opts, figPath);

out = struct();
out.compareMat = opts.CompareMat;
out.png = opts.OutputPath;
out.fig = figPath;
out.md = mdPath;

fprintf('\nAcceleration zoom plot saved:\nPNG: %s\nFIG: %s\nMD : %s\n', ...
    out.png, out.fig, out.md);
end

function opts = parse_opts(varargin)
opts = struct( ...
    'CompareMat', '', ...
    'OutputPath', fullfile('C:\Users\Administrator\Desktop\RL+SKY', ...
        '汇报材料_仿真实验_20260506', '图片', ...
        '07_局部放大_加速度细节.png'), ...
    'KList', [50 60 70 75 85 90 100], ...
    'Tf', 2.0, ...
    'Seed', 1234, ...
    'ZoomWindow', [0.55 0.95], ...
    'RebuildModel', false, ...
    'SourceTag', 'report_acceleration_zoom_source', ...
    'Resolution', 220, ...
    'Visible', true, ...
    'CloseFigure', false);

if mod(numel(varargin), 2) ~= 0
    error('Options must be name-value pairs.');
end
for idx = 1:2:numel(varargin)
    key = lower(char(string(varargin{idx})));
    value = varargin{idx + 1};
    switch key
        case 'comparemat'
            opts.CompareMat = char(string(value));
        case 'outputpath'
            opts.OutputPath = char(string(value));
        case 'klist'
            opts.KList = value(:)';
        case 'tf'
            opts.Tf = value;
        case 'seed'
            opts.Seed = value;
        case 'zoomwindow'
            opts.ZoomWindow = value(:)';
        case 'rebuildmodel'
            opts.RebuildModel = logical(value);
        case 'sourcetag'
            opts.SourceTag = char(string(value));
        case 'resolution'
            opts.Resolution = value;
        case 'visible'
            opts.Visible = logical(value);
        case 'closefigure'
            opts.CloseFigure = logical(value);
        otherwise
            error('Unknown option: %s', varargin{idx});
    end
end
if numel(opts.ZoomWindow) ~= 2 || opts.ZoomWindow(2) <= opts.ZoomWindow(1)
    error('ZoomWindow must be [tStart tEnd].');
end
end

function matPath = find_latest_compare_mat(projectRoot)
matPath = '';
artifactRoot = fullfile(projectRoot, 'artifacts');
cand = dir(fullfile(artifactRoot, '**', 'report_velocity_zoom_source_*.mat'));
if isempty(cand)
    cand = dir(fullfile(artifactRoot, '**', 'trained_k_family_with_rl_simaligned*.mat'));
end
if isempty(cand)
    return;
end
[~, idx] = max([cand.datenum]);
matPath = fullfile(cand(idx).folder, cand(idx).name);
end

function [labels, colors] = local_labels_and_colors(series)
labels = cell(1, numel(series));
for idx = 1:numel(series)
    if isfield(series{idx}, 'label') && ~isempty(series{idx}.label)
        labels{idx} = char(string(series{idx}.label));
    else
        labels{idx} = sprintf('Series %d', idx);
    end
end

baseColors = lines(max(7, numel(series)));
colors = cell(1, numel(series));
for idx = 1:numel(series)
    labelLower = lower(labels{idx});
    if contains(labelLower, 'passive')
        colors{idx} = [0.10 0.42 0.80];
    elseif contains(labelLower, 'rl')
        colors{idx} = [0.93 0.32 0.05];
    else
        colors{idx} = baseColors(idx, :);
    end
end
end

function [y1, y2] = zoom_ylim(series, zoomWindow)
values = [];
for idx = 1:numel(series)
    tr = series{idx};
    mask = tr.time >= zoomWindow(1) & tr.time <= zoomWindow(2) & ...
        isfinite(tr.acc);
    values = [values; tr.acc(mask)]; %#ok<AGROW>
end
if isempty(values)
    y1 = -1e-5;
    y2 = 1e-5;
    return;
end
y1 = min(values);
y2 = max(values);
pad = 0.12 * max(y2 - y1, eps);
y1 = y1 - pad;
y2 = y2 + pad;
end

function write_summary(mdPath, opts, figPath)
fid = fopen(mdPath, 'w');
if fid < 0
    warning('Could not write summary: %s', mdPath);
    return;
end
cleanup = onCleanup(@() fclose(fid));
fprintf(fid, "# 加速度局部放大图说明\n\n");
fprintf(fid, "- 图像文件：`%s`\n", opts.OutputPath);
fprintf(fid, "- MATLAB fig：`%s`\n", figPath);
fprintf(fid, "- 数据来源：`%s`\n", opts.CompareMat);
fprintf(fid, "- 局部放大时间窗：`%.2f-%.2f s`\n\n", ...
    opts.ZoomWindow(1), opts.ZoomWindow(2));
fprintf(fid, "## 这张图想说明什么\n\n");
fprintf(fid, "左图保留完整加速度响应，右图去掉被动曲线，只看主动控制方案，因此能看清不同固定 K 与 RL supervisor 在加速度细节上的差异。\n");
fprintf(fid, "这张图适合和速度局部放大图配套使用，用来说明主动控制方案之间的差别主要是细节级差异。\n");
end

function out = ternary(cond, a, b)
if cond
    out = a;
else
    out = b;
end
end
