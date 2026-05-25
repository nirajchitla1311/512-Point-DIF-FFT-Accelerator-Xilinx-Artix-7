# 512-Point DIF FFT Accelerator — Xilinx Artix-7

**Course:** VLSI DSP (Spring 2026) — University of Minnesota, Twin Cities  
**Author:** Niraj Chitla (`chitl013@umn.edu`)  
**Target Device:** Xilinx Artix-7 XC7A200T-FBG676-2  
**Tool:** Vivado 2020.2  

---

## Overview

A 512-point, two-channel, two-parallel, contiguous-interleaved **Decimation-in-Frequency (DIF) FFT** accelerator implemented in SystemVerilog. The design targets the Xilinx Artix-7 XC7A200T FPGA and achieves timing closure at **142.857 MHz** using only **4 DSP48E1 slices** — achieved through folding, iterative reuse, and a five-stage pipeline.

### Key Results (Version 106 — Final)

| Metric | Value |
|--------|-------|
| Clock Frequency | **142.857 MHz** (7 ns period) |
| Setup Slack (WNS) | **+0.251 ns** ✅ |
| Hold Slack (WHS) | **+0.095 ns** ✅ |
| Slice LUTs | 62,419 / 134,600 (46.4%) |
| Slice FFs | 83,357 / 269,200 (31.0%) |
| DSP48E1 | **4 / 740 (0.54%)** |
| Block RAM | **0 / 365 (0.00%)** |
| Total On-Chip Power | 1.367 W |
| Verification | 4/4 test vectors PASS, zero bin mismatches |

---

## Architecture

The design has three layers:

1. **Top-Level Controller** (`fft512_2ch_2par_contig_dif_top.sv`) — 7-state FSM managing two-channel contiguous-interleaved input/output, 2 samples/clock
2. **Folded Iterative DIF Core** (`fft512_dif_iter_core.sv`) — Single hardware butterfly reused 256× per stage across 9 DIF stages, with a PA→P0→P1→P2→P3→WB pipeline
3. **Support Modules** — radix-2 butterfly, Q1.15 complex multiplier, 512-entry twiddle ROM

### Why Folding?

The unrolled baseline required 1,031,224 LUTs (766% utilisation) and 740/740 DSPs — completely infeasible on the target device. Folding replaces all 2,304 butterfly units with a single reused unit driven by a counter-based FSM, reducing LUT usage to 46.4% and DSPs to 0.54%.

### Pipeline Progression

| Version | Clock | WNS | Change |
|---------|-------|-----|--------|
| 102 | 30 ns | +9.808 ns | P1/P2/P3 registers added |
| 103 | 10 ns | −4.220 ns (FAIL) | Output mux driving OBUF directly |
| 104 | 10 ns | +0.761 ns ✅ | P0 (latch memory operands) |
| 105 | 10 ns | −0.749 ns (FAIL) | Output delay constraint issue |
| **106** | **7 ns** | **+0.251 ns ✅** | PA + 1 ns output delay → **142 MHz** |

---

## Repository Structure

```
.
├── rtl/                          # Synthesisable RTL (SystemVerilog)
│   ├── fft512_2ch_2par_contig_dif_top.sv   # Top-level 7-state FSM + I/O
│   ├── fft512_dif_iter_core.sv             # Folded iterative DIF core
│   ├── bf2_dif.sv                          # Radix-2 DIF butterfly
│   ├── complex_mult_q.sv                   # Q1.15 complex multiplier (4× DSP48E1)
│   └── twiddle_rom_512.sv                  # 512-entry MATLAB-generated twiddle ROM
│
├── tb/                           # Simulation
│   ├── tb_fft512_2ch_2par_contig_dif.sv    # Self-checking testbench
│   └── vectors/                            # MATLAB-generated test vectors
│       ├── input_fft512.txt                # Default input stimulus (random dual-channel)
│       ├── expected_fft512.txt             # Expected output (golden reference)
│       ├── zeros/                          # Test case: all-zeros input
│       ├── ones/                           # Test case: DC (all-ones) input
│       ├── sine/                           # Test case: dual-channel sine waves
│       └── random/                         # Test case: seeded random input
│
├── scripts/                      # Vivado Tcl scripts
│   ├── run_sim.tcl                         # Compile + simulate (xvlog/xelab/xsim)
│   └── run_syn.tcl                         # Synthesis script
│
├── xdc/                          # Xilinx constraints
│   └── fft512_2ch_2par_contig_dif_top.xdc  # Timing + I/O constraints
│
├── reports/                      # Post-synthesis Vivado reports (Version 106)
│   ├── timing_summary.rpt
│   ├── timing_full.rpt
│   ├── utilization.rpt
│   ├── utilization_hierarchical.rpt
│   └── power.rpt
│
└── docs/                         # Project documentation
    ├── project_report.pdf          # Full project report
    └── project_presentation.pptx  # Presentation slides
```

