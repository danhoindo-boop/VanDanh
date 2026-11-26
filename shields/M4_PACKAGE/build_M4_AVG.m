%% BUILD_M4_AVG - CHUONG 4 / MO HINH TOAN HE MUC TRUNG BINH
% 15 kW, 220 V, 50 Hz, 4 poles, n_ref 1440 rpm.
% IMPORTANT: This is NOT a switching/Simscape physical model.
% It cannot verify IGBT current, capacitor ripple, two-winding induction
% motor transients, thermal limits, dead time, or boost inductor current.
% Requires MATLAB + Simulink. No external SLX required.
clc;
model = 'M4_AVG_15kW';
if bdIsLoaded(model), close_system(model,0); end
outdir = fileparts(mfilename('fullpath'));
if isempty(outdir), outdir = pwd; end

%% Parameters following CHUONG 2-4
Pnom=15000; Vac=220; f=50; poles=4; ns=120*f/poles;
nrated=1440; J=0.45; B=0.010; Vdc_target=400;
ma=220*sqrt(2)/Vdc_target; % 0.77781746
wbase=nrated*2*pi/60;
Tnom=Pnom/wbase;
Kt=(Tnom+B*wbase)/(ns-nrated); % effective slip torque gain
% IMPORTANT: Kt is phenomenological, NOT a verified two-winding model.
% POWER/LOAD SCHEDULE, shifted 8 s to allow no-load startup:
% 0-8s: no load; 8-908:12kW; 908-2108:10kW; 2108-3908:7kW;
% 3908-4808:15kW; 4808-5108:10kW.
t_load=[0; 8; 908; 2108; 3908; 4808; 5108];
P_load=[0; 12000; 10000; 7000; 15000; 10000; 10000];
load_command=timeseries(P_load,t_load);
load_command=setinterpmethod(load_command,'zoh');
assignin('base','load_command',load_command);
assignin('base','M4_parameters',struct('Vac',Vac,'f',f,'poles',poles,...
    'Pnom',Pnom,'J',J,'B',B,'ma',ma,'Vdc_target',Vdc_target,...
    'Cr',440e-6,'Cs',730e-6,'Lboost',470e-6,'Cdc',8200e-6,...
    'f_boost',20000,'f_spwm',10000,'dead_time',2e-6,...
    'Tnom',Tnom,'Kt',Kt));

new_system(model); open_system(model);
set_param(model,'Solver','ode23t','StopTime','5108','MaxStep','0.5',...
    'RelTol','1e-5','AbsTol','1e-7','SaveOutput','on');

% Main physical-flow labels (AVERAGED equivalent, not switched elements)
blk(model,'simulink/Sources/Constant','AC_220Vrms', [30 105 125 145], 'Value','220');
blk(model,'simulink/Math Operations/Gain','Rectifier_AVG', [170 105 275 145],...
    'Gain','2*sqrt(2)/pi'); % ideal full-wave average 198 V
blk(model,'simulink/Math Operations/Gain','Boost_ideal_D', [320 105 420 145],...
    'Gain','400/(220*2*sqrt(2)/pi)'); % nominal ideal conversion ratio
blk(model,'simulink/Continuous/Transfer Fcn','DC_link_AVG', [465 105 570 145],...
    'Numerator','[1]','Denominator','[0.08 1]'); % ideal closed-loop 80ms
blk(model,'simulink/Math Operations/Gain','Hbridge_SPWM_AVG', [615 105 745 145],...
    'Gain',sprintf('%.16g/sqrt(2)',ma)); % ideal fundamental Vrms
blk(model,'simulink/Math Operations/Gain','Voltage_ratio', [790 105 875 145],...
    'Gain','1/220');
blk(model,'simulink/Math Operations/Math Function','Voltage_squared', [915 105 995 145],...
    'Operator','square');

% Motor effective slip torque, inertial shaft dynamics
blk(model,'simulink/Sources/Constant','Sync_speed_rpm', [450 255 550 295], 'Value','1500');
blk(model,'simulink/Math Operations/Sum','Slip_rpm', [625 255 665 305], 'Inputs','+-');
blk(model,'simulink/Math Operations/Gain','Slip_to_torque', [705 260 805 300],...
    'Gain',num2str(Kt,16));
blk(model,'simulink/Math Operations/Product','Motor_voltage_effect', [1040 245 1090 305]);
blk(model,'simulink/Discontinuities/Saturation','Torque_limit', [1135 265 1240 305],...
    'UpperLimit','250','LowerLimit','0');

blk(model,'simulink/Sources/From Workspace','Five_stage_load', [440 440 570 480],...
    'VariableName','load_command','Interpolate','off');
blk(model,'simulink/Math Operations/Gain','Power_to_load_torque', [620 440 755 480],...
    'Gain',sprintf('1/%.16g',wbase));
blk(model,'simulink/Math Operations/Sum','Net_torque', [1300 300 1340 375],...
    'Inputs','+--');
blk(model,'simulink/Math Operations/Gain','Inverse_inertia', [1375 315 1465 355],...
    'Gain','1/0.45');
blk(model,'simulink/Continuous/Integrator','Shaft_omega_rad_s', [1505 315 1550 355],...
    'InitialCondition','0');
blk(model,'simulink/Math Operations/Gain','Omega_to_rpm', [1590 315 1695 355],...
    'Gain','60/(2*pi)');
blk(model,'simulink/Math Operations/Gain','Viscous_friction', [1600 425 1695 465],...
    'Gain','0.010');

