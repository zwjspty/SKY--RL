function cfg = apply_cfg_overrides(cfg, varargin)
%APPLY_CFG_OVERRIDES Apply supported init_project name-value overrides.

for idx = 1:2:numel(varargin)
    name = lower(varargin{idx});
    value = varargin{idx + 1};
    switch name
        case 'cfgoverrides'
            if ~iscell(value)
                error('CfgOverrides must be a cell array of name-value pairs.');
            end
            if mod(numel(value), 2) ~= 0
                error('CfgOverrides must contain name-value pairs.');
            end
            cfg = apply_cfg_overrides(cfg, value{:});
        case 'mode'
            cfg.mode = char(string(value));
        case 'artifactdir'
            cfg.artifactDir = char(string(value));
            cfg.savedAgentDir = fullfile(cfg.artifactDir, 'savedAgents');
        case 'artifactsubdir'
            cfg.artifactDir = fullfile(cfg.projectRoot, 'artifacts', char(string(value)));
            cfg.savedAgentDir = fullfile(cfg.artifactDir, 'savedAgents');
        case 'normalizerprofile'
            cfg.normalizer.profile = char(string(value));
            cfg = apply_normalizer_profile(cfg, cfg.normalizer.profile);
        case 'rewardscalingprofile'
            cfg.reward.scalingProfile = char(string(value));
            cfg = apply_reward_scaling_profile(cfg, cfg.reward.scalingProfile);
        case 'supervisorperiod'
            cfg.supervisor.sampleTime = value;
        case 'tf'
            cfg.simulation.Tf = value;
        case 'ts'
            cfg.simulation.Ts = value;
        case 'evaluationtransientseconds'
            cfg.evaluation.transientSeconds = value;
        case 'disturbancermsa'
            cfg.disturbance.rmsAccel = value;
        case 'disturbancermsaccel'
            cfg.disturbance.rmsAccel = value;
        case 'disturbanceharmonicrms'
            cfg.disturbance.harmonicRms = value;
        case 'disturbancebandhz'
            cfg.disturbance.bandHz = value;
        case 'disturbancetype'
            cfg.disturbance.type = char(string(value));
        case 'disturbancedatapath'
            cfg.disturbance.dataPath = char(string(value));
        case 'disturbancedatavariable'
            cfg.disturbance.dataVariable = char(string(value));
        case 'disturbancetimecolumn'
            cfg.disturbance.timeColumn = value;
        case 'disturbanceaccelcolumns'
            cfg.disturbance.accelColumns = value;
        case 'disturbancechannelindex'
            cfg.disturbance.channelIndex = value;
        case 'disturbancechannelselect'
            cfg.disturbance.channelSelect = char(string(value));
        case 'disturbancesampleratehz'
            cfg.disturbance.sampleRateHz = value;
        case 'disturbancehighpasshz'
            cfg.disturbance.highpassHz = value;
        case 'disturbanceremovemean'
            cfg.disturbance.removeMean = logical(value);
        case 'disturbancematchrmsaccel'
            cfg.disturbance.matchRmsAccel = logical(value);
        case 'disturbancepsdlevel'
            cfg.disturbance.psdLevel = value;
        case 'evaluationseed'
            cfg.evaluation.seed = value;
        case 'paperrlfiltermode'
            cfg.paper.rlFilterMode = char(string(value));
        case 'paperrlmodetable'
            cfg.paper.rlModeTable = value;
        case 'paperbaselinefamilytable'
            cfg.paper.baselineFamilyTable = value;
        case 'papermodenames'
            cfg.paper.modeNames = value;
        case 'papernominalfixed'
            cfg.paper.nominalFixed = value;
        case 'paperallowmodejump'
            cfg.paper.allowModeJump = logical(value);
        case 'tdwellsec'
            cfg.paper.tDwellSec = value;
        case 'paperdwellseconds'
            cfg.paper.tDwellSec = value;
        case 'paperrescuetdwellsec'
            cfg.paper.rescueTdwellSec = value;
        case 'rescuetdwellsec'
            cfg.paper.rescueTdwellSec = value;
        case 'paperrescuemindwelldecisions'
            cfg.paper.rescueMinDwellDecisions = value;
        case 'rescuemindwelldecisions'
            cfg.paper.rescueMinDwellDecisions = value;
        case 'paperrescuetriggersteps'
            cfg.paper.rescueTriggerSteps = value;
        case 'paperrescuesafesteps'
            cfg.paper.safeSteps = value;
        case 'paperrescuesafemargin'
            cfg.paper.safeMargin = value;
        case 'paperrescueforceratiothreshold'
            cfg.paper.forceRatioThreshold = value;
        case 'paperrescueswitchpenaltymultiplier'
            cfg.paper.switchPenaltyRescueMultiplier = value;
        case 'paperdropswitchpenaltymultiplier'
            cfg.paper.switchPenaltyDropMultiplier = value;
        case 'paperrescueenabled'
            cfg.paper.rescueEnabled = logical(value);
        case 'usejumpscaledswitchpenalty'
            cfg.reward.useJumpScaledSwitchPenalty = logical(value);
        case 'rewarduseswitchjumpscaling'
            cfg.reward.useJumpScaledSwitchPenalty = logical(value);
        case 'rewardgatepenaltyenabled'
            cfg.reward.gatePenalty.enabled = logical(value);
        case 'rewardgatelowlambda'
            cfg.reward.gatePenalty.lowLambda = value;
        case 'rewardgatemidlambda'
            cfg.reward.gatePenalty.midLambda = value;
        case 'rewardgatebothbonus'
            cfg.reward.gatePenalty.bothBonus = value;
        case 'rewardgatethreshold'
            cfg.reward.gatePenalty.threshold = value;
        case 'rewardgatecap'
            cfg.reward.gatePenalty.cap = value;
        case 'rewardgateeps'
            cfg.reward.gatePenalty.eps = value;
        case 'rewardaccweight'
            cfg.reward.accWeight = value;
        case 'rewardvelweight'
            cfg.reward.velWeight = value;
        case 'rewardforceweight'
            cfg.reward.forceWeight = value;
        case 'rewardbandlowweight'
            cfg.reward.bandLowWeight = value;
        case 'rewardbandmidweight'
            cfg.reward.bandMidWeight = value;
        case 'rewardbandhighweight'
            cfg.reward.bandHighWeight = value;
        case 'rewardswitchweight'
            cfg.reward.deltaWeight = value;
        case 'rewarddwellweight'
            cfg.reward.dwellWeight = value;
        case 'rewardtrendweight'
            cfg.reward.trendWeight = value;
        case 'rewardsatweight'
            cfg.reward.satWeight = value;
        case 'controllervelocitydriftenabled'
            cfg.controller.velocityDriftFilter.enabled = logical(value);
        case 'controllervelocitydriftcutoffhz'
            cfg.controller.velocityDriftFilter.cutoffHz = value;
        case 'featurevelocitydriftcutoffhz'
            cfg.supervisor.featureVelocityDriftHz = value;
        case 'minwelldecisions'
            cfg.paper.minDwellDecisions = value;
        case 'mindwelldecisions'
            cfg.paper.minDwellDecisions = value;
        case 'offlinebestmetric'
            cfg.evaluation.offlineBestMetric = char(string(value));
        case 'offlinebestpolicy'
            cfg.evaluation.offlineBestPolicy = char(string(value));
        case 'offlinebestfixedk'
            cfg.evaluation.offlineBestFixedK = value;
        case 'offlinebestfixedparams'
            cfg.evaluation.offlineBestFixedParams = value(:);
        case 'c0'
            cfg.plant.c0 = value;
        case 'c0scale'
            cfg.plant.c0 = cfg.plant.c * value;
        otherwise
            error('Unknown init_project option: %s', varargin{idx});
    end
