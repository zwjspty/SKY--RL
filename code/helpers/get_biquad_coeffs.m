function [b, a] = get_biquad_coeffs(filterType, cutoffHz, Ts)
%GET_BIQUAD_COEFFS Create discrete biquad coefficients via bilinear transform.

omega = 2 * pi * cutoffHz;
zeta = 0.707;

switch lower(filterType)
    case 'lowpass'
        numerator = [0, 0, omega^2];
    case 'highpass'
        numerator = [1, 0, 0];
    otherwise
        error('Unsupported filter type: %s', filterType);
end

denominator = [1, 2 * zeta * omega, omega^2];
K = 2 / Ts;
a0 = denominator(1) * K^2 + denominator(2) * K + denominator(3);
a = [1; ...
    2 * (denominator(3) - denominator(1) * K^2) / a0; ...
    (denominator(1) * K^2 - denominator(2) * K + denominator(3)) / a0];
b = [(numerator(1) * K^2 + numerator(2) * K + numerator(3)) / a0; ...
    2 * (numerator(3) - numerator(1) * K^2) / a0; ...
    (numerator(1) * K^2 - numerator(2) * K + numerator(3)) / a0];
end
