
# Parameterized DMA Controller - Synthesis Report

## 1. Objective

The objective of RTL synthesis is to convert the
behavioral Verilog implementation of the DMA
controller into a generic hardware representation.

The synthesis analysis focuses on:

- RTL linting.
- Synthesizability.
- Structural consistency.
- Hardware resource utilization.
- FSM encoding.
- Parameterization scalability.
- Generic netlist generation.
- Reproducible synthesis automation.

## 2. Development Environment

| Tool | Version / Description |
|---|---|
| Verilator | 5.032 |
| Yosys | 0.52 |
| Graphviz | RTL schematic generation |
| Bash | Automation |
| Ubuntu / WSL | Development environment |
| Verilog HDL | RTL implementation |

## 3. Synthesis Configurations

The same parameterized RTL implementation is
synthesized using two configurations.

| Parameter | Default | Extended |
|---|---:|---:|
| ADDR_WIDTH | 8 | 16 |
| DATA_WIDTH | 32 | 64 |
| COUNT_WIDTH | 8 | 16 |
| Addressable word locations | 256 | 65536 |
| Maximum representable transfer count | 255 | 65535 |

The extended configuration doubles the address,
data and transfer count register widths.

## 4. RTL Linting

RTL linting is performed using Verilator.

### 4.1 Default Configuration

    verilator --lint-only -Wall \
        --top-module dma_controller \
        rtl/dma_controller.v

### 4.2 Extended Configuration

    verilator --lint-only -Wall \
        --top-module dma_controller \
        -GADDR_WIDTH=16 \
        -GDATA_WIDTH=64 \
        -GCOUNT_WIDTH=16 \
        rtl/dma_controller.v

### 4.3 Lint Results

| Check | Default | Extended |
|---|---|---|
| RTL lint execution | PASS | PASS |
| Reported warnings | 0 | 0 |
| Reported errors | 0 | 0 |

No warning suppression options were required
for the reported lint runs.

These results apply to the enabled Verilator
lint checks and do not constitute exhaustive
static verification.

## 5. RTL Synthesis Flow

```mermaid
flowchart TD
    RTL[Verilog RTL]
    PARAM[Parameter Configuration]
    HIER[Hierarchy Validation]
    SYNTH[Generic Synthesis]
    OPT[Hardware Optimization and Mapping]
    CHECK[Structural Consistency Check]
    STAT[Hardware Statistics]
    NET[Generic Verilog Netlist]

    RTL --> PARAM
    PARAM --> HIER
    HIER --> SYNTH
    SYNTH --> OPT
    OPT --> CHECK
    CHECK --> STAT
    STAT --> NET
```

The synthesis flow is implemented using Yosys.

The major operations include:

- Verilog parsing and elaboration.
- Parameter resolution.
- Hierarchy validation.
- Conversion of procedural RTL into hardware.
- FSM extraction and optimization.
- Generic technology mapping.
- Structural consistency checking.
- Hardware statistics generation.
- Synthesized netlist export.

## 6. Default Configuration Synthesis

Synthesis command:

    yosys -l sim/synth_default.log -p "
        read_verilog rtl/dma_controller.v;
        hierarchy -check -top dma_controller;
        synth -top dma_controller;
        check -assert;
        stat;
    "

### 6.1 Hardware Statistics

| Metric | Result |
|---|---:|
| Number of wires | 145 |
| Number of wire bits | 297 |
| Number of public wires | 22 |
| Number of public wire bits | 174 |
| Number of ports | 17 |
| Number of port bits | 114 |
| Number of memories | 0 |
| Number of memory bits | 0 |
| Number of processes | 0 |
| Number of generic cells | 186 |

### 6.2 Generic Cell Distribution

| Cell Type | Count |
|---|---:|
| $_ANDNOT_ | 24 |
| $_AND_ | 10 |
| $_DFF_P_ | 4 |
| $_MUX_ | 25 |
| $_NAND_ | 6 |
| $_NOR_ | 5 |
| $_NOT_ | 5 |
| $_ORNOT_ | 8 |
| $_OR_ | 20 |
| $_SDFFE_PP0P_ | 56 |
| $_SDFF_PP0_ | 2 |
| $_XNOR_ | 3 |
| $_XOR_ | 18 |
| Total | 186 |

### 6.3 Resource Classification

| Resource | Count |
|---|---:|
| Flip-flops | 62 |
| Multiplexers | 25 |
| Other combinational cells | 99 |
| Inferred latches | 0 |
| Inferred memories | 0 |

Synthesis result: PASS.

