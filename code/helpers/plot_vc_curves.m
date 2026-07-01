function plot_vc_curves(freq, vcCurves)
%PLOT_VC_CURVES Overlay VC reference curves.

curveNames = fieldnames(vcCurves);
for idx = 1:numel(curveNames)
    name = curveNames{idx};
    loglog(freq, vcCurves.(name), '--', 'LineWidth', 0.8, 'DisplayName', strrep(name, '_', '-'));
end
end
