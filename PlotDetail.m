function [fig_detail] = PlotDetail(simOut)
%PLOTDETAIL Plot details of simulation output
%   Detailed explanation goes here

% Show simulation name
disp("Simulation name: " + simOut.SimulationMetadata.UserString)

% Non-slot temperatures
Tseries = [simOut.simlog.get("Yoke 1/T").series.values, ...
    simOut.simlog.get("Tooth 1/T").series.values, ...
    simOut.simlog.get("Permanent magnets (HB)/T").series.values, ...
    simOut.simlog.get("Rotor back iron/T").series.values];

% Coil temperatures
[coil_temperatures, ~] = getCoilTemperatures(simOut);

min_HTS_T = min(coil_temperatures, [], 2);
max_HTS_T = max(coil_temperatures, [], 2);

[EW_temperatures, ~] = getEWTemperatures(simOut);

min_EW_T = min(EW_temperatures, [], 2);
max_EW_T = max(EW_temperatures, [], 2);

% Losses
LossSeries = [simOut.simlog.get("Yoke loss 1/Q").series.values + ...
    simOut.simlog.get("Yoke loss 2/Q").series.values + ...
    simOut.simlog.get("Yoke loss 3/Q").series.values, ...
    simOut.simlog.get("Tooth loss 1/Q").series.values + ...
    simOut.simlog.get("Tooth loss 2/Q").series.values, ...
    simOut.simlog.get("Magnet losses/Q").series.values, ...
    simOut.simlog.get("Windage losses 1/Q").series.values + ...
    simOut.simlog.get("Windage losses 2/Q").series.values + ...
    simOut.simlog.get("Windage losses 3/Q").series.values, ...
    getCoilLosses(simOut), ...
    getEWLosses(simOut)];

% Heat flow
Qseries = [simOut.simlog.get("Airgap axial heat flow/Q").series.values, ...
    -simOut.simlog.get("Air gap (tooth) radiation 1/Q").series.values - ...
    simOut.simlog.get("Air gap (tooth) radiation 2/Q").series.values - ...
    simOut.simlog.get("Air gap (slot) radiation/Q").series.values, ...
    -simOut.simlog.get("Outer resistance 1/Q").series.values - ...
    simOut.simlog.get("Outer resistance 2/Q").series.values - ...
    simOut.simlog.get("Outer resistance 3/Q").series.values, ...
    simOut.simlog.get("Rotor axial convection/Q").series.values + ...
    simOut.simlog.get("Back iron axial convection/Q").series.values + ...
    simOut.simlog.get("Inner rotor convection/Q").series.values, ...
    simOut.simlog.get("Slot/Cooling channel/Q").series.values, ...
    simOut.simlog.get("Slot/EW cooling channel/Q").series.values, ...
    simOut.simlog.get("Slot/Slot leakage B/Q").series.values + ...
    simOut.simlog.get("Slot/Slot leakage B1/Q").series.values + ...
    simOut.simlog.get("Slot/Slot leakage B2/Q").series.values + ...
    simOut.simlog.get("Slot/Slot leakage T/Q").series.values + ...
    simOut.simlog.get("Slot/Slot leakage L/Q").series.values + ...
    simOut.simlog.get("Slot/Slot leakage R/Q").series.values];

% Setup tiled plot
fig_detail = figure;
fig_detail.Position(3) = fig_detail.Position(3)*1.2;
t = tiledlayout(2,2);
fig_detail.Theme = "light";
t.TileSpacing = 'compact';
t.Padding = 'compact';

% Plot non-slot temperatures
nexttile
plot(simOut.tout, Tseries)
title('Temperature')
xlabel('Time [s]')
ylabel('Temperature [K]')
legend('Yoke', 'Teeth', 'Permanent magnets', 'Rotor structure', 'Location', 'southoutside', 'NumColumns', 2)
grid on

% Plot losses
nexttile
plot(simOut.tout, LossSeries)
title('Losses')
xlabel('Time [s]')
ylabel('Losses [W]')
legend('Yoke', 'Teeth', 'Permanent magnets', 'Windage', 'HTS in slot', 'End windings', 'Location', 'southoutside', 'NumColumns', 2)
grid on

% Plot coil temperatures
nexttile
plot(simOut.tout, [min_HTS_T, max_HTS_T, min_EW_T, max_EW_T])
title('Coil temperature')
xlabel('Time [s]')
ylabel('Temperature [K]')
legend('Minimum', 'Maximum', 'Minimum EW', 'Maximum EW', 'Location', 'southoutside', 'NumColumns', 2)
grid on

% Plot heat flow
nexttile
plot(simOut.tout, Qseries)
title('Heat flow')
xlabel('Time [s]')
ylabel('Heat flow [W]')
legend('Air gap cooling', 'Air gap radiation', 'Natural convection stator', 'Rotor convection', ...
    'To slot coolant', 'To EW coolant', 'Slot leakage', 'Location', 'southoutside', 'NumColumns', 2)
grid on

reply = input("Open Simscape Results Explorer? [y/n]", "s");
if lower(reply) == 'y'
    sscexplore(simOut.simlog)
else
    % do nothing
end