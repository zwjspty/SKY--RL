function [force, state] = controller_step(obsPhysical, params, state, cfg)
%CONTROLLER_STEP Apply a fixed-parameter skyhook controller in MATLAB.

accAbs = obsPhysical(1);
Ts = cfg.simulation.Ts;

accDot = (accAbs - state.accPrev) / Ts;
state.velocityIntegral = state.velocityIntegral + 0.5 * Ts * (accAbs + state.accPrev);
velocityEstimate = state.velocityIntegral;

% Gentle DC-block on integrated velocity to suppress long-horizon drift
% from tiny acceleration bias / numerical offset.
if isfield(cfg, 'controller') && isfield(cfg.controller, 'velocityDriftFilter') && ...
        isfield(cfg.controller.velocityDriftFilter, 'enabled') && cfg.controller.velocityDriftFilter.enabled
    driftCutoffHz = cfg.controller.velocityDriftFilter.cutoffHz;
    if driftCutoffHz > 0
        alphaDrift = 1 - exp(-2 * pi * driftCutoffHz * Ts);
        state.velocityBias = state.velocityBias + alphaDrift * (state.velocityIntegral - state.velocityBias);
        velocityEstimate = state.velocityIntegral - state.velocityBias;
    end
end
state.accPrev = accAbs;
state.velocityEstimate = velocityEstimate;

kp = cfg.plant.c * cfg.plant.c0 / cfg.plant.k;
ki = cfg.plant.c0;
kd = cfg.plant.m * cfg.plant.c / cfg.plant.k;
skyhookCommand = kp * accAbs + ki * velocityEstimate + kd * accDot;
baseForce = -params(1) * skyhookCommand;

filterMode = 'full_filters';
if isfield(cfg, 'paper') && isfield(cfg.paper, 'rlFilterMode')
    filterMode = lower(char(string(cfg.paper.rlFilterMode)));
end

filteredForce = baseForce;
switch filterMode
    case {'none', 'theory'}
        % No additional engineering filters in the fixed MATLAB baseline.
    case {'lowpass', 'lp'}
        [bLp, aLp] = get_biquad_coeffs('lowpass', params(2), Ts);
        [filteredForce, state.lp] = biquad_step(filteredForce, bLp, aLp, state.lp);
    case {'highpass', 'hp'}
        [bHp, aHp] = get_biquad_coeffs('highpass', params(3), Ts);
        [filteredForce, state.hp] = biquad_step(filteredForce, bHp, aHp, state.hp);
    case {'full_filters', 'both', 'hp_lp'}
        [bHp, aHp] = get_biquad_coeffs('highpass', params(3), Ts);
        [filteredForce, state.hp] = biquad_step(filteredForce, bHp, aHp, state.hp);

        [bLp, aLp] = get_biquad_coeffs('lowpass', params(2), Ts);
        [filteredForce, state.lp] = biquad_step(filteredForce, bLp, aLp, state.lp);
    otherwise
        error('Unsupported controller filter mode: %s', filterMode);
end

force = min(max(filteredForce, -cfg.controller.forceLimit), cfg.controller.forceLimit);
if ~isfinite(force)
    force = 0.0;
end
end
