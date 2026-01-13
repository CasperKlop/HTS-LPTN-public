function [coil_temperatures, turn_IDs] = getCoilTemperatures(simOutput)
%getCoilTemperatures Extract coil temperatures from simulation output
%   Extract the coil temperature of each turn in the slot
%   Note: not a great way to obtain the losses, especially the way the
%   different models are handled (with or without coilside subsystem).
%   Could not find a better way, because Simscape is inflexible

slot_components = string(simOutput.simlog.Slot.childIds);
if any(contains(slot_components, 'HTS'))
    turn_IDs = slot_components(contains(slot_components, 'HTS'));
else
    coil_components_L = strcat('Coilside L/', simOutput.simlog.Slot.Coilside_L.childIds);
    turn_IDs_L = string(coil_components_L(contains(coil_components_L, 'HTS')));

    coil_components_R = strcat('Coilside R/', simOutput.simlog.Slot.Coilside_R.childIds);
    turn_IDs_R = string(coil_components_R(contains(coil_components_R, 'HTS')));

    turn_IDs = [turn_IDs_L, turn_IDs_R];
end

coil_temperatures = zeros(length(simOutput.tout), length(turn_IDs));
for i = 1:length(turn_IDs)
    turn = simOutput.simlog.Slot.get(strrep(turn_IDs(i), '_', ' '));
    temperature = turn.HTS_mass_n.T.series.values('K');
    coil_temperatures(:,i) = temperature;
    
    turn_no = strsplit(turn_IDs(i),"HTS_turn_");
    turn_numbers(i) = str2double(turn_no(2));
end

% Sort data
[~, idxs] = sortrows(turn_numbers.');
turn_IDs = turn_IDs(idxs);
coil_temperatures = coil_temperatures(:,idxs);

end

