
# Parameterized DMA Controller Specification

## 1. Project Objective

Design, implement, verify and synthesize a synchronous,
single-channel, memory-to-memory Direct Memory Access (DMA)
controller using Verilog HDL.

The controller supports configurable address, data and transfer
count widths, with independent read and write request/ready
handshake interfaces.

## 2. Design Parameters

| Parameter | Default | Extended Configuration |
|---|---:|---:|
| ADDR_WIDTH | 8 bits | 16 bits |
| DATA_WIDTH | 32 bits | 64 bits |
| COUNT_WIDTH | 8 bits | 16 bits |
| Addressable word locations | 256 | 65536 |
| Maximum transfer count | 255 words | 65535 words |
| Transfer unit | 32-bit word | 64-bit word |

- Clocking: Single synchronous clock.
- Reset: Active-high synchronous reset.
- Addressing: Word-based addressing.
- Transfer direction: Memory-to-memory.
- Transfer mode: Sequential read followed by write.
- Number of DMA channels: One.
- Outstanding transactions: One at a time.

## 3. Functional Requirements

| ID | Requirement |
|---|---|
| FR-01 | Accept source and destination starting addresses. |
| FR-02 | Accept a programmable transfer count. |
| FR-03 | Accept a start request while in the IDLE state. |
| FR-04 | Capture transfer configuration when a valid request is accepted. |
| FR-05 | Read one word from source memory. |
| FR-06 | Store the received data in an internal data register. |
| FR-07 | Write the captured word to destination memory. |
| FR-08 | Increment source and destination addresses after each successful write. |
| FR-09 | Decrement the remaining-word counter after each successful write. |
| FR-10 | Assert busy during active READ and WRITE states. |
| FR-11 | Generate a one-clock-cycle completion pulse. |
| FR-12 | Reject zero-count transfer requests and assert error. |
| FR-13 | Ignore additional start requests during an active transfer. |
| FR-14 | Maintain the captured configuration during an active transfer. |
| FR-15 | Abort the current transfer upon synchronous reset. |
| FR-16 | Support new transfers after reset or normal completion. |
| FR-17 | Support source and destination address wraparound. |
| FR-18 | Support configurable address, data and count widths. |

## 4. Protocol Requirements

- Read transactions complete on a rising clock edge when
  rd_req and rd_ready are both asserted.

- Write transactions complete on a rising clock edge when
  wr_req and wr_ready are both asserted.

- Read request and address remain stable during read stalls.

- Write request, address and data remain stable during
  write stalls.

- The controller waits for the corresponding ready signal
  before advancing the transfer.

- Read and write transactions are performed sequentially.

- Address and count registers update only after a
  successful write transaction, except during initialization
  and reset.

## 5. Control Architecture

The controller uses a four-state finite state machine:

| State | Function |
|---|---|
| IDLE | Wait for a valid transfer request. |
| READ | Request and capture source data. |
| WRITE | Request and complete destination write. |
| DONE | Generate completion pulse and return to IDLE. |

Internal registers:

- Source address register.
- Destination address register.
- Remaining-word counter.
- Data holding register.
- FSM state register.

## 6. Error and Reset Handling

### 6.1 Zero Transfer Count

A start request with a transfer count of zero is rejected.

The controller asserts error for one clock cycle without
initiating memory transactions.

### 6.2 Start During Active Transfer

Additional start requests during READ, WRITE or DONE
states are ignored.

The original transfer configuration remains unchanged.

The external controller should issue start as a one-cycle
pulse while the DMA is in the IDLE state.

### 6.3 Reset During Transfer

An active-high synchronous reset aborts the current
transfer and initializes internal registers and status
outputs.

Previously completed memory writes are not rolled back.

The controller supports new transfer requests after reset.

### 6.4 Address Wraparound

Source and destination addresses wrap naturally according
to the configured ADDR_WIDTH.

For example, an 8-bit address increments from 255 to 0.

## 7. Verification Requirements

The design shall be verified using self-checking Verilog
testbenches and automated regression scripts.

| ID | Verification Scenario |
|---|---|
| VR-01 | Multiple-word DMA transfer. |
| VR-02 | Zero-count request rejection. |
| VR-03 | Single-word DMA transfer. |
| VR-04 | Back-to-back transfers. |
| VR-05 | Reset during READ state. |
| VR-06 | Start assertion during an active transfer. |
| VR-07 | Reset during WRITE state. |
| VR-08 | Successful transfer after reset. |
| VR-09 | Source address wraparound. |
| VR-10 | Destination address wraparound. |
| VR-11 | Maximum 8-bit transfer count of 255 words. |
| VR-12 | Parameterized 64-bit data transfer. |
| VR-13 | Extended transfer count of 300 words. |
| VR-14 | Pseudo-random read and write interface latency. |

Additional verification requirements:

- Verify transferred data integrity.
- Verify source and destination address sequences.
- Verify read and write transaction counts.
- Verify request and data stability during stalls.
- Verify absence of unexpected extra transactions.
- Verify individual read and write delay values from
  zero to seven clock cycles.
- Detect verification failures using $fatal.
- Validate automated regression failure detection.

## 8. Lint and Synthesis Requirements

- Perform RTL linting using Verilator.
- Verify both default and extended configurations.
- Check for RTL lint warnings and errors.
- Synthesize both configurations using Yosys.
- Perform structural consistency checks.
- Generate generic synthesized Verilog netlists.
- Analyze synthesized hardware resource utilization.
- Generate an RTL schematic using Yosys and Graphviz.
- Automate lint and synthesis execution.
- Validate automation failure detection.

## 9. Design Scope and Limitations

The current implementation does not include:

- AXI, AHB or APB protocol integration.
- Multiple DMA channels.
- Burst transactions.
- Scatter-gather transfers.
- Interrupt controller integration.
- Clock domain crossing.
- Memory access timeout detection.
- Memory access error response handling.
- Automatic handling of overlapping memory regions.

The controller uses a custom synchronous request/ready
interface.

The maximum supported transfer count is determined by
COUNT_WIDTH. The extended configuration has been tested
with transfers of up to 300 words.

Synthesis results represent generic hardware cells and
do not constitute technology-specific area, power,
timing or physical design sign-off.

## 10. Development and Verification Tools

| Tool | Purpose |
|---|---|
| Verilog HDL | RTL design and testbench development |
| Icarus Verilog | RTL compilation and simulation |
| GTKWave | Waveform analysis |
| Verilator | Static RTL linting |
| Yosys | RTL synthesis and structural checks |
| Graphviz | RTL schematic visualization |
| Bash | Regression and synthesis automation |
| Git | Version control |
| Ubuntu / WSL | Development environment |

## 11. Acceptance Criteria

- All planned functional verification scenarios pass.
- Both default and extended regression suites pass.
- Both configurations pass RTL linting.
- Both configurations pass synthesis and structural checks.
- Automated scripts correctly detect intentional failures.
- Generated results are reproducible.
- Design and verification documentation is complete.
