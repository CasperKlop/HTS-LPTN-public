function P_w = WindageLoss(air_prop, R_ro, g, omega, L)
%WINDAGELOSS Calculation of windage loss
%   Windage loss based on Pyrrhonen

% Couette-Reynolds number
Re_delta = air_prop.rho * omega * R_ro * g / air_prop.mu;

% Calculate torque coefficient
if Re_delta < 64
    C_M = 10 * (g/R_ro)^0.3 / Re_delta;
elseif (64 <= Re_delta) && (Re_delta < 500)
    C_M = 2 * (g/R_ro)^0.3 / Re_delta^0.6;
elseif (500 <= Re_delta) && (Re_delta < 10^4)
    C_M = 1.03 * (g/R_ro)^0.3 / Re_delta^0.5;
else
    C_M = 0.065 * (g/R_ro)^0.3 / Re_delta^0.2;
end

% Calculate windage loss (assumed k = 1.2)
P_w = 0.5 * 1.2 * C_M * pi * air_prop.rho * omega^3 * R_ro^4 * L;
end

