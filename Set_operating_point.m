function Set_operating_point(operatingPointFile, speed, coolantProperties, flightConditions, disturbance)
%SET_OPERATING_POINT Create file with operating point of the machine

arguments
    operatingPointFile {mustBeText}
    speed.n {mustBeNumeric}
    coolantProperties.mdot_cool {mustBeNumeric} = 0
    coolantProperties.V_cool {mustBeNumeric} = 0
    coolantProperties.T_cool {mustBeNumeric} 
    coolantProperties.P_cool {mustBeNumeric} 
    coolantProperties.n_passes_cool {mustBeNumeric} 
    flightConditions.H {mustBeNumeric}  = 0 
    flightConditions.ISA_variation {mustBeMember(flightConditions.ISA_variation, ["std", "hot", "cold"])} = 'std'
    disturbance.type {mustBeMember(disturbance.type, ["None", "SingleTurn", "LoadStep"])} = 'None' 
    disturbance.load_step = 0.5;            % Fraction increase of nominal loss [-]
    disturbance.Q_dist_vec = 0;             % Disturbance in single turn [W]
    disturbance.turn_number = 1;            % Turn number in which disturbance occurs [-]
    disturbance.t = 5000;                   % Disturbance start time [s]
    disturbance.dt = 1;                     % Disturbance duration [s]
end

% ----------------------- Set operating speed --------------------------
omega = speed.n / 60 * 2*pi;                      % Operating speed [rad/s]

% ---------------------- Set coolant properties ------------------------
T_cool = coolantProperties.T_cool;          % Coolant temperature [K]
P_cool = coolantProperties.P_cool;          % Coolant pressure [bar]
V_cool = coolantProperties.V_cool;          % Coolant velocity [m/s]
mdot_cool = coolantProperties.mdot_cool;    % Coolant mass flow [kg/s]
n_passes_cool = coolantProperties.n_passes_cool;  % Number of slots the coolant passes

save(operatingPointFile, "omega", "T_cool", "P_cool", "mdot_cool", "V_cool", ...
    "n_passes_cool", "flightConditions", "disturbance")

end