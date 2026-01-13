function [V_cool, mdot_tot, Vdot_tot, pressure_drop, xdot, dT, Q_fan_tot] = ...
    HydraulicCalculations(LPTNdata, Q_in_slot)
    %HYDRAULICCALCULATIONS Post-processing of hydraulic performance
    %   Calculates mass flow and pressure drop based on the cooling channel
    %   dimensions, the coolant velocity and the total dissipated losses.

    % Load relevant variables from metadata
    LH2_cooling = LPTNdata.getVariable('LH2_cooling');
    GHe_cooling = LPTNdata.getVariable('GHe_cooling');
    n_channels = LPTNdata.getVariable('n_channels');
    n_passes_cool = LPTNdata.getVariable('n_passes_cool');
    A_channel = LPTNdata.getVariable('A_channel');
    L_channel = LPTNdata.getVariable('L_channel');
    d_channel = LPTNdata.getVariable('d_channel');
    V_cool = LPTNdata.getVariable('V_cool');

    Vdot_channel = A_channel * V_cool;                  % Slot coolant volume flow [m^3/s]

    % Hydraulic calculations
    if LH2_cooling
        LH2 = LPTNdata.getVariable('LH2');
        mdot_channel = LH2.rho_l * A_channel * V_cool;          % LH2 mass flow per slot [kg/s]                
    
        xdot = n_passes_cool * Q_in_slot / ...
            (LH2.hfg * mdot_channel);   % Gas quality at exit due to evaporization

        eps_hom = LH2.rho_l * xdot / (LH2.rho_l * xdot + LH2.rho_v * (1-xdot)); % Homogenous void fraction (doubtful)
        rho_m = eps_hom * LH2.rho_v + (1-eps_hom) * LH2.rho_l;

        % Partial velocities
        Vdot_l = (1-xdot) * mdot_channel ./ LH2.rho_l;
        w_l = Vdot_l./A_channel;
        Vdot_v = xdot * mdot_channel ./ LH2.rho_v;
        w_v = Vdot_v./A_channel;

        w_m = w_v + w_l;
        
        Re_LH2 = w_m * d_channel * LH2.rho_l/ LH2.mu;
        drag_coeff = 0.0925 * Re_LH2^-0.2534 + ...
            (13.98 * Re_LH2^-0.9501 - 0.0925*Re_LH2^-0.2534) / ...
            ((1 + (Re_LH2/293)^4.864)^0.1972);                  % Fanning friction factor

        pressure_drop = n_passes_cool * drag_coeff * L_channel * rho_m * w_m^2 / d_channel;
        % Pressure drop divided by two to account for velocity gradient

        Q_fan_channel = pressure_drop * Vdot_channel;           % Required fan power [W]

        dT = 0;

    elseif GHe_cooling
        GHe = LPTNdata.getVariable('GHe');
        mdot_channel = GHe.rho * A_channel * V_cool;            % GHe mass flow per slot
        
        % Calculate pressure drop 
        Re_GHe = V_cool * d_channel / GHe.nu;                   % Reynolds number
        drag_coeff = 0.3164 * Re_GHe^-0.25;                     % Blasius equation (Darcy friction factor)
        pressure_drop = n_passes_cool * drag_coeff * L_channel / ...
            d_channel * GHe.rho * V_cool^2 / 2;                 % Pressure drop [Pa]

        Q_fan_channel = pressure_drop * Vdot_channel;           % Required fan power [W]

        dT = (n_passes_cool * Q_in_slot + Q_fan_channel) /...
            (mdot_channel * GHe.cp);                            % Temperature rise [K] 
    
        xdot = 1;
    else
        error("Coolant unknown")
    end

    mdot_tot = mdot_channel * n_channels;                       % Total mass flow [kg/s]
    Vdot_tot = Vdot_channel * n_channels;                       % Total coolant volume flow [m^3/s]
    Q_fan_tot = 2 * Q_fan_channel * n_channels;                 % Total fan power (Assuming 50% efficiency) [W]

end