## 7. Extended Configuration Synthesis

Synthesis command:

    yosys -l sim/synth_param.log -p "
        read_verilog rtl/dma_controller.v;
        chparam -set ADDR_WIDTH 16
                -set DATA_WIDTH 64
                -set COUNT_WIDTH 16 dma_controller;
        hierarchy -check -top dma_controller;
        synth -top dma_controller;
        check -assert;
        stat;
    "

### 7.1 Hardware Statistics

| Metric | Result |
|---|---:|
| Number of wires | 257 |
| Number of wire bits | 569 |
| Number of public wires | 22 |
| Number of public wire bits | 334 |
| Number of ports | 17 |
| Number of port bits | 218 |
| Number of memories | 0 |
| Number of memory bits | 0 |
| Number of processes | 0 |
| Number of generic cells | 354 |

### 7.2 Generic Cell Distribution

| Cell Type | Count |
|---|---:|
| $_ANDNOT_ | 46 |
| $_AND_ | 8 |
| $_DFF_P_ | 4 |
| $_MUX_ | 48 |
| $_NAND_ | 16 |
| $_NOR_ | 17 |
| $_NOT_ | 6 |
| $_ORNOT_ | 10 |
| $_OR_ | 40 |
| $_SDFFE_PP0P_ | 112 |
| $_SDFF_PP0_ | 2 |
| $_XNOR_ | 11 |
| $_XOR_ | 34 |
| Total | 354 |

### 7.3 Resource Classification

| Resource | Count |
|---|---:|
| Flip-flops | 118 |
| Multiplexers | 48 |
| Other combinational cells | 188 |
| Inferred latches | 0 |
| Inferred memories | 0 |

Synthesis result: PASS.

## 8. Flip-Flop Analysis

The synthesized flip-flop count can be explained
using the internal register architecture.

| Register | Default | Extended |
|---|---:|---:|
| Source address register | 8 | 16 |
| Destination address register | 8 | 16 |
| Remaining-word counter | 8 | 16 |
| Data holding register | 32 | 64 |
| Synthesized FSM state register | 4 | 4 |
| Done register | 1 | 1 |
| Error register | 1 | 1 |
| Total flip-flops | 62 | 118 |

For the observed synthesized architecture:

    FF_COUNT = 2 * ADDR_WIDTH
             + COUNT_WIDTH
             + DATA_WIDTH
             + 6

Default configuration:

    FF_COUNT = 2*8 + 8 + 32 + 6
             = 62

Extended configuration:

    FF_COUNT = 2*16 + 16 + 64 + 6
             = 118

The calculated flip-flop counts match the
reported Yosys synthesis results.

The expression assumes four synthesized FSM
state bits and two registered status bits.

Different synthesis tools or FSM encoding
settings may produce different results.

## 9. FSM Encoding Analysis

The original RTL uses a two-bit binary encoding
for its four FSM states.

| State | RTL Encoding |
|---|---|
| IDLE | 00 |
| READ | 01 |
| WRITE | 10 |
| DONE | 11 |

During synthesis, Yosys automatically selects
one-hot FSM encoding in the observed synthesis flow.

A four-state one-hot FSM uses four state bits.

| Metric | Binary | One-Hot |
|---|---:|---:|
| Number of states | 4 | 4 |
| State register bits | 2 | 4 |

One-hot encoding can simplify state decoding
and transition logic at the cost of additional
state register bits.

Actual area and timing benefits depend on
the target technology and implementation.

## 10. Hardware Scalability Analysis

| Resource | Default | Extended | Increase |
|---|---:|---:|---:|
| Generic cells | 186 | 354 | 90.32% |
| Flip-flops | 62 | 118 | 90.32% |
| Multiplexers | 25 | 48 | 92.00% |
| Other combinational cells | 99 | 188 | 89.90% |
| Wires | 145 | 257 | 77.24% |
| Wire bits | 297 | 569 | 91.58% |
| Port bits | 114 | 218 | 91.23% |

Percentage increase is calculated using:

    Increase (%) = ((Extended - Default) / Default) * 100

The extended configuration requires 168 additional
generic cells and 56 additional flip-flops.

The increase in hardware resources is primarily
associated with wider:

- Source address registers.
- Destination address registers.
- Transfer count registers.
- Data holding registers.
- Address increment logic.
- Counter decrement logic.
- Multiplexing and associated control logic.

The FSM and registered status outputs retain
the same synthesized register widths.

The total generic cell count increases by
approximately 1.90 times when all three
configurable widths are doubled.

