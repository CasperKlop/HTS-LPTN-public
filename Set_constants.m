% Script to set physical constants

clear variables
delete('physical_constants.mat')

R_gas = 8.31;                               % Universal gas constant [J/(mol * K)]
sigma_SB = 5.67e-8;                         % Stefan-Boltzmann constant

save physical_constants.mat
clear variables