function GHe = getHeliumProperties(Pbar,T)
    %GETHELIUMPROPERTIES Calculate helium properties for given P [bar] and
    %T [K]
    %   Calculate helium properties for given pressure and
    %   temperature using the ideal gas law

    R_specific = 2077.1;                        % Specific gas constant [J/kgK]
    P_Pa = Pbar * 1e5;                          % Pressure [Pa]
    
    GHe.Tref = T;                               % Reference temperature [K]
    GHe.rho = P_Pa / R_specific / T;            % Density based on ideal gas law [kg/m3]
    GHe.cp = 5321.9;                            % Specific heat [J/kg*K]
    GHe.mu = T^0.64 * 0.519e-6;                 % Dynamic viscosity [Pa*s]
    GHe.nu = GHe.mu/GHe.rho;                    % Kinematic viscosity [m^2/s]
    GHe.k = 3.9e-3 * T^0.64;                    % Thermal conductivity [W/m*K]
    GHe.Pr = GHe.cp*GHe.mu/GHe.k;               % Prandtl number [-]
end
