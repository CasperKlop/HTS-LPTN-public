function resultTable = CompareCases(simOut,output_folder, summary_filename)
% Compare cases in simOut and store results in output folder

% Obtain case name
case_name = arrayfun(@(x) x.SimulationMetadata.UserString, simOut(:,1), 'ErrorHandler', @errorFunc);

% Preallocate arrays
[finalT, peakT_ls, peakT_fault, finalEWT, Tinlet, Toutlet, Tyoke, ...
    Q_slot_loss, Q_EW_loss, Q_tot_coolant, Q_fan, pressure_drop, V_cool, ...
    mdot_tot, Vdot_tot, xdot, stability_case] = deal(NaN(height(simOut), 1));

Q_heatleak = zeros(height(simOut), 3);
stability_all = zeros(height(simOut), width(simOut), 'logical');

% Loop through cases
for i = 1:height(simOut)
    % Check if sim contains Metadata
    if ~isempty(simOut(i,1).SimulationMetadata)
    LPTN_data = simOut(i,1).SimulationMetadata.UserData;

    coil_temperatures = arrayfun(@(x) getCoilTemperatures(x), simOut(i,:), 'UniformOutput', false);
    finalT(i) = max(coil_temperatures{1}(end,:)); % Steady state temperatures
    if width(simOut) > 1
        peakT_ls(i) = max(coil_temperatures{2}, [], "all"); % Peak temperature load step
        peakT_fault(i) = max(coil_temperatures{3}, [], "all"); % Peak temperature fault
    end

    [EW_temperatures, ~] = getEWTemperatures(simOut(i,1));
    finalEWT(i) = max(EW_temperatures(end,:)); % Steady state temperatures

    yoke_temperatures = simOut(i,1).simlog.get("Yoke 1/T").series.values;
    Tyoke(i) = yoke_temperatures(end); % Yoke temperature

    coil_losses = getCoilLosses(simOut(i,1));
    Q_slot_loss(i) = coil_losses(end);

    EW_losses = getEWLosses(simOut(i,1));
    Q_EW_loss(i) = 2 * EW_losses(end); % Double to account for two axial ends

    % Calculate total losses dissipated into coolant
    Q_slot_coolant = simOut(i,1).simlog.get("Slot/Cooling channel/Q").series.values;
    Q_EW_coolant = simOut(i,1).simlog.get("Slot/EW cooling channel/Q").series.values;
    Q_tot_coolant(i) = Q_slot_coolant(end) + 2*Q_EW_coolant(end); % Dissipated losses per slot section [W]

    heat_leak = [simOut(i,1).simlog.get("Slot/Slot leakage B/Q").series.values + ...
    simOut(i,1).simlog.get("Slot/Slot leakage B1/Q").series.values + ...
    simOut(i,1).simlog.get("Slot/Slot leakage B2/Q").series.values, ...
    simOut(i,1).simlog.get("Slot/Slot leakage T/Q").series.values, ...
    simOut(i,1).simlog.get("Slot/Slot leakage L/Q").series.values + ...
    simOut(i,1).simlog.get("Slot/Slot leakage R/Q").series.values];

    Q_heatleak(i,:) = heat_leak(end,:);

    % Calculate hydraulic performance of coolant
    [V_cool(i), mdot_tot(i), Vdot_tot(i), pressure_drop(i), xdot(i), dT, Q_fan(i)] = ...
        HydraulicCalculations(LPTN_data, Q_tot_coolant(i));

    % Obtain inlet temperature from LPTN input data
    Tinlet(i) = LPTN_data.getVariable('T_cool');

    % Find outlet temperature for GHe cooled machines, or set to inlet
    % temperature for LH2 cooled machines
    if any(contains(simOut(i,1).simlog.Slot.childIds, 'GHe_cooling'))
        Toutlet(i) = Tinlet(i) + dT;
    else
        Toutlet(i) = Tinlet(i);
    end

    % Assess stability
    stability_all(i,:) = cell2mat(arrayfun(@(x) isempty(x.ErrorMessage), simOut(i,:), 'UniformOutput', false));
    stability_case(i) = all(stability_all(i,:));
    end
end

% Store as table
resultTable = table(case_name, finalT, finalEWT, Tinlet, Toutlet, Tyoke, ...
    Q_slot_loss, Q_EW_loss, Q_heatleak, Q_tot_coolant, Q_fan, V_cool, ...
    mdot_tot, Vdot_tot * 3600, pressure_drop, xdot, ...
    peakT_ls, peakT_fault, stability_all, stability_case, ...
    'VariableNames',["Case", "Hotspot [K]", "End winding hotspot [K]", ...
    "Coolant inlet [K]", "Coolant outlet [K]", "Yoke temperature [K]", ...
    "AC losses in slot [W]", "AC losses in EW [W]", "Heat leak from airgap, yoke and teeth [W]", ...
    "Dissipated loss per slot [W]", "Total fan power [W]", "Coolant velocity [m/s]", "Coolant mass flow total [kg/s]", ...
    "Coolant volume flow total [m3/hr]", "Pressure drop [Pa]", "Vapor quality at exit", ...
    "Peak T load step [K]", "Peak T fault [K]", ...
    "Passed stability criterion", "Passed all stability tests"]);

% Set default filename if none is provided
if ~exist('summary_filename', 'var')
    summary_filename = "ResultSummary.mat";
end

save(output_folder + "\" + summary_filename, "resultTable", "case_name", "finalT", ...
    "finalEWT", "Tinlet", "Toutlet", "Q_slot_loss", "Q_EW_loss", "Q_tot_coolant", "mdot_tot")

end

% Fill in "Unknown" for unnamed cases
function name = errorFunc(S, varargin)
    name = "Unknown";
end