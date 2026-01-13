% Main script to obtain the results for the paper 'LH2 Cooling Penalties 
% for Superconducting Motors in a Hydrogen-Powered Regional Aircraft',
% published in IEEE TTE with C. Hartmann as main author. 

clear variables

%% ----------------------- Defaults -------------------------------

% ------------------------ Plot settings ----------------------------
set(0,'defaulttextfontsize',18);
set(0,'defaultaxesfontsize',11);
set(0, 'DefaultLineLineWidth', 2);

set(0,'DefaultFigureColormap',parula);


%%

% Define folders and models
mdl = "HTS_LPTN_VariableTurns_Cryostat";

input_folder = "Cases Christian";
output_folder = "Processed data Christian";

% Define inputs
coolants = ["LH2", "GHe"];
n_scenarios = 3;

% Set operating points
operating_points = fullfile(output_folder, compose("operating_point_%s.mat", coolants));
Set_operating_point(operating_points(1), 'n', 5000, 'mdot_cool', 0.04, 'T_cool', 22, ...
    'P_cool', 2, 'n_passes_cool', 2, 'H', 0, 'ISA_variation', 'hot');
Set_operating_point(operating_points(2), 'n', 5000, 'V_cool', 15, 'T_cool', 25, ...
    'P_cool', 6, 'n_passes_cool', 1, 'H', 0, 'ISA_variation', 'hot');

Tsim = 6000;     
Tquench = 250; % Value for which the case is considered unstable

% Get files from folder and sort
case_input_files = dir(input_folder + "\*.mat");
case_numbers = arrayfun(@(x) double(string(regexp(x.name, '(?<=case)(\d+)', 'match'))), case_input_files, 'UniformOutput', false);
[case_numbers, idx] = sort(cell2mat(case_numbers));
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

        case_name(i) = sprintf("case_%d_%s", case_numbers(k), coolants(j));
        case_path = fullfile(input_folder, case_input_files(k).name);
    
        % Create input files
        % Issue: param file gets generated n_coolants times instead of
        % being reused
        param_path = fullfile(output_folder, sprintf("case_%d", case_numbers(k)) + "_params.mat");
        Set_input_params(case_path, param_path);
    
        % Derive nodes
        LPTN_data_path(i) = fullfile(output_folder, case_name(i) + "_LPTN_data.mat");
        Derive_nodes(param_path, operating_points(j), LPTN_data_path(i), ...
             "coolant", coolants(j), "channelShape","I", "includeThermalBridge",true, "simTime",Tsim)
    
        % Create simulation inputs
        sim_i = Simulink.SimulationInput(mdl);
        sim_i = loadVariablesFromMATFile(sim_i, LPTN_data_path(i));
        sim_i.UserString = case_name(i);
    
        simIn(k, 1) = sim_i;
    
        % Run same case for different scenarios
        % Load step
        sim_i_loadstep = Simulink.SimulationInput(mdl);
        sim_i_loadstep = loadVariablesFromMATFile(sim_i_loadstep, LPTN_data_path(i));
        sim_i_loadstep.UserString = case_name(i) + ", 50% load step";
    
        Q_dist_loadstep = 0.5 * sim_i_loadstep.getVariable("Q_HTS");
        sim_i_loadstep = sim_i_loadstep.setVariable("Q_disturbance", Q_dist_loadstep);
        sim_i_loadstep = sim_i_loadstep.setVariable("t_disturbance", 5000);
        sim_i_loadstep = sim_i_loadstep.setVariable("dt_disturbance", 10);
        
        simIn(k,2) = sim_i_loadstep;
    
        % Fault
        sim_i_fault = Simulink.SimulationInput(mdl);
        sim_i_fault = loadVariablesFromMATFile(sim_i_fault, LPTN_data_path(i));
        sim_i_fault.UserString = case_name(i) + ", 50 ms fault in turn 1";
    
        load(case_path, "P_Cu_fault");
        
        Q_dist_fault = zeros(size(sim_i_fault.getVariable("Q_HTS")));
        Q_dist_fault(1, :) = P_Cu_fault;
    
        sim_i_fault = sim_i_fault.setVariable("Q_disturbance", Q_dist_fault);
        sim_i_fault = sim_i_fault.setVariable("t_disturbance", 5000);
        sim_i_fault = sim_i_fault.setVariable("dt_disturbance", 0.05);
        
        simIn(k,3) = sim_i_fault;
    end

    % Run cases
    % This is a workaround: unlike Simulink, Simscape seems unable to use 
    % fast restart in case of a variant change, so I recompile the model
    % when changing the coolant (and thus variant). 
    simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios) = sim(simIn, 'UseFastRestart','on');

    % Set simIn data as UserData (metadata) to the output
    simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios) = ...
        arrayfun(@(x,y) setUserData(x,y), simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios), simIn);

