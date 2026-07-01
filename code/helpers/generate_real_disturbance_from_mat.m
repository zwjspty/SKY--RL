function [ground_disturbance, info] = generate_real_disturbance_from_mat(cfg, seed)
%GENERATE_REAL_DISTURBANCE_FROM_MAT Build disturbance from measured MAT data.
%
% Output format is [t, accel] and is directly compatible with
% TuningRL_Env.slx From-Workspace input `ground_disturbance`.

disturbance = cfg.disturbance;
dataPath = resolve_data_path(cfg, disturbance);

loaded = load(dataPath);
[raw, variableName] = pick_data_variable(loaded, disturbance);

[tRaw, accelRaw, meta] = parse_columns(raw, disturbance, cfg);
[tRaw, accelRaw] = sanitize_series(tRaw, accelRaw);

[accelSelected, channelInfo] = select_channel(accelRaw, meta.accelColumns, disturbance);

if disturbance.removeMean
    accelSelected = accelSelected - mean(accelSelected, 'omitnan');
end

if isfield(disturbance, 'highpassHz') && ~isempty(disturbance.highpassHz) && ...
        isfinite(disturbance.highpassHz) && disturbance.highpassHz > 0
    fsRaw = estimate_sample_rate(tRaw);
    nyquist = fsRaw / 2;
    hp = min(disturbance.highpassHz, 0.95 * nyquist);
    if hp > 0
        [b, a] = butter(2, hp / nyquist, 'high');
        accelSelected = filtfilt(b, a, accelSelected);
    end
end

% Optional band shaping to keep scenario consistency with paper_psd mode.
if isfield(disturbance, 'bandHz') && numel(disturbance.bandHz) == 2
    fLow = disturbance.bandHz(1);
    fHigh = disturbance.bandHz(2);
    if isfinite(fLow) && isfinite(fHigh) && fLow > 0 && fHigh > fLow
        fsRaw = estimate_sample_rate(tRaw);
        nyquist = fsRaw / 2;
        fHigh = min(fHigh, 0.98 * nyquist);
        if fLow < fHigh
            wn = [fLow, fHigh] / nyquist;
            [b, a] = butter(2, wn, 'bandpass');
            accelSelected = filtfilt(b, a, accelSelected);
        end
    end
end

Ts = cfg.simulation.Ts;
Tf = cfg.simulation.Tf;
numSamples = round(Tf / Ts);
tEval = (0:numSamples - 1)' * Ts;

[segmentStart, segmentQuery] = select_segment_query(tRaw, tEval, seed);
accelEval = interp1(tRaw, accelSelected, segmentQuery, 'linear');

if isfield(disturbance, 'matchRmsAccel') && disturbance.matchRmsAccel
    accelEval = accelEval / max(rms(accelEval), eps) * disturbance.rmsAccel;
end

ground_disturbance = [tEval, accelEval];

info = struct();
info.type = 'real_data';
info.seed = seed;
info.dataPath = dataPath;
info.variable = variableName;
info.timeColumn = meta.timeColumn;
info.accelColumns = meta.accelColumns;
info.selectedChannelColumn = channelInfo.selectedColumn;
info.selectedChannelWithinAccel = channelInfo.selectedWithinAccel;
info.channelSelect = channelInfo.selectionMode;
info.segmentStartSec = segmentStart;
info.durationSec = Tf;
info.sampleTime = Ts;
info.actualRms = rms(accelEval);
info.originalSampleRateHz = estimate_sample_rate(tRaw);
end

function dataPath = resolve_data_path(cfg, disturbance)
dataPath = '';
if isfield(disturbance, 'dataPath')
    dataPath = char(string(disturbance.dataPath));
end

if isempty(dataPath)
    candidate = fullfile(cfg.projectRoot, 'secondary', 'real-data', 'Recording231.mat');
    if exist(candidate, 'file')
        dataPath = candidate;
    else
        error(['DisturbanceType=real_data requires DisturbanceDataPath, ', ...
            'or secondary/real-data/Recording231.mat to exist.']);
    end
end

if ~exist(dataPath, 'file')
    error('Real disturbance MAT file not found: %s', dataPath);
end
end

function [raw, variableName] = pick_data_variable(loaded, disturbance)
if isfield(disturbance, 'dataVariable') && ~isempty(disturbance.dataVariable)
    variableName = char(string(disturbance.dataVariable));
    if ~isfield(loaded, variableName)
        error('Variable %s not found in MAT file.', variableName);
    end
    raw = loaded.(variableName);
else
    fields = fieldnames(loaded);
    numericNames = {};
    numericSize = [];
    for idx = 1:numel(fields)
        val = loaded.(fields{idx});
        if isnumeric(val) && ~isempty(val)
            numericNames{end + 1} = fields{idx}; %#ok<AGROW>
            numericSize(end + 1) = numel(val); %#ok<AGROW>
        end
    end
    if isempty(numericNames)
        error('No numeric variable found in MAT file for real disturbance.');
    end
    [~, bestIdx] = max(numericSize);
    variableName = numericNames{bestIdx};
    raw = loaded.(variableName);
end

if isvector(raw)
    raw = raw(:);
end
if size(raw, 1) < size(raw, 2)
    raw = raw.';
