M4 - CHUONG 4 / 15 kW SINGLE-PHASE INDUCTION MOTOR PROJECT

FILES
  build_M4_AVG.m: builds M4_AVG_15kW.slx inside MATLAB + Simulink.
  run_M4_AVG.m: runs 5108 s averaged simulation and exports PNG + CSV.
  M4_reference_architecture.png: reference architecture schematic.

RUN (MATLAB R2026b or compatible with Simulink):
  1. Unzip folder and in MATLAB Current Folder navigate to M4_PACKAGE.
  2. Enter: build_M4_AVG
  3. Open model M4_AVG_15kW.slx and inspect all named blocks.
  4. Enter: run_M4_AVG
  5. Review Scope_M4, M4_AVG_results.png, M4_AVG_results.csv.

DO NOT CONFUSE WITH PHYSICAL M4:
  This model is a connected AVERAGED surrogate for the 85-minute load study,
  NOT the final detailed electrical physical Simscape model. It uses an ideal
  averaged rectifier, ideal averaged boost voltage source, ideal fundamental
  H bridge, and effective torque-versus-slip law. The electrical two-winding
  motor, capacitors Cr/Cs, IGBT/diodes, 2 us dead time, 20 kHz Boost PWM,
  current/thermal protections and ripple are NOT represented physically.
  Therefore it cannot validate 15 kW hardware current, two-winding starting,
  short circuit, thermal limits, or inverter/Boost switching.

DESIGN INPUTS: 220 Vrms, 50 Hz, 4 poles, 1500 sync rpm, 1440 nominal rpm,
  J=0.45 kg.m^2, B=0.010 N.m.s/rad, 400 V nominal DC link, ma=0.7778.
  Reference hardware: Cr=440 uF; Cs=730 uF; Lboost=470 uH;
  Cdc=8200 uF, Boost PWM 20 kHz, H bridge SPWM 10 kHz, 2 us dead time.

LOAD SCHEDULE: startup 0-8s unloaded, then five loads
  8-908s: 12 kW; 908-2108s: 10 kW; 2108-3908s: 7 kW;
  3908-4808s: 15 kW; 4808-5108s: 10 kW.
  The load is TORQUE REFERRED TO 1440 rpm, not strict constant power.

PHYSICAL M4 STILL REQUIRES:
  Merge the verified Simscape physical networks of M2 (H bridge + full
  two-winding PSC motor and capacitors) and M3 (rectifier, Boost, DC link),
  then wire shared DC + and DC - nodes, physical references, solver config,
  signals/sensors, driver gates + dead time, cutoff and protection logic.
  Without existing M2/M3 SLX files and a MATLAB run, it would be incorrect
  to claim complete physical integration or verified physical results.
