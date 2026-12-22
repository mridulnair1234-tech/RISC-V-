# 32-Bit 5-Stage Pipelined RISC-V (`RV32I`) Processor — RTL to GDSII & FPGA

A complete **32-bit 5-Stage Pipelined RISC-V (`RV32I`) Processor** architected from the gate/PLA level up in **Logisim-Evolution**, implemented in synthesizable **SystemVerilog**, functionally verified using self-checking assertion testbenches in **Siemens Questa 2025.2** & **AMD Vivado**, and physically implemented across **both**:
1. **Custom Silicon ASIC (`RTL-to-GDSII`)** via **LibreLane (`Yosys → OpenROAD → SkyWater SKY130 130 nm PDK`)** — achieving **0 DRC violations** and **LVS PASS**.
2. **FPGA Place, Route & Static Timing Analysis (STA)** on **AMD Kintex-7 (`xc7k70t`)** — achieving **125.9 MHz $F_{\max}$** and **0 inferred latches**.

---

## SkyWater `SKY130` (`130 nm`) Physical Chip Layout (`672.6 µm × 683.3 µm`)

| Full 5-Metal-Layer Routed Die (`26,517` Standard Cells) | 4-Quadrant Balanced Clock Tree (`CTS`, `3,459` FFs) |
| :---: | :---: |
| ![Routed SKY130 RISC-V Die](images/riscv_routed_chip.png) | ![Clock Tree Distribution](images/riscv_clock_tree.png) |

| Placement Density Heatmap (`0.864 m` Routed Wiring, `157,047` Vias) |
| :---: |
| <img src="images/riscv_heatmap.png" width="65%"/> |

---

## 5-Stage Pipeline Microarchitecture (`IF → ID → EX → MEM → WB`)

- **`IF` (Instruction Fetch):**
  - Standard 32-bit external instruction interface (`imem_addr` / `imem_rdata`).
  - 3-stage delayed PC shift chain (`pc → pc1 → pc2`), eliminating a redundant 32-bit `PC + 4` return-link adder in `EX`.
  - Priority control-redirect mux (`EX`-stage Branch/JALR overrides younger `ID`-stage JAL) and wrong-path NOP flush mux.
- **`ID` (Decode, Hazard Detection & 3-Stage Forwarding):**
  - PLA-structured RV32I instruction decoder across all 6 formats (`R, I, S, B, U, J`) with automatic `rd = x0` masking on Stores and Branches.
  - Sign-extending Immediate Generator (`I, U, S, B, J`) with `JALR` LSB bit-0 masking.
  - **3-Stage Operand & Store-Data Forwarding Unit** (`EX > MEM > WB` priority with hardwired `x0` forwarding immunity).
  - **Hardware Load-Use Hazard Detection Unit** asserting a 1-cycle pipeline stall (`IF` & `IF/ID` freeze + `ID/EX` synchronous bubble insertion) on both Load-to-ALU and Load-to-Store (`LW → SW`) hazards.
- **`EX` (Execute & Branch Resolution):**
  - 32-bit ALU supporting arithmetic (`ADD/SUB`), bitwise (`AND/OR/XOR`), 32-bit barrel shifts (`SLL/SRL/SRA`), signed/unsigned comparisons (`SLT/SLTU`), `LUI/AUIPC` pass-through, and `JAL/JALR` link selection.
  - Dedicated signed/unsigned Branch Comparator (`BEQ, BNE, BLT, BGE, BLTU, BGEU`).
- **`MEM` (Byte-Addressable Data Memory):**
  - On-chip `64 × 32-bit` (`256 B`) byte-addressable SRAM supporting byte (`SB/LB/LBU`), halfword (`SH/LH/LHU`), and word (`SW/LW`) lane alignment with sign and zero extension.
- **`WB` (Writeback & Register File):**
  - `32 × 32-bit` architectural Register File with `x0` permanently hardwired to `32'h0000_0000`.

---

## Functional Verification (`10/10` Self-Checking Testbenches — `0 Errors`)

