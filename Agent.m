
classdef Agent
    % AGENT Represents an individual in the simulated population.

    properties
        HealthStatus
        X
        Y
        IsVaccinated
    end

    methods
        % Constructor for creating a new agent
        function obj = Agent(x, y, status, vaccinated)

            % Default values
            if nargin < 1
                x = 0;
            end

            if nargin < 2
                y = 0;
            end

            if nargin < 3
                status = 'Susceptible';
            end

            if nargin < 4
                vaccinated = false;
            end

            % Assign agent attributes
            obj.X = x;
            obj.Y = y;
            obj.HealthStatus = status;
            obj.IsVaccinated = vaccinated;

        end
    end
end
