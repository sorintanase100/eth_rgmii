# Ethernet MAC implementation with RGMII

A Verilog implementation of Ethernet frame generation and reception for 1 Gbps
Gigabit Ethernet using the RGMII interface. This project was developed as part
of a bachelor degree project and targets the Digilent Genesys 2 board.

<p align="center">
  <img src="./IEEE_802_3_Ethernet_Frame_Format.png"
       alt="IEEE 802.3 Ethernet frame format">
</p>

## Features

- Ethernet MAC frame generation and reception
- RGMII transmit and receive datapaths using DDR primitives
- Transmit and receive clock generation and phase control
- Preamble, start-frame delimiter, header, payload, and FCS handling
- CRC-32 generation and checking
- ARP request generation and ARP reply handling
- Basic ICMP and UDP payload generation
- Pushbutton-controlled payload type and frame length
- Synchronous FIFO buffering
- Simulation testbench for the Ethernet transmit path

## Hardware requirements

- Digilent Genesys 2
- Gigabit Ethernet RJ-45 connection
- Xilinx Vivado
- The board's 200 MHz differential system clock

The supplied constraints file is
[`rtl/constraints/Genesys-2-Master.xdc`](rtl/constraints/Genesys-2-Master.xdc).

## Repository layout

```text
rtl/
  additionals/
    buttons.v            Pushbutton packet controls
  constraints/
    Genesys-2-Master.xdc
  ip/
    clk_wiz_0.xci        Vivado clocking IP
    clk_wiz_1.xci        Receive clocking IP
  tb/
    ethernet_tx_tb.v     Top-level transmit testbench
  verilog/
    ethernet_top.v       Top-level RGMII integration
    packet_gen.v         Ethernet transmit state machine
    packet_recv.v        Ethernet receive state machine
    eth_header_gen.v     Ethernet header construction
    crc_gen.v            CRC-32 generation/checking
    arp_gen.v
    arp_recv.v
    endian_switch.v
    eth_rst_gen.v
    rst_gen.v
    my_fifo.v
```

## Build and run in Vivado

1. Create a new RTL project for the **Genesys 2**.
2. Add every Verilog file under `rtl/verilog/` and `rtl/additionals/`.
3. Add both clocking IP files under `rtl/ip/`.
4. Add `rtl/constraints/Genesys-2-Master.xdc`.
5. Set `rtl/verilog/ethernet_top.v` as the top module.
6. Generate the IP output products and bitstream, then program the board.

The top module uses the board's 200 MHz differential clock, with separate
clock generation for RGMII transmit and receive operations. Reset is mapped to
the board reset button, and Ethernet pins are mapped in the constraints file.

## Packet controls

The payload mode is selected from the board pushbuttons:

| Button | Function |
| --- | --- |
| BTNC | 64-byte payload |
| BTND | 256-byte payload |
| BTNL | UDP payload |
| BTNR | ICMP payload |
| BTNU | ARP payload |

When no protocol mode is selected, the default payload length is 128 bytes.
Frames are generated periodically by the top module and are transmitted through
the PHY using RGMII.

## Simulation

`rtl/tb/ethernet_tx_tb.v` provides a basic Verilog testbench. It generates the
200 MHz differential clock and reset and exercises the pushbutton packet
selections.

The testbench is intended as a starting point for simulation and is not a
self-checking Ethernet conformance suite.

## Project status

This is an educational MAC-layer design, not a complete or production-ready
Ethernet implementation. It does not include a complete TCP/IP network stack,
MDIO PHY configuration, or guaranteed interoperability with every network host
or switch. Verify timing, frame behavior, and protocol fields with a logic
analyzer or packet capture tool before use.
