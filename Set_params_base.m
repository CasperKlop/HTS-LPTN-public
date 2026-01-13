% Machine dimensions for the base case, based on Runar Mellerud's 2022 paper

clear variables
delete('params_base.mat')

% Nominal values
P = 2.5e6;                                      % Nominal power [W]
n = 5000;                                       % Nominal speed [RPM]
omega_n = n / 60 * 2*pi;                        % Nominal speed [rad/s]

% Overall geometry
L = 0.24;                                       % Active length [m]
R_so = 0.173;                                   % Outer stator radius [m]
R_si = 0.132;                                   % Inner stator radius [m]
g = 0.004;                                      % Air gap height [m]
R_ro = R_si - g;                                % Outer rotor radius [m]
R_m = R_si - g/2;                               % Air gap radius [m]
l_m = 0.02;                                     % Magnet height [m]
l_bi = 0.02;                                    % Back iron height [m]
N_s = 24;                                       % Number of slots
N_p = 8;                                        % Number of poles
f_rotorspokes = 0.2;                            % Inner rotor area covered by spokes [-]

% Slot layout
h_s = 0.022;                                    % Total slot height [m]
w_s = 0.02;                                     % Slot width [m]
h_us = 0.017;                                   % Useful slot height [m]
w_so = 0.008;                                   % Slot opening width [m]
f_impreg = 0.4;                                 % Fill factor impregnation [-]
h_slotbottom = 0.002;                           % Distance between bottom turn and insulation [m]
t_impreg_v_t = h_slotbottom;
t_thermalbridge = 5e-5;                         % Thermal bridge thickness [m]

% Thermal insulation properties
t_th_ins = 0.0035;                              % Thermal insulation thickness [m]
r_support = 0.05;                               % Vacuum support structure coverage [-]
n_MLI = 0;                                      % Number of MLI layers in cryostat [-]
P_res = 1e-1;                                   % Residual vacuum pressure [Pa]

% HTS coil dimensions
N_strands_h = 2;                                % Number of strands next to each other [-]
N_strands_v = 9;                                % Number of strand stack on top of each other [-]
N_turns = 14;                                   % Number of turns [-]
w_strand = 1.9e-3;                              % Strand width [m]
h_strand = 80e-6;                               % Strand height [m]
w_hole = 0.2e-3;                                % Width of gap between strands [m]
d_turns = 0.5e-3;                               % Distance between turns [m]
t_impreg_v_b = 1.5 * d_turns;                   % Impregnation thickness bottom [m]
t_el_ins = 25e-6;                               % Electrical insulation thickness in between turns [m] 
t_impreg = 0.5e-3;                              % Horizontal thickness of impregnation [m]
t_impreg_h = t_impreg;

% Winding layout
coilspan = 3;                                   % Number of slots each coil spans [-]

% Air gap cooling design                       
N_airinlets = 2;                                % Number of axial air inlets
V_air_axial = 10;                               % Air gap axial flow velocity [m/s]

% Cooling channel properties
h_channel = 0.012;                              % Cooling channel height [m]
w_channel = 0.003;                              % Cooling channel width [m]
t_channel = 0.0005;                             % Cooling channel thickness [m]
h_channel_in = h_channel - 2*t_channel;         % Inner cooling channel height [m]
w_channel_in = w_channel - 2*t_channel;         % Inner cooling channel width [m]

% Derived values
R_yi = R_si + h_s;                              % Yoke inner radius [m]
R_ri = R_ro - l_m - l_bi;                       % Rotor inner radius [m]
h_shoe = h_s - h_us;                            % Shoe height [m]  
w_shoe = R_si*2*pi / N_s - w_so;                % Shoe width [m]
w_t = R_yi * 2 * pi / N_s - w_s;                % Tooth width [m]
h_turn = N_strands_v * h_strand;                % Turn height [m] (rectangular turns assumed, not entirely correct in the case of Roebel cables)
w_turn = N_strands_h * w_strand + w_hole;       % Turn width [m]

tau_c = (R_si + h_s/2)*2*pi / N_s * coilspan;   % Coil pitch [m]
l_oh = 1.2 * tau_c + 0.05;                      % Overhang length [m] (Based on Lindstrom)

A_slot = h_s * w_s - (w_s - w_so) * h_shoe/2;   % Slot area [m^2]
f_slotfill = N_turns * h_turn*w_turn / A_slot;  % Slot HTS fill factor [-]


% Losses (full machine)
P_yoke = 808;                                   % Yoke steel losses [W]
P_tooth = 521;                                  % Tooth steel losses [W]
P_PM = 2000;                                    % Magnet losses [W]                                                                 
P_bi = 0;                                       % Rotor back iron losses [W]

P_HTS = 788 * ...
    [0.153 0.068 0.053 0.047 0.043 0.038 0.027 ...
   0.156 0.098 0.085 0.074 0.063 0.052 0.041]'; % Coil losses per turn @ 40 K [W]
P_HTS_T = P_HTS .* ...
    [0.5 0.56 0.66 0.8 1 1.27 1.64 2.13 2.8] .* ... % Temperature dependent coil losses [W]
    [1.9 1.7 1.5 1.36 1.2 1.14 1.1 1.08 1.05];  % Influence of non-HTS losses
%P_HTS_T = P_HTS .* [1 1 1 1 1 1];              % Temperature independent coil losses [W]

T_HTS_vec = [20 25 30 35 40 45 50 55 60];       % Temperature vector for coil losses [K]
T_vec = T_HTS_vec;
assert(length(P_HTS) == N_turns, 'Losses not specified for each turn')

%Obtain losses from Excel sheet. Note they need to be scaled with the
%number of slots and the machine lengfth
%path_to_interpPoints = "Loss data\2024_10_14_totalLoss_interpPoints_darkHorse_baseline.xlsx";
%T_HTS_vec = 20:5:80;
%P_HTS_T = readmatrix(path_to_interpPoints) * L * N_s / 2;

P_lead_tot = 0;                                 % Total heat leak through current leads [W] 
P_EW_tot = 400;                                 % Total end winding losses [W]
P_EW = (P_lead_tot + P_EW_tot)/N_turns * ...
    ones(N_turns, 1);                           % End winding losses per turn @ 40 K [W]
P_EW_T = P_EW .* ...
    [0.85 0.9 0.95 0.975 1 1.025 1.05 1.075 1.1];% Temperature dependent EW losses [W] GUESSED
%P_EW_T = P_EW .* ...
%    [0.85 0.9 0.95 0.975 1 1.025 1.05 1.075 1.1 1.15 1.2 1.25 1.3];% Temperature dependent EW losses [W] GUESSED


save params_base.mat
clear variables