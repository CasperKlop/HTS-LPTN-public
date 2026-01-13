function [loss_fig] = PlotLossVSTemp(LPTNdata)
    %PLOTLOSSVSTEMP Plot temperature dependence of losses for each turn

    % ------------------------ Plot settings ----------------------------
    set(0,'defaulttextfontsize',18);
    set(0,'defaultaxesfontsize',10);
    set(0, 'DefaultLineLineWidth', 2);

    set(0,'DefaultFigureColormap',parula);
   
    load(LPTNdata, 'T_HTS', 'Q_HTS')

    loss_fig = figure('Position', [200 200 550 250]);
    loss_fig.Theme = "light";

    plot(T_HTS, Q_HTS(1:7,:), 'LineWidth',2)
    xlabel('Temperature [K]', 'FontSize', 12)
    ylabel('Losses [W]', 'FontSize', 12)
    legend('Turn 1', 'Turn 2', 'Turn 3', 'Turn 4', 'Turn 5', 'Turn 6', 'Turn 7', ...
        'Location','eastoutside', 'Color', '#E0E0E0', 'EdgeColor', '#E0E0E0', 'FontSize', 10)
    %title('Temperature-dependent losses per turn')
    grid on

end