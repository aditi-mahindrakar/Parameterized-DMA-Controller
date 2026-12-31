
# Parameterized DMA Controller - Architecture

## 1. Architecture Overview

The DMA controller is a synchronous, single-channel,
memory-to-memory data transfer engine implemented in
Verilog HDL.

The architecture is divided into two major sections:

- Control path
- Data path

The control path manages transaction sequencing using
a finite state machine.

The data path manages address generation, transfer
count tracking and temporary data storage.

## 2. High-Level Block Diagram

```mermaid
flowchart TD
    HOST[External Controller]
    FSM[Finite State Machine]
    SRC[Source Address Register]
    DST[Destination Address Register]
    CNT[Remaining Word Counter]
    DATA[Data Holding Register]
    SM[Source Memory]
    DM[Destination Memory]

    HOST -->|start| FSM
    HOST -->|src_addr| SRC
    HOST -->|dst_addr| DST
    HOST -->|transfer_count| CNT

    FSM -->|Control| SRC
    FSM -->|Control| DST
    FSM -->|Control| CNT
    FSM -->|Capture Enable| DATA

    SRC -->|rd_addr| SM
    FSM -->|rd_req| SM
    SM -->|rd_ready| FSM
    SM -->|rd_data| DATA

    DST -->|wr_addr| DM
    DATA -->|wr_data| DM
    FSM -->|wr_req| DM
    DM -->|wr_ready| FSM

    CNT -->|Remaining Count| FSM
    FSM -->|busy done error| HOST
```

Clock and reset connections are omitted from the
diagram for readability.

## 3. Control Path

The control path consists of:

- Finite state machine.
- Start request validation logic.
- Read and write handshake control.
- Transfer completion detection.
- Busy, done and error generation.
- Reset handling.

The control path determines when data is captured,
when addresses are incremented and when the remaining
transfer count is decremented.

## 4. Data Path

### 4.1 Source Address Register

Width: ADDR_WIDTH

Functions:

- Captures the initial source address.
- Provides the current read address.
- Increments after every successful write.
- Supports natural address wraparound.

### 4.2 Destination Address Register

Width: ADDR_WIDTH

Functions:

- Captures the initial destination address.
- Provides the current write address.
- Increments after every successful write.
- Supports natural address wraparound.

### 4.3 Remaining Word Counter

Width: COUNT_WIDTH

Functions:

- Captures the requested transfer count.
- Tracks the number of words remaining.
- Decrements after every successful write.
- Supports transfer completion detection.

### 4.4 Data Holding Register

Width: DATA_WIDTH

Functions:

- Captures source data during a read handshake.
- Temporarily stores one data word.
- Provides data to the destination memory.
- Maintains stable write data during write stalls.

The controller contains a single-word data holding
register rather than a FIFO.

## 5. Finite State Machine

The RTL implements four states using a two-bit
state encoding.

| State | RTL Encoding | Description |
|---|---|---|
| IDLE | 00 | Wait for transfer request |
| READ | 01 | Read source memory |
| WRITE | 10 | Write destination memory |
| DONE | 11 | Generate completion pulse |

### 5.1 State Transition Diagram

```mermaid
stateDiagram-v2
    [*] --> IDLE

    IDLE --> IDLE: No start
    IDLE --> IDLE: Start and zero count / error
    IDLE --> READ: Start and nonzero count

    READ --> READ: rd_ready = 0
    READ --> WRITE: Read handshake

    WRITE --> WRITE: wr_ready = 0
    WRITE --> READ: Write handshake and remaining > 1
    WRITE --> DONE: Write handshake and remaining = 1

    DONE --> IDLE: Assert done
```

Synchronous reset returns the FSM to IDLE from
any state.

### 5.2 IDLE State

- Waits for a start request.
- Validates the transfer count.
- Rejects zero-count requests.
- Captures valid transfer configuration.
- Transitions to READ for a valid request.

### 5.3 READ State

- Asserts busy.
- Asserts rd_req.
- Presents the current source address.
- Waits for rd_ready.
- Captures rd_data upon a successful handshake.
- Transitions to WRITE.

### 5.4 WRITE State

- Asserts busy.
- Asserts wr_req.
- Presents the destination address and captured data.
- Waits for wr_ready.
- Increments both address registers after a handshake.
- Decrements the remaining-word counter.

