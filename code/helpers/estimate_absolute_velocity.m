function absVelocity = estimate_absolute_velocity(acc, Ts, highpassHz)
%ESTIMATE_ABSOLUTE_VELOCITY Recover an absolute velocity trace from acceleration.

acc = acc(:);
velocity = cumtrapz(acc) * Ts;
[b, a] = butter(2, highpassHz / (0.5 / Ts), 'high');
absVelocity = filtfilt(b, a, velocity);
end