This observation applies to the two synthesized
configurations and does not establish a universal
scaling law.

## 11. RTL Schematic Generation

The RTL schematic is generated using Yosys
and Graphviz.

From the project root:

    mkdir -p sim

    yosys -p "
        read_verilog rtl/dma_controller.v;
        hierarchy -top dma_controller;
        proc;
        opt;
        show -format svg -prefix sim/dma_rtl dma_controller
    "

Generated schematic:

    sim/dma_rtl.svg

The schematic provides a graphical representation
of the RTL-level hardware, including:

- State registers.
- Address registers.
- Transfer count register.
- Data holding register.
- Multiplexers.
- Increment and decrement logic.
- Comparison logic.
- Control signal generation.

The schematic is generated before full generic
technology mapping and FSM recoding.

It therefore represents the RTL-level architecture
rather than the final mapped generic netlist.

## 12. Synthesized Netlists

The synthesis automation script generates:

    sim/dma_default_netlist.v
    sim/dma_param_netlist.v

These netlists represent the synthesized generic
hardware implementation.

They are not technology-specific ASIC netlists.

Generated netlists are excluded from Git tracking
because they can be reproduced using the
automation script.

## 13. Automated Lint and Synthesis

Automation script:

    scripts/run_synthesis.sh

The script performs:

1. Tool availability checks.
2. RTL source validation.
3. Default configuration linting.
4. Extended configuration linting.
5. Default configuration synthesis.
6. Extended configuration synthesis.
7. Structural consistency checks.
8. Hardware statistics generation.
9. Generic netlist export.
10. Consolidated PASS/FAIL reporting.

Execute:

    ./scripts/run_synthesis.sh

### 13.1 Positive Test Results

| Metric | Result |
|---|---:|
| Total checks | 4 |
| Passed | 4 |
| Failed | 0 |
| Overall result | PASS |

Reported execution time: 1 second.

Execution time depends on the development
environment and tool versions.

### 13.2 Negative Test Results

Invalid Verilog syntax was deliberately introduced
into a temporary copy of the RTL.

| Metric | Result |
|---|---:|
| Total checks | 4 |
| Passed | 0 |
| Failed | 4 |
| Overall result | FAIL |
| Exit status | 1 |

The negative test confirms that the automation
detects invalid RTL and returns a nonzero
exit status.

The original project RTL was not modified.

## 14. Structural Consistency

Yosys structural checks are executed using:

    check -assert

Both configurations successfully passed
the structural consistency checks.

No latch cells or memory arrays were inferred
in the synthesized design.

All procedural RTL processes were converted
into hardware representations.

## 15. Generated Output Files

| File | Description |
|---|---|
| sim/lint_default.log | Default lint report |
| sim/lint_param.log | Extended lint report |
| sim/synth_default.log | Default synthesis report |
| sim/synth_param.log | Extended synthesis report |
| sim/dma_default_netlist.v | Default generic netlist |
| sim/dma_param_netlist.v | Extended generic netlist |
| sim/dma_rtl.dot | RTL schematic source |
| sim/dma_rtl.svg | RTL schematic visualization |

Generated outputs are reproducible and excluded
from Git tracking.

Graphviz is required for schematic generation.

## 16. Synthesis Limitations

The current synthesis flow does not include:

- Technology-specific standard cell mapping.
- ASIC physical design.
- FPGA placement and routing.
- Static timing analysis.
- Timing closure.
- Physical area estimation.
- Power estimation.
- Gate-level functional verification.
- Formal equivalence checking.
- Design-for-test insertion.

Generic cell counts are not equivalent to
physical transistor counts or chip area.

The reported results establish synthesizability
and structural consistency within the scope
of the selected tools and configurations.

## 17. Future Enhancements

Potential future extensions include:

- Standard cell library mapping.
- Timing constraint development.
- Static timing analysis.
- Area and power estimation.
- FPGA implementation.
- Gate-level simulation.
- Formal equivalence verification.
- Comparison of alternative FSM encodings.
- Resource analysis across additional parameter
  configurations.

## 18. Conclusion

The parameterized DMA controller successfully
passed RTL linting, generic synthesis and
structural consistency checks for both the
default and extended configurations.

The default configuration synthesized into
186 generic cells, including 62 flip-flops.

The extended configuration synthesized into
354 generic cells, including 118 flip-flops.

The observed results demonstrate that the
parameterized RTL can be synthesized for
different address, data and transfer count
widths without modifying the RTL implementation.

The automated synthesis flow provides reproducible
hardware statistics, netlist generation and
failure detection.
