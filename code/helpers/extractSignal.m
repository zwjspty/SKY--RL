function values = extractSignal(simOut, variableName)
%EXTRACTSIGNAL Read a To Workspace variable from sim output or base workspace.

values = [];
if isa(simOut, 'Simulink.SimulationOutput')
    try
        values = simOut.get(variableName);
    catch
        values = [];
    end
end

if isempty(values) && evalin('base', sprintf('exist(''%s'', ''var'')', variableName))
    values = evalin('base', variableName);
elseif isempty(values)
    error('Signal %s was not produced by the simulation.', variableName);
end

values = squeeze(values);
end