end

%% Compare cases
resultTable = CompareCases(simOut,output_folder)

%% Plot example response to disturbances
simOut_Case14 = simOut(24,:); % Unstable case
simOut_Case12 = simOut(30,:); % Stable case

T_LoadStep_Case14 = getCoilTemperatures(simOut_Case14(2));
T_Fault_Case14 = getCoilTemperatures(simOut_Case14(3));

T_LoadStep_Case12 = getCoilTemperatures(simOut_Case12(2));
T_Fault_Case12 = getCoilTemperatures(simOut_Case12(3));

plt.disturbance = figure;
plt.disturbance.Position(4) = plt.disturbance.Position(4)*0.7;
tiledlayout('horizontal')
nexttile
plot(simOut_Case12(2).tout, T_LoadStep_Case12(:,1), 'LineWidth', 2)
hold on
plot(simOut_Case14(2).tout, T_LoadStep_Case14(:,1), 'LineWidth', 2, 'LineStyle', '--')
xlabel('Time [s]')
xlim([4995 5020])
ylabel('Temperature [K]')
ylim([20 180])
title('Response to load step')
xline(5000, '--','HandleVisibility','off')
legend('Case 12', 'Case 14')


nexttile
plot(simOut_Case12(3).tout, T_Fault_Case12(:,1), 'LineWidth', 2)
hold on
plot(simOut_Case14(3).tout, T_Fault_Case14(:,1), 'LineWidth', 2, 'LineStyle', '--')
xlabel('Time [s]')
xlim([4999.8 5000.4])
ylabel('Temperature [K]')
ylim([20 180])
title('Response to fault')
xline(5000, '--','HandleVisibility','off')
legend('Case 12', 'Case 14', 'Location','northwest')

exportgraphics(plt.disturbance, 'Figures/DisturbanceResponse.eps', 'BackgroundColor','none','ContentType','vector')


%% REDUCED POWER CASES

% Define folders and models
mdl = "HTS_LPTN_VariableTurns_Cryostat";
%mdl = "HTS_LPTN_VariableTurns";

input_folder = "Cases Christian - Reduced Power";
output_folder = "Processed data Christian - Reduced Power";

% Define inputs
coolants = ["LH2", "GHe"];
n_scenarios = 1;

% Set operating points
operating_points = fullfile(output_folder, compose("operating_point_%s.mat", coolants));
Set_operating_point(operating_points(1), 'n', 1400, 'mdot_cool', 0.00187, 'T_cool', 22, ...
    'P_cool', 2, 'n_passes_cool', 2, 'H', 0, 'ISA_variation', 'hot');
Set_operating_point(operating_points(2), 'n', 1400, 'V_cool', 15, 'T_cool', 25, ...
    'P_cool', 6, 'n_passes_cool', 1, 'H', 0, 'ISA_variation', 'hot');

Tsim = 6000;     
Tquench = 250; % Value for which the case is considered unstable