end
end

function cfg = apply_normalizer_profile(cfg, profileName)
profile = lower(strtrim(char(string(profileName))));
switch profile
    case {'legacy', 'default'}
        cfg.supervisor.featureScales.accRms = 3.0e-3;
        cfg.supervisor.featureScales.velRms = 2.0e-4;
        cfg.supervisor.featureScales.forceRms = 5.0e3;
        cfg.supervisor.featureScales.bandLowRms = 2.0e-5;
        cfg.supervisor.featureScales.bandMidRms = 1.2e-5;
        cfg.supervisor.featureScales.bandHighRms = 8.0e-6;
    case {'post_drift_v1', 'driftfix_v1'}
        % Re-centered scales after velocity-drift compensation and long-horizon
        % training/evaluation alignment.
        cfg.supervisor.featureScales.accRms = 1.2e-3;
        cfg.supervisor.featureScales.velRms = 8.0e-5;
        cfg.supervisor.featureScales.forceRms = 1.8e3;
        cfg.supervisor.featureScales.bandLowRms = 1.2e-5;
        cfg.supervisor.featureScales.bandMidRms = 5.0e-6;
        cfg.supervisor.featureScales.bandHighRms = 3.0e-6;
    case {'realdata_constraint_v1', 'real_data_constraint_v1'}
        % Real Recording231 data is much quieter than the paper PSD
        % excitation. These scales keep the vibration terms numerically
        % visible while force remains part of the objective.
        cfg.supervisor.featureScales.accRms = 2.0e-4;
        cfg.supervisor.featureScales.velRms = 5.0e-6;
        cfg.supervisor.featureScales.forceRms = 4.0e2;
        cfg.supervisor.featureScales.bandLowRms = 2.0e-6;
        cfg.supervisor.featureScales.bandMidRms = 1.0e-6;
        cfg.supervisor.featureScales.bandHighRms = 8.0e-7;
    case {'realdata_constraint_v2', 'real_data_constraint_v2'}
        % Phase D1-v2 fixed-K-family calibration for Recording231.
        % These values are intentionally tied to the real-data mainline
        % (paper + lowpass + K={50,100}) and should be changed only by a
        % new calibration pass, not during training.
        cfg.supervisor.featureScales.accRms = 2.0e-5;
        cfg.supervisor.featureScales.velRms = 8.5e-7;
        cfg.supervisor.featureScales.forceRms = 3.0e1;
        cfg.supervisor.featureScales.bandLowRms = 8.0e-7;
        cfg.supervisor.featureScales.bandMidRms = 1.1e-7;
        cfg.supervisor.featureScales.bandHighRms = 1.0e-8;
    otherwise
        error('Unknown NormalizerProfile: %s', profileName);
