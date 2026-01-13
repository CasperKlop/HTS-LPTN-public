function Derive_nodes(paramFile, operatingPointFile, outputFilename, machineType, simOptions)
    %DERIVE_NODES Calculate thermal resistances and other nodes.
    % Function to calculate the thermal resistances and other node properties
    % of the base machine for the LPTN model. Variable names correspond
    % to those used in the Simscape model, and should thus not be changed

    arguments
        paramFile {mustBeFile}
        operatingPointFile {mustBeFile}
        outputFilename string
        machineType.coolant {mustBeMember(machineType.coolant, ["LH2", "GHe"])} = 'LH2'
        machineType.channelShape {mustBeMember(machineType.channelShape, ["I", "T", "Local"])} = 'I'
        machineType.includeThermalBridge {mustBeNumericOrLogical} = false
        simOptions.simTime = 6000
    end
    
    channelShape = machineType.channelShape;
    Tsim = simOptions.simTime; 
    
    %#ok<*NASGU>
    % Warning of unused variables is suppressed as they're saved to MAT file

    % ------- Load machine dimensions and material parameters ----------
    varlist = [who(matfile(paramFile));...
        who(matfile('physical_constants.mat'))];
    load(paramFile)
    load(operatingPointFile)
    load material_properties.mat
    load physical_constants.mat

    % ----------------------Simulation properties ---------------------

    % Select coolant
    if machineType.coolant == "LH2"
        LH2_cooling = double(channelShape ~= "Local");          % LH2 cooling boolean (None if local cooling)
        GHe_cooling = 0;                                        % GHe cooling boolean

        coolant = LH2;
    elseif machineType.coolant == "GHe"
        LH2_cooling = 0;                                        % LH2 cooling boolean
        GHe_cooling = double(channelShape ~= "Local");          % GHe cooling boolean (None if local cooling)
    
        GHe = getHeliumProperties(P_cool, T_cool);              % Derive helium properties
        coolant = GHe;
    else
        error("Coolant unknown")
    end
   
    % -------------- Set ambient and intial temperatures -------------------
    air = ISA(flightConditions.H, flightConditions.ISA_variation); % Air properties based on ISA
    
    T_amb = air.Tabs;                                           % Ambient temperature [K]
    
    T_init_cold = T_cool;                                       % Initial temperature, cryo region [K]
    T_init_warm = T_amb;                                        % Initial temperature, warm region [K]
    
    % ----------------- Calculate thermal resistances -------------------   
    R_tooth_rb = (1/(L*k_c_warm)) * (h_shoe/2 / w_shoe + ...
        h_shoe/2 / ((w_t + w_shoe)/2) + ...
        (h_s/2 - h_shoe)/w_t);                                  % Tooth, radial, bottom
    R_tooth_rt = h_s / (2 * L * w_t * k_c_warm);                % Tooth, radial, top
    R_tooth_r = R_tooth_rt + R_tooth_rb;                        % Tooth, radial, total
    R_tooth_t = w_t/(L * h_s * k_c_warm);                       % Tooth, tangential   
    
    R_yoke_r = log(R_so/R_yi)/(2*pi*L*k_c_warm/N_s);            % Yoke, radial
    R_yoke_t = 2*pi / (N_s * 2 * k_c_warm * L) * ...
        (R_yi + R_so)/(R_so - R_yi);                            % Yoke, tangential
    
    R_PM_r = log(R_ro/(R_ro-l_m))/(2*pi*L*k_NdFeB/N_s);         % Permanent magnets, radial
    R_PM_a = L/(k_NdFeB_a * 2 * pi * R_ro * l_m / N_s);         % Permanent magnets, axial
    
    R_bi_r = log((R_ro-l_m)/R_ri)/(2*pi*L*k_Ti64/N_s);          % Rotor back iron, radial     
    R_bi_a = L/(k_Ti64 * 2 * pi * R_ri * l_bi / N_s);           % Rotor back iron, axial
    
    % Winding resistances
    R_turn_perp = h_turn / (k_REBCO_perp * L * w_turn);         % HTS turn, perpendicular
    R_turn_par = w_turn / (k_REBCO_par * L * h_turn);           % HTS turn, parallel
    R_turn_ax = L / (k_REBCO_par * w_turn * h_turn);            % HTS turn, axial
    R_HTS_hole = w_hole/ (k_solder * L * h_turn);               % Gap between sides of Roebel cable
    
    R_Kapton_v = t_el_ins / (k_Kapton * w_turn * L);            % Kapton insulation resistance
    R_impreg_v = d_turns / (k_Araldite * w_turn * L);           % Impregnation resistance, vertical
    R_impreg_v_b = t_impreg_v_b / (k_Araldite * w_turn * L);    % Impregnation resistance, bottom
    R_interturn = 2* R_Kapton_v + R_impreg_v;                   % Inter-turn resistance
    R_Kapton_h = t_el_ins / (k_Kapton * L * (h_turn + d_turns));% Kapton resistance, horizontal
    R_impreg_h = t_impreg_h/(k_Araldite * L * (h_turn + d_turns));% Impregnation resistance, horizontal 

    if machineType.includeThermalBridge
        if channelShape == "Local"
            R_thermalbridge = (t_impreg_h + w_turn/2)/(k_Cu * t_thermalbridge * L);    % Thermal bridge resistance
            R_impreg_h_i = 1/(1/R_impreg_h + 1/R_thermalbridge) ...
                + R_Kapton_v;          % Resistances in parallel and series
        else
            R_impreg_h_i = t_impreg_h/(k_thermalbridge_eq * L * (h_turn + d_turns)); % Equivalent thermal resistance
        end
    else
        R_impreg_h_i = R_impreg_h;                              % No thermal bridge
    end

    if channelShape == "I" || channelShape == "Local"
        R_slotbottom_h = (w_turn) / (2 * k_Araldite * t_impreg_v_t * L);
        R_slotbottom_v = 3 * R_impreg_v;

    elseif channelShape == "T"
        R_slotbottom_h = 0.3 * R_interturn;                     % Cooling channel extends on bottom of slot
        R_slotbottom_v = w_turn / (2 * k_Araldite * L * w_channel);
    else
        error("Unknown channel shape")
    end

    % End winding resistances
    R_EW_perp = h_turn / (k_REBCO_perp * (l_oh/2) * w_turn);    % HTS turn, perpendicular
    R_EW_par = w_turn / (k_REBCO_par * (l_oh/2) * h_turn);      % HTS turn, parallel
    R_EW_ax = l_oh / (2 * k_REBCO_par * w_turn * h_turn);       % End winding, axial
    R_HTS_hole_EW = w_hole/ (k_solder * (l_oh/2) * h_turn);     % Gap between sides of Roebel cable
    
    R_Kapton_v_EW = t_el_ins / (k_Kapton * w_turn * (l_oh/2));  % Kapton insulation resistance
    R_impreg_v_EW = d_turns / (k_Araldite * w_turn * (l_oh/2)); % Impregnation resistance, vertical
    R_impreg_v_EW_b = t_impreg_v_b / (k_Araldite * w_turn * (l_oh/2)); % Impregnation resistance, bottom
    R_interturn_EW = 2* R_Kapton_v_EW + R_impreg_v_EW;          % Inter-turn resistance
    R_impreg_h_EW = t_impreg_h/(k_Araldite * (l_oh/2) * (h_turn + d_turns)); % Impregnation resistance, horizontal
    R_Kapton_h_EW = t_el_ins / (k_Kapton * (l_oh/2) * (h_turn + d_turns));   % Kapton resistance, horizontal
    
    if machineType.includeThermalBridge
        if channelShape == "Local"
            R_thermalbridge_EW = (t_impreg_h + w_turn/2)/(k_Cu * t_thermalbridge * (l_oh/2));    % Thermal bridge resistance
            R_impreg_h_i_EW = 1/(1/R_impreg_h_EW + 1/R_thermalbridge_EW) + ...
                R_Kapton_v_EW;    % Resistances in parallel and series
        else
            R_impreg_h_i_EW = t_impreg_h/(k_thermalbridge_eq * (l_oh/2) * (h_turn + d_turns)); %  Equivalent thermal resistance
        end
    else
        R_impreg_h_i_EW = R_impreg_h_EW;                        % No thermal bridge
    end

    if channelShape == "I" || channelShape == "Local"
        R_slotbottom_h_EW = (w_turn) / (2 * k_Araldite * t_impreg_v_t * (l_oh)/2);
        R_slotbottom_v_EW = 3 * R_impreg_v_EW;
    elseif channelShape == "T"
        R_slotbottom_h_EW = 0.3 * R_interturn_EW;
        R_slotbottom_v_EW = w_turn / (2 * k_Araldite * (l_oh/2) * w_channel);
    else
        error("Unknown channel shape")
    end


    % Thermal insulation
    A_ins_h = L * (h_turn + d_turns);
    A_ins_middle = w_channel * L * 1.3;                         % Vertical slot insulation area
    A_ins_side = ((w_s-t_th_ins) * L - A_ins_middle)/2;         % Vertical slot insulation area
    t_slot_ins = t_th_ins;                                      % Slot insulation thickness
    K_th_ins_vec = K_PUR_vec;                                   % Slot insulation conductivity vector
    t_slot_T_vec = T_PUR_vec;                                   % Slot insulation temperature vector
    
    t_cryostat = t_th_ins;                                      % Cryostat thickness [m]
    P_cryostat = P_res;                                         % Residual pressure [Pa]
    n_MLI_cryostat = n_MLI;                                     % Number of MLI layers
    r_cryostatsupport = r_support;                              % Support structure coverage 
    
    A_ins_h_EW = l_oh/2 * (h_turn + d_turns);                   % Horizontal EW insulation area 
    A_ins_v_EW = w_s * (l_oh/2) / 3;                            % Vertical EW insulation area
    A_ins_middle_EW = w_channel * (l_oh/2) * 1.3;               % Vertical EW insulation area
    A_ins_side_EW = ((w_s-t_th_ins) * l_oh/2 - A_ins_middle_EW)/2;% Vertical EW insulation area
    t_slot_ins_EW = t_th_ins;

    R_slot_opening = 10;                                        % Slot bottom resistance UNKNOWN
    
    R_frame = 0.0005 / (air.lambda * 2 * pi * R_so * L / N_s);  % Resistance towards frame, 0.05 mm interface gap
    R_conv = 0.167 / (2 * pi * R_so * L / N_s);                 % Natural convective resistance
    R_outer = R_frame + R_conv;                                 % Resistance toward ambient
    h_outer_eq = 1/((2 * pi * R_so * L / N_s) * R_outer);
    
    % -------------------- Calculate thermal masses -----------------------
    M_yoke = pi*(R_so^2-R_yi^2) * L * rho_c / N_s;              % Yoke mass
    cp_yoke = cp_c_warm;                                        % Yoke specific heat
    
    M_tooth = (((R_yi + R_si)*pi/N_s - w_s)*h_s + ...
        (w_s - w_so)/2 * h_shoe) * L * rho_c;                   % Tooth mass (tooth + shoe)
    cp_tooth = cp_c_warm;                                       % Tooth specific heat
    
    M_PM = pi*(R_ro^2-(R_ro-l_m)^2) * L * rho_NdFeB / N_s;      % PM mass
    cp_PM = cp_NdFeB;                                           % PM specific heat
    
    M_bi = pi*((R_ro-l_m)^2 - R_ri^2) * L * rho_Ti64 / N_s;     % Rotor back iron mass
    cp_bi = cp_Ti64;                                            % Rotor back iron specific heat
    
    M_turn = rho_REBCO * w_turn * h_turn * L;                   % HTS turn mass
    cp_turn = cp_REBCO;                                         % HTS turn specific heat
    
    M_EW = rho_REBCO * w_turn * h_turn * l_oh;                  % HTS end winding mass, one turn
    cp_EW = cp_REBCO;                                           % HTS end winding specific heat
    
    % Insulation mass is neglected. Could be included with the following:
    %M_ins_h = rho_PUR * (h_us - t_th_ins) * t_th_ins * L;      % Horizontal thermal insulation mass
    %M_ins_v = rho_PUR * (w_s - t_th_ins) * t_th_ins * L;       % Vertical thermal insulation mass
    %cp_ins = cp_PUR;                                           % Thermal insulation specific heat
    %
    %M_ins_h_EW = rho_PUR * (h_us - t_th_ins) * t_th_ins * l_oh;      % Horizontal EW thermal insulation mass
    %M_ins_v_EW = rho_PUR * (w_s - t_th_ins) * t_th_ins * l_oh;       % Vertical EW thermal insulation mass
    
    M_slotfill = rho_Araldite * f_impreg * h_s*w_s*L;           % Additional slot filling mass
    cp_slotfill = cp_Araldite;                                  % Impregnation specific heat
    
    % --------------------- Calculate heat sources ----------------------
    Q_tooth = P_tooth / N_s;                                    % Tooth loss per section
    Q_yoke = P_yoke / N_s;                                      % Yoke loss per section
    Q_PM = P_PM / N_s;                                          % PM loss per section
    Q_bi = P_bi/N_s;                                            % Rotor back iron loss per section  
    Q_HTS = P_HTS_T./N_s;                                       % Temperature-dependent coil losses per turn
    T_HTS = T_HTS_vec;                                          % Temperature vector for coil losses
    Q_EW = P_EW_T./(2*N_s);                                     % End winding losses per quarter turn
    
    Q_w = WindageLoss(air, R_ro, g, omega, L) / N_s;            % Windage losses per section
    
    % Define disturbance
    if ~exist('disturbance.type', 'var') || disturbance.type == "None"
        Q_disturbance = zeros(N_turns, length(T_HTS));
        t_disturbance = 0;                                      % Disturbance start time dummy [s]
        dt_disturbance = 0;                                     % Disturbance duration dummy [s]
    elseif disturbance.type == "SingleTurn"
        Q_disturbance = zeros(N_turns, length(T_HTS));
        Q_disturbance(disturbance.turn_number, :) = disturbance.Q_dist_vec;
        t_disturbance = disturbance.t;                          % Disturbance start time [s]
        dt_disturbance = disturbance.dt;                        % Disturbance duration [s]
    elseif disturbance.type == "LoadStep"
        Q_disturbance = disturbance.load_step * Q_HTS;
        t_disturbance = disturbance.t;                          % Disturbance start time [s]
        dt_disturbance = disturbance.dt;                        % Disturbance duration [s]
    else
        error("Unknown disturbance type")
    end

    % ------------------- Calculate cooling properties ------------------
    
    L_channel = L + l_oh;                                       % Cooling channel length [m]
    L_channel_slot = L;                                         % Cooling channel length in slot [m]         
    
    % Calculate cooling channel geometry
    if channelShape == "I"
        n_channels = N_s/n_passes_cool;                         % Number of cooling channels [-]

        A_channel = h_channel_in * w_channel_in;                % Cooling channel area [m2]
        p_channel = 2*h_channel_in + 2*w_channel_in;            % Cooling channel perimeter [m]            
    elseif channelShape == "T"
        n_channels = N_s/n_passes_cool;                         % Number of cooling channels [-]

        A_channel = (h_channel_in + w_so-2*t_channel - w_channel_in) * ...
            w_channel_in;                                       % Cooling channel area, inverted T [m2]
        p_channel = 2*h_channel_in + 2*(w_so-2*t_channel);      % Cooling channel perimeter [m]     
    elseif channelShape == "Local"
        n_channels = N_turns * N_s/n_passes_cool;               % Number of cooling channels [-]
        
        d_channel_in = 0.8e-3;                                  % TO DO: NEED TO PROVIDE IN INPUT
        A_channel = 0.25 * d_channel_in^2 * pi;                 % Cooling channel area, capillary [m2]
        p_channel = d_channel_in * pi;                          % Cooling channel perimeter [m]
    else
        error("Unknown channel shape")
    end

    % Calculate coolant velocity or mass flow
    if V_cool ~= 0 && mdot_cool == 0
        %mdot_cool = V_cool * N_s * coolant.rho * A_channel / n_passes_cool; 
        mdot_cool = V_cool * n_channels * coolant.rho * A_channel; % Coolant mass flow. Unused, calculated for consistency

    elseif V_cool == 0 && mdot_cool ~= 0
        %V_cool = mdot_cool * n_passes_cool / (N_s * coolant.rho * A_channel);   
        V_cool = mdot_cool / (n_channels * coolant.rho * A_channel); % Coolant velocity [m/s]

    else
        error("Please provide either V_cool or mdot_cool in " + operatingPointFile)
    end

    d_channel = 4*A_channel/p_channel;                          % Cooling channel hydraulic diameter [m]
    L_channel_EW = l_oh/2;                                      % End winding cooling channel length [m]
    
    % Set channel material to PC for large channel, and stainless steel for
    % capillary channels
    if channelShape == "Local"
        k_CC = k_SS;
    else
        k_CC = k_ePC;
    end

    R_channel = t_channel / (k_CC * p_channel * ...
        L_channel_slot);                                        % Cooling channel resistance
    R_channel_EW = t_channel / (k_CC * p_channel * ...
        L_channel_EW);                                          % End winding cooling channel resistance 
    
    f_corr_cooling = 1;                                         % Correction factor for LH2 heat transfer
   
    % ------------------- Calculate convection rates --------------------
    h_airgap = AirgapConvection(air, R_m, g, omega);            % Forced convection
    V_g_axial = V_air_axial;                                    % Axial velocity of air [m/s]
    A_airgap_tooth = w_shoe*L;                                  % Air gap area of teeth
    A_airgap_so = w_so * L;                                     % Air gap area of slot opening 
    R_airgap = R_m;                                             % Radius for air gap convection
    d_airgap = g;                                               % Length for air gap convection
    
    R_airT = N_s/(2 * N_airinlets * ...
        V_g_axial * R_m*2*pi * g * air.rho * air.cp);           % Resistance to calculate average temperature in air gap
    
    h_r_inner = InnerRotatingConvection(air, R_ri, omega);      % Convection on the inside of the rotor
    A_r_inner = (1-f_rotorspokes) * 2*pi*R_ri * L / N_s;        % Inner area of rotor
    
    h_axial = AxialConvection(air, R_ro, omega);                % Axial convection of rotor
    A_r_axial = 2 * 2*pi*R_ro * l_m / N_s;                      % Axial area of Halbach array
    A_bi_axial = 2 * 2*pi*R_ri * l_bi / N_s;                    % Axial area of Halbach array
    
    h_EW_outer = 100;                                           % End winding convection
    A_EW_outer = l_oh/2 * w_s;                                  % End winding area
    
    % ------------------- Calculate radiation rates ---------------------
    A_g = 2 * pi * R_m * L;                                     % Air gap area
    eps_g = sigma_SB / (1/eps_steel + 1/eps_NdFeB - 1);         % Radiation coefficient airgap
    
    % ------------------- Save node value to MAT file -------------------
    clear(varlist{:}) 
    clear coolant channelShape
    clear varlist
    
    save(outputFilename)
    
end