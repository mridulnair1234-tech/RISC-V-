# 32-Bit 5-Stage Pipelined RISC-V (`RV32I`) Processor — RTL to GDSII & FPGA

A complete **32-bit 5-Stage Pipelined RISC-V (`RV32I`) Processor** architected from the gate/PLA level up in **Logisim-Evolution**, implemented in synthesizable **SystemVerilog**, functionally verified using self-checking assertion testbenches in **Siemens Questa 2025.2** & **AMD Vivado**, and physically implemented across **both**:
1. **Custom Silicon ASIC (`RTL-to-GDSII`)** via **LibreLane (`Yosys → OpenROAD → SkyWater SKY130 130 nm PDK`)** — achieving a compact **`458.9 µm × 469.6 µm` (`0.215 mm²`)** core die (`90,487 µm²` logic + sequential cells), **0 DRC violations**, **0 Antenna violations**, and **LVS PASS**.
2. **FPGA Place, Route & Static Timing Analysis (STA)** on **AMD Kintex-7 (`xc7k70t`)** — achieving **133.3 MHz $F_{\max}$** (`WNS = +2.499 ns`) and **0 inferred latches**.

---

## SkyWater `SKY130` (`130 nm`) Physical Chip Layout (`458.9 µm × 469.6 µm`)

| Full 5-Metal-Layer Routed Die (`14,387` Standard Cells) | Balanced Clock Tree (`CTS`, `1,410` DFFs) |
| :---: | :---: |
| ![Routed SKY130 RISC-V Die](images/riscv_routed_chip.png) | ![Clock Tree Distribution](images/riscv_clock_tree.png) |

| Placement Density Heatmap (`0.554 m` Routed Wiring, `96,016` Vias) |
| :---: |
| <img src="images/riscv_heatmap.png" width="65%"/> |

---

## 5-Stage Pipeline Microarchitecture (`IF → ID → EX → MEM → WB`)

- **`IF` (Instruction Fetch):**
  - 32-bit external instruction memory interface (`imem_addr` / `imem_rdata`).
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
- **`MEM` (Load/Store Byte-Lane Alignment & External Data SRAM Interface):**
  - Dedicated sub-word load/store alignment unit driving external synchronous Data RAM (`dmem_addr`, `dmem_wdata`, 4-bit byte-write strobe `strb`, `dmem_rdata`) supporting byte (`SB/LB/LBU`), halfword (`SH/LH/LHU`), and word (`SW/LW`) operations with sign and zero extension.
- **`WB` (Writeback & Register File):**
  - On-chip `32 × 32-bit` architectural Register File with `x0` permanently hardwired to `32'h0000_0000`.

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

## Physical Implementation & PPA Optimization Results

### 1. Custom ASIC Implementation (`LibreLane`: `Yosys → OpenROAD → SkyWater SKY130HD`)

Externalizing the `64 × 32-bit` Data RAM storage array off-core (replacing `2,048` synthesized standard-cell flip-flops with a clean byte-strobed SRAM bus interface while keeping the `32 × 32` Register File on-die) **reduced total silicon die area by `53.1%`** and **flip-flop count by `59.2%`**:

| Parameter | Core + External DMEM (v2) | With On-Die DFF Data RAM (v1) |
| :--- | :---: | :---: |
| **PDK / Standard Cell Library** | **SkyWater `SKY130A` (`sky130_fd_sc_hd`)** | SkyWater `SKY130A` (`sky130_fd_sc_hd`) |
| **Die Dimensions & Area** | **`458.9 µm × 469.6 µm` (`215,476 µm²`, `-53.1%`)** | `672.6 µm × 683.3 µm` (`459,540 µm²`) |
| **Core Logic + Sequential Area** | **`90,487 µm²`** (`128,834 µm²` total incl. buffers) | `176,169 µm²` (`250,230 µm²` total incl. buffers) |
| **Sequential Cells (DFFs)** | **`1,410` DFFs (`-59.2%`)** (`992` RegFile + `418` pipeline) | `3,459` DFFs |
| **Total Standard Cell Instances** | **`14,387` cells (`-45.7%`)** | `26,517` cells |
| **Routed Wirelength & Vias** | **`553,780 µm` (`0.554 m`) / `96,016` vias** | `864,443 µm` (`0.864 m`) / `157,047` vias |
| **Max Frequency ($F_{\max}$)** | **`~111 MHz` Typical (`tt`) / `169.3 MHz` Fast (`ff`)** | `111.4 MHz` Typical (`WNS = +1.03 ns` @ `100 MHz`) |
| **Internal `r2r` Hold Violations** | **`0` across all 9 PVT corners (`+0.33 ns` `tt`)** | `0` across all 9 PVT corners (`+0.30 ns` `tt`) |
| **Total Power (`nom_tt_025C_1v80`)** | **`33.2 mW`** (Worst `VPWR` IR drop: `2.03 mV`) | `31.86 mW` (@ `100 MHz`) |
| **DRC (Magic & KLayout) / GDS XOR** | **`0 Violations` / `0` XOR Diff ✅** | `0 Violations` / `0` XOR Diff ✅ |
| **LVS (Netgen) & Antenna** | **`PASS (0 Errors)` ✅** | `PASS (0 Errors)` ✅ |

### 2. FPGA Implementation & STA (`AMD Kintex-7 xc7k70tfbv676-1`, Vivado 2025.2)
| Resource / Metric | Result | Notes |
| :--- | :---: | :--- |
| **Clock Target / $F_{\max}$** | **`100.0 MHz` / `133.3 MHz`** | Critical path: `7.501 ns` (`EX Branch → ID Flush → Mux → ID/EX`) |
| **Setup / Hold Slack (`WNS` / `WHS`)** | **`+2.499 ns` / `+0.145 ns`** | `0` failing endpoints (`2,678` total endpoints) |
| **Slice LUTs** | **`1,638` (`4.00%`)** | Pure combinational logic (`0` LUT-RAMs) |
| **Slice Flip-Flops** | **`1,418` (`1.73%`)** | `1,415` `FDRE` + `3` `FDSE`; **Inferred Latches: `0`** |

---

## Repository Structure
```text
├── rtl/            # Synthesizable SystemVerilog RTL modules & packages
├── tb/             # Self-checking unit & full-pipeline corner-case testbenches
├── asic/           # LibreLane / OpenLane 2 SKY130 config.json & signoff metrics.json
├── constraints/    # Vivado XDC timing constraints (100 MHz)
└── images/         # SKY130 GDSII / OpenROAD physical layout, clock-tree & heatmap renders
```
