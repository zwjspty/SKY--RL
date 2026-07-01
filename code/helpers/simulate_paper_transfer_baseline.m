function result = simulate_paper_transfer_baseline(cfg, ground_disturbance, mode, params)
%SIMULATE_PAPER_TRANSFER_BASELINE Simulate the paper transfer-function model.
%
% The active transfer function is built from the controller formula that is
% algebraically consistent with paper Eq. (18)/(19):
%
%   T_passive = Gp * GB
%   T_active  = Gp * GB / (1 + Gp * C)
%
% where Gp = s^2/(m*s^2 + c*s + k), GB = (c*s + k)/s^2, and
% C = K*(kp + ki/s + kd*s), optionally followed by the paper filters.

if nargin < 4
    params = [];
end

t = ground_disturbance(:, 1);
aGround = ground_disturbance(:, 2);

s = tf('s');
m = cfg.plant.m;
c = cfg.plant.c;
k = cfg.plant.k;
c0 = cfg.plant.c0;

Gp = s^2 / (m * s^2 + c * s + k);
GB = (c * s + k) / s^2;
Tpassive = minreal(Gp * GB);

switch lower(mode)
    case 'passive'
        label = 'Passive';
        acc = lsim(Tpassive, aGround, t);
        force = zeros(size(acc));
        kTrace = zeros(size(acc));

    case 'active'
        if isempty(params)
            params = cfg.controller.nominalFixedSkyhook;
        end
        label = sprintf('Paper TF Skyhook (K=%.2f)', params(1));
        C = build_paper_controller_tf(cfg, params, s);
        Tactive = minreal((Gp * GB) / (1 + Gp * C));
        acc = lsim(Tactive, aGround, t);
        force = lsim(-C * Tactive, aGround, t);
        force = min(max(force, -cfg.controller.forceLimit), cfg.controller.forceLimit);
        kTrace = params(1) * ones(size(acc));

    otherwise
        error('Unsupported paper transfer baseline mode: %s', mode);
end

result = evaluate_trace(acc, force, aGround, cfg, label, kTrace);
result.transferVariant = 'paper_eq18_consistent';
end

function C = build_paper_controller_tf(cfg, params, s)
K = params(1);
fLp = params(2);
fHp = params(3);

zeta = 0.707;
wLp = 2 * pi * fLp;
wHp = 2 * pi * fHp;

kp = cfg.plant.c * cfg.plant.c0 / cfg.plant.k;
ki = cfg.plant.c0;
kd = cfg.plant.m * cfg.plant.c / cfg.plant.k;

skyhookPid = kp + ki / s + kd * s;
highPass = s^2 / (s^2 + 2 * zeta * wHp * s + wHp^2);
lowPass = wLp^2 / (s^2 + 2 * zeta * wLp * s + wLp^2);

if isfield(cfg.paper, 'transferFilterMode')
    filterMode = lower(char(string(cfg.paper.transferFilterMode)));
else
    filterMode = 'theory';
end

C = K * skyhookPid;
switch filterMode
    case {'theory', 'none'}
        % Paper Eq. (18)/(19) is derived from the ideal rigid model while
        % explicitly ignoring low-pass, high-pass, and notch filters.
    case {'lowpass', 'lp'}
        C = C * lowPass;
    case {'highpass', 'hp'}
        C = C * highPass;
    case {'full_filters', 'both', 'hp_lp'}
        C = C * highPass * lowPass;
    otherwise
        error('Unsupported transfer filter mode: %s', filterMode);
end
end
