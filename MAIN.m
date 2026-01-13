% Main script that runs the Simscape LPTN model, plots relevant 
% results, and compares different machines, used to obtain the results for
% 'Cryogenic Lumped-Parameter Thermal Network for Superconducting
% Electrical Machine Design', published in IEEE TEC with C.L. Klop as main
% author.

% ----------------------- Clear variables --------------------------
clear variables

% ------------------- Create operating points ----------------------
Set_operating_point('TEC paper data/operating_point_base.mat', 'n', 5000, ...
    'V_cool', 2, 'T_cool', 22, 'P_cool', 2, 'n_passes_cool', 1, 'H', 0);
Set_operating_point('TEC paper data/operating_point_base_GHe.mat', 'n', 5000, ...
    'V_cool', 20, 'T_cool', 25, 'P_cool', 5, 'n_passes_cool', 1, 'H', 0);

% --------------------- Update node values --------------------------
Derive_nodes('params_base.mat', 'TEC paper data/operating_point_base.mat', ...
    'TEC paper data/LPTN_data_base', coolant='LH2', channelShape='I')
Derive_nodes('params_base.mat', 'TEC paper data/operating_point_base.mat', ...
    'TEC paper data/LPTN_data_IC', coolant='LH2', channelShape='T')
Derive_nodes('params_base.mat', 'TEC paper data/operating_point_base_GHe.mat', ...
    'TEC paper data/LPTN_data_IC_GHe', coolant='GHe', channelShape='T')

%% ----------------------- Defaults -------------------------------

% ------------------------ Plot settings ----------------------------
defaultFigurePosition = [200 200 550 300];

set(0,'defaulttextfontsize',18);
set(0,'defaultaxesfontsize',11);
set(0, 'DefaultLineLineWidth', 2);

set(0,'DefaultFigureColormap',parula);

%% ------------------------ Simple base run ---------------------------

mdl = "HTS_LPTN_Cryostat";
Tsim = 6000;         

simIn = Simulink.SimulationInput(mdl);
simIn = loadVariablesFromMATFile(simIn, "TEC paper data/LPTN_data_IC.mat");
simIn.UserString = "LH2 simulation - improved channel";

out = sim(simIn);

%% Example on how to obtain the temperatures of each turn
[coil_temperatures, turn_IDs] = getCoilTemperatures(out);

min_HTS_T = min(coil_temperatures, [], 2);
max_HTS_T = max(coil_temperatures, [], 2);
max_HTS_T_overall = max(coil_temperatures, [], "all");

figure
plot(out.tout, coil_temperatures)
title('Coil temperatures')
ylabel('Temperature [K]')
xlabel('Time [s]')
legend(turn_IDs)

%% -------------------- Example of Scope data -----------------------

% Heat flow data
out.ScopeData{4}.Values.Data

%% -------------------- Plot detailed results ------------------------

plt.detail = PlotDetail(out);
%plt.detail2 = PlotDetail2(out);
%plt.HTSlosses = PlotLossVSTemp('TEC paper data/LPTN_data_IC');

%% ---------------- Example of parameter variation -------------------

variableMultiplier = [0.5 1 2];
variableNames = ["Q_tooth", "Q_yoke"];

for j = 1:length(variableNames)
    for i = 1:1:length(variableMultiplier)
        sim_i = Simulink.SimulationInput(mdl);
        sim_i = loadVariablesFromMATFile(sim_i, "LPTN_data_base.mat");
        base_param = sim_i.getVariable(variableNames(j));
        simIn(i,j) = sim_i.setVariable(variableNames(j), base_param * variableMultiplier(i));
    end
end

% Fast restart can be used if the variable is run-time configurable
out = sim(simIn, 'UseFastRestart', 'on');

% In case you want to progress messages turned off:
%out = sim(simIn, 'UseFastRestart', 'on', 'ShowProgress','off');

% Compare cases
for j = 1:length(variableNames)
    fh = simscape.logging.plot({out(:,j).simlog.Yoke_3.T}, ...
        'names', {'Half', 'Nominal', 'Double'});
    title('Yoke temperature for different ' + variableNames(j))
    xlabel('Time [s]')
    ylabel('Yoke temperature [K]')
