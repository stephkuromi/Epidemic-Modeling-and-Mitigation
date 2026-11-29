function quarantined = applyQuarantine(agents, quarantined, quarantineProb)
% APPLYQUARANTINE Isolates infected agents with a given probability.
%
%   quarantined = applyQuarantine(agents, quarantined, quarantineProb)
%
%   Inputs
%     agents         - N x 1 array of Agent objects
%     quarantined    - N x 1 logical vector, current quarantine status
%     quarantineProb - chance (0 to 1) each infected agent is isolated per step
%
%   Output
%     quarantined    - updated N x 1 logical vector
%
%   Quarantined agents do not move and cannot infect others (this is
%   enforced in runSimulation). Agents are released automatically once
%   they recover.
%
%   Optional third mitigation strategy for Key Component 4.

if quarantineProb < 0 || quarantineProb > 1
    error('Quarantine probability must be between 0 and 1.');
end

infected = strcmp({agents.HealthStatus}, 'Infected')';

% Release agents who are no longer infected
quarantined = quarantined & infected;

% Isolate some infected agents who are not yet quarantined
if quarantineProb > 0
    newlyQuarantined = infected & ~quarantined & ...
        (rand(numel(agents), 1) < quarantineProb);
    quarantined = quarantined | newlyQuarantined;
end

end
