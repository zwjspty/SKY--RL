function stateSpace = buildStateSpace(cfg)
%BUILDSTATESPACE Create continuous and discrete state-space matrices.

m = cfg.plant.m;
c = cfg.plant.c;
k = cfg.plant.k;

A = [0, 1; -k / m, -c / m];
B = [0, 0; 1 / m, -1];
C = [-k / m, -c / m; 1, 0; 0, 1];
D = [1 / m, 0; 0, 0; 0, 0];

sysC = ss(A, B, C, D);
sysD = c2d(sysC, cfg.simulation.Ts, 'zoh');
[Ad, Bd, Cd, Dd] = ssdata(sysD);

stateSpace = struct();
stateSpace.A_raw = A;
stateSpace.B_raw = B;
stateSpace.C_raw = C;
stateSpace.D_raw = D;
stateSpace.A = Ad;
stateSpace.B = Bd;
stateSpace.C = Cd .* cfg.scale.obs;
stateSpace.D = Dd .* cfg.scale.obs;
end
