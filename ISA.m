function air_properties = ISA(H, var)
%ISA Function to calculate International Standard Atmosphere 
%   Calculate ISA properties depending on height H in meters
%   Valid until 11 km. Standard, 'hot day' and 'cold day' variations are
%   included with a +/- 20 degree variation.

arguments
    H 
    var {mustBeMember(var, ["std", "hot", "cold"])} = 'std'
end

T0 = 15.04;
P0 = 101290;

% Standard atmosphere below 11 km
T = T0 - .00649 * H; % [degC]
Tabs = T + 273.1;    % [K]
P = P0 * ((Tabs)/288.08)^5.256;

% Ideal gas law for density [kg/m3]
rho = P / (287.05 * (Tabs));

% Sutherland's law for dynamic viscosity [Pa * s]
mu = (1.458e-6 * sqrt(Tabs))/(1 + 110.4/Tabs);

% Empirical law by NASA for thermal conductivity [W/(m*K)]
lambda = (2.64638e-3 * Tabs^1.5)/(Tabs + 245.4 * 10^(-12/Tabs));

% Deviation from standard temperature
if var == "std"
    dev = 0;
elseif var == "hot"
    dev = 20;
elseif var == "cold"
    dev = -20;
end

air_properties.T = T + dev;
air_properties.Tabs = Tabs + dev;
air_properties.P = P;
air_properties.rho = rho;
air_properties.mu = mu;
air_properties.nu = mu/rho;
air_properties.lambda = lambda;

air_properties.M = 28.9647e-3;      % Molar mass [kg/mol]       
air_properties.gamma = 1.4;         % Heat ratio
air_properties.alpha = 0.78;        % Heat leak coefficient
air_properties.cp = 1003.0;         % Specific heat [J/kg/K]

end

