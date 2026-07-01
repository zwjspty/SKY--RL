function vcCurves = build_vc_curves(freq, cfg)
%BUILD_VC_CURVES Convert VC velocity thresholds to acceleration ASD lines.

names = fieldnames(cfg.vcLevels);
vcCurves = struct();

for idx = 1:numel(names)
    name = names{idx};
    velThreshold = cfg.vcLevels.(name);
    vcCurves.(name) = 2 * pi * freq * velThreshold;
end
end
