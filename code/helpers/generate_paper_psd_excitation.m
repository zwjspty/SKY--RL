function [ground_disturbance, info] = generate_paper_psd_excitation(cfg, seed, bandHz, psdLevel)
%GENERATE_PAPER_PSD_EXCITATION Generate band-limited white noise by target PSD.
%
% This follows the reference Stox.m method from
% "参考资料_限定带宽白噪声激励": build a one-sided target PSD, assign random
% phase, enforce conjugate symmetry, then transform back with IFFT.
%
% For a flat one-sided PSD level S over [f1, f2], the generated signal RMS is
% approximately sqrt(S * (f2 - f1)), up to FFT-bin discretization.

if nargin < 3 || isempty(bandHz)
    bandHz = cfg.disturbance.bandHz;
end
if nargin < 4 || isempty(psdLevel)
    psdLevel = 0.2;
end

if numel(bandHz) ~= 2 || bandHz(1) < 0 || bandHz(2) <= bandHz(1)
    error('bandHz must be [fLow fHigh] with 0 <= fLow < fHigh.');
end
if psdLevel < 0
    error('psdLevel must be non-negative.');
end

rng(seed, 'twister');

Ts = cfg.simulation.Ts;
Tf = cfg.simulation.Tf;
Fs = 1 / Ts;
numSamples = round(Tf / Ts);
if abs(numSamples * Ts - Tf) > 10 * eps(max(Tf, 1))
    error('Tf must be an integer multiple of Ts for PSD excitation generation.');
end

t = (0:numSamples - 1)' * Ts;
deltaF = Fs / numSamples;

if bandHz(2) > Fs / 2
    error('Upper excitation frequency %.3g Hz exceeds Nyquist %.3g Hz.', bandHz(2), Fs / 2);
end

spectrum = zeros(numSamples, 1);
positiveMax = floor(numSamples / 2) + 1;
positiveFreq = (0:positiveMax - 1)' * deltaF;
bandMask = positiveFreq >= bandHz(1) & positiveFreq <= bandHz(2);

% Exclude DC. If N is even, the Nyquist bin is real-only and is also
% excluded to keep the Stox-style conjugate-pair construction clean.
bandMask(1) = false;
if mod(numSamples, 2) == 0
    bandMask(end) = false;
end

positiveBins = find(bandMask);
if isempty(positiveBins)
    error('No FFT bins fall inside the requested excitation band [%.3g %.3g] Hz.', bandHz(1), bandHz(2));
end

phase = 2 * pi * rand(numel(positiveBins), 1);
oneSidedAmplitude = sqrt(psdLevel / 2 * deltaF) * numSamples;
spectrum(positiveBins) = oneSidedAmplitude .* exp(1i * phase);

mirrorBins = numSamples - positiveBins + 2;
spectrum(mirrorBins) = conj(spectrum(positiveBins));

accel = real(ifft(spectrum));
accel = accel - mean(accel);

ground_disturbance = [t, accel];

info = struct();
info.type = 'paper_psd';
info.seed = seed;
info.bandHz = bandHz;
info.psdLevel = psdLevel;
info.deltaF = deltaF;
info.numSamples = numSamples;
info.activeBinCount = numel(positiveBins);
info.expectedRms = sqrt(psdLevel * numel(positiveBins) * deltaF);
info.actualRms = rms(accel);
info.sampleTime = Ts;
info.duration = Tf;
end