end

%% ---------------- Spider plot based on HTS Temp -------------------
mdl = "HTS_LPTN";
nodevalues = "TEC paper data/LPTN_data_IC.mat";
Tsim = 6000;     

% Run reference case first
simInRef = Simulink.SimulationInput(mdl);
simInRef = loadVariablesFromMATFile(simInRef, nodevalues);
outRef = sim(simInRef);

[coil_temperaturesRef, turn_IDs] = getCoilTemperatures(outRef);
finalTRef = coil_temperaturesRef(end,:);
TmaxRef = max(finalTRef);

% TO DO MAYBE: Find way to avoid running reference case each time
% Difficult to insert back in plots

% The variable names as used in Simscape
variableName = ["Q_yoke"; 
    "Q_HTS";
    "Q_EW";
    "R_impreg_h_i";
    "R_Kapton_h"
    "R_interturn";
    "R_channel";];

% Descriptions of the variables
variableDescription = ["Yoke losses";
    "HTS losses";
    "End winding losses";
    "Impregnation resistance";
    "Insulation resistance";
    "Interturn resistance";
    "Cooling channel resistance"];

variableMultipliers = [0.5 0.75 1 1.5 2;
    0.5 0.75 1 1.3 1.6;
    0.5 0.75 1 1.5 2;
    0.5 0.75 1 1.5 2;
    0.5 0.75 1 1.5 2;
    0.5 0.75 1 1.5 2;
    0.5 0.75 1 1.5 2];

[sensitivityData, simOut] = RunSensitivityAnalysis(mdl, nodevalues, variableName, variableDescription, variableMultipliers, 'on');

% Methods for studying individual results in more details:
%sscexplore(out(i).simlog)
%PlotDetail(out(i))

finalT = zeros(size(simOut));
% Compare cases
for i = 1:height(simOut)
    for j = 1:width(simOut)
        [coil_temperatures, ~] = getCoilTemperatures(simOut(i,j));
        finalT(i,j) = max(coil_temperatures(end,:));
    end
end

% Normalize results
%finalTnorm = (finalT - TmaxRef)./TmaxRef.* 100;
%%
% Plot results
plt.sensitivity = figure('Position', defaultFigurePosition);
plot(sensitivityData.variableVariation.', finalT.')
ax = gca;
ax.LineStyleOrder = ["-o", "-s", "-d", "-^", "-v", "->", "-<"];
ax.LineStyleCyclingMethod = 'withcolor';
hold on
plot(0,TmaxRef,'-ok', 'MarkerFaceColor','k', 'MarkerSize', 8)
annotation("textarrow", [0.47 0.4], [0.23 0.33], "String", {"Baseline", "model"}, 'FontSize', 12, 'TextBackgroundColor', '#E0E0E0', 'VerticalAlignment','middle', 'FontWeight','bold')
hold off
xlabel('Relative change in variable [%]')
ylabel('Armature hotspot temperature [K]')
yt = ax.YTick;
yticks(2*round(yt(1)/2):2:2*round(yt(end)/2))
legend(sensitivityData.variableDescription, 'Location','northwest', 'Color', '#E0E0E0', 'EdgeColor', '#E0E0E0')
grid on 
plt.sensitivity.Theme = "light";

%% ------------------ Comparison LH2 - GHe --------------------------
mdl = "HTS_LPTN";
Tsim = 6000;     
nodevalues_LH2 = "TEC paper data/LPTN_data_IC.mat";
nodevalues_GHe = "TEC paper data/LPTN_data_IC_GHe.mat";

% Run LH2 reference case first
simInRef_LH2 = Simulink.SimulationInput(mdl);
simInRef_LH2 = loadVariablesFromMATFile(simInRef_LH2, nodevalues_LH2);
outRef_LH2 = sim(simInRef_LH2);

[coil_temperaturesRef_LH2, turn_IDs] = getCoilTemperatures(outRef_LH2);
finalTRef_LH2 = coil_temperaturesRef_LH2(end,:);
TmaxRef_LH2 = max(finalTRef_LH2);

% Variables LH2
% The variable names as used in Simscape
variableName_LH2 = ["V_cool";
    "f_corr_cooling"];

