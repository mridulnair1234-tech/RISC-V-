# 5-Stage Pipelined RISC-V Processor (SystemVerilog)

A 32-bit, 5-stage pipelined **RISC-V (RV32I)** processor designed from scratch in synthesizable **SystemVerilog** and simulated in **AMD/Xilinx Vivado**.

## Pipeline Architecture
- **IF (Instruction Fetch):** Program Counter (PC), PC+4 logic, branch target mux, and Instruction Memory interface.
- **ID (Instruction Decode):** Control Unit, 32x32 Register File, and Immediate Generator.
- **EX (Execute):** ALU, branch condition evaluation, and forwarding multiplexers.
- **MEM (Memory Access):** Data Memory read/write interface for load and store instructions.
- **WB (Writeback):** Result selection mux writing back to the Register File.

## Key Features
- **ISA Support:** Base Integer Instruction Set (`RV32I`).
- **Hazard Handling:** Data Forwarding, Load-Use stall detection, and control-hazard pipeline flush logic.
- **Tools Used:** SystemVerilog, Xilinx Vivado Simulator.

## Status
- [x] 5-Stage RTL Design (`IF`, `ID`, `EX`, `MEM`, `WB`)
- [ ] Unit & Full-Pipeline Functional Verification (In Progress)
