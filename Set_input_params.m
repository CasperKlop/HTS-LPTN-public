function Set_input_params(inputFile, paramFile, lossData)
    %SET_INPUT_PARAMS Create input parameter file from provided geometry
    %   Not all required values are provided from the COMSOL geometry. Some
    %   additional values are derived here. A separate Excel sheet with
    %   HTS loss data can be provided as well.
    
    % Empty variables
    if isfile(paramFile)
        delete(paramFile)
    end

    % Get variables from geometry
    load(inputFile)

    % Derived values
    omega_n = n / 60 * 2*pi;                        % Nominal speed [rad/s]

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

    % HTS losses provided either in input file or separate file
    T_HTS_vec = T_vec;
    if exist('lossData', 'var')
        P_HTS_T = readmatrix(lossData);
    else
        if ~exist('P_HTS_T', 'var')
            error('HTS losses not defined')
        end
    end

    % End winding losses
    P_EW_T = P_EW ./N_turns .* ones(N_turns, 1);

    % Thermal fixed values                    
    N_airinlets = 2;                                % Number of axial air inlets
    f_impreg = 0.4;                                 % Fill factor impregnation [-]
    f_rotorspokes = 0.2;                            % Inner rotor area covered by spokes [-]
    n_MLI = 0;                                      % MLI layers in cryostat [-]
    r_support = 0.03;                               % Vacuum support structure coverage [-]
    t_thermalbridge = 50e-6;                        % Thermal bridge thickness [m]
    P_res = 1e-2;                                   % Residual pressure in cryostat [Pa]
    V_air_axial = 10;                               % Air gap axial flow velocity [m/s]

    % Save values
    save(paramFile)
end