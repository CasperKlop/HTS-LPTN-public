% The main script to run cases for the paper titled 'The Thermal Limits of 
% Superconducting Machines' with C. Klop as main author. 

clear variables

%% ----------------------- Defaults -------------------------------
defaultFigurePosition = [200 200 550 300];

% ------------------------ Plot settings ----------------------------
set(0,'defaulttextfontsize',18);
set(0,'defaultaxesfontsize',11);
set(0, 'DefaultLineLineWidth', 2);

set(0,'DefaultFigureColormap',parula);

%% ----------------- Define folders and models --------------------
mdl = "HTS_LPTN_VariableTurns_Cryostat";

input_folder = "Loading cases beta 17deg";
output_folder = "Loading cases results beta 17deg";

Tsim = 6000;     
Tquench = 250; % Value for which the case is considered unstable

%% ------------------- Run baseline case ----------------------------

param_path = fullfile(output_folder, "baseline_params.mat");
operating_point_path = fullfile(input_folder, "baseline_operating_point_LH2.mat");
LPTN_data_path = fullfile(output_folder, "baseline_LPTN_data.mat");

% Create input file
Set_input_params(fullfile(input_folder, "100_per_cent_inputThermalMod_beta_17deg.MAT"), ...
    param_path)

% Define operating point
Set_operating_point(operating_point_path, 'n', 5000, 'mdot_cool', 0.04, 'T_cool', 22, ...
    'P_cool', 2, 'n_passes_cool', 2, 'H', 0, 'ISA_variation', 'hot');

% Derive nodes
Derive_nodes(param_path, operating_point_path, LPTN_data_path, ...
    "coolant","LH2", "channelShape","I", "includeThermalBridge", true, "simTime", Tsim)

simIn = Simulink.SimulationInput(mdl);
simIn = loadVariablesFromMATFile(simIn, LPTN_data_path);
simIn.UserString = "Baseline LH2";

simOut = sim(simIn);

PlotDetail(simOut)


%% -------------------- Preprocess data ----------------------------

% Define inputs
coolants = ["LH2", "GHe"];
n_scenarios = 1;

% Set operating points
operating_points = fullfile(input_folder, compose("operating_point_%s.mat", coolants));
Set_operating_point(operating_points(1), 'n', 5000, 'mdot_cool', 0.04, 'T_cool', 22, ...
    'P_cool', 2, 'n_passes_cool', 2, 'H', 0, 'ISA_variation', 'hot');
Set_operating_point(operating_points(2), 'n', 5000, 'V_cool', 15, 'T_cool', 25, ...
    'P_cool', 6, 'n_passes_cool', 1, 'H', 0, 'ISA_variation', 'hot');

% Get files from folder and sort
case_input_files = dir(input_folder + "\*.mat");
loading_per_cent = arrayfun(@(x) double(string(regexp(x.name, '(\d+)(?=_per_cent)', 'match'))), case_input_files, 'UniformOutput', false);
[loading_per_cent, idx] = sort(cell2mat(loading_per_cent));

i_0 = 0.0452077; % Baseline current loading
current_loading = i_0 * loading_per_cent;
case_input_files = case_input_files(idx);

% Preallocate variables
n_cases = length(case_input_files);
n_coolants = length(coolants);

[case_name, LPTN_data_path] = deal(strings(n_cases * n_coolants, 1));

% Loop through coolants
for j = 1:n_coolants
    simIn = createArray(n_cases, n_scenarios, 'Simulink.SimulationInput');

    % Loop through cases
    for k = 1:n_cases
        i = k + (j-1)*n_cases;

        case_name(i) = sprintf("%d_per_cent_%s", loading_per_cent(k), coolants(j));
        case_path = fullfile(input_folder, case_input_files(k).name);

        % Create input files
        % Issue: param file gets generated n_coolants times instead of
        % being reused
        param_path = fullfile(output_folder, sprintf("%d_per_cent", loading_per_cent(k)) + "_params.mat");
        Set_input_params(case_path, param_path);

        % Derive nodes
        LPTN_data_path(i) = fullfile(output_folder, case_name(i) + "_LPTN_data.mat");
        Derive_nodes(param_path, operating_points(j), LPTN_data_path(i), ...
             "coolant", coolants(j), "channelShape","I", "includeThermalBridge",true, "simTime",Tsim)

    end

end

%% Run cases

