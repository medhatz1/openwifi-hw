# openwifi WiFi block for the ZC702 (Vivado 2025.1)

The whole WiFi system (openofdm_tx, tx_intf, rx_intf, openofdm_rx, xpu, side_ch, 2 AXI DMAs, RX sample input)
as ONE block called `wifi` that you add to your own block design with one command.

## Needs
- **Vivado 2025.1** (it will not open in 2021.1). Your project's SystemVerilog opens fine in 2025.1.
- A project for the **ZC702** (part `xc7z020clg484-1`, board preset `xilinx.com:zc702:part0`), not the PYNQ-Z2.
- A block design with a **Zynq PS** (`processing_system7`) using the ZC702 preset.
- **M_AXI_GP0 and S_AXI_HP0 free**: put your own peripherals on **M_AXI_GP1** and **S_AXI_HP1..3**.

## Add it
1. Copy this whole folder somewhere on your PC (keep the files together).
2. Open your project and your block design, then in the Tcl console:
   ```
   source <folder>/add_openwifi_wifi.tcl
   ```
   (If your PS cell has an unusual name: `set WIFI_PS <name>` first.)
3. Before implementation:
   ```
   set_property strategy Performance_ExplorePostRoutePhysOpt [get_runs impl_1]
   ```
   Without it openofdm_rx misses timing by ~0.1 ns.

## What the script changes in your design
| What | Value |
|---|---|
| PS clocks | FCLK_CLK0 = **100 MHz**, FCLK_CLK1 = **40 MHz** (radio clock) |
| `wifi/S_AXI` | <- PS M_AXI_GP0 (registers) |
| `wifi/M_AXI` | -> PS S_AXI_HP0 (DMA to DDR) |
| `wifi/clk_100`, `wifi/clk_40`, `wifi/resetn` | <- FCLK_CLK0, FCLK_CLK1, FCLK_RESET0_N |
| Files added | `ip_repo/` (IP repository), `rx_iq_dma_in.v`, `wifi_clocks.xdc` |

## Register addresses (do not change: the board Python scripts use them)
| Block | Address |
|---|---|
| openofdm_tx | 0x4000_0000 |
| tx_intf | 0x4000_1000 |
| rx_intf | 0x4000_2000 |
| openofdm_rx | 0x4000_3000 |
| xpu | 0x4000_4000 |
| side_ch | 0x4000_5000 |
| DMA0 (TX packets / side channel) | 0x4040_0000 |
| DMA1 (RX samples in / RX packets out) | 0x4041_0000 |

Your own peripherals: use other addresses (e.g. 0x4100_0000 and up, or 0x8000_0000 on GP1).

## Space left for your logic (WiFi alone, ZC702)
LUT 36,905 / 53,200 (69%), FF 44%, BRAM 112.5 / 140 (80%), DSP 134 / 220 (61%).
So about 16,000 LUTs, 27 BRAM tiles and 86 DSPs are left.

## Tested
`test_wifi_block.tcl` does exactly the steps above in a new project with only a PS:
addresses match, timing met (WNS +0.065 ns, WHS +0.006 ns), bitstream `sys_wifitest.bit`.

## Rebuilding this package (WiFi team)
`stage4/build_stage4.tcl` -> `stage5/build_stage5_board.tcl` -> `make_wifi_block.tcl` (-> `test_wifi_block.tcl`).
