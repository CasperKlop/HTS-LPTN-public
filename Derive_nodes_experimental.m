function Derive_nodes_experimental(paramFile, operatingPointFile, outputFilename, machineType, simOptions)
    %DERIVE_NODES Calculate thermal resistances and other nodes.
    % Function to calculate the thermal resistances and other node properties
    % of the experimental prototype for the LPTN model. Variable names correspond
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
    LH2_cooling = 1; % "LH2 cooling" in this case means "Flow boiling"
    GHe_cooling = 0;
    coolant = LN2;
   
    % -------------- Set ambient and intial temperatures -------------------
    air = ISA(flightConditions.H, flightConditions.ISA_variation); % Air properties based on ISA
    
    T_amb = 298;                                                % Ambient temperature [K]
    
    T_init_cold = T_cool;                                       % Initial temperature, cryo region [K]
    T_init_warm = T_amb;                                        % Initial temperature, warm region [K]
    
    % ----------------- Calculate thermal resistances -------------------   
    R_tooth_rb = h_s / (2 * L * w_t * k_c_warm);                % Tooth, radial, bottom
    R_tooth_rt = h_s / (2 * L * w_t * k_c_warm);                % Tooth, radial, top
    R_tooth_r = R_tooth_rt + R_tooth_rb;                        % Tooth, radial, total
    R_tooth_t = w_t/(L * h_s * k_c_warm);                       % Tooth, tangential   
    
    R_yoke_r = h_yoke/(L * w_yoke * k_c_warm);                  % Yoke, radial
    R_yoke_t = w_yoke/(L * h_yoke * k_c_warm);                  % Yoke, tangential

    R_bi_r = l_bi/(L * w_yoke * k_c_warm);
    R_bi_a = L/(2 * l_bi * w_yoke * k_c_warm/5);                % Axial conductivity lower

    % Winding resistances
    R_turn_perp = h_turn / (k_REBCO_perp * L * w_turn);         % HTS turn, perpendicular
    R_turn_par = w_turn / (k_REBCO_par * L * h_turn);           % HTS turn, parallel
    R_turn_ax = L / (k_REBCO_par * w_turn * h_turn);            % HTS turn, axial
    R_HTS_hole = w_hole/ (k_solder * L * h_turn);               % Gap between sides of Roebel cable
    
    R_Kapton_v = t_el_ins / (k_Kapton * w_turn * L);            % Kapton insulation resistance
    R_impreg_v = d_turns / (k_epoxy * w_turn * L);              % Impregnation resistance, vertical
    R_impreg_v_b = t_impreg_v_b / (k_epoxy * w_turn * L);       % Impregnation resistance, bottom
    R_interturn = R_Kapton_v + R_impreg_v;                      % Inter-turn resistance
    R_Kapton_h = 0;                                             % Kapton resistance, horizontal
    R_impreg_h = t_impreg_h/(k_epoxy * L * (h_turn + d_turns)); % Impregnation resistance, horizontal 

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

    R_slotbottom_h = Inf;
    R_slotbottom_v = 3 * R_impreg_v;

    % End winding resistances
    R_EW_perp = h_turn / (k_REBCO_perp * (l_oh/2) * w_turn);    % End winding, perpendicular
    R_EW_par = w_turn / (k_REBCO_par * (l_oh/2) * h_turn);      % End winding, parallel
    R_EW_ax = l_oh / (2 * k_REBCO_par * w_turn * h_turn);       % End winding, axial
    R_HTS_hole_EW = w_hole/ (k_solder * (l_oh/2) * h_turn);     % Gap between sides of Roebel cable
    
    R_Kapton_v_EW = t_el_ins / (k_Kapton * w_turn * (l_oh/2));  % Kapton insulation resistance
    R_impreg_v_EW = d_turns / (k_epoxy * w_turn * (l_oh/2));    % Impregnation resistance, vertical
    R_impreg_v_EW_b = t_impreg_v_b / (k_epoxy * w_turn * (l_oh/2)); % Impregnation resistance, bottom
    R_interturn_EW = R_Kapton_v_EW + R_impreg_v_EW;             % Inter-turn resistance
    R_impreg_h_EW = t_impreg_h/(k_epoxy * (l_oh/2) * (h_turn + d_turns)); % Impregnation resistance, horizontal
    R_Kapton_h_EW = 0;                                          % Kapton resistance, horizontal
    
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

    R_slotbottom_h_EW = Inf;
    R_slotbottom_v_EW = 3 * R_impreg_v_EW;


    % Thermal insulation
    A_ins_h = L * (h_turn + d_turns);
    A_ins_middle = w_channel * L * 1.3;                         % Vertical slot insulation area
    A_ins_side = ((w_s-t_th_ins) * L - A_ins_middle)/2;         % Vertical slot insulation area
    t_slot_ins = t_th_ins;                                      % Slot insulation thickness
    K_th_ins_vec = K_PUR_vec;                                   % Slot insulation conductivity vector
    t_slot_T_vec = T_PUR_vec;                                   % Slot insulation temperature vector
    
    A_ins_h_EW = l_oh/2 * (h_turn + d_turns);                   % Horizontal EW insulation area 
    A_ins_v_EW = w_s * (l_oh/2) / 3;                            % Vertical EW insulation area
    A_ins_middle_EW = w_channel * (l_oh/2) * 1.3;               % Vertical EW insulation area
    A_ins_side_EW = ((w_s-t_th_ins) * l_oh/2 - A_ins_middle_EW)/2;% Vertical EW insulation area
    t_slot_ins_EW = t_th_ins * 2;                               % Thicker insulation at EW

    R_slot_opening = 0;                                        % Slot bottom resistance UNKNOWN
    
    % -------------------- Calculate thermal masses -----------------------
    M_yoke = h_yoke * w_yoke * L * rho_c;                       % Yoke mass
    cp_yoke = cp_c_warm;                                        % Yoke specific heat
    
    M_tooth = w_t * h_s * L * rho_c;                            % Tooth mass (tooth + shoe)
    cp_tooth = cp_c_warm;                                       % Tooth specific heat
    
    M_bi = l_bi * w_yoke * L * rho_c;                           % Rotor back iron mass
    cp_bi = cp_c_warm;                                            % Rotor back iron specific heat
    
    M_turn = rho_REBCO * w_turn * h_turn * L;                   % HTS turn mass
    cp_turn = cp_REBCO;                                         % HTS turn specific heat
    
    M_EW = rho_REBCO * w_turn * h_turn * l_oh;                  % HTS end winding mass, one turn
    cp_EW = cp_REBCO;                                           % HTS end winding specific heat

    M_slotfill = rho_epoxy * f_impreg * h_s*w_s*L;           % Additional slot filling mass
    cp_slotfill = cp_epoxy;                                  % Impregnation specific heat
    
    % --------------------- Calculate heat sources ----------------------
    Q_tooth = P_tooth / N_s;                                    % Tooth loss per section
    Q_yoke = P_yoke / N_s;                                      % Yoke loss per section
    Q_bi = P_bi/N_s;                                            % Rotor back iron loss per section  
    Q_HTS = P_HTS_T./N_s;                                       % Temperature-dependent coil losses per turn
    T_HTS = T_HTS_vec;                                          % Temperature vector for coil losses
    Q_EW = P_EW_T./(2*N_s);                                     % End winding losses per quarter turn
    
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
        n_channels = N_turns * N_s/n_passes_cool;                % Number of cooling channels [-]
        
        d_channel_in = 0.8e-3;                                  % NEED TO PROVIDE IN INPUT
        A_channel = 0.25 * d_channel_in^2 * pi;                 % Cooling channel area, capillary [m2]
        p_channel = d_channel_in * pi;                          % Cooling channel perimeter [m]
    else
        error("Unknown channel shape")
    end

    % Calculate coolant velocity or mass flow
    if V_cool ~= 0 && mdot_cool == 0
        mdot_cool = V_cool * n_channels * coolant.rho * A_channel; % Coolant mass flow. Unused, calculated for consistency

    elseif V_cool == 0 && mdot_cool ~= 0
        V_cool = mdot_cool / (n_channels * coolant.rho * A_channel); % Coolant velocity [m/s]

    else
        error("Please provide either V_cool or mdot_cool in " + operatingPointFile)
    end

    d_channel = 4*A_channel/p_channel;                          % Cooling channel hydraulic diameter [m]
    L_channel_EW = l_oh/2;                                      % End winding cooling channel length [m]
    
    % Set channel material to Polyamide 12 for experimental prototype
    % (manually overwritten here, ugly solution)

    k_CC = k_PA12;

    R_channel = t_channel / (k_CC * p_channel * ...
        L_channel_slot);                                        % Cooling channel resistance
    R_channel_EW = t_channel / (k_CC * p_channel * ...
        L_channel_EW);                                          % End winding cooling channel resistance 
    
    f_corr_cooling = 1;                                         % Correction factor for LH2 heat transfer
   
    % ------------------- Calculate convection rates --------------------
    h_natural = 5;                                              % Natural convection

    A_airgap_tooth = w_t*L;                                     % Air gap area of teeth
    A_airgap_so = w_so * L;                                     % Air gap area of slot opening 
    d_airgap = g;                                               % Length for air gap convection
    
    A_side = (h_s + h_yoke) * L;                                % Area of sides
    h_side = h_natural;                                         % Convection on coil side

    h_r_inner = h_natural;                                      % Convection on the inside of the rotor
    A_r_inner = L * w_yoke;                                     % Inner area of rotor
    
    h_axial = h_natural;                                        % Axial convection of rotor
    A_bi_axial = w_yoke * l_bi;                                 % Axial area of Halbach array
    
    h_EW_outer = h_natural;                                     % End winding convection
    A_EW_outer = l_oh/2 * w_s;                                  % End winding area

    % ------------------- Save node value to MAT file -------------------
    clear(varlist{:}) 
    clear coolant channelShape
    clear varlist
    
    save(outputFilename)
    
end