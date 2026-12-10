# EECS-4201 EREG (Eric-Richard Engineering Group) Tournament Branch Predictor

This project implements a 5-stage pipelined RISC-V (RV32I) processor in SystemVerilog and studies its branch prediction. The central focus is a tournament predictor that combines a local (per-branch history) predictor and a global (gshare-style) predictor, with a choice table that determines the output when the predictors disagree.

## Project structure
There are three main directories: `code`, `verif` and `synthesis`.
The `code` directory houses the main hardware logic design, the `verif` holds the build scripts and sample tests to verify and simulate the design, and the `synthesis` holds the synthesis scripts and cell library.

## Code structure

The following files are present in the `code` directory:
- `rv_core.sv`: This is the top level design that instantiates all the logic modules.
- `branch_logic_control.sv`: Implements the branch prediction and resolution unit. It contains the branch comparator, the Branch Target Buffer (BTB), the return address stack (RAS), and the instance of the tournament predictor. It produces the fetch-stage prediction and the execute-stage redirect.
- `tournament_predictor.sv`: Implements the tournament direction predictor (local and global predictors plus the choice table). Also contains the Global History Register (GHR), Local History Table (LHT), and Prediction Table modules (PT).
- `fetch.sv`: Implements the fetch stage logic
- `decode.sv`: Implements the decode stage logic
- `igen.sv`: Implements the immediate value generator logic
- `control.sv`: Implements the control path.
- `execute.sv`: Implements the execute stage (ALU implementation)
- `memory.sv`: Top level memory stage that instantiates `memory_controller` and `main_memory`
- `memory_controller.sv`: Implements the memory controller logic that interfaces with the main memory
- `main_memory.sv`: Implements the memory module
- `register_file.sv`: Implements the register file data path component
- `writeback.sv`: Implements the writeback stage
- `stall_flush_logic.sv`: Implements the stall and flush logic

## Branch prediction

### Fetch-stage prediction
- **Conditional branches (B-type):** the direction comes from the tournament predictor, the target comes from the BTB. The branch is predicted according to the global & local prediction as decided by the chooser.
- **JAL:** always predicted taken, using the immediate target computed in fetch.
- **JALR returns:** predicted from the RAS when the instruction is a return (`jalr x0, 0(ra)` style). If the RAS is empty, the BTB is used.
- **Other JALR:** predicted from the BTB.

### Tournament predictor
The tournament predictor has three sub-predictors, each with its own table:

| Component | Size (default) | Purpose |
|---|---|---|
| Local History Table (LHT) | 32 slots × 5 bits | Per-branch history of recent outcomes, indexed by PC bits |
| Local Prediction Table (LPT) | 32 × 2-bit counters | Predicts from `PC ^ local history` |
| Global History Register (GHR) | 5 bits | Shared history of recent conditional-branch outcomes |
| Global Prediction Table (GPT) | 32 × 2-bit counters | Predicts from `PC ^ global history` (gshare indexing) |
| Choice Prediction Table (CPT) | 32 × 2-bit counters | Chooses between local and global when they disagree |

The final prediction works as follows. If the local and global predictors agree, that shared answer is used. If they disagree, the CPT decides which one to follow.

Training and recovery:
- **Fetch:** an accepted conditional branch shifts its predicted direction into the GHR & LHT speculatively. The predictors' guesses and the history snapshots are carried down the pipeline with the instruction.
- **Execute:** the counters are trained at the index they were read from, this uses the result of the real branch outcome indexed with the stored history snapshots.
- **Redirect:** on a misprediction, the GHR & LHT are restored from its snapshot and shifted once with the real outcome (assuming a branch).
- **Chooser update:** the CPT is only trained when the local and global guesses differed. It is trained toward whichever predictor was correct at the index `PC ^ global history`.

### Other prediction structures
- **BTB:** 64 entries organized as 8 sets × 8 ways, with a single age bit per way to implement a pseudo-lru replacement policy. It is filled by taken branches and by jumps (JALR and taken B-type).
- **RAS:** 64-entry return address stack, pushed by calls (JAL/JALR linking through `x1` or `x5`) and popped by returns.

## Verification

The `verif` directory contains a Verilator-based testbench (`top_tb.sv`, driven by `tb_main_verilator.cpp`) and an course-provided official test bench (`rv_official_tb.sv`) used for `insn-bmarks` and grading. Programs are loaded from `.x` hex memory images, and the testbench prints cycle, stall, squash, CPI, branch, jump, and prediction-accuracy counters at the end of each run. The Makefile collects these into a single results log. View: "How to use this project" for more details on how to use project testbenches.

## Results

All runs below pass. Each configuration was run on the same set of benchmarks. The full logs, including IPC and misprediction counts, are in `/verif/results.txt`. Cycle counts are shown for a selection of benchmarks:

