function h = AirgapConvection(air_prop, R_m, g, omega)
%AIRGAPCONVECTION Calculate air gap convection based on Taylor - Couette
%   Function is based on Pyrrhonen's description and might not
%   be applicable to high-speed machines

D_h = 2*g; % Hydraulic diameter
Ta = air_prop.rho^2 * omega^2 * R_m * g^3 / air_prop.mu^2;

Fg = pi^4 * ((2*R_m - 2.304*g)/(2*R_m - g))/ ...
    (1697 * (0.0056 + 0.0571 * ((2*R_m - 2.304*g)/(2*R_m - g))^2 )*(1- g/2/R_m)^2 );

Tam = Ta/Fg;

if Tam < 1700
    Nu = 2;
elseif (1700 < Tam) && (Tam < 1e4)
    Nu = 0.128 * Ta^0.367;
else
    Nu = 0.409*Tam^0.241;
end

h = Nu * air_prop.lambda / D_h;   
end

