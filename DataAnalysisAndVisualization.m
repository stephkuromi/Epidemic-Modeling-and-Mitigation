% Component 5: Simulation and Data Collection
% Component 6: Data Analysis and Visualization

clear;
clc;
close all;

%% 1. SIMULATION PARAMETERS

N = 200;                        % Total population
areaSize = 100;                 % 100 x 100 environment (matches Agent.X / Agent.Y)
initialInfected = 5;            % Initially infected individuals
simulationDays = 100;           % Total simulation period (time steps)

infectionProbability = 0.20;    % Base per-contact transmission probability
baseContactDistance = 5.0;      % Transmission radius (scaled to 100x100 arena)
baseStepSize = 3.0;             % Movement step per day (scaled to 100x100 arena)

infectionDuration = 14;         % Mean infectious period (days)
durationJitter = 0;             % Variation around mean period (0 = exact 14 days)

vaccinationCoverage = 0.70;     % 70% of eligible susceptibles vaccinated at Day 0
distancingFactor = 0.50;        % 0.50 = 50% reduction in contact distance & step size
quarantineProb = 0.00;          % 0.00 = no quarantine for the 4 core scenarios

%% 2. DEFINE MITIGATION SCENARIOS

scenarioNames = {
    'No Mitigation'
    'Vaccination Only'
    'Social Distancing Only'
    'Combined Strategies'
};

vaccinationOptions = [false, true,  false, true];
distancingOptions  = [false, false, true,  true];

numberOfScenarios = length(scenarioNames);

%% 3. COMPONENT 5: RUN SIMULATIONS & COLLECT DATA

results = struct();

for s = 1:numberOfScenarios

    fprintf('\nRunning Scenario: %s\n', scenarioNames{s});

    % Reset random seed so all scenarios start with identical spatial positions
    rng(42);

    % Initialize N x 1 array of Agent objects (Component 1)
    agents = repmat(Agent(), N, 1);
    for i = 1:N
        agents(i) = Agent(areaSize * rand, areaSize * rand, 'Susceptible', false);
    end

    % Disease progression and quarantine trackers (Components 3 & 4)
    timers      = zeros(N, 1);
    durations   = zeros(N, 1);
    quarantined = false(N, 1);

    % Seed initial infected cohort
    seedIdx = randperm(N, initialInfected);
    for k = seedIdx
        agents(k).HealthStatus = 'Infected';
    end
    durations(seedIdx) = drawInfectiousDuration( ...
        infectionDuration, durationJitter, numel(seedIdx));

    % Apply pre-epidemic Vaccination (Component 4)
    if vaccinationOptions(s)
        agents = applyVaccination(agents, vaccinationCoverage);
    end

    % Configure Social Distancing parameters (Component 4)
    if distancingOptions(s)
        [contactDistance, stepSize] = applySocialDistancing( ...
            baseContactDistance, baseStepSize, distancingFactor);
    else
        [contactDistance, stepSize] = applySocialDistancing( ...
            baseContactDistance, baseStepSize, 0);
    end

    % Data collection arrays
    S        = zeros(simulationDays + 1, 1);
    I        = zeros(simulationDays + 1, 1);
    R        = zeros(simulationDays + 1, 1);
    V        = zeros(simulationDays + 1, 1);
    newCases = zeros(simulationDays + 1, 1);

    % Record Day 0 population statistics
    [S(1), I(1), R(1), V(1)] = collectData(agents);
    cumulativeInfections = initialInfected;

    %% MAIN SIMULATION LOOP (Time Steps 1 to simulationDays)

    for day = 1:simulationDays

        % 1. Move non-quarantined agents within the 100x100 environment
        agents = moveAgentsInArena(agents, ~quarantined, stepSize, areaSize);

        % 2. Evaluate disease transmission via group's transmissionRules (Component 2)
        newInfectedMask = findNewInfections(agents, quarantined, ...
            infectionProbability, contactDistance);
        infectionsToday = nnz(newInfectedMask);

        % 3. Update disease progression and recoveries (Component 3)
        [agents, timers] = updateDiseaseProgression(agents, timers, durations);

        % 4. Apply quarantine rules (Component 4)
        quarantined = applyQuarantine(agents, quarantined, quarantineProb);

        % 5. Apply newly infected status (starting at timer = 0)
        for k = find(newInfectedMask)'
            agents(k).HealthStatus = 'Infected';
        end
        timers(newInfectedMask) = 0;
        durations(newInfectedMask) = drawInfectiousDuration( ...
            infectionDuration, durationJitter, infectionsToday);

        % Record daily new cases and cumulative infections
        newCases(day + 1) = infectionsToday;
        cumulativeInfections = cumulativeInfections + infectionsToday;

        % Collect daily S, I, R, V counts
        [S(day + 1), I(day + 1), R(day + 1), V(day + 1)] = collectData(agents);

    end

    % Store scenario results
    results(s).Scenario      = scenarioNames{s};
    results(s).Susceptible   = S;
    results(s).Infected      = I;
    results(s).Recovered     = R;
    results(s).Vaccinated    = V;
    results(s).NewCases      = newCases;
    results(s).TotalInfected = cumulativeInfections;