% Loop through coolants
for j = 1:n_coolants
    simIn = createArray(n_cases, n_scenarios, 'Simulink.SimulationInput');

    % Loop through cases
    for k = 1:n_cases
        i = k + (j-1)*n_cases;

        % Create simulation inputs
        sim_i = Simulink.SimulationInput(mdl);
        sim_i = loadVariablesFromMATFile(sim_i, LPTN_data_path(i));
        sim_i.UserString = case_name(i);
    
        simIn(k, 1) = sim_i;

    end

    % Run cases
    % This is a workaround: unlike Simulink, Simscape seems unable to use 
    % fast restart in case of a variant change, so I recompile the model
    % when changing the coolant (and thus variant).
    simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios) = sim(simIn, 'UseFastRestart','off');

    % Set simIn data as UserData (metadata) to the output
    simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios) = ...
        arrayfun(@(x,y) setUserData(x,y), simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios), simIn);

end

resultTable = CompareCases(simOut,output_folder)

%% Plot hotspot temperature and losses for different cases

maxload_LH2 = 132; % Found from separate script
maxload_GHe = 123; % Found from separate script

solved = ones(length(simOut), 1);
solved(resultTable.("Passed all stability tests") ~= 1) = NaN;

T_hotspot = resultTable.("Hotspot [K]") .* solved;
Q_AC = resultTable.("AC losses in slot [W]") .* solved;

% Get isothermal losses
T_HTS = simOut(1).SimulationMetadata.UserData.getVariable("T_HTS");
idx_30 = find(T_HTS == 30);
idx_40 = find(T_HTS == 40);
idx_50 = find(T_HTS == 50);

Q_iso_30 = zeros(length(simOut), 1);
Q_iso_40 = zeros(length(simOut), 1);
Q_iso_50 = zeros(length(simOut), 1);

for i = 1:length(simOut)
    Q_HTS = simOut(i).SimulationMetadata.UserData.getVariable("Q_HTS");
    Q_iso_30(i) = sum(Q_HTS(:, idx_30));
    Q_iso_40(i) = sum(Q_HTS(:, idx_40));
    Q_iso_50(i) = sum(Q_HTS(:, idx_50));
end

quenchIdx_LH2 = find(~isnan(solved(1:length(loading_per_cent))), 1, 'last');
quenchIdx_GHe = find(~isnan(solved(length(loading_per_cent)+1:end)), 1, 'last');

% Plot hotpot
plt.combined = figure(Position=defaultFigurePosition);
plt.combined.Position(4) = plt.combined.Position(4) * 1.3;
t = tiledlayout(20, 1, "TileSpacing", "compact");

ax1 = nexttile([9 1]);

power_density = loading_per_cent./100 .* 25.3;
plot(power_density, T_hotspot(1:length(loading_per_cent)), 'LineWidth', 2)
hold on
plot(power_density, T_hotspot(length(loading_per_cent)+1:end), '--', 'LineWidth', 2)

hold on 
set(gca, 'ColorOrderIndex', 1)
plot(power_density(quenchIdx_LH2), T_hotspot(quenchIdx_LH2), '*', 'MarkerSize', 10, 'LineWidth', 1)
plot(power_density(quenchIdx_GHe), T_hotspot(length(loading_per_cent) + quenchIdx_GHe), '*', 'MarkerSize', 10, 'LineWidth', 1)

oc = orderedcolors("gem");
xline(maxload_LH2 * 25.3/100, '--', 'Eq. 10, LH2', 'Color', oc(1,:), 'LabelVerticalAlignment','bottom')
xline(maxload_GHe * 25.3/100, '--', 'Color', oc(2,:))

xlim([min(power_density), 1.4*25.3])

set(gca, 'XAxisLocation','top')
xlabel('Power Density [kW/kg]')

ylabel('Hotspot temperature [K]')
ylim([30 47])
grid on

nexttile([11 1])
plot(current_loading, Q_AC(1:length(loading_per_cent)), 'LineWidth', 2)
hold on
plot(current_loading, Q_AC(length(loading_per_cent)+1:end), '--', 'LineWidth', 2)

hold on 
set(gca, 'ColorOrderIndex', 1)
plot(current_loading(quenchIdx_LH2), Q_AC(quenchIdx_LH2), '*', 'MarkerSize', 10, 'LineWidth', 1)
plot(current_loading(quenchIdx_GHe), Q_AC(length(loading_per_cent) + quenchIdx_GHe), '*', 'MarkerSize', 10, 'LineWidth', 1)