% Get files from folder and sort
case_input_files = dir(input_folder + "\*.mat");
case_numbers = arrayfun(@(x) double(string(regexp(x.name, '(?<=case)(\d+)', 'match'))), case_input_files, 'UniformOutput', false);
[case_numbers, idx] = sort(cell2mat(case_numbers));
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

        case_name(i) = sprintf("case_%d_%s", case_numbers(k), coolants(j));
        case_path = fullfile(input_folder, case_input_files(k).name);
    
        % Create input files
        % Issue: param file gets generated n_coolants times instead of
        % being reused
        param_path = fullfile(output_folder, sprintf("case_%d", case_numbers(k)) + "_params.mat");
        Set_input_params(case_path, param_path);
    
        % Derive nodes
        LPTN_data_path(i) = fullfile(output_folder, case_name(i) + "_LPTN_data.mat");
        Derive_nodes(param_path, operating_points(j), LPTN_data_path(i), ...
             "coolant", coolants(j), "channelShape","I", "includeThermalBridge",true, "simTime",Tsim)
    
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
    simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios) = sim(simIn, 'UseFastRestart','on');

    % Set simIn data as UserData (metadata) to the output
    simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios) = ...
        arrayfun(@(x,y) setUserData(x,y), simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios), simIn);

end

%% Compare cases

resultTable_ReducedPower = CompareCases(simOut,output_folder)

%% Determine minimum coolant requirement

mdl = "HTS_LPTN_VariableTurns_Cryostat";
nodevalues = "Power Curve - minimum coolant - Processed data\case_8_10percent_LH2_LPTN_data.mat";

output_folder = "Coolant Requirement";

Tsim = 6000;     
Tquench = 250; % Value for which the case is considered unstable

% Run reference case first
simInRef = Simulink.SimulationInput(mdl);
simInRef = loadVariablesFromMATFile(simInRef, nodevalues);
simInRef = setModelParameter(simInRef, CaptureErrors="on");
outRef = sim(simInRef);

[coil_temperaturesRef, turn_IDs] = getCoilTemperatures(outRef);
finalTRef = coil_temperaturesRef(end,:);
TmaxRef = max(finalTRef);

variableName = ["V_cool";
    "r_cryostatsupport"];

variableDescription = ["Coolant velocity";
    "Support area ratio{\it r}"];

variableMultipliers = [1 1.5 2 2.5 3 3.5 4;
    0.25 0.4 0.5 0.6 0.85 1 1.5];

[sensitivityData, simOut] = RunSensitivityAnalysis(mdl, nodevalues, variableName, variableDescription, variableMultipliers, 'on');

finalT = zeros(size(simOut));
% Compare cases
for i = 1:height(simOut)
    for j = 1:width(simOut)
        [coil_temperatures, ~] = getCoilTemperatures(simOut(i,j));
        finalT(i,j) = max(coil_temperatures(end,:));
    end
end

% Plot results
plt.sensitivity = figure;
plt.sensitivity.Position(4) = plt.sensitivity.Position(4)/1.3;
plot(sensitivityData.variableVariation.', finalT.')
ax = gca;
ax.LineStyleOrder = ["-o", "-s", "-d", "-^", "-v", "->", "-<"];
ax.LineStyleCyclingMethod = 'withcolor';
hold on
plot(0,TmaxRef,'-ok', 'MarkerFaceColor','k', 'MarkerSize', 8)
annotation("textbox", [0.25 0.63 0.22 0.1], "String", {"Baseline", "model"}, 'FontSize', 14, 'BackgroundColor','white', 'FitBoxToText','on')
hold off
xlabel('Relative change in variable [%]')
ylabel('Armature hotspot temperature [K]')
legend(sensitivityData.variableDescription, 'Location','northeast')
grid on 
plt.sensitivity.Theme = "light";

