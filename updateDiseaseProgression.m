function [agents, timers] = updateDiseaseProgression(agents, timers, durations)
% UPDATEDISEASEPROGRESSION Moves infected agents toward recovery.
%
%   [agents, timers] = updateDiseaseProgression(agents, timers, durations)
%
%   Inputs
%     agents    - N x 1 array of Agent objects
%     timers    - N x 1 vector, time steps each agent has been infected
%     durations - N x 1 vector, infectious duration assigned to each agent
%
%   Outputs
%     agents    - same array, with recovered agents set to 'Recovered'
%     timers    - updated infection timers
%
%   Rules (SIR model)
%     1. Every infected agent's timer increases by 1 each time step.
%     2. When the timer reaches the agent's duration, the agent changes
%        from 'Infected' to 'Recovered' and stays immune permanently.
%
%   Part of Key Component 3 (Disease Progression).

% Logical column vector marking the currently infected agents
infected = strcmp({agents.HealthStatus}, 'Infected')';

% Advance the infection clock for infected agents only
timers(infected) = timers(infected) + 1;

% Infected -> Recovered once the infectious duration has elapsed
recovering = find(infected & (timers >= durations))';
for k = recovering
    agents(k).HealthStatus = 'Recovered';
end

end
