function result = simulate_baseline(cfg, ground_disturbance, mode, params)
%SIMULATE_BASELINE Simulate passive or fixed-parameter skyhook baselines.

if nargin < 4
    params = [];
end

Ts = cfg.simulation.Ts;
t = ground_disturbance(:, 1);
aGround = ground_disturbance(:, 2);
numSteps = numel(t);

sysC = ss( ...
    cfg.stateSpace.A_raw, ...
    cfg.stateSpace.B_raw, ...
    cfg.stateSpace.C_raw, ...
    cfg.stateSpace.D_raw);
sysD = c2d(sysC, Ts, 'zoh');
[Ad, Bd, Cd, Dd] = ssdata(sysD);

xState = zeros(2, 1);
ctrlState = create_controller_state();
acc = zeros(numSteps, 1);
force = zeros(numSteps, 1);
kTrace = zeros(numSteps, 1);

switch lower(mode)
    case 'passive'
        label = 'Passive';
        fixedParams = [0.0; cfg.supervisor.fLpFixed; cfg.supervisor.fHpFixed];
    case {'nominal_fixed', 'fixed_skyhook'}
        label = 'Nominal Fixed Skyhook';
        fixedParams = cfg.controller.nominalFixedSkyhook;
    case 'offline_best'
        label = 'Offline Best Fixed Skyhook';
        fixedParams = params;
    otherwise
        error('Unsupported baseline mode: %s', mode);
end

for idx = 1:numSteps
    y = Cd * xState + Dd * [force(max(idx - 1, 1)); aGround(idx)];
    obsPhysical = y;

    if strcmp(mode, 'passive')
        fCtrl = 0.0;
    else
        [fCtrl, ctrlState] = controller_step(obsPhysical, fixedParams, ctrlState, cfg);
    end

    u = [fCtrl; aGround(idx)];
    y = Cd * xState + Dd * u;
    acc(idx) = y(1);
    force(idx) = fCtrl;
    kTrace(idx) = fixedParams(1);
    xState = Ad * xState + Bd * u;
end

result = evaluate_trace(acc, force, aGround, cfg, label, kTrace);
end