% Descriptions of the variables
variableDescription_LH2 = ["Coolant velocity";
    "Heat transfer coefficient"];

variableMultipliers_LH2 = [0.5 0.75 1 1.25 1.5;
    0.6 0.75 1 1.25 1.5];

[sensitivityData_LH2, simOut_LH2] = RunSensitivityAnalysis(mdl, nodevalues_LH2, ...
    variableName_LH2, variableDescription_LH2, variableMultipliers_LH2, 'on');


% Run GHe reference case
simInRef_GHe = Simulink.SimulationInput(mdl);
simInRef_GHe = loadVariablesFromMATFile(simInRef_GHe, nodevalues_GHe);
outRef_GHe = sim(simInRef_GHe, 'UseFastRestart', 'off');

[coil_temperaturesRef_GHe, turn_IDs] = getCoilTemperatures(outRef_GHe);
finalTRef_GHe = coil_temperaturesRef_GHe(end,:);
TmaxRef_GHe = max(finalTRef_GHe);

% Variables GHe
% The variable names as used in Simscape
variableName_GHe = ["V_cool";
    "f_corr_cooling";
    "T_cool"];

% Descriptions of the variables
variableDescription_GHe = ["Coolant velocity";
    "Heat transfer coefficient";
    "Inlet temperature"];

variableMultipliers_GHe = [0.6 0.75 1 1.25 1.5;
    0.6 0.75 1 1.25 1.5;
    0.9 0.95 1 1.08 1.12];

[sensitivityData_GHe, simOut_GHe] = RunSensitivityAnalysis(mdl, nodevalues_GHe, ...
    variableName_GHe, variableDescription_GHe, variableMultipliers_GHe, 'on');

% Find final max HTS temperature

finalT_LH2 = zeros(size(simOut_LH2));
% Compare cases
for i = 1:height(simOut_LH2)
    for j = 1:width(simOut_LH2)
        [coil_temperatures, ~] = getCoilTemperatures(simOut_LH2(i,j));
        finalT_LH2(i,j) = max(coil_temperatures(end,:));
    end
end

finalT_GHe = zeros(size(simOut_GHe));
% Compare cases
for i = 1:height(simOut_GHe)
    for j = 1:width(simOut_GHe)
        [coil_temperatures, ~] = getCoilTemperatures(simOut_GHe(i,j));
        finalT_GHe(i,j) = max(coil_temperatures(end,:));
    end
end
%%
% Plot results
plt.coolantcomparison = figure('Position', defaultFigurePosition);
plot(sensitivityData_GHe.variableVariation.', finalT_GHe.')
hold on
plot(sensitivityData_LH2.variableVariation.', finalT_LH2.')

ax = gca;
colors = orderedcolors("gem");
colororder(colors(1:3,:))
ax.LineStyleOrder = ["-o", "-s", "-d", "--o", "--s", "--d"];
ax.LineStyleCyclingMethod = 'withcolor';

plot(0,TmaxRef_LH2,'-ok', 'MarkerFaceColor','k', 'MarkerSize', 8)
plot(0,TmaxRef_GHe,'-ok', 'MarkerFaceColor','k', 'MarkerSize', 8)

annotation("textarrow", [0.59 0.53], [0.2 0.28], "String", " - - LH2", 'FontSize', 12, 'TextBackgroundColor', '#E0E0E0', 'VerticalAlignment','middle', 'FontWeight','bold')
annotation("textarrow", [0.59 0.53], [0.45 0.53], "String", "     GHe", 'FontSize', 12, 'TextBackgroundColor', '#E0E0E0', 'VerticalAlignment','middle', 'FontWeight','bold')
annotation("textarrow", [0.59 0.53], [0.45 0.53], "String", "\bf{---}", 'FontSize', 13, 'TextBackgroundColor', 'None', 'VerticalAlignment','middle', 'FontWeight','bold', 'Interpreter','latex')


hold off
xlabel('Relative change in variable [%]')
xticks([-50 -25 0 25 50])
ylabel('Armature hotspot temperature [K]')
ylim([33 58])
legend(sensitivityData_GHe.variableDescription.replace("Heat transfer coefficient", "Heat transfer"+newline+"coefficient"),...
    "Location", 'northeast', 'Color', '#E0E0E0', 'EdgeColor', '#E0E0E0')
