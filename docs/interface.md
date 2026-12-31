
# Parameterized DMA Controller - Interface Documentation

## 1. Overview

The DMA controller performs synchronous memory-to-memory
data transfers using independent read and write
request/ready handshake interfaces.

The design supports configurable address, data and
transfer count widths.

All transactions operate within a single clock domain.

## 2. Module Parameters

| Parameter | Default | Description |
|---|---:|---|
| ADDR_WIDTH | 8 | Source and destination address width |
| DATA_WIDTH | 32 | Read and write data width |
| COUNT_WIDTH | 8 | Transfer count width |

### Verified Configurations

| Configuration | ADDR_WIDTH | DATA_WIDTH | COUNT_WIDTH |
|---|---:|---:|---:|
| Default | 8 | 32 | 8 |
| Extended | 16 | 64 | 16 |

## 3. Clock and Reset Interface

| Signal | Direction | Width | Description |
|---|---|---:|---|
| clk | Input | 1 | System clock |
| reset | Input | 1 | Active-high synchronous reset |

All sequential operations occur on the rising edge
of clk.

Reset takes priority over normal FSM operation.

## 4. Configuration Interface

| Signal | Direction | Width | Description |
|---|---|---|---|
| start | Input | 1 | Initiates a DMA transfer |
| src_addr | Input | ADDR_WIDTH | Initial source word address |
| dst_addr | Input | ADDR_WIDTH | Initial destination word address |
| transfer_count | Input | COUNT_WIDTH | Number of words to transfer |

### Configuration Rules

- Assert start while the controller is in IDLE.
- Provide valid source address, destination address
  and transfer count when asserting start.
- Configuration inputs are captured when a valid
  transfer request is accepted.
- A transfer count of zero is invalid.
- Configuration input changes during an active transfer
  do not modify the captured transfer configuration.
- Additional start requests outside IDLE are ignored.
- The external controller should assert start for
  one clock cycle.

## 5. Status Interface

| Signal | Direction | Width | Description |
|---|---|---:|---|
| busy | Output | 1 | High during READ and WRITE states |
| done | Output | 1 | One-clock-cycle completion pulse |
| error | Output | 1 | Invalid transfer request indication |

### 5.1 Busy

The busy signal indicates that a read or write
operation is in progress.

It is asserted during READ and WRITE states and
deasserted during IDLE and DONE states.

Busy deasserts before the registered done pulse
is generated.

### 5.2 Done

The done signal indicates successful completion
of the requested DMA transfer.

It is asserted for one clock cycle when the FSM
executes the DONE state and returns to IDLE.

### 5.3 Error

The error signal is asserted when a start request
with a zero transfer count is sampled in IDLE.

No memory transaction is initiated for an invalid
zero-count request.

For a single-cycle invalid start request, error
is asserted for one clock cycle.

## 6. Source Memory Interface

| Signal | Direction | Width | Description |
|---|---|---|---|
| rd_req | Output | 1 | Read request |
| rd_addr | Output | ADDR_WIDTH | Current source word address |
| rd_data | Input | DATA_WIDTH | Data returned by source memory |
| rd_ready | Input | 1 | Read completion indication |

### Read Handshake

A read transaction completes on a rising clock
edge when:

    rd_req && rd_ready

During a read transaction:

- The controller asserts rd_req.
- The controller presents a valid rd_addr.
- Source memory provides valid rd_data when
  rd_ready is asserted.
- The controller captures rd_data upon a
  successful handshake.
- The controller advances to the WRITE state.

### Read Stall Behavior

When rd_req is high and rd_ready is low:

- rd_req remains asserted.
- rd_addr remains stable.
- The FSM remains in the READ state.
- No new read transaction is initiated.

These rules apply unless synchronous reset
aborts the transfer.

## 7. Destination Memory Interface

| Signal | Direction | Width | Description |
|---|---|---|---|
| wr_req | Output | 1 | Write request |
| wr_addr | Output | ADDR_WIDTH | Current destination word address |
| wr_data | Output | DATA_WIDTH | Data to be written |
| wr_ready | Input | 1 | Write completion indication |

### Write Handshake

A write transaction completes on a rising clock
edge when:

    wr_req && wr_ready

During a successful write transaction:

- Destination memory accepts wr_data.
- The source address increments by one word.
- The destination address increments by one word.
- The remaining-word counter decrements by one.
- The controller determines whether another
  transfer is required.

### Write Stall Behavior

When wr_req is high and wr_ready is low:

- wr_req remains asserted.
- wr_addr remains stable.
- wr_data remains stable.
- The FSM remains in the WRITE state.
- Address and count registers do not advance.

These rules apply unless synchronous reset
aborts the transfer.

## 8. Transaction Sequence

1. External controller provides configuration.
2. External controller asserts start.
3. DMA captures the configuration.
4. DMA enters the READ state.
5. Read handshake completes.
6. DMA captures source data.
7. DMA enters the WRITE state.
8. Write handshake completes.
9. Addresses increment and remaining count decrements.
10. Steps 4 through 9 repeat until all words are transferred.
11. DMA enters the DONE state.
12. DMA asserts done and returns to IDLE.

## 9. FSM State Description

| State | busy | rd_req | wr_req | Function |
|---|---:|---:|---:|---|
| IDLE | 0 | 0 | 0 | Wait for a valid start request |
| READ | 1 | 1 | 0 | Perform source memory read |
| WRITE | 1 | 0 | 1 | Perform destination memory write |
| DONE | 0 | 0 | 0 | Generate completion pulse |

The done and error outputs are registered status
signals rather than direct combinational state
decodes.

## 10. Addressing Behavior

The controller uses word-based addressing.

For each successful write transaction:

    source_address      = source_address + 1
    destination_address = destination_address + 1
    remaining_count     = remaining_count - 1

Addresses wrap naturally according to ADDR_WIDTH.

For the default 8-bit configuration:

    254 -> 255 -> 0 -> 1

For the extended 16-bit configuration:

    65534 -> 65535 -> 0 -> 1

No address overflow error is generated.

## 11. Reset Behavior

When reset is sampled high on a rising clock edge:

- The FSM returns to IDLE.
- Source and destination address registers are cleared.
- The remaining-word counter is cleared.
- The internal data register is cleared.
- Done and error outputs are cleared.
- Busy, rd_req and wr_req become inactive.
- The current transfer is aborted.

Previously completed memory writes are not reversed.

The controller can accept a new transfer after reset.

External memory logic must coordinate reset handling
to avoid accepting unintended transactions during reset.

## 12. Interface Timing Requirements

- Configuration inputs must be valid when start
  is sampled in IDLE.
- Read data must be valid at the successful
  read handshake edge.
- Destination memory must accept write data at
  the successful write handshake edge.
- Ready signals may introduce variable latency.
- No internal timeout is implemented.
- Read and write requests are mutually exclusive.
- Only one memory transaction is outstanding
  at a time.

## 13. Interface Limitations

- Custom request/ready protocol.
- No AXI, AHB or APB protocol compliance.
- No burst transfer support.
- No interrupt output.
- No memory error response input.
- No timeout mechanism.
- No asynchronous clock domain support.
- No automatic overlapping-memory protection.

## 14. Verification Status

The interface has been verified using self-checking
Verilog testbenches covering:

- Immediate-ready transactions.
- Fixed-latency transactions.
- Pseudo-random interface latency.
- Request stability during stalls.
- Address stability during stalls.
- Write data stability during stalls.
- Reset during READ and WRITE states.
- Start assertion during an active transfer.
- Address wraparound.
- Extended address, data and count widths.
- Transfer completion and data integrity.
