function env = create_environment(cfg, obsInfo, actInfo)
%CREATE_ENVIRONMENT Create the rlSimulinkEnv object.

ensure_mainline_model_loaded(cfg);
env = rlSimulinkEnv(cfg.modelName, [cfg.modelName, '/RL Agent'], obsInfo, actInfo);
env.ResetFcn = @(in) reset_with_synthetic_disturbance(in, cfg);
end