end
end

function cfg = apply_reward_scaling_profile(cfg, profileName)
profile = lower(strtrim(char(string(profileName))));
switch profile
    case {'legacy', 'default'}
        cfg.reward.accWeight = 0.10;
        cfg.reward.velWeight = 0.0;
        cfg.reward.forceWeight = 0.10;
        cfg.reward.deltaWeight = 0.05;
        cfg.reward.satWeight = 0.08;
        cfg.reward.bandLowWeight = 0.12;
        cfg.reward.bandMidWeight = 0.34;
        cfg.reward.bandHighWeight = 0.17;
        cfg.reward.dwellWeight = 0.06;
        cfg.reward.trendWeight = 0.08;
    case {'post_drift_v1', 'driftfix_v1'}
        cfg.reward.accWeight = 0.22;
        cfg.reward.velWeight = 0.0;
        cfg.reward.forceWeight = 0.015;
        cfg.reward.deltaWeight = 0.015;
        cfg.reward.satWeight = 0.08;
        cfg.reward.bandLowWeight = 0.25;
        cfg.reward.bandMidWeight = 0.75;
        cfg.reward.bandHighWeight = 0.25;
        cfg.reward.dwellWeight = 0.03;
        cfg.reward.trendWeight = 0.06;
    case {'realdata_constraint_v1', 'real_data_constraint_v1'}
        % Constraint-first real-data profile. The Simulink reward is still
        % local/online, so the strict relative-to-K100 gate is enforced by
        % the post-training evaluator.
        cfg.reward.accWeight = 0.18;
        cfg.reward.velWeight = 0.0;
        cfg.reward.forceWeight = 0.020;
        cfg.reward.deltaWeight = 0.035;
        cfg.reward.satWeight = 0.08;
        cfg.reward.bandLowWeight = 0.45;
        cfg.reward.bandMidWeight = 1.10;
        cfg.reward.bandHighWeight = 0.35;
        cfg.reward.dwellWeight = 0.10;
        cfg.reward.trendWeight = 0.08;
    case {'realdata_constraint_v2', 'real_data_constraint_v2'}
        % Constraint-first profile after D1-v2 real-data recalibration.
        % D2-v4: prioritize low/mid VC constraints while preserving
        % moderate force saving.
        cfg.reward.accWeight = 0.12;
        cfg.reward.velWeight = 0.0;
        cfg.reward.forceWeight = 0.0065;
        cfg.reward.deltaWeight = 0.055;
        cfg.reward.satWeight = 0.08;
        cfg.reward.bandLowWeight = 1.05;
        cfg.reward.bandMidWeight = 2.10;
        cfg.reward.bandHighWeight = 0.15;
        cfg.reward.dwellWeight = 0.10;
        cfg.reward.trendWeight = 0.05;
    otherwise
        error('Unknown RewardScalingProfile: %s', profileName);
end
end
