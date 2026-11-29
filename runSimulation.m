function [counts, everInfected] = runSimulation(p, seed)
% RUNSIMULATION Runs one agent-based epidemic and records S/I/R counts.
%
%   [counts, everInfected] = runSimulation(p, seed)
%
%   Inputs
%     p    - parameter struct (see defaultParams in runScenarios.m)
%     seed - random seed so a run can be repeated
%
%   Outputs
%     counts       - (T+1) x 3 matrix: Susceptible, Infected, Recovered
%                    at each time step (row 1 = time 0)
%     everInfected - total number of agents infected during the run
%
%   Uses:
%     Agent, transmissionRules                       
%     updateDiseaseProgression, drawInfectiousDuration 
%     applyVaccination, applySocialDistancing,
%     applyQuarantine                                  
%
%   Each time step:
%     1. Agents move (quarantined agents stay put)
%     2. New infections are found using transmissionRules
%     3. Existing infections progress / recover
%     4. Quarantine is applied
%     5. New infections are applied and counts are recorded

rng(seed);
N = p.N;

%% Create the population (Agent class)
agents = repmat(Agent(), N, 1);
for i = 1:N
    agents(i) = Agent(p.areaSize * rand, p.areaSize * rand, ...
        'Susceptible', false);
end

% Per-agent disease tracking (kept outside Agent so Agent.m is unchanged)
timers      = zeros(N, 1);      % steps spent infected
durations   = zeros(N, 1);      % infectious duration of each agent
quarantined = false(N, 1);

%% Seed the outbreak
seedIdx = randperm(N, p.initialInfected);
for k = seedIdx
    agents(k).HealthStatus = 'Infected';
end
durations(seedIdx) = drawInfectiousDuration( ...
    p.infectiousPeriod, p.periodJitter, numel(seedIdx));
everInfected = numel(seedIdx);

%% Apply mitigation strategies that are set up before the epidemic
agents = applyVaccination(agents, p.vaxRate);
[contactDistance, stepSize] = applySocialDistancing( ...
    p.contactDistance, p.stepSize, p.distancingFactor);

%% Time loop
counts = zeros(p.T + 1, 3);
counts(1, :) = countStates(agents);

for t = 1:p.T
    % 1. Movement (quarantined agents do not move)
    agents = moveAgents(agents, ~quarantined, stepSize, p.areaSize);

    % 2. Find who gets infected this step
    newInfected = findNewInfections(agents, quarantined, p, contactDistance);

    % 3. Disease progression (Key Component 3)
    [agents, timers] = updateDiseaseProgression(agents, timers, durations);

    % 4. Quarantine (Key Component 4)
    quarantined = applyQuarantine(agents, quarantined, p.quarantineProb);

    % 5. Apply new infections (after progression so they start at timer 0)
    for k = find(newInfected)'
        agents(k).HealthStatus = 'Infected';
    end
    timers(newInfected) = 0;
    durations(newInfected) = drawInfectiousDuration( ...
        p.infectiousPeriod, p.periodJitter, nnz(newInfected));
    everInfected = everInfected + nnz(newInfected);

    counts(t + 1, :) = countStates(agents);
end

end


%% ---------------------------------------------------------------------
%  LOCAL FUNCTIONS
%  ---------------------------------------------------------------------

function agents = moveAgents(agents, canMove, stepSize, areaSize)
% Random-walk movement. Agents are kept inside the square environment.
% If your group already has a movement function, replace this one.
x = [agents.X]';
y = [agents.Y]';
angle = 2 * pi * rand(numel(x), 1);

x(canMove) = x(canMove) + stepSize * cos(angle(canMove));
y(canMove) = y(canMove) + stepSize * sin(angle(canMove));

x = min(max(x, 0), areaSize);
y = min(max(y, 0), areaSize);

xCell = num2cell(x);
yCell = num2cell(y);
[agents.X] = xCell{:};
[agents.Y] = yCell{:};
end

function newInfected = findNewInfections(agents, quarantined, p, contactDistance)
% Returns an N x 1 logical vector of susceptibles infected this step.
% Pairs are first filtered by distance (fast, vectorised), then each
% nearby pair is tested with the group's transmissionRules function.
n = numel(agents);
newInfected = false(n, 1);

status = {agents.HealthStatus};
infectiousIdx = find(strcmp(status, 'Infected') & ~quarantined');
susceptibleIdx = find(strcmp(status, 'Susceptible'));

if isempty(infectiousIdx) || isempty(susceptibleIdx)
    return;
end

x = [agents.X];
y = [agents.Y];
dx = x(susceptibleIdx)' - x(infectiousIdx);
dy = y(susceptibleIdx)' - y(infectiousIdx);
[sRow, iCol] = find(dx.^2 + dy.^2 <= contactDistance^2);

for k = 1:numel(sRow)
    s = susceptibleIdx(sRow(k));
    i = infectiousIdx(iCol(k));
    if newInfected(s)
        continue;       % already infected by another agent this step
    end
    newInfected(s) = transmissionRules(agents(s), agents(i), ...
        p.transmissionProbability, contactDistance);
end
end

function c = countStates(agents)
% Returns [numSusceptible numInfected numRecovered]
status = {agents.HealthStatus};
c = [sum(strcmp(status, 'Susceptible')), ...
     sum(strcmp(status, 'Infected')), ...
     sum(strcmp(status, 'Recovered'))];
end
