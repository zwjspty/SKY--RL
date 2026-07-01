function family = scan_paper_baseline_family(cfg, ground_disturbance)
%SCAN_PAPER_BASELINE_FAMILY Reproduce the fixed skyhook family from the papers.

family = cell(size(cfg.paper.baselineFamilyTable, 1), 1);
for idx = 1:size(cfg.paper.baselineFamilyTable, 1)
    params = cfg.paper.baselineFamilyTable(idx, :)';
    trace = simulate_baseline(cfg, ground_disturbance, 'offline_best', params);
    trace.label = sprintf('Paper Fixed (K=%.2f)', params(1));
    trace.fixedParams = params;
    family{idx} = trace;
end
end
