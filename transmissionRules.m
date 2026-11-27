
function [infectionOccurred, distance, adjustedProbability] = ...
    transmissionRules(susceptibleAgent, infectedAgent, ...
    transmissionProbability, contactDistance)

% TRANSMISSIONRULES Determines whether disease transmission occurs.

% Check that the agents have the correct health statuses
if ~strcmp(susceptibleAgent.HealthStatus, 'Susceptible')
    error('The first agent must be susceptible.');
end

if ~strcmp(infectedAgent.HealthStatus, 'Infected')
    error('The second agent must be infected.');
end

% Validate transmission probability
if transmissionProbability < 0 || transmissionProbability > 1
    error('Transmission probability must be between 0 and 1.');
end

if contactDistance < 0
    error('Contact distance cannot be negative.');
end

% Calculate distance between the two agents
distance = sqrt((susceptibleAgent.X - infectedAgent.X)^2 + ...
    (susceptibleAgent.Y - infectedAgent.Y)^2);

% Start with the original transmission probability
adjustedProbability = transmissionProbability;

% Vaccination reduces susceptibility
if susceptibleAgent.IsVaccinated
    adjustedProbability = transmissionProbability * 0.5;
end

% Check whether transmission occurs
infectionOccurred = false;

if distance <= contactDistance
    infectionOccurred = rand < adjustedProbability;
end

end