% Speed-dependent capacitor cutoff FLAG only, not capacitor electric circuit.
blk(model,'simulink/Logic and Bit Operations/Compare To Constant','Cs_disconnected_flag',...
    [1740 315 1885 355],'const','1080','relop','>=');

% Compare/protection monitoring: NOT a trip actuator in this average model
blk(model,'simulink/Logic and Bit Operations/Compare To Constant','DC_Overvoltage_flag',...
    [630 35 775 75],'const','440','relop','>');

blk(model,'simulink/Signal Routing/Mux','Scope_signals', [1810 495 1835 660],...
    'Inputs','5');
blk(model,'simulink/Sinks/Scope','Scope_M4', [1890 535 1955 590]);
blk(model,'simulink/Sinks/To Workspace','log_speed_rpm', [1760 390 1900 420],...
    'VariableName','m4_speed_rpm','SaveFormat','Timeseries');
blk(model,'simulink/Sinks/To Workspace','log_Vdc', [635 160 755 190],...
    'VariableName','m4_Vdc','SaveFormat','Timeseries');
blk(model,'simulink/Sinks/To Workspace','log_Te', [1150 195 1260 225],...
    'VariableName','m4_Te','SaveFormat','Timeseries');
blk(model,'simulink/Sinks/To Workspace','log_Tload', [785 440 900 470],...
    'VariableName','m4_Tload','SaveFormat','Timeseries');
blk(model,'simulink/Sinks/To Workspace','log_Pload', [610 515 740 545],...
    'VariableName','m4_Pload','SaveFormat','Timeseries');

% Connections
wire(model,'AC_220Vrms/1','Rectifier_AVG/1');
wire(model,'Rectifier_AVG/1','Boost_ideal_D/1');
wire(model,'Boost_ideal_D/1','DC_link_AVG/1');
wire(model,'DC_link_AVG/1','Hbridge_SPWM_AVG/1');
wire(model,'DC_link_AVG/1','log_Vdc/1');
wire(model,'DC_link_AVG/1','DC_Overvoltage_flag/1');
wire(model,'Hbridge_SPWM_AVG/1','Voltage_ratio/1');
wire(model,'Voltage_ratio/1','Voltage_squared/1');
wire(model,'Voltage_squared/1','Motor_voltage_effect/2');
wire(model,'Sync_speed_rpm/1','Slip_rpm/1');
wire(model,'Omega_to_rpm/1','Slip_rpm/2');
wire(model,'Slip_rpm/1','Slip_to_torque/1');
wire(model,'Slip_to_torque/1','Motor_voltage_effect/1');
wire(model,'Motor_voltage_effect/1','Torque_limit/1');
wire(model,'Torque_limit/1','Net_torque/1');
wire(model,'Torque_limit/1','log_Te/1');
wire(model,'Five_stage_load/1','Power_to_load_torque/1');
wire(model,'Five_stage_load/1','log_Pload/1');
wire(model,'Power_to_load_torque/1','Net_torque/2');
wire(model,'Power_to_load_torque/1','log_Tload/1');
wire(model,'Net_torque/1','Inverse_inertia/1');
wire(model,'Inverse_inertia/1','Shaft_omega_rad_s/1');
wire(model,'Shaft_omega_rad_s/1','Omega_to_rpm/1');
wire(model,'Shaft_omega_rad_s/1','Viscous_friction/1');
wire(model,'Viscous_friction/1','Net_torque/3');
wire(model,'Omega_to_rpm/1','log_speed_rpm/1');
wire(model,'Omega_to_rpm/1','Cs_disconnected_flag/1');
wire(model,'Omega_to_rpm/1','Scope_signals/1');
wire(model,'DC_link_AVG/1','Scope_signals/2');
wire(model,'Torque_limit/1','Scope_signals/3');
wire(model,'Power_to_load_torque/1','Scope_signals/4');
wire(model,'Five_stage_load/1','Scope_signals/5');
wire(model,'Scope_signals/1','Scope_M4/1');

% A documentation block inside model, always visible in Simulink:
annotation=sprintf(['M4 AVERAGED MODEL - NOT A PHYSICAL IGBT/PSC SIMULATION.\\n'...
    'rectifier/boost/DC link/H-bridge are ideal averaged approximations.\\n'...
    'motor is an effective slip-torque law, NOT a validated 2-winding PSC motor.\\n'...
    'Cs flag is speed logic only, NOT electrical capacitor disconnection.\\n'...
    '5108s includes 8s no-load startup + 5100s five-stage load.']);
try
    Simulink.Annotation(model,annotation);
catch
    % Annotation is optional; no dependency on graphical editor.
end
save_system(model,fullfile(outdir,[model '.slx']));
fprintf('Built: %s\n',fullfile(outdir,[model '.slx']));
fprintf('ma=%.6f, T_nom=%.3f Nm, Kt=%.6f Nm/rpm\n',ma,Tnom,Kt);
try
    set_param(model,'SimulationCommand','update');
    fprintf('Diagram update: PASS\n');
catch ME
    warning('Diagram update NOT passed: %s',ME.message);
end
% Deliberately do not claim MATLAB simulation has run.
fprintf('To run actual simulation in MATLAB: run(''run_M4_AVG.m'')\n');

function blk(model,library,name,pos,varargin)
    add_block(library,[model '/' name],'Position',pos,varargin{:});
end
function wire(model,src,dst)
    add_line(model,src,dst,'autorouting','on');
end
