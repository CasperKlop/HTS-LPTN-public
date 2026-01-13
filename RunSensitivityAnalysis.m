function [sensitivityData,out] = RunSensitivityAnalysis(mdl, MATdata, variableName, variableDescription, variableMultipliers, FastRestart)
%RUNSENSITIVITYANALYSIS Run sensitivity analysis based on provided
%parameters

sensitivityData = table(variableName, variableMultipliers, ...
    variableDescription);

sensitivityData.variableVariation = (sensitivityData.variableMultipliers - 1).*100;
simIn = createArray(height(sensitivityData), length(sensitivityData(1,:).variableMultipliers), ...
    'Simulink.SimulationInput');

for i = 1:height(sensitivityData)
    for j = 1:length(sensitivityData(i,:).variableMultipliers)
        sim_i = Simulink.SimulationInput(mdl);
        sim_i = loadVariablesFromMATFile(sim_i, MATdata);

        sub_variables = split(sensitivityData(i,:).variableName);

        for k = 1:length(sub_variables)
            base_param = sim_i.getVariable(sub_variables(k));
            sim_i = sim_i.setVariable(sub_variables(k), ...
                base_param * sensitivityData(i,:).variableMultipliers(j));
        end
        simIn(i,j) = sim_i;
        simIn(i,j).UserString = sensitivityData(i,:).variableDescription + ...
            " times " + sensitivityData(i,:).variableMultipliers(j);
    end
end

% Fast restart can be used if the variable is run-time configurable
out = sim(simIn, 'UseFastRestart', FastRestart);

% Set simIn data as UserData (metadata) to the output
out = arrayfun(@(x,y) setUserData(x,y), out, simIn);

end