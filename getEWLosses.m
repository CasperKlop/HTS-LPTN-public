function coil_loss = getEWLosses(simOutput)
%getEWTemperatures Extract end winding losses from simulation output
%   Extract the total end winding loss by summing the loss of each turn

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

coil_losses = zeros(length(simOutput.tout), length(turn_IDs));
for i = 1:length(turn_IDs)
    turn = simOutput.simlog.Slot.get(strrep(turn_IDs(i), '_', ' '));
    temperature = turn.HTS_loss_n.Q.series.values('W');
    coil_losses(:,i) = temperature;
end

coil_loss = sum(coil_losses, 2);

end