If the remaining count before the write is one,
the controller transitions to DONE.

Otherwise, the controller returns to READ.

### 5.5 DONE State

- Deasserts memory requests.
- Busy is inactive.
- Generates a registered completion pulse.
- Returns to IDLE.

## 6. Register Width Analysis

| Register | Default Width | Extended Width |
|---|---:|---:|
| Source address | 8 | 16 |
| Destination address | 8 | 16 |
| Remaining count | 8 | 16 |
| Data holding register | 32 | 64 |
| RTL FSM state | 2 | 2 |
| Done register | 1 | 1 |
| Error register | 1 | 1 |
| Total RTL register bits | 60 | 116 |

During synthesis, Yosys automatically recodes the
four-state FSM using one-hot encoding.

The resulting synthesized flip-flop counts are:

- Default configuration: 62 flip-flops.
- Extended configuration: 118 flip-flops.

## 7. Transfer Operation Example

Consider the following configuration:

- Source address: 10
- Destination address: 100
- Transfer count: 3
- Data width: 32 bits

Source memory contents:

| Address | Data |
|---:|---|
| 10 | A1A10001 |
| 11 | B2B20002 |
| 12 | C3C30003 |

Transfer sequence:

| Word | Read Address | Write Address | Remaining After Write |
|---:|---:|---:|---:|
| 1 | 10 | 100 | 2 |
| 2 | 11 | 101 | 1 |
| 3 | 12 | 102 | 0 |

Expected destination memory contents:

| Address | Data |
|---:|---|
| 100 | A1A10001 |
| 101 | B2B20002 |
| 102 | C3C30003 |

After the final successful write, the controller
enters DONE and generates the completion pulse.

## 8. Latency and Throughput

The controller performs one read followed by one
write for each transferred word.

For an immediate-ready memory interface:

- Read operation: One clock cycle.
- Write operation: One clock cycle.
- Minimum steady-state transfer cost: Two clock
  cycles per word.

The theoretical maximum steady-state throughput is:

    Throughput = DATA_WIDTH / (2 * Clock Period)

At an assumed clock frequency of 100 MHz:

| Configuration | Theoretical Throughput |
|---|---:|
| 32-bit data | 200 MB/s |
| 64-bit data | 400 MB/s |

These values exclude startup and completion overhead
and assume no memory stalls.

They are theoretical calculations, not measured
hardware performance or timing-closure results.

Actual throughput decreases when read or write
interfaces introduce wait cycles.

## 9. Parameterization

The architecture supports configurable widths through:

- ADDR_WIDTH
- DATA_WIDTH
- COUNT_WIDTH

Verified configurations:

| Configuration | Address | Data | Count |
|---|---:|---:|---:|
| Default | 8 | 32 | 8 |
| Extended | 16 | 64 | 16 |

Parameterization enables the same RTL implementation
to be reused with different memory capacities,
data widths and transfer lengths.

## 10. Synthesis Architecture

Yosys converts the RTL into generic hardware cells,
including:

- Flip-flops.
- Multiplexers.
- Combinational logic gates.
- Address increment logic.
- Counter decrement logic.
- FSM decoding and control logic.

| Resource | Default | Extended |
|---|---:|---:|
| Generic cells | 186 | 354 |
| Flip-flops | 62 | 118 |
| Multiplexers | 25 | 48 |
| Other combinational cells | 99 | 188 |
| Inferred latches | 0 | 0 |
| Inferred memories | 0 | 0 |

These results represent generic synthesis rather
than technology-specific ASIC implementation.

## 11. Architectural Limitations

- Single DMA channel.
- Single outstanding memory transaction.
- Sequential read and write operations.
- No FIFO buffering.
- No burst transfer support.
- No standard AMBA protocol integration.
- No automatic overlapping-memory protection.
- No timeout or memory error response handling.
- Single clock domain.

## 12. Potential Future Enhancements

- AXI or AHB interface integration.
- FIFO-based data buffering.
- Overlapping read and write transactions.
- Burst transfer support.
- Multi-channel DMA architecture.
- Interrupt-based completion notification.
- Scatter-gather DMA support.
- SystemVerilog assertions.
- UVM-based verification environment.
- Functional coverage-driven verification.

These enhancements are outside the scope of the
current implementation.