grid on 
plt.coolantcomparison.Theme = "light";

%% ------------------ Additional thermal path plot -----------------

wallT_LH2 = outRef_LH2.simlog.get("Slot/Cooling channel/B/T").series.values;
CCT_LH2 = outRef_LH2.simlog.get("Slot/Cooling channel/A/T").series.values;
impregT_LH2 = outRef_LH2.simlog.get("Slot/Thermal Resistance24/B/T").series.values;
insT_LH2 = outRef_LH2.simlog.get("Slot/HTS turn 14/HTS parallel resistance 1/A/T").series.values;
HTST_LH2 = outRef_LH2.simlog.get("Slot/HTS turn 14/HTS mass n/T").series.values;

thermalpath_LH2 = [simInRef_LH2.getVariable("T_cool"); 
    simInRef_LH2.getVariable("T_cool");
    simInRef_LH2.getVariable("T_cool");
    wallT_LH2(end);
    CCT_LH2(end);
    impregT_LH2(end);
    insT_LH2(end);
    HTST_LH2(end)];

slotIn_GHe = outRef_GHe.simlog.get("Slot/GHe cooling/T_in_var").series.values;
slotAve_GHe = outRef_GHe.simlog.get("Slot/GHe cooling/T_in_var").series.values + ...
    outRef_GHe.simlog.get("Slot/GHe cooling/dTm2").series.values;
wallT_GHe = outRef_GHe.simlog.get("Slot/Cooling channel/B/T").series.values;
CCT_GHe = outRef_GHe.simlog.get("Slot/Cooling channel/A/T").series.values;
impregT_GHe = outRef_GHe.simlog.get("Slot/Thermal Resistance24/B/T").series.values;
insT_GHe = outRef_GHe.simlog.get("Slot/HTS turn 14/HTS parallel resistance 1/A/T").series.values;
HTST_GHe = outRef_GHe.simlog.get("Slot/HTS turn 14/HTS mass n/T").series.values;

thermalpath_GHe = [simInRef_GHe.getVariable("T_cool"); 
    slotIn_GHe(end);
    slotAve_GHe(end);
    wallT_GHe(end);
    CCT_GHe(end);
    impregT_GHe(end);
    insT_GHe(end);
    HTST_GHe(end)];

plt.thermalpath = figure('Position', defaultFigurePosition);
plt.thermalpath.Position(4) = plt.thermalpath.Position(4)/1.1;
stairs(thermalpath_GHe, 'LineWidth', 2)
hold on
stairs(thermalpath_LH2, 'LineWidth', 2, 'LineStyle','--')
yl = yline(40, '--', 'Design temperature');
yl.LabelHorizontalAlignment = "center";
ax = gca;
xticklabels({"EW inlet", "Slot inlet", "Average of coolant", "Wall temperature", ...
    "Cooling channel", "Impregnation", "Insulation", "HTS temperature"})
ylabel("Temperature [K]")
legend("GHe", "LH2", "Location", "southeast", 'Color', '#E0E0E0', 'EdgeColor', '#E0E0E0')
ax.YGrid = "on";
plt.thermalpath.Theme = "light";

%% ------------------- Comparison Cryostat - PUR --------------------
mdl_PUR = "HTS_LPTN";
mdl_cryostat = "HTS_LPTN_Cryostat";
nodevalues = "TEC paper data/LPTN_data_IC.mat";
Tsim = 6000;     

% Run PUR reference case first
simInRef_PUR = Simulink.SimulationInput(mdl_PUR);
simInRef_PUR = loadVariablesFromMATFile(simInRef_PUR, nodevalues);
outRef_PUR = sim(simInRef_PUR);

[coil_temperaturesRef_PUR, turn_IDs] = getCoilTemperatures(outRef_PUR);
finalTRef_PUR = coil_temperaturesRef_PUR(end,:);
TmaxRef_PUR = max(finalTRef_PUR);

% Variables PUR
% The variable names as used in Simscape
variableName_PUR = ["t_slot_ins";
    "K_th_ins_vec"];