end
if ~isnumeric(raw) || size(raw, 2) < 1
    error('Real disturbance variable must be numeric with at least 1 column.');
end
raw = double(raw);
end

function [tRaw, accelRaw, meta] = parse_columns(raw, disturbance, cfg)
nCol = size(raw, 2);

timeColumn = [];
if isfield(disturbance, 'timeColumn') && ~isempty(disturbance.timeColumn)
    timeColumn = disturbance.timeColumn;
end
if isempty(timeColumn)
    timeColumn = auto_detect_time_column(raw);
end
if ~isempty(timeColumn) && (~isscalar(timeColumn) || timeColumn < 1 || timeColumn > nCol)
    error('Invalid DisturbanceTimeColumn: %s', mat2str(timeColumn));
end

accelColumns = [];
if isfield(disturbance, 'accelColumns') && ~isempty(disturbance.accelColumns)
    accelColumns = disturbance.accelColumns(:)';
end
if isempty(accelColumns)
    if isempty(timeColumn)
        accelColumns = 1:nCol;
    else
        accelColumns = setdiff(1:nCol, timeColumn, 'stable');
    end
end
if any(accelColumns < 1) || any(accelColumns > nCol)
    error('DisturbanceAccelColumns out of range: %s', mat2str(accelColumns));
end

if isempty(timeColumn)
    fs = [];
    if isfield(disturbance, 'sampleRateHz')
        fs = disturbance.sampleRateHz;
    end
    if isempty(fs) || ~isfinite(fs) || fs <= 0
        fs = 1 / cfg.simulation.Ts;
    end
    tRaw = (0:size(raw, 1) - 1)' / fs;
else
    tRaw = raw(:, timeColumn);
end
accelRaw = raw(:, accelColumns);

meta = struct();
meta.timeColumn = timeColumn;
meta.accelColumns = accelColumns;
end

function [tClean, accelClean] = sanitize_series(tRaw, accelRaw)
valid = isfinite(tRaw);
if size(accelRaw, 2) == 1
    valid = valid & isfinite(accelRaw);
else
    valid = valid & all(isfinite(accelRaw), 2);
end
tRaw = tRaw(valid);
accelRaw = accelRaw(valid, :);

[tUnique, uniqueIdx] = unique(tRaw, 'stable');
accelRaw = accelRaw(uniqueIdx, :);

if numel(tUnique) < 2
    error('Real disturbance time series has less than 2 valid samples.');
end

[tClean, sortIdx] = sort(tUnique, 'ascend');
accelClean = accelRaw(sortIdx, :);
end

function [accelSelected, info] = select_channel(accelRaw, accelColumns, disturbance)
selectionMode = 'max_std';
selectedWithinAccel = [];
selectedColumn = [];

if isfield(disturbance, 'channelSelect') && ~isempty(disturbance.channelSelect)
    selectionMode = lower(char(string(disturbance.channelSelect)));
end

if isfield(disturbance, 'channelIndex') && ~isempty(disturbance.channelIndex)
    idx = double(disturbance.channelIndex);
    if ismember(idx, accelColumns)
        selectedColumn = idx;
        selectedWithinAccel = find(accelColumns == idx, 1, 'first');
        selectionMode = 'explicit_column';
    elseif idx >= 1 && idx <= size(accelRaw, 2)
        selectedWithinAccel = idx;
        selectedColumn = accelColumns(selectedWithinAccel);
        selectionMode = 'explicit_within_accel';
    else
        error('DisturbanceChannelIndex=%g does not match available channels.', idx);
    end
end

if isempty(selectedWithinAccel)
    switch selectionMode
        case {'first', 'ch1'}
            selectedWithinAccel = 1;
        otherwise
            [~, selectedWithinAccel] = max(std(accelRaw, 0, 1));
            selectionMode = 'max_std';
    end
    selectedColumn = accelColumns(selectedWithinAccel);
end

accelSelected = accelRaw(:, selectedWithinAccel);

info = struct();
info.selectionMode = selectionMode;
info.selectedWithinAccel = selectedWithinAccel;
info.selectedColumn = selectedColumn;
end

function timeColumn = auto_detect_time_column(raw)
timeColumn = [];
nCol = size(raw, 2);
for idx = 1:nCol
    col = raw(:, idx);
    d = diff(col);
    if isempty(d)
        continue;
    end
    posRatio = mean(d > 0);
    medStep = median(d);
    if posRatio > 0.999 && medStep > 0
        timeColumn = idx;
        return;
    end
end
end

function fs = estimate_sample_rate(tRaw)
dt = diff(tRaw(:));
dt = dt(isfinite(dt) & dt > 0);
if isempty(dt)
    fs = nan;
else
    fs = 1 / median(dt);
end
end

function [segmentStart, query] = select_segment_query(tRaw, tEval, seed)
t0 = tRaw(1);
t1 = tRaw(end);
durationEval = tEval(end);
durationRaw = t1 - t0;

if durationRaw <= durationEval
    segmentStart = 0.0;
    query = t0 + tEval;
    query = min(query, t1);
    return;
end

rng(seed, 'twister');
maxStart = durationRaw - durationEval;
segmentStart = maxStart * rand();
query = t0 + segmentStart + tEval;
query(query > t1) = t1;
end
