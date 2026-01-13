function h = AxialConvection(air_prop, R_ro, omega)
%AXIALCONVECTION Heat convection coefficient of a rotating disk
%   Calculated based on Howey (2012), assuming a free disk

Re_theta = omega * R_ro^2 / air_prop.nu;    % Tangential Reynolds number

if Re_theta < 1e5
    Nu = 0.35 * Re_theta^0.5;
else
    Nu = 0.0151 * Re_theta^0.8;
end

h = Nu * air_prop.lambda / R_ro;

end