% Descriptions of the variables
variableDescription_PUR = ["Insulation thickness";
    "Thermal conductivity"];

variableMultipliers_PUR = [0.55 0.8 1 1.25 1.5;
    0.6 0.8 1 1.25 1.5];

[sensitivityData_PUR, simOut_PUR] = RunSensitivityAnalysis(mdl_PUR, nodevalues, ...
    variableName_PUR, variableDescription_PUR, variableMultipliers_PUR, 'on');

% Run cyrostat reference case
simInRef_cryostat = Simulink.SimulationInput(mdl_cryostat);
simInRef_cryostat = loadVariablesFromMATFile(simInRef_cryostat, nodevalues);
outRef_cryostat = sim(simInRef_cryostat, 'UseFastRestart', 'off');

[coil_temperaturesRef_cryostat, turn_IDs] = getCoilTemperatures(outRef_cryostat);
finalTRef_cryostat = coil_temperaturesRef_cryostat(end,:);
TmaxRef_cryostat = max(finalTRef_cryostat);

% Variables Cryostat
% The variable names as used in Simscape
variableName_cryostat = ["t_cryostat";
    "K_FRP_vec";
    "r_cryostatsupport";];

% Descriptions of the variables
variableDescription_cryostat = ["Insulation thickness";
    "Thermal conductivity";
    "Support area ratio{\it r}"];

variableMultipliers_cryostat = [0.55 0.8 1 1.25 1.5;
    0.5 0.75 1 1.25 1.5;
    0.5 0.75 1 1.25 1.5];

[sensitivityData_cryostat, simOut_cryostat] = RunSensitivityAnalysis(mdl_cryostat, nodevalues, ...
    variableName_cryostat, variableDescription_cryostat, variableMultipliers_cryostat, 'on');

% Find final max HTS temperature

finalT_PUR = zeros(size(simOut_PUR));
% Compare cases
for i = 1:height(simOut_PUR)
    for j = 1:width(simOut_PUR)
        [coil_temperatures, ~] = getCoilTemperatures(simOut_PUR(i,j));
        finalT_PUR(i,j) = max(coil_temperatures(end,:));
    end
end

finalT_cryostat = zeros(size(simOut_cryostat));
% Compare cases
for i = 1:height(simOut_cryostat)
    for j = 1:width(simOut_cryostat)
        [coil_temperatures, ~] = getCoilTemperatures(simOut_cryostat(i,j));
        finalT_cryostat(i,j) = max(coil_temperatures(end,:));
    end
end
%%
% Plot results
plt.insulationcomparison = figure('Position', defaultFigurePosition);
%plt.insulationcomparison.Position(4) = plt.insulationcomparison.Position(4)/1.4;
plot(sensitivityData_cryostat.variableVariation.', finalT_cryostat.')
hold on
plot(sensitivityData_PUR.variableVariation.', finalT_PUR.')

ax = gca;
colors = orderedcolors("gem");
colororder(colors(1:3,:))
ax.LineStyleOrder = ["-o", "-s", "-d", "--o", "--s", "--d"];
ax.LineStyleCyclingMethod = 'withcolor';

plot(0,TmaxRef_PUR,'-ok', 'MarkerFaceColor','k', 'MarkerSize', 8)
plot(0,TmaxRef_cryostat,'-ok', 'MarkerFaceColor','k', 'MarkerSize', 8)

annotation("textarrow", [0.54 0.52], [0.21 0.28], "String", " - - Polyurethane", 'FontSize', 12, 'TextBackgroundColor', '#E0E0E0', 'VerticalAlignment','top', 'FontWeight','bold')
annotation("textarrow", [0.54 0.52], [0.58 0.5], "String", "     Cryostat", 'FontSize', 12, 'TextBackgroundColor', '#E0E0E0', 'VerticalAlignment','bottom', 'FontWeight','bold')
annotation("textarrow", [0.54 0.52], [0.58 0.5], "String", "\bf{---} \hspace{1.2cm}", 'FontSize', 13, 'TextBackgroundColor', 'None', 'VerticalAlignment','bottom', 'FontWeight','bold', 'Interpreter','latex')


