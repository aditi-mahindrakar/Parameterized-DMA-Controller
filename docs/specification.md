# DMA Controller Specification

## 1. Project Objective
Design and verify a synchronous, single-channel,
memory-to-memory DMA controller using Verilog HDL.

## 2. Initial Design Parameters
- Data width: 32 bits
- Address width: 8 bits
- Transfer unit: One 32-bit word
- Transfer count: Programmable number of words
- Clocking: Single synchronous clock
- Reset: Active-high synchronous reset

## 3. Functional Requirements
- Accept source and destination starting addresses.
- Accept the number of words to transfer.
- Start a transfer when the start signal is asserted.
- Read one word from source memory.
- Write the word to destination memory.
- Increment source and destination addresses after each successful transfer.
- Decrement the remaining-word counter after each successful transfer.
- Assert busy while a transfer is in progress.
- Assert done when the complete transfer finishes.

## 4. Verification Requirements
- Verify transfers of multiple words.
- Verify source and destination addresses.
- Verify busy and done status.
- Test reset and invalid transfer counts.
- Use a self-checking Verilog testbench.

## 5. Simulation Tools
- Icarus Verilog
- GTKWave
- ModelSim, if available
