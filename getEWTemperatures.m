function [EW_temperatures, turn_IDs] = getEWTemperatures(simOutput)
%getEWTemperatures Extract end winding temperatures from simulation output
%   Extract the end winding temperature of each turn in the slot

slot_components = string(simOutput.simlog.Slot.childIds);

if any(contains(slot_components, 'End_winding'))
    turn_IDs = slot_components(contains(slot_components, 'End_winding'));
else
    coil_components_L = strcat('Coilside EW L/', simOutput.simlog.Slot.Coilside_EW_L.childIds);
    turn_IDs_L = string(coil_components_L(contains(coil_components_L, 'End_winding')));

    coil_components_R = strcat('Coilside EW R/', simOutput.simlog.Slot.Coilside_EW_R.childIds);
    turn_IDs_R = string(coil_components_R(contains(coil_components_R, 'End_winding')));

    turn_IDs = [turn_IDs_L, turn_IDs_R];
end

EW_temperatures = zeros(length(simOutput.tout), length(turn_IDs));
for i = 1:length(turn_IDs)
    turn = simOutput.simlog.Slot.get(strrep(turn_IDs(i), '_', ' '));
    temperature = turn.HTS_mass_n.T.series.values('K');
    EW_temperatures(:,i) = temperature;
end

end