exportgraphics(plt.sensitivity, output_folder + "/CoolantRequirement.eps"', 'BackgroundColor','none','ContentType','vector')

% Compare cases
resultTable_CoolantRequirement = CompareCases(simOut(:), output_folder)

%% Analyze power curve

% Define folders and models
mdl = "HTS_LPTN_VariableTurns_Cryostat";
%mdl = "HTS_LPTN_VariableTurns";

input_folder = "Power Curve";
output_folder = "Power Curve - Pocessed data";

% Define inputs
coolants = ["LH2", "GHe"];
n_scenarios = 1;

Tsim = 6000;     
Tquench = 250; % Value for which the case is considered unstable

% Get files from folder and sort
case_input_files = dir(input_folder + "\*.mat");
case_numbers = arrayfun(@(x) double(string(regexp(x.name, '(?<=case)(\d+)', 'match'))), case_input_files, 'UniformOutput', false);
power_levels = arrayfun(@(x) double(string(regexp(x.name, '(?<=pow_)(\d+)', 'match'))), case_input_files, 'UniformOutput', false);
[case_numbers, ~] = sort(cell2mat(case_numbers));
[power_levels, idx] = sort(cell2mat(power_levels));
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

        case_name(i) = sprintf("case_%d_%dpercent_%s", case_numbers(k), power_levels(k), coolants(j));
        case_path = fullfile(input_folder, case_input_files(k).name);
    
        % Create input files
        % Issue: param file gets generated n_coolants times instead of
        % being reused
        param_path = fullfile(output_folder, sprintf("case_%d_%dpercent", case_numbers(k), power_levels(k)) + "_params.mat");
        Set_input_params(case_path, param_path)

        % Set operating point
        op_params = load(param_path, "n", "P");
        operating_point_path = fullfile(output_folder, sprintf("operating_point_%d_%dpercent_%s.mat", ...
            case_numbers(k), power_levels(k), coolants(j)));

        if j == 1
            Set_operating_point(operating_point_path, 'n', op_params.n, 'mdot_cool', 0.04, 'T_cool', 22, ...
                'P_cool', 2, 'n_passes_cool', 2, 'H', 0, 'ISA_variation', 'hot'); % mdot calculated from HHV of H2 and efficiency
        elseif j == 2
            Set_operating_point(operating_point_path, 'n', op_params.n, 'V_cool', 15, 'T_cool', 25, ...
            'P_cool', 6, 'n_passes_cool', 1, 'H', 0, 'ISA_variation', 'hot');
        end

        % Derive nodes
        LPTN_data_path(i) = fullfile(output_folder, case_name(i) + "_LPTN_data.mat");
        Derive_nodes(param_path, operating_point_path, LPTN_data_path(i), ...
             "coolant", coolants(j), "channelShape","I", "includeThermalBridge",true, "simTime",Tsim)
    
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
    simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios) = sim(simIn, 'UseFastRestart','on');

    % Set simIn data as UserData (metadata) to the output
    simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios) = ...
        arrayfun(@(x,y) setUserData(x,y), simOut((j-1) * n_cases + 1 : j*n_cases, 1:n_scenarios), simIn);

end

% Compare cases
resultTable_PowerCurve = CompareCases(simOut,output_folder)

%% Analyze power curve - minimum coolant requirement

% Define folders and models
mdl = "HTS_LPTN_VariableTurns_Cryostat";
%mdl = "HTS_LPTN_VariableTurns";

input_folder = "Power Curve - minimum coolant";
output_folder = "Power Curve - minimum coolant - Processed data";

% Define inputs
coolant = "LH2";
n_scenarios = 3;

Tsim = 6000;     
Tquench = 70; % Value for which the case is considered unstable

% Get files from folder and sort
case_input_files = dir(input_folder + "\*.mat");
case_numbers = arrayfun(@(x) double(string(regexp(x.name, '(?<=case)(\d+)', 'match'))), case_input_files, 'UniformOutput', false);
power_levels = arrayfun(@(x) double(string(regexp(x.name, '(?<=pow_)(\d+)', 'match'))), case_input_files, 'UniformOutput', false);
[case_numbers, ~] = sort(cell2mat(case_numbers));
[power_levels, idx] = sort(cell2mat(power_levels));
case_input_files = case_input_files(idx);

% Preallocate variables
n_cases = length(case_input_files);
n_coolants = 1;

[case_name, LPTN_data_path] = deal(strings(n_cases * n_coolants, 1));

simIn = createArray(n_cases, n_scenarios, 'Simulink.SimulationInput');

