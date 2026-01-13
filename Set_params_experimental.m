% Machine dimensions for the experimental validation with slot mock-up

clear variables
delete('Validation data/params_experimental.mat')

% Overall geometry
L = 0.048;                                      % Active length [m]
g = 0.005;                                      % Air gap height [m]
h_yoke = 0.012;                                  % Yoke height [m]
l_bi = 0.005;                                    % Back iron height [m]
N_s = 2;                                       % Number of slots

% Slot layout
h_s = 0.024;                                    % Total slot height [m]
w_s = 0.036;                                     % Slot width [m]
h_us = 0.024;                                   % Useful slot height [m]
w_so = 0.036;                                   % Slot opening width [m]
f_impreg = 0.4;                                 % Fill factor impregnation [-]
h_slotbottom = 0.001;                           % Distance between bottom turn and insulation [m]
t_impreg_v_t = h_slotbottom;

% Thermal insulation properties
t_th_ins = 0.012;                              % Thermal insulation thickness [m]

% HTS coil dimensions
N_strands_h = 1;                                % Number of strands next to each other [-]
N_strands_v = 2;                                % Number of strand stack on top of each other [-]
N_turns = 30;                                   % Number of turns [-]
w_strand = 4e-3;                                % Strand width [m]
h_strand = 80e-6;                               % Strand height [m]
w_hole = 0.0e-3;                                % Width of gap between strands [m]
d_turns = 0.1e-3;                               % Distance between turns [m]
t_impreg_v_b = 1.5 * d_turns;                   % Impregnation thickness bottom [m]
t_el_ins = 60e-6 / 1.2;                         % Electrical insulation thickness in between turns, compensated for higher k [m] 
t_impreg = 0.45e-3;                             % Average horizontal thickness of impregnation for circular channel of 4 mm [m]
t_impreg_h = t_impreg;

% Winding layout
coilspan = 3;                                   % Number of slots each coil spans [-]

% Cooling channel properties
h_channel = 0.004;                              % Cooling channel height [m]
w_channel = 0.004;                              % Cooling channel width [m]
t_channel = 0.0005;                             % Cooling channel thickness [m]
h_channel_in = h_channel - 2*t_channel;         % Inner cooling channel height [m]
w_channel_in = w_channel - 2*t_channel;         % Inner cooling channel width [m]

% Derived values
h_shoe = h_s - h_us;                            % Shoe height [m]  
w_t = 0.024;                                    % Tooth width [m]
w_yoke = w_s + w_t;                             % Yoke width [m]
h_turn = N_strands_v * h_strand;                % Turn height [m] (rectangular turns assumed, not entirely correct in the case of Roebel cables)
w_turn = N_strands_h * w_strand + w_hole;       % Turn width [m]

tau_c = 0.026;   % Coil pitch [m]
l_oh = 1.2 * tau_c + 0.05;                      % Overhang length [m] (Based on Lindstrom)

A_slot = h_s * w_s - (w_s - w_so) * h_shoe/2;   % Slot area [m^2]
f_slotfill = N_turns * h_turn*w_turn / A_slot;  % Slot HTS fill factor [-]


% Losses (full machine)
P_yoke = 0;                                   % Yoke steel losses [W]
P_tooth = 0.1;                                  % Tooth steel losses [W]
P_bi = 0;                                       % Rotor back iron losses [W]

P_HTS = 1.0 / 30 * ones(30, 1);                 % Coil losses per turn  [W]
P_HTS_T = P_HTS .* [1 1 1 1 1 1 1];              % Temperature independent coil losses [W]

T_HTS_vec = [77 79 81 83 85 87 89];       % Temperature vector for coil losses [K]
assert(length(P_HTS) == N_turns, 'Losses not specified for each turn')

P_lead_tot = 0;                                 % Total heat leak through current leads [W] 
P_EW_tot = 0.4;                                 % Total end winding losses [W]
P_EW = (P_lead_tot + P_EW_tot)/N_turns * ...
    ones(N_turns, 1);                           % End winding losses per turn @ 40 K [W]
P_EW_T = P_EW .* ...
    [1 1 1 1 1 1 1];% Temperature dependent EW losses [W] 

save('Validation data/params_experimental.mat')
clear variables