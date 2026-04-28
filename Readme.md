# FPGA-Based Secure Transmission of Biomedical Images

> RTL implementation of DNA-based image encryption on Zynq-7000 FPGA using AXI4-Stream pipeline, FSM control, and 4-row line buffering.

---

## Overview

This project implements a hardware-accelerated image encryption system targeting the **Xilinx Zynq-7000 SoC**. The system encrypts 512×512 grayscale biomedical images (MRI, CT, X-ray) using a two-stage pipeline: **DNA encoding** followed by **XOR-based encryption**.

The design leverages the Zynq PS-PL architecture where the ARM Processing System manages DMA data transfers and the Programmable Logic implements the real-time encryption pipeline.

---

## Architecture

```
ARM PS (Zynq)
    │
    │  AXI DMA
    ▼
┌─────────────────────────────────────────────────┐
│              Programmable Logic (PL)             │
│                                                  │
│  AXI4-Stream        ┌──────────────┐             │
│  Slave ────────────▶│ Line Buffer  │             │
│  (pixel in)         │ 4×512 FIFO   │             │
│                     └──────┬───────┘             │
│                            │                     │
│                     ┌──────▼───────┐             │
│                     │ FSM Control  │             │
│                     │ IDLE→LOAD→   │             │
│                     │ ENC→OUT→DONE │             │
│                     └──────┬───────┘             │
│                            │                     │
│              mode=0        │        mode=1        │
│         ┌──────────────────┤                     │
│         ▼                  ▼                     │
│  ┌─────────────┐   ┌─────────────┐              │
│  │ DNA Encoder │   │ XOR Decrypt │              │
│  │  8b → 32b   │   │  Reverse    │              │
│  └──────┬──────┘   │  Pipeline   │              │
│         │          └──────┬──────┘              │
│  ┌──────▼──────┐          │                     │
│  │ XOR Encrypt │          │                     │
│  │  key=0xA5   │          │                     │
│  └──────┬──────┘          │                     │
│         └────────┬─────────┘                     │
│                  ▼                               │
│           AXI4-Stream                           │
│           Master ──────────────────────────────▶│
│           (encrypted out)                        │
└─────────────────────────────────────────────────┘
    │
    │  AXI DMA → DDR
    ▼
 Cipher Image stored in memory
```

---

## DNA Encoding Scheme

Each 8-bit pixel is split into four 2-bit segments, each mapped to a DNA nucleotide:

| 2-bit Value | Nucleotide | ASCII |
|-------------|------------|-------|
| `00`        | A          | 0x41  |
| `01`        | T          | 0x54  |
| `10`        | C          | 0x43  |
| `11`        | G          | 0x47  |

**Example:**
```
Pixel = 0xAD = 10101101
Segments: 10 | 10 | 11 | 01
DNA:       C  |  C  |  G  | T  → 0x43_43_47_54
XOR Key:   0xA5A5A5A5
Encrypted: 0xE6E6E2F1
```

---

## File Structure

```
fpga-dna-image-encryption/
├── src/
│   ├── dna_encoder.v       # 8-bit pixel → 32-bit DNA sequence
│   ├── xor_encrypt.v       # XOR encryption on DNA data
│   ├── xor_decrypt.v       # Reverse pipeline decryption
│   ├── line_buffer.v       # 4×512 FIFO row buffer
│   ├── fsm_control.v       # FSM: IDLE→LOAD→ENCRYPT→OUTPUT→DONE
│   ├── top.v               # Top-level AXI4-Stream integration
│   └── tb_top.v            # Testbench (multi-pixel stream)
├── docs/
│   └── paper.pdf           # Project paper
└── README.md
```

---

## Module Descriptions

### `dna_encoder.v`
Converts 8-bit grayscale pixel to 32-bit DNA representation. Each 2-bit segment maps to an 8-bit ASCII nucleotide code. Single clock latency, fully pipelined.

### `xor_encrypt.v`
Applies hardcoded 32-bit XOR key (`0xA5A5A5A5`) to the DNA-encoded data. Single clock latency.

### `xor_decrypt.v`
Reverse pipeline: XOR to recover DNA sequence, then DNA decode back to 8-bit pixel. Two-stage pipeline (XOR stage + decode stage).

### `line_buffer.v`
4-row × 512-pixel FIFO buffer. Accepts pixels row by row from AXI4-Stream slave, releases them to the encryption pipeline. Prevents pipeline stalls during DMA bursts.

### `fsm_control.v`
Five-state FSM (IDLE → LOAD → ENCRYPT → OUTPUT → DONE) coordinating buffer reads, pipeline enables, and AXI handshaking. Supports mode select (encrypt/decrypt).

### `top.v`
Top-level integration. Connects AXI4-Stream slave/master interfaces, line buffer, FSM, and encrypt/decrypt pipelines. Mode input selects encrypt or decrypt path.

---

## FPGA Resource Utilization (Zynq-7000)

| Resource | DNA Encryption | Caesar Encryption |
|----------|---------------|------------------|
| LUTs     | 40            | 164              |
| I/O Pins | 8             | 32               |

DNA encryption uses fewer I/O pins and achieves better power-per-operation due to parallel pipelined processing.

---

## Simulation

### Using Icarus Verilog (free, no Vivado needed)

```bash
# Install
sudo apt install iverilog gtkwave

# Compile
iverilog -o sim.out src/dna_encoder.v src/xor_encrypt.v src/xor_decrypt.v \
         src/line_buffer.v src/fsm_control.v src/top.v src/tb_top.v

# Run
vvp sim.out

# View waveforms
gtkwave tb_top.vcd
```

---

## Target Hardware

- **Board:** Xilinx Zynq-7000 (ZedBoard / PYNQ-Z2)
- **Tool:** Xilinx Vivado 2023.x
- **Interface:** AXI4-Stream (PS ↔ PL via AXI DMA)
- **Language:** Verilog HDL

---

## Key Design Decisions

- **Line buffer** prevents pipeline stalls when DMA burst rate varies
- **FSM control** decouples data flow from processing logic
- **AXI4-Stream** with full handshaking (tvalid + tready) ensures no data loss
- **Mode select** allows same top module to handle both encrypt and decrypt
- **Fixed-point arithmetic** throughout — no floating point, minimizes LUT usage

---

## Authors

- Ibrahim Badhusha M H — RTL Design, FPGA Implementation
- Adwaith Krishna P
- Basil Biju
- Althaf Abdul Samad

Guided by: Dr. Abhilash Antony, Head of ECE, MITS Ernakulam

---

## Reference

> "FPGA-Based Secure Transmission of Biomedical Images" — MITS ECE Department, 2025
