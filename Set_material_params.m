% Script to set material properties for all cases

clear variables
delete('material_properties.mat')

% Stator steel core (Vacoflux 50) @ 40 K and 300 K
k_c_cold = 10;                              % Thermal conductivity [W/m*K] (Assumed from RT)
k_c_cold_a = 1;                             % Axial thermal conductivity [W/m*K] (Assumed from RT, 10% of in-plane)
k_c_warm = 30;                              % Thermal conductivity [W/m*K]
k_c_warm_a = 3;                             % Thermal conductivity [W/m*K] (10% of in-plane)
rho_c = 8120;                               % Density [kg/m3]
cp_c_warm = 450;                            % Specific heat capacity [J/kg*K]
cp_c_cold = 45;                             % Specific heat capacity [J/kg*K] (Assumed from RT)
eps_steel = 0.5;                            % Emissivity of steel (CHECK)

% Permanent magnets 
k_NdFeB = 6.16;                             % Thermal conductivity [W/m*K]
k_NdFeB_a = 0.616;                          % Axial thermal conductivity [W/m*K]
rho_NdFeB = 7600;                           % Density [kg/m3]
cp_NdFeB = 461;                             % Specific heat capacity [J/kg*K]
eps_NdFeB = 0.5;                            % Emissivity of PMs (CHECK)

% Titanium alloy Ti-6Al-4V @ RT (back iron)
k_Ti64 = 7;                                 % Thermal conductivity [W/m*K]
rho_Ti64 = 4420;                            % Density [kg/m3]
cp_Ti64 = 526;                              % Specific heat capacity [J/kg*K]

% REBCO coils, properties @ 40 K
cp_REBCO = 50;                              % Specific heat capacity [J/kg*K] 
rho_REBCO = 8000;                           % Density [kg/m3] 
k_REBCO_perp = 15;                          % Thermal conductivity, perpendicular [W/m*K] 
k_REBCO_par = 650;                          % Thermal conductivity, parallel [W/m*K]

% Solder
k_solder = 20;                              % Thermal conductivity [W/m*K]

% Kapton
k_Kapton = 0.1;                             % Thermal conductivity [W/m*K]

% Stycast blue @ 40 K
k_stycast = 0.7;                            % Thermal conductivity [W/m*K] 
rho_stycast = 2500;                         % Density [kg/m3]
cp_stycast = 100;                           % Specific heat capacity [J/kg*K]

% Araldite with graphite fillers @ 40 K
k_Araldite = 0.7;                           % Thermal conductivity [W/m*K]
rho_Araldite = 2000;                        % Density [kg/m3]
cp_Araldite = 200;                          % Specific heat capacity [J/kg*K]

% Pure epoxy @ 77 K for experimental results
k_epoxy = 0.2;                              % Thermal conductivity [W/m*K]
rho_epoxy = 1500;                           % Density [kg/m3]
cp_epoxy = 400;                             % Specific heat capacity [J/kg*K]

% Polyurethane foam (thermal insulation)
k_PUR = 0.01;                               % Thermal conductivity estimate [W/m*K]
T_PUR_vec = [4, 20, 50, 100, 150, 200, 250, 300, 320];                       % Temperature vector [K]
k_PUR_vec = [0.001, 0.004, 0.008, 0.013, 0.019 0.024, 0.025, 0.024, 0.024];    % Thermal conductivity vector [W/m*K]
K_PUR_vec = cumtrapz(T_PUR_vec, k_PUR_vec); % Thermal conductivity integral [W/m]
clear k_PUR_vec                             % Preventing k to be used in the models
rho_PUR = 32;                               % Density [kg/m3]
cp_PUR = 1000;                              % Specific heat capacity [J/kg*K]

% Polystyrene (XPS) foam (thermal insulation experimental setup)
T_XPS_vec = [50 75 100 150 200 250 300 325];    % Temperature vector [K]
k_XPS_vec = [0.007 0.009 0.012 0.017 0.023 0.03 0.036 0.039]; % Thermal conductivity vector [W/m*K]
K_XPS_vec = cumtrapz(T_XPS_vec, k_XPS_vec); % Thermal conductivity integral [W/m]
clear k_XPS_vec
rho_XPS = 30;                               % Density [kg/m3]
cp_XPS = 800;                               % Specific heat capacity [J/kg*K]

% Cryostat FRP 
T_FRP_vec = [10, 20, 50, 100, 150, 200, 250, 320];    % Temperature vector [K]
k_FRP_vec = [0.03, 0.07, 0.14, 0.17, 0.23, 0.25, 0.26 0.3]; % Thermal conductivity vector [W/m*K]
K_FRP_vec = cumtrapz(T_FRP_vec, k_FRP_vec); % Thermal conductivity integral [W/m]
clear k_FRP_vec                             % Preventing k to be used in the models

% Thermally enhanced polycarbonate 
k_ePC = 0.8;                                % Thermal conductivity [W/m*K]

% Polyamide 12 @ 77 K
k_PA12 = 0.3;                               % Thermal conductivity [W/m*K]

% Stainless steel
k_SS = 2;                                   % Thermal conductivity [W/m*K]

% Insulation
alpha_MLI = 1.401e-4;                       % Conductive parameter MLI
beta_MLI = 3.741e-9;                        % Radiative parameter MLI

% Copper, properties @ 30 K
k_Cu = 1500;                                % Thermal conductivity [W/m*K]
k_thermalbridge_eq = 4;                     % Equivalent thermal conductivity [W/m*K]

% Liquid hydrogen properties @ 2 bar, 22.9 K (Tsat)
LH2.k = 0.103;                              % Thermal conductivity [W/m*K]
LH2.rho_v = 2.48;                           % Vapour density [kg/m3]
LH2.rho_l = 67.7;                           % Liquid density [kg/m3]
LH2.rho = LH2.rho_l;                        % Inlet density [kg/m3]
LH2.mu = 1.1E-5;                            % Dynamic viscosity [Pa*s]
LH2.sigma = 1.5E-3;                         % Surface tension [N/m]
LH2.cp = 11400;                             % Specific heat [J/kg/K]
LH2.hfg = 432000;                           % Latent heat of vaporization [J/kg]
LH2.Tc = 22.9;                              % Critical temperature [K]

% Liquid nitrogen properties @ 1.1 bar, 78 K (Tsat)
LN2.k = 0.144;                              % Thermal conductivity [W/m*K]
LN2.rho_v = 4.98;                           % Vapour density [kg/m3]
LN2.rho_l = 803;                            % Liquid density [kg/m3]
LN2.rho = LN2.rho_l;                        % Inlet density [kg/m3]
LN2.mu = 1.56E-4;                           % Dynamic viscosity [Pa*s]
LN2.sigma = 8.7E-3;                         % Surface tension [N/m]
LN2.cp = 2045;                              % Specific heat [J/kg/K]
LN2.hfg = 197000;                           % Latent heat of vaporization [J/kg]
LN2.Tc = 78;                                % Critical temperature [K]

save material_properties.mat
clear variables