xline(maxload_LH2 * i_0, '--', 'Color', oc(1,:))
xline(maxload_GHe * i_0, '--', 'Eq. 10, GHe', 'Color', oc(2,:))

plot(current_loading, Q_iso_30(1:length(loading_per_cent)), 'k--', 'LineWidth', 0.75)
plot(current_loading, Q_iso_40(length(loading_per_cent)+1:end), 'k--', 'LineWidth', 0.75)

t30 = text(133*i_0, 33.5, "T_{iso}=30 K", 'FontSize',11);
t30.Rotation = 12;
t40 = text(133*i_0, 55, "T_{iso}=40 K", 'FontSize',11);
t40.Rotation = 19;

xlabel('Current loading relative to I_{c0} [%]')
xlim([i_0*100, 140*i_0])
ylabel('AC losses per slot [W]')
ylim([18 65])
grid on
legend('LH2', 'GHe', 'Color', '#E0E0E0', 'EdgeColor', '#E0E0E0', 'Location', 'northwest', 'Fontsize', 12)

exportgraphics(plt.combined, output_folder + "/Figures/hotspot.eps"', 'BackgroundColor','none','ContentType','vector')


%% SENSITIVITY ANALYSIS

power_density = 25.3/100 * loading_per_cent; % kW/kg

Loss_multiplier = 1.5; % To analyze impact of higher losses, eg due to harmonics

R_variableName = ["R_impreg_h_i", "R_channel"];
Qleak_variableName = "K_FRP_vec";

R_variableDescription = "R HTS - Coolant";
Qleak_variableDescription = "Heat leak";

% Must ascend from worse to better performance
R_variableMultiplier = [0.5 0.66 0.83 1 1.16 1.33 1.5];
Qleak_variableMultiplier = [0.01 0.17 0.33 0.5 0.66 0.83 1 1.16 1.33 1.5];

feasible_loading = zeros(length(R_variableMultiplier), length(Qleak_variableMultiplier), n_coolants);
simOut_stable = createArray(length(R_variableMultiplier), length(Qleak_variableMultiplier), n_coolants, 'Simulink.SimulationOutput');


for j = 1:n_coolants
all_found = false;
k = length(loading_per_cent);

while ~all_found
    % Index of case, including coolant
    i = k + (j-1) * n_cases;

    loading_stable = true;
    m = 1;
    n = 1;
    while loading_stable
        stable = true;
        % Check if case has already been filled in
        if feasible_loading(n,m,j) == 0
            sim_i = Simulink.SimulationInput(mdl);
            sim_i = loadVariablesFromMATFile(sim_i, LPTN_data_path(i));
            
            % Change losses if desired
            for loss_variable = ["Q_HTS", "Q_EW"]
                base_losses = sim_i.getVariable(loss_variable);
                sim_i = sim_i.setVariable(loss_variable, base_losses * Loss_multiplier);
            end
            
            % Update heat leak
            base_Q = sim_i.getVariable(Qleak_variableName);
            sim_i = sim_i.setVariable(Qleak_variableName, base_Q * Qleak_variableMultiplier(m));
    
            % Update thermal resistance
            for subvar_idx = 1:length(R_variableName)
                base_R = sim_i.getVariable(R_variableName(subvar_idx));
                sim_i = sim_i.setVariable(R_variableName(subvar_idx), ...
                    base_R * R_variableMultiplier(n));
            end
    
            % Set name
            sim_i.UserString = sprintf("%d %% loading, %s cooled, %s times %.2f, %s times %.2f", ...
                loading_per_cent(k), ...
                coolants(j), ...
                R_variableDescription, R_variableMultiplier(n), ...
                Qleak_variableDescription, Qleak_variableMultiplier(m));
    
            % Run case
            sim_i = setModelParameter(sim_i, CaptureErrors="on");
            simOut = sim(sim_i, 'UseFastRestart', 'on');
    
            % Set simIn data as UserData (metadata) to the output
            simOut = setUserData(simOut, sim_i);
    
            % Check if case is stable
            stable = isempty(simOut.ErrorMessage);
    
            % If stable, save results 
            if stable 
                simOut_stable(n,m, j) = simOut;
                feasible_loading(n,m, j) = power_density(k);
            end

        end

        % Determine next case
        if n<length(R_variableMultiplier) && stable
            % If stable and not yet at end of n, go to next R
            n = n+1;
        elseif n ~= 1 && m < length(Qleak_variableMultiplier)
            % If unstable, go to next heat leak, unless at the minimum n or end of m
            n = 1;
            m = m+1;        
        else
            % Go to next loading
            loading_stable = false;
        end

    end

    % Turn off fast restart for next loading
    set_param(mdl,FastRestart="off")

    % If all feasible loadings found, lower loadings do not need to be
    % considered. Also end when all loadings are considered
    if all(feasible_loading(:,:,j), "all") || k == 1
        all_found = true;
    else
        k = k-1;
    end

end

end

% Permute dimensions to simulate row-major flattening, then flatten
simOut_stable_perm = permute(simOut_stable, [2 1 3]); % Reorder dimensions: (z, x, y)
simOut_stable_flat = simOut_stable_perm(:);

% Reshape for CompareCases
%simOut_stable_flat = reshape(simOut_stable_j.',[],1);

% CompareCases

%%
if Loss_multiplier == 1
    resultTable_SA = CompareCases(simOut_stable_flat, output_folder, 'MaxLoadingSummary.mat')
else
    resultTable_SA = CompareCases(simOut_stable_flat, output_folder, 'MaxLoadingSummary_higherloss.mat')
end
%%
% Overview of results

Nc = height(resultTable_SA)/2;

LoadingArray = str2double(extractBetween(resultTable_SA.Case, 1, 3))./100;
A_cond = 0.45*0.008*9*14; % Conductor area [cm2]

sprintf(['\t \t \t Min \t Ave \t Max \n' ...
    'Tmax \t LH2 \t %0.1f \t %0.1f \t %0.1f \n', ...
    'Tmax \t GHe \t %0.1f \t %0.1f \t %0.1f \n', ...
    'QAC \t LH2 \t %0.2f \t %0.2f \t %0.2f \n', ...
    'QAC \t GHe \t %0.2f \t %0.2f \t %0.2f \n', ...
    'W/cm3 \t LH2 \t %0.2f \t %0.2f \t %0.2f \n', ...
    'W/cm3 \t GHe \t %0.2f \t %0.2f \t %0.2f \n', ...
    'Qtot \t LH2 \t %0.2f \t %0.2f \t %0.2f\n', ...
    'Qtot \t GHe \t %0.2f \t %0.2f \t %0.2f'], ...
    min(resultTable_SA.("Hotspot [K]")(1:Nc)) , mean(resultTable_SA.("Hotspot [K]")(1:Nc), "omitnan"), max(resultTable_SA.("Hotspot [K]")(1:Nc)), ...
    min(resultTable_SA.("Hotspot [K]")(Nc+1:end)) , mean(resultTable_SA.("Hotspot [K]")(Nc+1:end), "omitnan"), max(resultTable_SA.("Hotspot [K]")(Nc+1:end)), ...
    0.024*min(resultTable_SA.("AC losses in slot [W]")(1:Nc)), 0.024*mean(resultTable_SA.("AC losses in slot [W]")(1:Nc), "omitnan"), 0.024*max(resultTable_SA.("AC losses in slot [W]")(1:Nc)), ...
    0.024*min(resultTable_SA.("AC losses in slot [W]")(Nc+1:end)) , 0.024*mean(resultTable_SA.("AC losses in slot [W]")(Nc+1:end), "omitnan"), 0.024*max(resultTable_SA.("AC losses in slot [W]")(Nc+1:end)), ...
    min(resultTable_SA.("AC losses in slot [W]")(1:Nc) .* LoadingArray(1:Nc)) / (25.1*A_cond), mean(resultTable_SA.("AC losses in slot [W]")(1:Nc) .* LoadingArray(1:Nc), "omitnan") / (25.1*A_cond), max(resultTable_SA.("AC losses in slot [W]")(1:Nc) .* LoadingArray(1:Nc)) / (25.1*A_cond), ...
    min(resultTable_SA.("AC losses in slot [W]")(Nc+1:end) .* LoadingArray(Nc+1:end)) / (25.1*A_cond), mean(resultTable_SA.("AC losses in slot [W]")(Nc+1:end) .* LoadingArray(Nc+1:end), "omitnan") / (25.1*A_cond), max(resultTable_SA.("AC losses in slot [W]")(Nc+1:end) .* LoadingArray(Nc+1:end)) / (25.1*A_cond), ...
    0.024*min(resultTable_SA.("Dissipated loss per slot [W]")(1:Nc)), 0.024*mean(resultTable_SA.("Dissipated loss per slot [W]")(1:Nc), "omitnan"), 0.024*max(resultTable_SA.("Dissipated loss per slot [W]")(1:Nc)), ...
    0.024*min(resultTable_SA.("Dissipated loss per slot [W]")(Nc+1:end)) , 0.024*mean(resultTable_SA.("Dissipated loss per slot [W]")(Nc+1:end), "omitnan"), 0.024*max(resultTable_SA.("Dissipated loss per slot [W]")(Nc+1:end)))

%%
for i = 1:length(simOut_stable_flat)/2
    Twall = simOut_stable_flat(i).simlog.get("Slot/LH2 cooling/A/T").series.values;
    Twall_final(i) = Twall(end);

end

%% Plot results

plt.feasibleloading2 = figure;
t = tiledlayout(2,1, 'TileSpacing', 'Compact');
nexttile
contourf((R_variableMultiplier - 1).*100, (Qleak_variableMultiplier-1).*100, ...
    feasible_loading(:,:,1)', power_density, 'w', 'LineWidth', 1, ...
    'ShowText','on', 'LabelFormat',"%0.1f kW/kg", "FaceAlpha",0.7)

% Create annotations with coolant and max power density
annotation('textbox', [.8 .7 .2 .2], 'String', coolants(1), 'FitBoxToText', 'on', 'LineStyle', 'none', 'FontSize', 17, 'FontWeight','bold')
Pos1 = get(gca, 'Position');
annotation('textarrow', [Pos1(1)+0.05 Pos1(1)], [Pos1(2)+0.047 Pos1(2)+0.009], ...
    'String', sprintf('Max %0.1f kW/kg', feasible_loading(1,1,1)), 'TextBackgroundColor','w', 'FontSize', 11)

% Set colorscale and ticks
clim([min(power_density), max(power_density)])

xticks(25 * floor(min((R_variableMultiplier - 1).*100)/25):25:25 * ceil(max((R_variableMultiplier - 1).*100)/25))
ylim([25 * floor(min((Qleak_variableMultiplier - 1).*100)/25) 25 * ceil(max((Qleak_variableMultiplier - 1).*100)/25)])
yticks(25 * floor(min((Qleak_variableMultiplier - 1).*100)/25):25:25 * ceil(max((Qleak_variableMultiplier - 1).*100)/25))

nexttile
contourf((R_variableMultiplier - 1).*100, (Qleak_variableMultiplier-1).*100, ...
    feasible_loading(:,:,2)', power_density, 'w', 'LineWidth', 1, ...
    'ShowText','on', 'LabelFormat',"%0.1f kW/kg", "FaceAlpha",0.7)

% Create annotations with coolant and max power density
annotation('textbox', [.8 .25 .2 .2], 'String', coolants(2), 'FitBoxToText', 'on', 'LineStyle', 'none', 'FontSize', 17, 'FontWeight','bold')
Pos2 = get(gca, 'Position');
annotation('textarrow', [Pos2(1)+0.05 Pos2(1)], [Pos2(2)+0.061 Pos2(2)+0.014], ...
    'String', sprintf('Max %0.1f kW/kg', feasible_loading(1,1,2)), 'TextBackgroundColor','w', 'FontSize', 11)

% Set colorscale and ticks
clim([min(power_density), max(power_density)])

xticks(25 * floor(min((R_variableMultiplier - 1).*100)/25):25:25 * ceil(max((R_variableMultiplier - 1).*100)/25))
ylim([25 * floor(min((Qleak_variableMultiplier - 1).*100)/25) 25 * ceil(max((Qleak_variableMultiplier - 1).*100)/25)])
yticks(25 * floor(min((Qleak_variableMultiplier - 1).*100)/25):25:25 * ceil(max((Qleak_variableMultiplier - 1).*100)/25))

xlabel(t, 'Relative change in thermal resistance [%]') % Shared x-axis label
ylabel(t, 'Relative change in heat leak [%]') % Shared y-axis label

%%
if Loss_multiplier == 1
    exportgraphics(plt.feasibleloading2, output_folder + "/Figures/feasibleloading.eps"', 'BackgroundColor','none','ContentType','vector')
else
    exportgraphics(plt.feasibleloading2, output_folder + "/Figures/feasibleloading_higherloss.eps"', 'BackgroundColor','none','ContentType','vector')
end

%% TEST SMALL CHANNEL MODEL

Derive_nodes("Loading cases results\100_per_cent_params.mat", operating_points(1), "Loading cases results\100_per_cent_LH2_SmallChannel_LPTN_data.mat",...
    "coolant","LH2", "channelShape","Local", includeThermalBridge=true, simTime=Tsim)