---

## RTL Module Summary

| Module | File | Description |
|--------|------|-------------|
| `fft512_2ch_2par_contig_dif_top` | `rtl/fft512_2ch_2par_contig_dif_top.sv` | Top-level FSM, 7 states, registered outputs |
| `fft512_dif_iter_core` | `rtl/fft512_dif_iter_core.sv` | Folded core, 4-state inner FSM, full pipeline |
| `bf2_dif` | `rtl/bf2_dif.sv` | Radix-2 DIF butterfly: `upper=(x+y)/2`, `lower=((x−y)·W)/2` |
| `complex_mult_q` | `rtl/complex_mult_q.sv` | Q1.15 complex multiplier, 4× 16×16-bit DSP products |
| `twiddle_rom_512` | `rtl/twiddle_rom_512.sv` | 512-entry synthesisable case-ROM, MATLAB-generated, zero BRAM |

### Design Parameters

| Parameter | Value |
|-----------|-------|
| FFT Type | Radix-2, Decimation-in-Frequency (DIF) |
| FFT Length (N) | 512 points |
| Parallelism | 2-parallel (2 input / 2 output samples per clock) |
| Channels | 2-channel, contiguous-interleaved (CH0 then CH1) |
| Output Order | Bit-reversed frequency domain |
| Data Width | 16-bit signed fixed-point |
| Twiddle Format | Q1.15 |
| Scaling | 1-bit arithmetic right-shift per butterfly stage (÷512 total) |

---

## Running Simulation

### Prerequisites
- Xilinx Vivado 2020.2 (with xvlog, xelab, xsim on PATH)

### Steps

1. Place test vectors in `tb/` (or update paths in the testbench):
   ```
   tb/vectors/<test_case>/input_fft512.txt
   tb/vectors/<test_case>/expected_fft512.txt
   ```

2. Run from the project root:
   ```tcl
   vivado -mode batch -source scripts/run_sim.tcl
   ```

3. Check the simulation log for:
   ```
   PASS: MATLAB golden output matches DUT
   ```

### Test Vectors

| Test Case | Input | Verifies |
|-----------|-------|----------|
| `zeros/` | All zeros | Zero propagation — no spurious outputs |
| `ones/` | DC (all 512 samples = 100) | Per-stage scaling chain (bin 0 = 100, rest = 0) |
| `sine/` | CH0: 12000·sin(2π·5n/512), CH1: 10000·sin(2π·11n/512) | Spectral localisation, twiddle accuracy |
| `random/` | Seeds 21 (CH0) and 121 (CH1), range [−2000, 2000] | Full stress test, bit-exact DIF match |

All four test cases pass with **zero bin-level mismatches** on Version 106.

---

## Verification Flow

```
MATLAB scripts
    │
    ├── input_fft512.txt       ← stimulus (512 lines: ch0_re ch0_im ch1_re ch1_im)
    └── expected_fft512.txt    ← golden output (512 lines: idx ch0_re ch0_im ch1_re ch1_im)
         │
         ▼
SystemVerilog Testbench (tb_fft512_2ch_2par_contig_dif.sv)
    1. $readmemh loads both files into memory arrays
    2. Drives DUT: 2 samples/clock, in_ch_sel_i toggles per channel
    3. Waits for out_valid_o assertion
    4. Compares every output bin against golden array
    5. Prints PASS or FAIL with mismatch details
```

The MATLAB model uses the identical DIF algorithm — Q1.15 twiddles, 1-bit/stage truncation, bit-reversed output — making it a fully independent oracle.

---

## References

- Proakis & Manolakis, *Digital Signal Processing*, 4th ed.
- Xilinx UG901 — Vivado Design Suite User Guide: Synthesis
- Xilinx UG949 — UltraFast Design Methodology Guide
- Xilinx DS181 — Artix-7 FPGAs Data Sheet