hold off
xlabel('Relative change in variable [%]')
xticks([-50 -25 0 25 50])
ylabel('Armature hotspot temperature [K]')
ylim([34 54])
yt = ax.YTick;
yticks(2*round(yt(1)/2)-2:2:2*round(yt(end)/2+2))
legend([sensitivityData_cryostat.variableDescription], 'Location','northeast', 'Color', '#E0E0E0', 'EdgeColor', '#E0E0E0')
grid on 
plt.insulationcomparison.Theme = "light";

%% ------------------- Temperature gradient effect - HEAT LEAK --------------
mdl = "HTS_LPTN";
nodevalues = "TEC paper data/LPTN_data_IC.mat";
Tsim = 6000;   

% Run reference case first
simInRef = Simulink.SimulationInput(mdl);
simInRef = loadVariablesFromMATFile(simInRef, nodevalues);
%outRef = sim(simInRef);

R_eq = [2.5, 3, 4, 5, 6];                           % Equivalent thermal resistance
load(nodevalues, "R_Kapton_h", "R_impreg_h_i", "R_channel", "R_impreg_h_i_EW", "t_slot_ins", ...
    "Q_HTS", "Q_EW", "T_HTS");
R_impreg_h_i_Ref = R_impreg_h_i;
t_slot_ins_Ref = t_slot_ins;

% OUTER LOOP, SET DIFF HEAT LEAKS
Q_leak_Ref = 20;
Q_leak = [10 20 31];

for j = 1:length(Q_leak)
    sim_j = Simulink.SimulationInput(mdl);
    sim_j = loadVariablesFromMATFile(sim_j, nodevalues);
    sim_j = sim_j.setVariable("t_slot_ins", t_slot_ins_Ref * Q_leak_Ref / Q_leak(j));

    % INNER LOOP, SET DIFF R_EQ
    
    for i = 1:length(R_eq)
        R_impreg_h_i_new = R_eq(i) - R_Kapton_h - 14 * R_channel;
        sim_i = sim_j.setVariable("R_impreg_h_i", R_impreg_h_i_new);
        simIn(i, j) = sim_i.setVariable("R_impreg_h_i_EW", R_impreg_h_i_EW * R_impreg_h_i_new / R_impreg_h_i_Ref);
        simIn(i, j).UserString = "R_eq = " + R_eq(i) + ", Q_leak = " + Q_leak(j);
    end

end

out = sim(simIn, 'UseFastRestart', 'on');
out = arrayfun(@(x,y) setUserData(x,y), out, simIn);

for j = 1:width(out)
    for i = 1:height(out)
        userString(i,j) = out(i,j).SimulationMetadata.UserString;

        coil_losses = getCoilLosses(out(i,j));
        Q_slot_loss(i,j) = coil_losses(end);
    
        EW_losses = getEWLosses(out(i,j));
        Q_EW_loss(i,j) = 2 * EW_losses(end); % Double to account for two axial ends
    
        heat_leak = out(i,j).simlog.get("Slot/Slot leakage B/Q").series.values + ...
        out(i,j).simlog.get("Slot/Slot leakage B1/Q").series.values + ...
        out(i,j).simlog.get("Slot/Slot leakage B2/Q").series.values + ...
        out(i,j).simlog.get("Slot/Slot leakage T/Q").series.values + ...
        out(i,j).simlog.get("Slot/Slot leakage L/Q").series.values + ...
        out(i,j).simlog.get("Slot/Slot leakage R/Q").series.values;
    
        Q_leak_actual(i,j) = heat_leak(end);
    end
end

Q_tot = 24 * (Q_slot_loss + Q_EW_loss);


% -------------------------- Plot results ----------------------

idx_30 = find(T_HTS == 30);
idx_35 = find(T_HTS == 35);
idx_40 = find(T_HTS == 40);

Q_iso_30 = (sum(Q_HTS(:,idx_30)) + 2 * sum(Q_EW(:,idx_30))) * 24;
Q_iso_35 = (sum(Q_HTS(:,idx_35)) + 2 * sum(Q_EW(:,idx_35))) * 24;
Q_iso_40 = (sum(Q_HTS(:,idx_40)) + 2 * sum(Q_EW(:,idx_40))) * 24;