end

fprintf('\nAll simulations completed successfully!\n');

%% 4. EXPORT COMPLETE SIMULATION DATA TO CSV

days = (0:simulationDays)';
dataTable = table(days, 'VariableNames', {'Day'});

for s = 1:numberOfScenarios
    prefix = matlab.lang.makeValidName(scenarioNames{s});
    dataTable.([prefix '_Susceptible']) = results(s).Susceptible;
    dataTable.([prefix '_Infected'])    = results(s).Infected;
    dataTable.([prefix '_Recovered'])   = results(s).Recovered;
    dataTable.([prefix '_Vaccinated'])  = results(s).Vaccinated;
    dataTable.([prefix '_NewCases'])    = results(s).NewCases;
end

writetable(dataTable, 'Complete_Epidemic_Data.csv');
fprintf('Complete simulation data exported to Complete_Epidemic_Data.csv\n');

%% 5. COMPONENT 6: DATA ANALYSIS & MITIGATION EFFECTIVENESS

peakInfections = zeros(numberOfScenarios, 1);
peakDay        = zeros(numberOfScenarios, 1);
totalInfected  = zeros(numberOfScenarios, 1);
attackRate     = zeros(numberOfScenarios, 1);

for s = 1:numberOfScenarios
    [peakInfections(s), idx] = max(results(s).Infected);
    peakDay(s)       = idx - 1;   % Convert 1-based index to simulation day
    totalInfected(s) = results(s).TotalInfected;
    attackRate(s)    = (totalInfected(s) / N) * 100;
end

baselinePeak  = peakInfections(1);
baselineTotal = totalInfected(1);

peakReduction  = ((baselinePeak  - peakInfections) ./ max(baselinePeak, 1))  * 100;
totalReduction = ((baselineTotal - totalInfected)  ./ max(baselineTotal, 1)) * 100;

analysisTable = table( ...
    scenarioNames, peakInfections, peakDay, totalInfected, ...
    attackRate, peakReduction, totalReduction, ...
    'VariableNames', { ...
    'Scenario', 'PeakInfections', 'PeakDay', 'TotalInfected', ...
    'AttackRate_Percent', 'PeakReduction_Percent', 'TotalReduction_Percent'});

fprintf('\n========== EPIDEMIC ANALYSIS RESULTS ==========\n');
disp(analysisTable);

writetable(analysisTable, 'EpidemicAnalysisSummary.csv');
fprintf('Summary saved to EpidemicAnalysisSummary.csv\n');

%% 6. COMPONENT 6: VISUALIZATIONS (5 FIGURES)

% Visualization 1: Infection Trends
fig1 = figure('Name', 'Infection Trends');
hold on;
for s = 1:numberOfScenarios
    plot(days, results(s).Infected, 'LineWidth', 2);
end
xlabel('Simulation Day');
ylabel('Number of Infected Individuals');
title('Disease Spread Under Different Mitigation Strategies');
legend(scenarioNames, 'Location', 'best');
grid on; hold off;

