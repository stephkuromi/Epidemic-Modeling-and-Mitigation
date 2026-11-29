function d = drawInfectiousDuration(meanPeriod, jitter, n)
% DRAWINFECTIOUSDURATION Random infectious duration for newly infected agents.
%
%   d = drawInfectiousDuration(meanPeriod, jitter, n)
%
%   Each of the n agents gets a duration of meanPeriod +/- jitter time
%   steps (uniform). Durations are never shorter than 1 step.
%
%   Part of Key Component 3 (Disease Progression).

d = meanPeriod + randi([-jitter, jitter], n, 1);
d = max(d, 1);

end