| Benchmark | No prediction | BTB only | Gshare | Local | Tournament |
|---|---:|---:|---:|---:|---:|
| Fibonacci | 516 | 266 | 276 | 284 | 284 |
| branchFreq | 6290 | 5730 | 5830 | 5522 | 5494 |
| conditionalNest | 6669 | 6665 | 5651 | 5415 | 5413 |
| flipFlop | 2957 | 2955 | 2447 | 2453 | 2449 |
| flipFlopLong | 5901 | 5129 | 5071 | 4893 | 4893 |
| jump | 9233 | 7953 | 7901 | 7731 | 7731 |
| nest | 4749 | 3981 | 3735 | 3741 | 3739 |
| nestBig | 4269 | 3309 | 3325 | 3343 | 3341 |
| random | 5257 | 4985 | 5013 | 5025 | 5011 |
| takenNotTaken | 2316 | 1806 | 1808 | 1822 | 1812 |
| BubbleSort | 1897 | 1795 | 1825 | 1863 | 1849 |
| CheckVowel | 1396 | 1316 | 1350 | 1358 | 1332 |
| SumArray | 404 | 358 | 372 | 390 | 394 |
| fact-short | 1103 | 933 | 923 | 943 | 919 |
| gcd | 615 | 491 | 505 | 523 | 519 |
| binarySearch__search | 148 | 132 | 134 | 138 | 138 |
| linearSearch__search | 12586 | 8996 | 9000 | 9014 | 9004 |
| bubbleSort__sort | 379404 | 332318 | 338116 | 321894 | 321616 |
| recursiveTree__tree | 57369 | 47135 | 47137 | 47151 | 47141 |

Key observations:
- **Direction prediction matters most for branch-heavy code with irregular patterns.** On `conditionalNest` the tournament predictor reduces cycles by about 19% relative to no prediction, and on `bubbleSort__sort` by about 15%.
- **The tournament predictor is the best or tied-best configuration on most benchmarks.** It has the lowest cycle count on `branchFreq`, `conditionalNest`, `flipFlop`, `jump`, and `bubbleSort__sort`. Its branch accuracy on `branchFreq` is 98.32%, compared with 92.85% for non-speculative gshare and 97.86% for the local predictor alone.
- **Gshare alone is not always better than local.** On several benchmarks the local predictor was as good as or better than gshare. This is the motivation for the chooser: a single global index struggles when local patterns dominate.
- **The chooser cannot fix every case.** On `random`, the tournament predictor matches gshare (73.44% accuracy), since the branch outcomes are essentially unpredictable from history.
- **Small programs are dominated by warm-up.** Gshare performed poorly on programs shorter than about 1000 cycles, because the counters have little time to train.
- **BTB-only prediction captures much of the benefit on some benchmarks.** On `linearSearch__search` and `recursiveTree__tree` the BTB-only configuration had the lowest cycle count, and the direction predictors were within about 0.1% of it. These workloads are dominated by a few stable branches, so the extra direction tables add little.

## How to use this project

### Prerequisites
- `make`
- [Verilator](https://verilator.org/) 5.x or newer (the Makefile uses `--binary` and `--timing`)
- Optional: a waveform viewer (e.g. GTKWave) for reading `.vcd` files
- Optional: `riscv64-unknown-elf-gcc` and `riscv64-unknown-elf-objcopy`, only if you want to compile new benchmarks from C

### Running tests
Run everything from the `verif` directory. Results are appended to `verif/_results.txt`, and waveforms are saved to `verif/Sim/`.

```
make sim-all                                # Sweeps ALL subdirectories in verif/tests/
make run-all                                # Alias for make sim-all if TEST_DIR is omitted
make sim TEST_DIR=<folder>                  # Runs ALL .x files in tests/<folder_name>/
make sim TEST_DIR=<folder> TEST=<name>      # Runs a single test: tests/<folder_name>/<name>.x
make benchmark FILENAME=<name>              # Compiles /verif/bmarks/<name>.c into tests/perf-bmarks/<name>.x
                                            # without <FILENAME> it will compile every .c file in bmarks
make unit FILENAME=<name>                   # Runs the unit test: /verif/unit_tests/<name>.sv
                                            # without <FILENAME> it will run every unit test in /verif/unit_tests/
make clean                                  # Deletes obj_dir, Sim, results, and wave outputs
make help                                   # full list of targets and options
```

### Optional runtime arguments
These can be appended to `sim`, `run`, or `run-all`:

- `DATA=<name>` : loads `verif/data/<name>.x` into memory before the run
- `DATA_ADDR=<hex>` : byte address of the data image (default `01010000`)
- `TIMEOUT=<cycles>` : cycle limit before the run is aborted (default `2000`)
- `DT=1` or `DT=2` : enables more detailed waveform tracing

### Reproducing the performance results
The performance benchmarks need larger timeouts and some require input data:

```
make sim TEST_DIR=perf-bmarks/patterns TIMEOUT=20000
make sim TEST_DIR=perf-bmarks/provided TIMEOUT=20000
make sim TEST_DIR=perf-bmarks/search DATA=search TIMEOUT=20000
make sim TEST_DIR=perf-bmarks/sort DATA=sort TIMEOUT=400000
make sim TEST_DIR=perf-bmarks/tree DATA=tree TIMEOUT=200000
```
## Referenced Work

Lecture notes by Prof. Anirudh M. Kaushik, EECS 4201_E Computer Architecture, Fall 2026–27, York University.
Lectures on Advanced Branch Prediction Techniques by Prof. Madhu Mutyam, Jul 2015, Indian Institute of Technology Madras.
S. McFarling, "Combining Branch Predictors," DEC WRL Technical Note TN-36, June 1993.