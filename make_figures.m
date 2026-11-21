%% make_figures.m - regenerate the figures from results.mat (no simulation)
% Run run_analysis.m first, or supply results.mat.
clear; close all; clc;
load('results.mat');

c = {[0 0.447 0.741], [0.850 0.325 0.098], [0.929 0.694 0.125]};   % blue, red, yellow

%% 02 - start-up
f1 = figure('Color','w');
h = gobjects(1,3);
h(1) = plot(t*1e3, Va, 'LineWidth', 1.0); hold on
h(2) = plot(t*1e3, Vb, 'LineWidth', 1.0);
h(3) = plot(t*1e3, Vc, 'LineWidth', 1.0);
for k = 1:3, h(k).Color = c{k}; end
legend(h, {'phase a','phase b','phase c'}, 'Location','southeast'); grid on
xlabel('time [ms]'); ylabel('phase voltage [V]');
title('Three-phase output, start-up');
exportgraphics(f1,'figures/02_phase_voltages_startup.png','Resolution',150);

%% 03 - steady state
f2 = figure('Color','w');
idx = t > 0.05;
h = gobjects(1,3);
h(1) = plot(t(idx)*1e3, Va(idx), 'LineWidth', 1.0); hold on
h(2) = plot(t(idx)*1e3, Vb(idx), 'LineWidth', 1.0);
h(3) = plot(t(idx)*1e3, Vc(idx), 'LineWidth', 1.0);
for k = 1:3, h(k).Color = c{k}; end
legend(h, {'phase a','phase b','phase c'}, 'Location','southeast'); grid on
xlabel('time [ms]'); ylabel('phase voltage [V]');
title('Steady state: 50 Hz, 120 degrees apart, THD 0.72 %');
exportgraphics(f2,'figures/03_phase_voltages_steady_state.png','Resolution',150);

%% 04 - spectrum, log scale so the harmonics are visible
ts = 0:1e-6:t(end);
vr = interp1(t, Va, ts);
w  = vr(ts >= 0.02);  w = w - mean(w);
N  = numel(w);
Y  = abs(fft(w))/N*2;
f  = (0:N-1)*(1e6/N);
sel = f <= 5000;
f4 = figure('Color','w');
semilogy(f(sel), Y(sel), 'LineWidth', 1.0, 'Color', c{1}); grid on
xlabel('frequency [Hz]'); ylabel('amplitude [V peak], log scale');
title(sprintf('Phase voltage spectrum: fundamental %.1f V, THD %.2f %%', fund, THD));
xlim([0 5000]); ylim([1e-3 300]);
exportgraphics(f4,'figures/04_voltage_spectrum.png','Resolution',150);

%% 01 - model schematic with block names visible (does not modify the model file)
mdl = 'three_phase_inverter';
if bdIsLoaded(mdl), close_system(mdl,0); end
load_system('model/three_phase_inverter.slx');
b = find_system(mdl,'SearchDepth',1,'Type','Block');
for k = 1:numel(b)
    try, set_param(b{k},'ShowName','on'); catch, end
end
print(['-s' mdl],'-dpng','-r150','figures/01_model_schematic.png');
close_system(mdl,0);          % discard the display-only change

fprintf('figures regenerated\n');
