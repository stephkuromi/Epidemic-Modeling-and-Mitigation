function agents = applyVaccination(agents, vaccinationRate)
% APPLYVACCINATION Vaccinates a fraction of the susceptible population.
%
%   agents = applyVaccination(agents, vaccinationRate)
%
%   Inputs
%     agents          - N x 1 array of Agent objects
%     vaccinationRate - fraction (0 to 1) of susceptible agents to vaccinate
%
%   Output
%     agents          - same array, with chosen agents' IsVaccinated = true
%
%   Vaccinated agents are chosen at random. Their reduced susceptibility
%   is applied inside transmissionRules (adjusted probability).
%   Call this once at the start of the simulation, or again at later
%   time steps to model vaccination at intervals.
%

if vaccinationRate < 0 || vaccinationRate > 1
    error('Vaccination rate must be between 0 and 1.');
end

% Only susceptible, not-yet-vaccinated agents are eligible
isSusceptible = strcmp({agents.HealthStatus}, 'Susceptible');
isUnvaccinated = ~[agents.IsVaccinated];
eligible = find(isSusceptible & isUnvaccinated);

% Number to vaccinate, based on the eligible group
numToVaccinate = round(vaccinationRate * numel(eligible));

if numToVaccinate > 0
    chosen = eligible(randperm(numel(eligible), numToVaccinate));
    for k = chosen
        agents(k).IsVaccinated = true;
    end
end

end