plt.Tgradient = figure;
plot(R_eq, Q_tot)
hold on
yline(Q_iso_30, '--', 'T = 30 K')
yline(Q_iso_35, '--', 'T = 35 K')
yline(Q_iso_40, '--', 'T = 40 K')

hold off
xlabel('Equivalent thermal resistance [K/W]')
ylabel('HTS AC loss [W]')
legend('QLeak = 10 W', 'QLeak = 20 W', 'QLeak = 30 W', 'Location','northwest')
grid on

%% ------------------- Temperature gradient effect - LOADING --------------
mdl = "HTS_LPTN";
nodevalues = "TEC paper data/LPTN_data_IC.mat";
Tsim = 6000;   

% Run reference case first
simInRef = Simulink.SimulationInput(mdl);
simInRef = loadVariablesFromMATFile(simInRef, nodevalues);
%outRef = sim(simInRef);

R_eq = [3, 4, 4.5, 5, 5.5, 6];                           % Equivalent thermal resistance
load(nodevalues, "R_Kapton_h", "R_impreg_h_i", "R_channel", "R_impreg_h_i_EW", "t_slot_ins", ...
    "Q_HTS", "Q_EW", "T_HTS");
R_impreg_h_i_Ref = R_impreg_h_i;
R_eq_Ref = R_impreg_h_i + R_channel * 14 + R_Kapton_h;
t_slot_ins_Ref = t_slot_ins;
Q_HTS_Ref = Q_HTS;
Q_EW_Ref = Q_EW;

% Two plots, different heat leaks
Q_leak_Ref = 20;
Q_leak = [20 12.5];

% Outer loop, different loadings
I_frac = [0.9 1 1.1];
Q_frac = 0.0085 * exp(I_frac * 4.7788);

for h = 1:length(Q_leak)
    sim_h = Simulink.SimulationInput(mdl);
    sim_h = loadVariablesFromMATFile(sim_h, nodevalues);
    sim_h = sim_h.setVariable("t_slot_ins", t_slot_ins_Ref * Q_leak_Ref / Q_leak(h));

    for j = 1:length(Q_frac)
        sim_j = sim_h.setVariable("Q_HTS", Q_HTS_Ref * Q_frac(j));
        sim_j = sim_j.setVariable("Q_EW", Q_EW_Ref * Q_frac(j));
        % Inner loop, different R_eq
        
        for i = 1:length(R_eq)
            R_impreg_h_i_new = R_eq(i) - R_Kapton_h - 14 * R_channel;
            sim_i = sim_j.setVariable("R_impreg_h_i", R_impreg_h_i_new);
            simIn(i, j) = sim_i.setVariable("R_impreg_h_i_EW", R_impreg_h_i_EW * R_impreg_h_i_new / R_impreg_h_i_Ref);
            simIn(i, j).UserString = "R_eq = " + R_eq(i) + ", I/In = " + I_frac(j);
        end
    
    end
    
    out = sim(simIn, 'UseFastRestart', 'on');
    out = arrayfun(@(x,y) setUserData(x,y), out, simIn);
    
    for j = 1:width(out)
        for i = 1:height(out)
            userString(i,j) = out(i,j).SimulationMetadata.UserString;
    
            coil_losses = getCoilLosses(out(i,j));
            Q_slot_loss(i,j) = coil_losses(end);
        
            EW_losses = getEWLosses(out(i,j));
            Q_EW_loss(i,j) = 2 * EW_losses(end); % Double to account for two axial ends
        
            heat_leak = out(i,j).simlog.get("Slot/Slot leakage B/Q").series.values + ...
            out(i,j).simlog.get("Slot/Slot leakage B1/Q").series.values + ...
            out(i,j).simlog.get("Slot/Slot leakage B2/Q").series.values + ...
            out(i,j).simlog.get("Slot/Slot leakage T/Q").series.values + ...
            out(i,j).simlog.get("Slot/Slot leakage L/Q").series.values + ...
            out(i,j).simlog.get("Slot/Slot leakage R/Q").series.values;
        
            Q_leak_actual(i,j) = heat_leak(end);
        end
    end
    
    Q_tot{h} = 24 * (Q_slot_loss + Q_EW_loss);
    Q_tot{h}(Q_tot{h} > 10000) = NaN;       % Remove runs that failed

