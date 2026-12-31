
# Parameterized DMA Controller | RTL Design and Verification

![Language](https://img.shields.io/badge/HDL-Verilog-blue)
![Simulation](https://img.shields.io/badge/Simulation-Icarus%20Verilog-blue)
![Lint](https://img.shields.io/badge/RTL%20Lint-Passed-brightgreen)
![Synthesis](https://img.shields.io/badge/Synthesis-Yosys-orange)
![Verification](https://img.shields.io/badge/Tests-14%2F14%20Passed-brightgreen)
![Platform](https://img.shields.io/badge/Platform-Ubuntu%20%2F%20WSL-purple)

## Project Overview

A parameterized, single-channel, memory-to-memory
Direct Memory Access (DMA) controller designed,
implemented, verified and synthesized using Verilog HDL.

The controller transfers data between source and
destination memory locations using a synchronous
request/ready handshake protocol.

This project demonstrates RTL design, FSM-based
control architecture, parameterization, functional
verification, protocol checking, automated regression,
RTL linting and generic hardware synthesis.

## Key Features

- Configurable address, data and transfer count widths.
- Four-state FSM-based control architecture.
- Independent read and write handshake interfaces.
- Support for variable memory access latency.
- Automatic source and destination address generation.
- Programmable transfer count.
- Zero-count request rejection.
- Busy, done and error status outputs.
- Synchronous reset and transfer recovery.
- Address wraparound support.
- Self-checking Verilog testbenches.
- Pseudo-random interface latency verification.
- Automated regression and synthesis flows.

## Architecture

```mermaid
flowchart LR
    HOST[External Controller]

    subgraph DMA[Parameterized DMA Controller]
        FSM[Control FSM]
        SRC[Source Address Register]
        DST[Destination Address Register]
        CNT[Remaining Word Counter]
        DATA[Data Holding Register]

        FSM --> SRC
        FSM --> DST
        FSM --> CNT
        FSM --> DATA
        CNT --> FSM
    end

    SM[Source Memory]
    DM[Destination Memory]

    HOST -->|Configuration and Start| DMA
    DMA -->|Busy Done Error| HOST

    SRC -->|Read Address| SM
    FSM -->|Read Request| SM
    SM -->|Read Ready| FSM
    SM -->|Read Data| DATA

    DST -->|Write Address| DM
    DATA -->|Write Data| DM
    FSM -->|Write Request| DM
    DM -->|Write Ready| FSM
```

The control path manages transaction sequencing,
while the data path handles address generation,
transfer count tracking and temporary data storage.

## FSM Architecture

```mermaid
stateDiagram-v2
    [*] --> IDLE

    IDLE --> IDLE: No start or invalid count
    IDLE --> READ: Valid start

    READ --> READ: Read stall
    READ --> WRITE: Read handshake

    WRITE --> WRITE: Write stall
    WRITE --> READ: More words remaining
    WRITE --> DONE: Final write completed

    DONE --> IDLE: Completion pulse
```

| State | Function |
|---|---|
| IDLE | Wait for a valid transfer request |
| READ | Request and capture source data |
| WRITE | Transfer captured data to destination |
| DONE | Generate completion pulse |

## Supported Configurations

| Parameter | Default | Extended |
|---|---:|---:|
| Address width | 8 bits | 16 bits |
| Data width | 32 bits | 64 bits |
| Transfer count width | 8 bits | 16 bits |
| Addressable word locations | 256 | 65536 |
| Maximum representable count | 255 | 65535 |
| Maximum verified transfer | 255 words | 300 words |

Both configurations use the same parameterized RTL.

## Verification Methodology

The design is verified using self-checking Verilog
testbenches with:

- Directed functional tests.
- Boundary-value and corner-case testing.
- Behavioral memory models.
- Pseudo-random read and write latency.
- Procedural protocol checkers.
- Expected data and address comparisons.
- Transaction count validation.
- Fatal error detection.
- Automated regression.
- Intentional failure injection.

## Verification Results

### Default Configuration

| Test Scenario | Result |
|---|---|
| Three-word DMA transfer | PASS |
| Zero-count request rejection | PASS |
| Single-word DMA transfer | PASS |
| Back-to-back transfers | PASS |
| Reset during READ | PASS |
| Start assertion while busy | PASS |
| Reset during WRITE | PASS |
| Successful transfer after reset | PASS |
| Source address wraparound | PASS |
| Destination address wraparound | PASS |
| Maximum 255-word transfer | PASS |

### Extended Configuration

| Test Scenario | Result |
|---|---|
| Parameterized 64-bit data transfer | PASS |
| 300-word immediate-ready transfer | PASS |
| 300-word pseudo-random latency transfer | PASS |

### Verification Summary

| Metric | Result |
|---|---:|
| Planned functional scenarios | 14 |
| Passed scenarios | 14 |
| Failed scenarios | 0 |
| Regression suites passed | 2/2 |
| Largest verified transfer | 300 words |
| Data transferred in extended test | 2400 bytes |
| Individual read delay values covered | 8/8 |
| Individual write delay values covered | 8/8 |
| Read stall cycles | 1060 |
| Write stall cycles | 1116 |
| Total stall cycles | 2176 |

All individual interface delay values from zero
to seven cycles were exercised.

The reported results represent planned test
scenario completion and individual delay value
coverage, not exhaustive functional or code coverage.

## RTL Lint and Synthesis Results

Both configurations successfully passed Verilator
linting and Yosys synthesis.

| Metric | Default | Extended |
|---|---:|---:|
| RTL lint | PASS | PASS |
| Reported lint warnings | 0 | 0 |
| Generic synthesis | PASS | PASS |
| Structural checks | PASS | PASS |
| Generic cells | 186 | 354 |
| Flip-flops | 62 | 118 |
| Multiplexers | 25 | 48 |
| Other combinational cells | 99 | 188 |
| Inferred latches | 0 | 0 |
| Inferred memories | 0 | 0 |

Yosys automatically recoded the four-state FSM
using one-hot encoding in the reported synthesis flow.

The extended configuration demonstrates hardware
scalability without modifying the RTL implementation.

Generic synthesis statistics do not represent
technology-specific physical area, power or timing.

## Repository Structure

```text
DMA_Project/
├── README.md
├── .gitignore
├── rtl/
│   └── dma_controller.v
├── tb/
│   ├── dma_controller_tb.v
│   └── dma_controller_param_tb.v
├── docs/
│   ├── specification.md
│   ├── interface.md
│   ├── architecture.md
│   ├── verification_report.md
│   └── synthesis_report.md
├── scripts/
│   ├── run_regression.sh
│   └── run_synthesis.sh
└── sim/
    └── Generated simulation and synthesis outputs
```

Generated simulation files, waveforms, logs and
netlists are excluded from Git tracking.

## Tools and Technologies

| Tool | Application |
|---|---|
| Verilog HDL | RTL design and testbench development |
| Icarus Verilog | RTL simulation |
| GTKWave | Waveform debugging |
| Verilator | RTL linting |
| Yosys | Generic RTL synthesis |
| Graphviz | RTL schematic generation |
| Bash | Verification and synthesis automation |
| Git | Version control |
| Ubuntu / WSL | Development environment |

## Getting Started

### Install Dependencies

For Ubuntu or WSL:

```bash
sudo apt update
sudo apt install iverilog gtkwave verilator yosys graphviz git
```

### Run Functional Regression

From the project root:

```bash
./scripts/run_regression.sh
```

Expected summary:

```text
Total test suites: 2
Passed: 2
Failed: 0
Overall result: PASS
```

### Run RTL Lint and Synthesis

```bash
./scripts/run_synthesis.sh
```

Expected summary:

```text
Total checks: 4
Passed: 4
Failed: 0
Overall result: PASS
```

### Run Complete Verification Flow

```bash
./scripts/run_regression.sh && ./scripts/run_synthesis.sh
```

Both scripts support automated failure detection
and return a nonzero exit status when checks fail.

### View Simulation Waveforms

Default configuration:

```bash
gtkwave sim/dma_controller.vcd
```

Extended configuration:

```bash
gtkwave sim/dma_param.vcd
```

Run the regression before opening the waveform files.

### Generate RTL Schematic

```bash
mkdir -p sim

yosys -p "read_verilog rtl/dma_controller.v; hierarchy -top dma_controller; proc; opt; show -format svg -prefix sim/dma_rtl dma_controller"
```

Generated schematic:

```text
sim/dma_rtl.svg
```

## Technical Documentation

| Document | Description |
|---|---|
| [Design Specification](docs/specification.md) | Functional and verification requirements |
| [Interface Documentation](docs/interface.md) | Signal descriptions and handshake rules |
| [Architecture](docs/architecture.md) | Internal hardware and FSM design |
| [Verification Report](docs/verification_report.md) | Test plan, results and requirements traceability |
| [Synthesis Report](docs/synthesis_report.md) | Linting, hardware statistics and scalability |

## Design Limitations

The current implementation uses a custom
synchronous request/ready interface.

It does not implement:

- AXI, AHB or APB protocol integration.
- Burst transactions.
- Multiple DMA channels.
- FIFO buffering.
- Scatter-gather transfers.
- Memory access timeout detection.
- Automatic overlapping-memory protection.

Verification does not currently include UVM,
SystemVerilog covergroups, formal verification
or structural code coverage measurement.

## Future Scope

- AMBA AXI or AHB interface integration.
- FIFO-based data buffering.
- Burst transfer support.
- Multi-channel DMA architecture.
- SystemVerilog assertions.
- Constrained-random verification.
- Functional coverage-driven verification.
- UVM-based verification environment.
- Technology-specific synthesis and timing analysis.

## Author

**Aditi Mahindrakar**

Bachelor of Engineering - Electronics and
Communication Engineering

Jain College of Engineering, Belagavi

Areas of interest:

- RTL Design
- Design Verification
- SoC Architecture
- SoC Verification
- Semiconductor IP Development

LinkedIn:
[linkedin.com/in/aditi-mahindrakar](https://www.linkedin.com/in/aditi-mahindrakar/)

## Project Status

- RTL implementation: Completed.
- Directed functional verification: Completed.
- Corner-case verification: Completed.
- Extended parameter verification: Completed.
- Pseudo-random latency verification: Completed.
- Automated regression: Completed.
- RTL lint and generic synthesis: Completed.
- Technical documentation: Completed.

The project is intended as a personal VLSI
engineering portfolio and capstone project.



---

## Simulation Waveforms and RTL Schematic

### 32-bit DMA — Three-Word Transfer

The waveform demonstrates memory-to-memory data transfer,
read/write handshakes, FSM transitions, address increments,
transfer count decrement and completion signaling.

![32-bit DMA Simulation](docs/assets/dma_three_word_transfer.png)

### 64-bit Parameterized DMA

The extended configuration demonstrates 16-bit addressing,
64-bit data transfer and a 16-bit transfer counter using
the same parameterized RTL architecture.

![64-bit DMA Simulation](docs/assets/dma_64bit_transfer.png)

### RTL Hardware Schematic

The following schematic was generated using Yosys and Graphviz.
It represents the optimized RTL structure, including registers,
multiplexers, arithmetic units and control logic.

![DMA RTL Schematic](docs/assets/dma_rtl_schematic.svg)

*Generated using actual RTL source code and simulation results.*
