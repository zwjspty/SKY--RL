function ground_disturbance = generate_paper_bandlimited_excitation(cfg, seed, bandHz, rmsAccel)
%GENERATE_PAPER_BANDLIMITED_EXCITATION Build random-phase band-limited excitation.
%
% This follows the paper's frequency-domain idea: keep only the selected
% frequency band, assign a flat magnitude and random phase, then transform
% back to the time domain. The output is ground acceleration.

if nargin < 3 || isempty(bandHz)
    bandHz = cfg.disturbance.bandHz;
end
if nargin < 4 || isempty(rmsAccel)
    rmsAccel = cfg.disturbance.rmsAccel;
end

rng(seed, 'twister');

Ts = cfg.simulation.Ts;
Tf = cfg.simulation.Tf;
Fs = 1 / Ts;
t = (0:Ts:(Tf - Ts))';
numSamples = numel(t);

freq = (0:numSamples - 1)' * Fs / numSamples;
halfIdx = (2:floor(numSamples / 2))';
positiveFreq = freq(halfIdx);
bandMask = positiveFreq >= bandHz(1) & positiveFreq <= bandHz(2);
activeIdx = halfIdx(bandMask);

if isempty(activeIdx)
    error('No FFT bins fall inside the requested excitation band [%.3g %.3g] Hz.', bandHz(1), bandHz(2));
end

spectrum = zeros(numSamples, 1);
phase = 2 * pi * rand(numel(activeIdx), 1);
spectrum(activeIdx) = exp(1i * phase);

mirrorIdx = numSamples - activeIdx + 2;
spectrum(mirrorIdx) = conj(spectrum(activeIdx));

accel = real(ifft(spectrum));
accel = accel - mean(accel);
accel = accel / max(rms(accel), eps) * rmsAccel;

ground_disturbance = [t, accel];
end
