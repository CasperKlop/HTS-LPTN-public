function h = InnerRotatingConvection(air_prop, R_inner, omega)
%INNERROTATINGCONVECTION Calculate h inside rotating cylinder
%   Calculate the heat transfer coefficient on the inside of a rotating
%   cylinder, based on the equations by Becker (1963)

Re = 2 * omega * R_inner^2 / air_prop.nu;

Nu = 0.1 * Re^0.667;

h = Nu * air_prop.lambda / (2*R_inner);   

end