% Visualization 2: SIR Population Trends
fig2 = figure('Name', 'SIR Population Trends');
for s = 1:numberOfScenarios
    subplot(2, 2, s);
    plot(days, results(s).Susceptible, 'LineWidth', 1.8); hold on;
    plot(days, results(s).Infected,    'LineWidth', 1.8);
    plot(days, results(s).Recovered,   'LineWidth', 1.8);
    xlabel('Simulation Day');
    ylabel('Number of Individuals');
    title(scenarioNames{s});
    legend('Susceptible', 'Infected', 'Recovered', 'Location', 'best');
    grid on; hold off;
end
sgtitle('SIR Population Dynamics Across Scenarios');

% Visualization 3: Peak Infections
fig3 = figure('Name', 'Peak Infection Comparison');
bar(peakInfections);
set(gca, 'XTick', 1:numberOfScenarios, 'XTickLabel', scenarioNames);
xtickangle(20);
ylabel('Peak Number of Infected Individuals');
title('Comparison of Peak Infections');
grid on;

% Visualization 4: Total Infections
fig4 = figure('Name', 'Total Infection Comparison');
bar(totalInfected);
set(gca, 'XTick', 1:numberOfScenarios, 'XTickLabel', scenarioNames);
xtickangle(20);
ylabel('Total Number of Infected Individuals');
title('Total Infections Under Different Strategies');
grid on;

% Visualization 5: Mitigation Effectiveness
fig5 = figure('Name', 'Mitigation Effectiveness');
bar([peakReduction, totalReduction]);
set(gca, 'XTick', 1:numberOfScenarios, 'XTickLabel', scenarioNames);
xtickangle(20);
ylabel('Reduction Compared to No Mitigation (%)');
title('Effectiveness of Mitigation Strategies');
legend('Peak Infection Reduction', 'Total Infection Reduction', 'Location', 'best');
grid on;

%% 7. EXPORT FIGURES AT 300 DPI

exportgraphics(fig1, 'Infection_Trends.png',         'Resolution', 300);
exportgraphics(fig2, 'SIR_Population_Trends.png',    'Resolution', 300);
exportgraphics(fig3, 'Peak_Infections.png',          'Resolution', 300);
exportgraphics(fig4, 'Total_Infections.png',         'Resolution', 300);
exportgraphics(fig5, 'Mitigation_Effectiveness.png', 'Resolution', 300);

fprintf('All five visualizations exported successfully.\n');

[~, bestStrategy] = min(totalInfected);
fprintf('\nMOST EFFECTIVE STRATEGY: %s\n', scenarioNames{bestStrategy});
fprintf('Total infections: %d | Peak infections: %d | Attack rate: %.2f%%\n', ...
    totalInfected(bestStrategy), peakInfections(bestStrategy), attackRate(bestStrategy));

%% LOCAL BRIDGE FUNCTIONS (Connecting Agent Class to Component 5-6 Loop)

function agents = moveAgentsInArena(agents, canMove, stepSize, areaSize)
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

function newInfected = findNewInfections(agents, quarantined, prob, contactDist)
    n = numel(agents);
    newInfected = false(n, 1);

    status = {agents.HealthStatus};
    infectiousIdx  = find(strcmp(status, 'Infected') & ~quarantined');
    susceptibleIdx = find(strcmp(status, 'Susceptible'));

    if isempty(infectiousIdx) || isempty(susceptibleIdx)
        return;
    end

    x = [agents.X];
    y = [agents.Y];
    dx = x(susceptibleIdx)' - x(infectiousIdx);
    dy = y(susceptibleIdx)' - y(infectiousIdx);
    [sRow, iCol] = find(dx.^2 + dy.^2 <= contactDist^2);

    for k = 1:numel(sRow)
        s = susceptibleIdx(sRow(k));
        i = infectiousIdx(iCol(k));
        if newInfected(s)
            continue;
        end
        newInfected(s) = transmissionRules(agents(s), agents(i), prob, contactDist);
    end
end

function [S, I, R, V] = collectData(agents)
    status = {agents.HealthStatus};
    S = sum(strcmp(status, 'Susceptible'));
    I = sum(strcmp(status, 'Infected'));
    R = sum(strcmp(status, 'Recovered'));
    V = sum([agents.IsVaccinated]);
end
