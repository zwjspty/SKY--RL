function [y, state] = biquad_step(u, b, a, state)
%BIQUAD_STEP Advance a second-order IIR filter state.

y = b(1) * u + state(1);
state(1) = b(2) * u - a(2) * y + state(2);
state(2) = b(3) * u - a(3) * y;
end
