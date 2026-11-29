function [contactDistance, stepSize] = applySocialDistancing( ...
    baseContactDistance, baseStepSize, distancingFactor)
% APPLYSOCIALDISTANCING Reduces how close and how often agents interact.
%
%   [contactDistance, stepSize] = applySocialDistancing( ...
%       baseContactDistance, baseStepSize, distancingFactor)
%
%   Inputs
%     baseContactDistance - contact distance with no distancing
%     baseStepSize        - distance agents move per step with no distancing
%     distancingFactor    - 0 = no distancing, 1 = no contact at all
%
%   Outputs
%     contactDistance     - reduced distance within which transmission can occur
%     stepSize            - reduced movement per step (less mixing)
%
%   Example: distancingFactor = 0.6 cuts both the contact distance and
%   the movement step by 60%.
%


if distancingFactor < 0 || distancingFactor > 1
    error('Distancing factor must be between 0 and 1.');
end

contactDistance = baseContactDistance * (1 - distancingFactor);
stepSize        = baseStepSize * (1 - distancingFactor);

end
