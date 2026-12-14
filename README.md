# Three-phase voltage-source inverter

A Simulink and Simscape Electrical model of an open-loop three-phase voltage-source
inverter. Three half-bridges run from one 400 V DC bus with sine-triangle PWM, and an LC
filter feeds a star-connected resistive load.

Everything in this repository is simulation. No hardware was built or measured.

![Model](figures/01_model_schematic.png)

## Requirements

MATLAB R2025b with Simulink and Simscape Electrical.

## Running it

1. Open the folder in MATLAB.
2. Run `run_analysis`. It defines the parameters, simulates the model, prints the metrics
   and writes the figures.

The model expects the workspace variables `Vdc`, `f0`, `fsw`, `m`, `Lf`, `Cf`, `Rph` and
`r_par`, which are defined at the top of `run_analysis.m`. `make_figures` redraws the plots
from `results.mat` without running the simulation again.

## Specification

| Quantity | Value |
|---|---|
| DC bus voltage | 400 V |
| Output frequency | 50 Hz |
| Switching frequency | 5 kHz |
| Modulation index | 0.9 |
| Carrier | triangular, ±1, 5 kHz |
| Filter inductance (per phase) | 3 mH, 10 mΩ series resistance |
| Filter capacitance (per phase) | 20 µF, 10 mΩ ESR |
| Filter corner frequency | `1/(2π√(LC))` ≈ 650 Hz |
| Load | 20 Ω per phase, star-connected |
| Switch model | ideal MOSFET, R<sub>ds(on)</sub> 10 mΩ, V<sub>th</sub> 2 V |
| Gate drive | 0 / 15 V complementary pair |

## Results

Measured from the simulation at steady state (last 50 ms of an 80 ms run):

| Quantity | Measured | Expected |
|---|---|---|
| Phase A peak | 182.9 V | 180 V (`m·Vdc/2`) |
| Phase B peak | 182.9 V | 180 V |
| Phase C peak | 182.8 V | 180 V |
| Phase A RMS | 126.4 V | 127 V |
| Phase B RMS | 127.9 V | 127 V |
| Phase C RMS | 126.4 V | 127 V |
| Line-to-line RMS | 218.8 V | 220 V |
| Fundamental (phase, FFT) | 180.7 V peak | 180 V |
| **THD (phase voltage)** | **0.72 %** | — |
| Solver samples | 49,386 | — |

The phases are balanced to within 0.05 %. The 1.6 % excess over the 180 V peak is switching
ripple on the crest of the sine. The fundamental component is 180.7 V.

![Steady state](figures/03_phase_voltages_steady_state.png)

![Spectrum](figures/04_voltage_spectrum.png)

![Start-up](figures/02_phase_voltages_startup.png)

## How the model works

**Reference generation.** Three `Sine Wave` blocks at 50 Hz, amplitude 0.9, phases 0°,
−120° and +120°. One `Repeating Sequence` produces a ±1 triangle at 5 kHz. Each sine is
compared with the triangle (`Relational Operator`), which gives a Boolean PWM signal per
phase.

**Gate drive.** A half-bridge gate input takes a two-element vector, `[top switch, bottom
switch]`. The chain is:

```
comparator ──► Data Type Conversion (double) ──► Mux input 1 ─┐
                                          └──► Sum (1 − PWM) ─► Mux input 2
Mux ──► Gain (15) ──► Simulink-PS Converter ──► half-bridge G
```

The gain of 15 is needed because the MOSFET threshold is 2 V. A 0/1 logic signal would
never turn a switch on.

**Power stage.** One 400 V `Voltage Source` feeds the DC+ and DC- terminals of all three
half-bridges. Each half-bridge output passes through a 3 mH inductor to a phase node. A
20 µF capacitor and a 20 Ω resistor connect each phase node to its star point. Three
`Voltage Sensor` blocks measure phase-to-star voltage.

**Solver.** `Solver Configuration` and `Electrical Reference` are on the DC negative node.

## Simulation settings

| Setting | Value |
|---|---|
| Solver | `ode23tb` (implicit, variable step) |
| Max step size | `5e-6` |
| Relative tolerance | `1e-3` |
| Stop time | `0.08` |

`Max step size = auto` gives roughly 50 samples over the whole run, and the solver steps
over every switching edge. The output comes out flat at 0 V. At 5 kHz the step has to
resolve a 200 µs period, and 5 µs gives 40 points per period. If `numel(out.tout)` is
around 50, this is the cause.

## Troubleshooting

| Symptom | Cause |
|---|---|
| Output exactly 0 V, waveform flat | Gate signal 0/1 V into a MOSFET with a 2 V threshold, so nothing conducts. Fixed with a gain of 15 |
| Output 0 V, only 51 samples in `out.tout` | `Max step size = auto`, so the solver skipped every switching event |
| Model will not compile: *"Each physical network must be connected to exactly one Solver Configuration block"* | `Solver Configuration` wired to a reference that was not part of the circuit |
| `thd(x, fs)` returns a negative number | The built-in returned a negative value even on clean data. THD was computed with an explicit FFT over three whole cycles instead |

## Files

```
ThreePhaseInverter/
├── README.md
├── run_analysis.m                 run the simulation, compute metrics, save figures
├── make_figures.m                 regenerate figures from results.mat (no simulation)
├── model/
│   └── three_phase_inverter.slx   Simulink model
└── figures/
    ├── 01_model_schematic.png
    ├── 02_phase_voltages_startup.png
    ├── 03_phase_voltages_steady_state.png
    └── 04_voltage_spectrum.png
```

---

**Author:** Prince Khand Thakuri · November 2026