Verified using clock-synchronized, self-checking SystemVerilog assertion (`assert`) testbenches in **Siemens Questa 2025.2** and **AMD Vivado XSim**:
- **8 Modular Unit Testbenches:** `if_tb.sv`, `decoder_tb.sv`, `imm_gen_tb.sv`, `op1_op2_sel_tb.sv`, `ALU_tb.sv`, `branch_tb.sv`, `data_mem_tb.sv`, and `wb_tb.sv`.
- **2 Full-CPU Pipeline & Corner-Case Torture Suites (`tb_riscv_top.sv`, `tb_riscv_corner_cases.sv`):**
  1. `LUI` + PC-relative `AUIPC` accuracy.
  2. `x0` write-followed-immediately-by-read forwarding immunity (`ADDI x0, x0, 99 → ADD x3, x0, x2`).
  3. 3-stage `EX > MEM > WB` simultaneous WAW/RAW collision priority on the same destination register.
  4. Sub-word negative byte store (`SB`) followed by signed (`LB`) vs. unsigned (`LBU`) sign-extension checks.
  5. Negative arithmetic right shift (`SRAI`) + signed (`SLTI`) vs. unsigned (`SLTIU`) comparisons.
  6. `JALR` odd-target LSB clearing (`target & ~1`), `PC + 4` return link save, and 2-stage pipeline flush.
  7. Simultaneous `EX`-stage taken `BNE` overriding and flushing a younger `ID`-stage wrong-path `JAL`, plus back-to-back `LW → SW` load-to-store stall & forwarding.

---

## Physical Implementation Results

### 1. Custom ASIC Implementation (`LibreLane`: `Yosys → OpenROAD → SkyWater SKY130HD`)
| Parameter | Result | Notes |
| :--- | :---: | :--- |
| **PDK / Standard Cell Library** | **SkyWater `SKY130A`** | `130 nm` CMOS (`sky130_fd_sc_hd`) |
| **Clock Target (`nom_tt_025C_1v80`)** | **`10.0 ns` (`100.0 MHz`)** | Max Operating Freq: **`~111.4 MHz`** |
| **Setup / Hold Slack (`WNS` / `WHS`)** | **`+1.03 ns` / `+0.30 ns`** | `0` internal `r2r` hold violations across all 9 PVT corners |
| **Active Standard-Cell Area** | **`250,230 µm²`** | Die BBox: `672.6 µm × 683.3 µm` (`0.460 mm²`, incl. on-chip `64×32` Data RAM + `32×32` RegFile) |
| **Standard Cell Instances** | **`26,517` cells** | `3,459` DFFs, `10,051` logic gates, `575` CTS clock buffers (`81,646` total physical instances) |
| **Routed Wirelength & Vias** | **`864,443 µm` (`0.864 m`)** | `20,037` nets & `157,047` vias across `li1` + `met1`–`met5` |
| **Total Power (@ `100 MHz, 1.8 V`)** | **`31.86 mW`** | Worst-case `VPWR` IR drop: `0.73 mV` |
| **DRC (Magic & KLayout) / GDS XOR** | **`0 Violations` ✅** | `0` GDSII XOR differences |
| **LVS (Netgen) & Antenna** | **`PASS (0 Errors)` ✅** | 100% layout-vs-schematic match |

### 2. FPGA Implementation & STA (`AMD Kintex-7 xc7k70tfbv676-1`, Vivado 2025.2)
| Resource / Metric | Result | Notes |
| :--- | :---: | :--- |
| **Clock Target / $F_{\max}$** | **`100.0 MHz` / `125.9 MHz`** | Critical path: `7.944 ns` (`9` logic levels: `EX Branch → ID Flush → Mux → ID/EX`) |
| **Setup / Hold Slack (`WNS` / `WHS`)** | **`+2.056 ns` / `+0.075 ns`** | `0` failing endpoints (`2,929` total endpoints) |
| **Slice LUTs** | **`1,678` (`4.09%`)** | `1,646` Logic LUTs + `32` `RAM64X1S` Distributed SRAMs |
| **Slice Flip-Flops** | **`1,413` (`1.72%`)** | **Inferred Latches: `0`** |
| **Core Dynamic Power (@ `100 MHz`)** | **`23 mW`** | `55 mW` total dynamic incl. I/O pads |

---

## Repository Structure
```text
├── rtl/            # Synthesizable SystemVerilog RTL modules & packages
├── tb/             # Self-checking unit & full-pipeline corner-case testbenches
├── asic/           # LibreLane / OpenLane 2 SKY130 config.json & signoff metrics.json
├── constraints/    # Vivado XDC timing constraints (100 MHz)
└── images/         # SKY130 GDSII / OpenROAD physical layout, clock-tree & heatmap renders
```
