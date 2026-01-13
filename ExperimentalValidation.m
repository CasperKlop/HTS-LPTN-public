% Script to compare experimental data to the LPTN

clear variables

%% ----------------------- Defaults -------------------------------
defaultFigurePosition = [200 200 550 300];

% ------------------------ Plot settings ----------------------------
set(0,'defaulttextfontsize',18);
set(0,'defaultaxesfontsize',13);
set(0, 'DefaultLineLineWidth', 2);

set(0,'DefaultFigureColormap',parula);

%% ----------------- Define folders and models --------------------
mdl = "HTS_LPTN_SlotMockUp";

input_folder = "Validation data";
output_folder = "Validation data";

Tsim = 6000;     
Tquench = 250; % Value for which the case is considered unstable

%% --------------- Set parameters and derive nodes -----------------

param_path = fullfile(input_folder, "params_experimental.mat");
operating_point_path = fullfile(input_folder, "operating_point_experimental.mat");
LPTN_data_path = fullfile(output_folder, "LPTN_data_experimental.mat");

% Define operating point
Set_operating_point(operating_point_path, 'n', 0, 'mdot_cool', 0.007, 'T_cool', 78, ...
    'P_cool', 1, 'n_passes_cool', 2, 'H', 0)

% Derive nodes
Derive_nodes_experimental(param_path, operating_point_path, LPTN_data_path, ...
    "coolant","LH2", "channelShape", "I", "includeThermalBridge", false, "simTime", Tsim);

%% ----------------- Run LPTN for different currents ----------------

% Load experimental data
load(fullfile(output_folder, "ExperimentalResults2.mat"));

% Initialize simIn
simIn = createArray(length(uniqueI), 1, 'Simulink.SimulationInput');

% Loop through cases
for i = 1:length(uniqueI)
    % Initialize sims
    sim_i = Simulink.SimulationInput(mdl);
    sim_i = loadVariablesFromMATFile(sim_i, LPTN_data_path);

    Q_size = size(sim_i.getVariable("Q_HTS"));

    % Apply 50% of the losses to the center, and 50% to the end winding
    sim_i = sim_i.setVariable("Q_HTS", 0.5 * P_HTS(i)/(2 * Q_size(1))...
        * ones(Q_size)); % Two slots
    sim_i = sim_i.setVariable("Q_EW", 0.5 * P_HTS(i)/(4 * Q_size(1)) ...
        * ones(Q_size)); % Two slots, half the end winding

    % Apply half the core losses to the yoke, and half to the teeth
    sim_i = sim_i.setVariable("Q_tooth", Pcore(i)/4); % Two slots
    sim_i = sim_i.setVariable("Q_yoke", Pcore(i)/4); % Two slots

    % Set sim name
    sim_i.UserString = sprintf("I = %d A", uniqueI(i));
    simIn(i) = sim_i;

end

% Run cases
simOut = sim(simIn, 'UseFastRestart','on');

% Set simIn data as UserData (metadata) to the output
simOut = arrayfun(@(x,y) setUserData(x,y), simOut, simIn);

% Get T of Thermal Resistance2 (Turn 1 outside) and Cooling channel A
LPTN_TC0 = zeros(length(simOut), 1);
LPTN_TC1 = zeros(length(simOut), 1);

for i = 1:length(simOut)
    Tseries_TC0 = simOut(i).simlog.Slot.Cooling_channel.A.T.series.values('K');
    LPTN_TC0(i) = Tseries_TC0(end);

    Tseries_TC1 = simOut(i).simlog.Slot.Coilside_L.Thermal_Resistance2.A.T.series.values('K');
    LPTN_TC1(i) = Tseries_TC1(end);
end
%%
% Plot vs found data
comparisonfig = figure;
%comparisonfig.Position(4) = comparisonfig.Position(4)*0.7;
t = tiledlayout(11,1, "TileSpacing","compact");
nexttile([5 1])
plot(uniqueI, P_HTS, 'LineWidth', 2, 'Marker','square', 'Color', [0.9290    0.6940    0.1250], 'MarkerIndices',1:length(uniqueI)-1)
hold on
plot(uniqueI(end), P_HTS(end), '*', 'LineWidth', 1, 'MarkerSize',10, 'Color', [0.9290    0.6940    0.1250])
plot(uniqueI, Pcore, 'LineStyle', '--', 'LineWidth', 2, 'Marker', 'square', 'Color', [0.4940    0.1840    0.5560], 'MarkerIndices',1:length(uniqueI)-1)
plot(uniqueI(end), Pcore(end), '*', 'LineWidth', 1, 'MarkerSize', 10, 'Color', [0.4940    0.1840    0.5560])
xlim([0 18])
set(gca, 'XTickLabel', [])
ylabel('Measured losses [W]')
legend("HTS losses", "", "Core losses", 'Color', '#E0E0E0', 'EdgeColor', '#E0E0E0', 'Location', 'north', 'Fontsize', 12)
grid on

nexttile([6 1])
scatter(uniqueI(1:end-1), [steadyTC0(1:end-1), steadyTC1(1:end-1)], 'LineWidth', 2)
hold on 
set(gca, 'ColorOrderIndex', 1)
plot(uniqueI, [LPTN_TC0, LPTN_TC1], 'LineWidth', 2)
set(gca, 'ColorOrderIndex', 1)
plot(uniqueI(end), [steadyTC0(end), steadyTC1(end)], '*', 'LineWidth', 1, 'MarkerSize', 10)
xlabel("Applied current [A RMS]")
xlim([0 18])
ylabel("Temperature [K]")
ylim([79 90])
legend("Experimental: TC0", "Experimental: TC1", "LPTN: TC0", "LPTN: TC1", 'Color', '#E0E0E0', 'EdgeColor', '#E0E0E0', 'Location', 'east', 'Fontsize', 12)
grid on
box on

exportgraphics(comparisonfig, fullfile(output_folder, "ValidationComparison.eps"), "BackgroundColor","none", "ContentType","vector")