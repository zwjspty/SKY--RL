function ground_disturbance = generate_synthetic_disturbance(cfg, seed)
%GENERATE_SYNTHETIC_DISTURBANCE Create a repeatable micro-vibration signal.

rng(seed, 'twister');

Ts = cfg.simulation.Ts;
Tf = cfg.simulation.Tf;
Fs = 1 / Ts;
t = (0:Ts:(Tf - Ts))';

whiteNoise = randn(size(t));
[bLow, aLow] = butter(4, cfg.disturbance.bandHz(2) / (Fs / 2), 'low');
[bHigh, aHigh] = butter(2, cfg.disturbance.bandHz(1) / (Fs / 2), 'high');
bandLimited = filtfilt(bLow, aLow, whiteNoise);
bandLimited = filtfilt(bHigh, aHigh, bandLimited);
bandLimited = bandLimited / max(rms(bandLimited), eps) * cfg.disturbance.rmsAccel;

harmonics = zeros(size(t));
for freq = cfg.disturbance.harmonicsHz
    harmonics = harmonics + sin(2 * pi * freq * t + 2 * pi * rand());
end
harmonics = harmonics / max(rms(harmonics), eps) * cfg.disturbance.harmonicRms;

accel = bandLimited + harmonics;
ground_disturbance = [t, accel];
end
