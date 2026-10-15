# DMA Controller Interface Design

## 1. Overview
The DMA controller transfers 32-bit words from source memory
to destination memory using a synchronous request/ready protocol.

## 2. Configuration Inputs
| Signal | Width | Description |
|---|---:|---|
| clk | 1 bit | System clock |
| reset | 1 bit | Active-high synchronous reset |
| start | 1 bit | Starts a transfer |
| src_addr | 8 bits | Initial source word address |
| dst_addr | 8 bits | Initial destination word address |
| transfer_count | 8 bits | Number of words to transfer |

## 3. Status Outputs
| Signal | Width | Description |
|---|---:|---|
| busy | 1 bit | High while a transfer is in progress |
| done | 1 bit | One-cycle completion pulse |
| error | 1 bit | Indicates an invalid transfer request |

## 4. Source Memory Interface
| Signal | Direction | Width | Description |
|---|---|---:|---|
| rd_req | Output | 1 | Requests a read |
| rd_addr | Output | 8 bits | Current source word address |
| rd_data | Input | 32 bits | Returned source data |
| rd_ready | Input | 1 | Indicates read completion |

## 5. Destination Memory Interface
| Signal | Direction | Width | Description |
|---|---|---:|---|
| wr_req | Output | 1 | Requests a write |
| wr_addr | Output | 8 bits | Current destination word address |
| wr_data | Output | 32 bits | Data to write |
| wr_ready | Input | 1 | Indicates write completion |

## 6. Handshake Rules
- A read completes on a rising clock edge when rd_req and rd_ready are both high.
- The DMA captures rd_data when the read completes.
- A write completes on a rising clock edge when wr_req and wr_ready are both high.
- Addresses and write data remain stable while their request is waiting for ready.
- Source and destination addresses increment after each successful write.
- The remaining-word counter decrements after each successful write.

## 7. FSM States
- IDLE: Wait for start.
- READ: Request and capture source data.
- WRITE: Request and complete destination write.
- DONE: Pulse completion, then return to IDLE.

## 8. Initial Design Parameters
- Data width: 32 bits
- Address width: 8 bits
- Addressable word locations: 256
- Transfer unit: One 32-bit word
- Clocking: Single synchronous clock
- Reset: Active-high synchronous reset
