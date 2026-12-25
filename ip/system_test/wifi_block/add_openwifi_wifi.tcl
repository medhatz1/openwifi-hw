# Add the whole openwifi WiFi system (ZC702, no AD9361) to YOUR block design as one block called "wifi".
# Vivado 2025.1, a project for the ZC702 (xc7z020clg484-1), its block design open, with a Zynq PS cell in it.
#   source <this folder>/add_openwifi_wifi.tcl
# Optional before sourcing:  set WIFI_PS <name of your Zynq PS cell>   (default: the only processing_system7)
#
# What it does to your design:
#   PS:  M_AXI_GP0 on, S_AXI_HP0 on, FCLK_CLK0 = 100 MHz, FCLK_CLK1 = 40 MHz (needed by openwifi)
#   wifi/S_AXI <- M_AXI_GP0 (registers)   wifi/M_AXI -> S_AXI_HP0 (DMA to DDR)
#   wifi/clk_100 <- FCLK_CLK0   wifi/clk_40 <- FCLK_CLK1   wifi/resetn <- FCLK_RESET0_N
#   register addresses = the stage5 ones (0x4000_0000 ... , DMAs at 0x4040_0000 / 0x4041_0000), so the
#   board scripts (pynq_common.py) work unchanged with the new bitstream.
# M_AXI_GP0 and S_AXI_HP0 must be free: put your own peripherals on M_AXI_GP1 / another HP port.
# Implementation: openofdm_rx needs Performance_ExplorePostRoutePhysOpt to meet timing (see the last lines).
set D [file dirname [file normalize [info script]]]

# ---- sources: openwifi IPs, RX input module, clock-crossing constraints ----
set rp [get_property ip_repo_paths [current_project]]
if {[lsearch $rp $D/ip_repo] < 0} { set_property ip_repo_paths [concat $rp $D/ip_repo] [current_project] }
update_ip_catalog -rebuild
if {![llength [get_files -quiet */rx_iq_dma_in.v]]} { add_files -norecurse $D/rx_iq_dma_in.v; update_compile_order -fileset sources_1 }
if {![llength [get_files -quiet */wifi_clocks.xdc]]} { add_files -fileset constrs_1 -norecurse $D/wifi_clocks.xdc }

# ---- the PS ----
if {![info exists WIFI_PS]} { set WIFI_PS [get_bd_cells -filter {VLNV =~ *processing_system7*}] }
set ps [get_bd_cells $WIFI_PS]
if {[llength $ps] != 1} { error "set WIFI_PS to the name of your Zynq PS cell (found: '$ps')" }
set_property -dict [list CONFIG.PCW_USE_M_AXI_GP0 {1} CONFIG.PCW_USE_S_AXI_HP0 {1} CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100} \
    CONFIG.PCW_EN_CLK1_PORT {1} CONFIG.PCW_FPGA1_PERIPHERAL_FREQMHZ {40}] $ps
foreach p {M_AXI_GP0 S_AXI_HP0} {
    if {[llength [get_bd_intf_nets -quiet -of [get_bd_intf_pins $ps/$p]]]} {
        error "$ps/$p is already used: move your peripheral to M_AXI_GP1 / S_AXI_HP1..3, the wifi block needs this port"
    }
}

# ---- the block ----
source $D/wifi_hier.tcl
create_hier_cell_wifi [current_bd_instance .] wifi
connect_bd_intf_net [get_bd_intf_pins $ps/M_AXI_GP0] [get_bd_intf_pins wifi/S_AXI]
connect_bd_intf_net [get_bd_intf_pins wifi/M_AXI] [get_bd_intf_pins $ps/S_AXI_HP0]
foreach {from to} [list $ps/FCLK_CLK0 wifi/clk_100 $ps/FCLK_CLK0 $ps/M_AXI_GP0_ACLK $ps/FCLK_CLK0 $ps/S_AXI_HP0_ACLK \
                        $ps/FCLK_CLK1 wifi/clk_40 $ps/FCLK_RESET0_N wifi/resetn] {
    set n [get_bd_nets -quiet -of [get_bd_pins $from]]
    if {[llength [get_bd_nets -quiet -of [get_bd_pins $to]]]} continue          ;# already driven (e.g. your own clock net)
    if {[llength $n]} { connect_bd_net -net $n [get_bd_pins $to] } else { connect_bd_net [get_bd_pins $from] [get_bd_pins $to] }
}

# ---- addresses: same as stage5, then the DMA masters -> DDR ----
source $D/wifi_addr.tcl
foreach a $WIFI_ADDR {
    lassign $a seg off rng
    assign_bd_address -target_address_space [get_bd_addr_spaces $ps/Data] -offset $off -range $rng [get_bd_addr_segs /wifi$seg]
}
assign_bd_address
validate_bd_design
puts "### wifi block added. Before implementation:  set_property strategy Performance_ExplorePostRoutePhysOpt \[get_runs impl_1\]"
