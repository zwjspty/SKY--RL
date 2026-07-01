function [obsInfo, actInfo] = create_specs(cfg)
%CREATE_SPECS Build observation and action specs for the supervisor RL loop.

obsInfo = rlNumericSpec([10 1], 'LowerLimit', -inf, 'UpperLimit', inf);
obsInfo.Name = 'supervisor_obs';

if strcmpi(cfg.supervisor.actionType, 'discrete_modes')
    actionSet = num2cell((1:size(cfg.paper.rlModeTable, 1))');
    actInfo = rlFiniteSetSpec(actionSet);
    actInfo.Name = 'supervisor_mode';
else
    actInfo = rlNumericSpec([1 1], ...
        'LowerLimit', cfg.controller.actionLower, ...
        'UpperLimit', cfg.controller.actionUpper);
    actInfo.Name = 'delta_log_k';
end
end