end

%% -------------------------- Plot results ----------------------
idx_30 = find(T_HTS == 30);
idx_35 = find(T_HTS == 35);
idx_40 = find(T_HTS == 40);

Q_iso_30 = (sum(Q_HTS(:,idx_30)) + 2 * sum(Q_EW(:,idx_30))) * 24;
Q_iso_35 = (sum(Q_HTS(:,idx_35)) + 2 * sum(Q_EW(:,idx_35))) * 24;
Q_iso_40 = (sum(Q_HTS(:,idx_40)) + 2 * sum(Q_EW(:,idx_40))) * 24;

plt.Tgradient = figure('Position', defaultFigurePosition);
%t = tiledlayout(1,2);
colors = orderedcolors("gem");

%nexttile

for j = 1:length(Q_frac)
    plot(R_eq, Q_tot{1}(:,j), "Color", colors(j, :))
    hold on
    yline(Q_iso_30 * Q_frac(j), '--', 'T = 30 K', 'Color', colors(j,:), 'LineWidth', 1.5, 'LabelHorizontalAlignment','right', 'LabelVerticalAlignment', 'bottom')
    yline(Q_iso_40 * Q_frac(j), '--', 'T = 40 K', 'Color', colors(j,:), 'LineWidth', 1.5, 'LabelHorizontalAlignment','right', 'LabelVerticalAlignment', 'top')
end

%nexttile

for j = 1:length(Q_frac)
    plot(R_eq, Q_tot{2}(:,j), "Color", colors(j, :), 'LineStyle', ':')
    hold on
end

hold off
grid on
xlabel('Coil to coolant thermal resistance [K/W]', 'FontSize', 11)
ylabel('HTS AC loss [W]', 'FontSize', 11)
legend('Q_{leak} = 20 W', '', '', '', '', '', '', '', '', 'Q_{leak} = 12.5 W', 'Location','west', 'FontSize', 11, 'Color', '#E0E0E0', 'EdgeColor', '#E0E0E0')
grid on
xlim([3 5.5])

a = gca;
a.Position(3) = 0.7;

annotation('textbox', [0.84, 0.2, 0.12, 0.06], 'String', 'I/I_n = 0.9', 'FontSize', 10, 'Color', colors(1,:), 'Margin',1, 'EdgeColor', '#E0E0E0', 'BackgroundColor', '#E0E0E0', 'FontWeight', 'bold')
annotation('textbox', [0.84, 0.4, 0.12, 0.06], 'String', 'I/I_n = 1.0', 'FontSize', 10, 'Color', colors(2,:), 'Margin',1, 'EdgeColor', '#E0E0E0', 'BackgroundColor', '#E0E0E0', 'FontWeight', 'bold')
annotation('textbox', [0.84, 0.7, 0.12, 0.06], 'String', 'I/I_n = 1.1', 'FontSize', 10, 'Color', colors(3,:), 'Margin',1, 'EdgeColor', '#E0E0E0', 'BackgroundColor', '#E0E0E0', 'FontWeight', 'bold')


%% --------------------- Export figures ------------------------------
exportgraphics(plt.sensitivity, "Figures/sensitivityanalysis.eps"', 'BackgroundColor','none','ContentType','vector')
exportgraphics(plt.detail2, "Figures/detailedresults.eps"', 'BackgroundColor','none','ContentType','vector')
exportgraphics(plt.HTSlosses, "Figures/losstemp.eps", 'BackgroundColor','none', 'ContentType','vector')
exportgraphics(plt.coolantcomparison, "Figures/coolantcomparison.eps"', 'BackgroundColor','none','ContentType','vector')
exportgraphics(plt.thermalpath, "Figures/thermalpath.eps"', 'BackgroundColor','none','ContentType','vector')
exportgraphics(plt.insulationcomparison, "Figures/insulationcomparison.eps"', 'BackgroundColor','none','ContentType','vector')
exportgraphics(plt.Tgradient, "Figures/Tgradient.eps"', 'BackgroundColor','none','ContentType','vector')