%% run_analysis.m - reproduce the results and regenerate the figures
% Three-phase voltage-source inverter, open loop, sine-triangle PWM.
% Run from this folder. Requires Simulink + Simscape Electrical.

clear; close all; clc;

%% 1. parameters (also used as the model workspace variables)
Vdc  = 400;      % DC bus voltage            [V]
f0   = 50;       % output frequency          [Hz]
fsw  = 5e3;      % switching frequency       [Hz]
m    = 0.9;      % modulation index          [-]
Lf   = 3e-3;     % filter inductance         [H]
Cf   = 20e-6;    % filter capacitance        [F]
Rph  = 20;       % per-phase load resistance [Ohm]
r_par= 0.01;     % series resistance in L/C  [Ohm]  (required by the solver)

%% 2. run the model
mdl = 'three_phase_inverter';
if bdIsLoaded(mdl), close_system(mdl,0); end
load_system(fullfile('model',[mdl '.slx']));

out = sim(mdl);
t   = out.tout;
Va  = out.Va.Data;  Vb = out.Vb.Data;  Vc = out.Vc.Data;

%% 3. metrics (steady state = last 50 ms)
i = t > 0.03;
peakA = max(Va(i));  peakB = max(Vb(i));  peakC = max(Vc(i));
rmsA  = rms(Va(i)-mean(Va(i)));
rmsB  = rms(Vb(i)-mean(Vb(i)));
rmsC  = rms(Vc(i)-mean(Vc(i)));

% spectrum over three whole cycles (60 ms) at 1 us sampling
ts = 0:1e-6:t(end);
vr = interp1(t, Va, ts);
w  = vr(ts >= 0.02);  w = w - mean(w);
N  = numel(w);
Y  = abs(fft(w))/N*2;
f  = (0:N-1)*(1e6/N);
[~,kf] = min(abs(f-50));
fund = Y(kf);
harm = Y(f > 100 & f < 6000);
THD  = 100*norm(harm)/fund;

fprintf('samples              : %d\n', numel(t));
fprintf('phase A peak         : %.1f V\n', peakA);
fprintf('phase B peak         : %.1f V\n', peakB);
fprintf('phase C peak         : %.1f V\n', peakC);
fprintf('phase A rms          : %.1f V\n', rmsA);
fprintf('phase B rms          : %.1f V\n', rmsB);
fprintf('phase C rms          : %.1f V\n', rmsC);
fprintf('line-to-line rms     : %.1f V\n', rmsA*sqrt(3));
fprintf('fundamental (phase)  : %.1f V peak\n', fund);
fprintf('THD (phase voltage)  : %.2f %%\n', THD);
fprintf('expected peak m*Vdc/2: %.1f V\n', m*Vdc/2);

save('results.mat','t','Va','Vb','Vc','peakA','peakB','peakC','rmsA','rmsB','rmsC','fund','THD');

%% 4. figures
% 4.1 model schematic
print(['-s' mdl],'-dpng','-r150',fullfile('figures','01_model_schematic.png'));

% 4.2 start-up, full run
f1 = figure('Color','w');
plot(t*1e3,Va,'b',t*1e3,Vb,'r',t*1e3,Vc,'color',[0.85 0.6 0]);
legend('phase a','phase b','phase c'); grid on
xlabel('time [ms]'); ylabel('phase voltage [V]');
title('Three-phase output, start-up');
exportgraphics(f1,fullfile('figures','02_phase_voltages_startup.png'),'Resolution',150);

% 4.3 steady state zoom
f2 = figure('Color','w');
idx = t > 0.05;
plot(t(idx)*1e3,Va(idx),'b',t(idx)*1e3,Vb(idx),'r',t(idx)*1e3,Vc(idx),'color',[0.85 0.6 0]);
legend('phase a','phase b','phase c'); grid on
xlabel('time [ms]'); ylabel('phase voltage [V]');
title('Steady state, 50 Hz, 120 degrees apart');
exportgraphics(f2,fullfile('figures','03_phase_voltages_steady_state.png'),'Resolution',150);

% 4.4 spectrum
f3 = figure('Color','w');
sel = f <= 5000;
plot(f(sel),Y(sel),'LineWidth',1.1); grid on
xlabel('frequency [Hz]'); ylabel('amplitude [V peak]');
title(sprintf('Phase voltage spectrum, THD = %.2f %%',THD));
xlim([0 5000]);
exportgraphics(f3,fullfile('figures','04_voltage_spectrum.png'),'Resolution',150);

fprintf('figures written to figures/\n');