% Loop through cases
for k = 1:n_cases
    i = k;

    case_name(i) = sprintf("case_%d_%dpercent_%s", case_numbers(k), power_levels(k), coolant);
    case_path = fullfile(input_folder, case_input_files(k).name);

    % Create input files
    % Issue: param file gets generated n_coolants times instead of
    % being reused
    param_path = fullfile(output_folder, sprintf("case_%d_%dpercent", case_numbers(k), power_levels(k)) + "_params.mat");
    Set_input_params(case_path, param_path)

    % Set operating point
    op_params = load(param_path, "n", "P");
    operating_point_path = fullfile(output_folder, sprintf("operating_point_%d_%dpercent_%s.mat", ...
        case_numbers(k), power_levels(k), coolant));

    stable = true;
    mdot_coolant_min = max(op_params.P/55000000, 0.012); % mdot calculated from HHV of H2 and efficiency

    while stable == true
        Set_operating_point(operating_point_path, 'n', op_params.n, 'mdot_cool', mdot_coolant_min, 'T_cool', 22, ...
            'P_cool', 2, 'n_passes_cool', 2, 'H', 0, 'ISA_variation', 'hot');
      
        % Derive nodes
        LPTN_data_path(i) = fullfile(output_folder, case_name(i) + "_LPTN_data.mat");
        Derive_nodes(param_path, operating_point_path, LPTN_data_path(i), ...
             "coolant", coolant, "channelShape","I", "includeThermalBridge",true, "simTime",Tsim)
        
        % Create simulation inputs
        sim_i = Simulink.SimulationInput(mdl);
        sim_i = loadVariablesFromMATFile(sim_i, LPTN_data_path(i));
        sim_i.UserString = case_name(i);
    
        simIn(k, 1) = sim_i;
    
        % Run same case for different scenarios
        % Load step
        sim_i_loadstep = Simulink.SimulationInput(mdl);
        sim_i_loadstep = loadVariablesFromMATFile(sim_i_loadstep, LPTN_data_path(i));
        sim_i_loadstep.UserString = case_name(i) + ", 50% load step";
    
        Q_dist_loadstep = 0.5 * sim_i_loadstep.getVariable("Q_HTS");
        sim_i_loadstep = sim_i_loadstep.setVariable("Q_disturbance", Q_dist_loadstep);
        sim_i_loadstep = sim_i_loadstep.setVariable("t_disturbance", 5000);
        sim_i_loadstep = sim_i_loadstep.setVariable("dt_disturbance", 5);
        
        simIn(k,2) = sim_i_loadstep;
    
        % Fault
        sim_i_fault = Simulink.SimulationInput(mdl);
        sim_i_fault = loadVariablesFromMATFile(sim_i_fault, LPTN_data_path(i));
        sim_i_fault.UserString = case_name(i) + ", 50 ms fault in turn 1";
    
        load(case_path, "P_Cu_fault");
        
        Q_dist_fault = zeros(size(sim_i_fault.getVariable("Q_HTS")));
        Q_dist_fault(1, :) = P_Cu_fault;
    
        sim_i_fault = sim_i_fault.setVariable("Q_disturbance", Q_dist_fault);
        sim_i_fault = sim_i_fault.setVariable("t_disturbance", 5000);
        sim_i_fault = sim_i_fault.setVariable("dt_disturbance", 0.05);
        
        simIn(k,3) = sim_i_fault;
    
        % Run cases
        simOut_case = sim(simIn(k, 1:n_scenarios), 'UseFastRestart','on');
    
        % Set simIn data as UserData (metadata) to the output
        simOut_case = arrayfun(@(x,y) setUserData(x,y), simOut_case, simIn(k, 1:n_scenarios));
    
        % Analyze case
        resultTable_case = CompareCases(simOut_case, output_folder);
    
        if resultTable_case.("Passed all stability tests")
            % Stable, reduce coolant velocity in next iteration
            mdot_coolant_min = mdot_coolant_min * 0.95;
            % Save to simOut_final 
            simOut(k, 1:n_scenarios) = simOut_case;
        else
            % Unstable, end iteration
            stable = false;
        end
    end

end

% Compare final cases
resultTable_PowerCurve = CompareCases(simOut,output_folder)