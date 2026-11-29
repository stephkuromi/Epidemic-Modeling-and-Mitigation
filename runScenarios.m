%% RUNSCENARIOS.M
% Runs the epidemic under different mitigation strategies and produces the
% tables and figures for the Data Analysis Report.
%

clear; clc; 

%% 1. SCENARIO SETUP -----------------------------------------------------
base  = defaultParams();
nRuns = 20;                    % repeated runs per scenario (model is random)

scenarios = struct('name', {}, 'p', {});

s = base;
scenarios(end+1) = struct('name', 'Baseline', 'p', s);

s = base;  s.vaxRate = 0.70;
scenarios(end+1) = struct('name', 'Vaccination (70%)', 'p', s);

s = base;  s.distancingFactor = 0.60;
scenarios(end+1) = struct('name', 'Social distancing', 'p', s);

s = base;  s.quarantineProb = 0.30;
scenarios(end+1) = struct('name', 'Quarantine', 'p', s);

s = base;  s.vaxRate = 0.70;  s.distancingFactor = 0.60;
scenarios(end+1) = struct('name', 'Vaccination + distancing', 'p', s);

nScn = numel(scenarios);
T    = base.T;

%% 2. RUN ALL SCENARIOS --------------------------------------------------
infCurves   = zeros(nScn, nRuns, T+1);   % infected count over time
peakInf     = zeros(nScn, nRuns);        % peak number infected
timePeak    = zeros(nScn, nRuns);        % time step of the peak
totalInf    = zeros(nScn, nRuns);        % fraction of population ever infected
baselineSIR = zeros(nRuns, T+1, 3);      % S/I/R for baseline runs

fprintf('Running %d scenarios x %d runs...\n', nScn, nRuns);
for i = 1:nScn
    for r = 1:nRuns
        [counts, everInfected] = runSimulation(scenarios(i).p, r);
        infCurves(i, r, :) = counts(:, 2);
        [peakInf(i, r), idx] = max(counts(:, 2));
        timePeak(i, r) = idx - 1;
        totalInf(i, r) = everInfected / scenarios(i).p.N;
        if i == 1
            baselineSIR(r, :, :) = counts;
        end
    end
    fprintf('  done: %s\n', scenarios(i).name);
end

%% 3. SUMMARY TABLE ------------------------------------------------------
names     = string({scenarios.name})';
peakMean  = mean(peakInf, 2);    peakSD = std(peakInf, 0, 2);
tPeakMean = mean(timePeak, 2);
totMean   = mean(totalInf, 2);   totSD  = std(totalInf, 0, 2);
peakReduction  = 100 * (1 - peakMean ./ peakMean(1));
totalReduction = 100 * (1 - totMean ./ totMean(1));

summary = table(names, peakMean, peakSD, tPeakMean, totMean*100, totSD*100, ...
    peakReduction, totalReduction, 'VariableNames', ...
    {'Scenario', 'PeakInfected', 'PeakSD', 'TimeOfPeak', ...
     'TotalInfectedPct', 'TotalSDPct', 'PeakReductionPct', 'TotalReductionPct'});
disp(summary);

outDir = fullfile(pwd, 'figures');       % full path avoids name clashes
if ~isfolder(outDir), mkdir(outDir); end
writetable(summary, fullfile(outDir, 'scenario_summary.csv'));

%% 4. FIGURES ------------------------------------------------------------
t = 0:T;
cols = lines(nScn);

% Figure 1: infected over time, all scenarios (mean +/- 1 SD band)
fig1 = figure('Name', 'Infected over time'); hold on;
for i = 1:nScn
    m  = squeeze(mean(infCurves(i, :, :), 2))';
    sd = squeeze(std(infCurves(i, :, :), 0, 2))';
    lo = max(m - sd, 0);
    hi = m + sd;
    fill([t fliplr(t)], [lo fliplr(hi)], cols(i, :), ...
        'FaceAlpha', 0.15, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    plot(t, m, 'Color', cols(i, :), 'LineWidth', 2, ...
        'DisplayName', scenarios(i).name);
end
xlabel('Time step'); ylabel('Number of infected agents');
title(sprintf('Infections under different mitigation strategies (mean of %d runs)', nRuns));
legend('Location', 'northeast'); grid on; hold off;
saveas(fig1, fullfile(outDir, 'infected_over_time.png'));

% Figure 2: baseline S/I/R curves
fig2 = figure('Name', 'Baseline SIR'); hold on;
mSIR = squeeze(mean(baselineSIR, 1));          % (T+1) x 3
plot(t, mSIR(:, 1), 'b', 'LineWidth', 2, 'DisplayName', 'Susceptible');
plot(t, mSIR(:, 2), 'r', 'LineWidth', 2, 'DisplayName', 'Infected');
plot(t, mSIR(:, 3), 'g', 'LineWidth', 2, 'DisplayName', 'Recovered');
xlabel('Time step'); ylabel('Number of agents');
title('Baseline epidemic (no mitigation): S / I / R');
legend('Location', 'east'); grid on; hold off;
saveas(fig2, fullfile(outDir, 'baseline_SIR.png'));

% Figure 3: effectiveness metrics with error bars
fig3 = figure('Name', 'Effectiveness');
subplot(1, 2, 1);
bar(peakMean); hold on;
errorbar(1:nScn, peakMean, peakSD, 'k.', 'LineWidth', 1.2);
set(gca, 'XTick', 1:nScn, 'XTickLabel', names, 'XTickLabelRotation', 30);
ylabel('Peak infected agents'); title('Peak infections'); grid on; hold off;

subplot(1, 2, 2);
bar(totMean * 100); hold on;
errorbar(1:nScn, totMean * 100, totSD * 100, 'k.', 'LineWidth', 1.2);
set(gca, 'XTick', 1:nScn, 'XTickLabel', names, 'XTickLabelRotation', 30);
ylabel('% of population ever infected'); title('Total infected'); grid on; hold off;
saveas(fig3, fullfile(outDir, 'effectiveness_comparison.png'));

fprintf('\nSaved figures and scenario_summary.csv in:\n  %s\n', outDir);


%% ---------------------------------------------------------------------
%  LOCAL FUNCTIONS
%  ---------------------------------------------------------------------
function p = defaultParams()
% Default model parameters. Change values here or per scenario above.
p.N                       = 300;   % population size
p.areaSize                = 100;   % environment is areaSize x areaSize
p.T                       = 120;   % number of time steps
p.stepSize                = 3;     % distance moved per step
p.contactDistance         = 5;     % transmission possible within this distance
p.transmissionProbability = 0.20;  % per infected contact per step (0 to 1)
p.initialInfected         = 5;     % agents infected at time 0

% Key Component 3: disease progression
p.infectiousPeriod        = 10;    % average infectious duration (steps)
p.periodJitter            = 2;     % +/- random variation in duration

% Key Component 4: mitigation strategies
p.vaxRate                 = 0;     % fraction of susceptibles vaccinated at t = 0
p.distancingFactor        = 0;     % 0 = none, 0.6 = 60% reduction
p.quarantineProb          = 0;     % per-step chance an infected agent is isolated
end
