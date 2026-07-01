function fLp = lookup_flp_from_k(kGain, cfg)
%LOOKUP_FLP_FROM_K Return the scheduled LPF cutoff for mode C+.

if ~cfg.supervisor.useFlpSchedule
    fLp = cfg.supervisor.fLpFixed;
    return;
end

kRef = [1.0, 100.0];
fRef = [20.0, 2.1];
fLp = exp(interp1(log(kRef), log(fRef), log(max(kGain, kRef(1))), 'linear', 'extrap'));
fLp = min(max(fLp, min(fRef)), max(fRef));
end
