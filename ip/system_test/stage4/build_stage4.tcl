# STAGE 4: full system for the ZC702 board: Zynq PS (ARM) + 2 AXI DMA + the 6 openwifi IPs.
# The radio (AD9361) side is left as external ports. Then synthesis + utilization report.
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
catch {close_sim -force}
catch {close_project}

foreach {n f} {openofdm_tx tx_files openofdm_rx rx_files} { if {![file exists $REPO/$n/component.xml]} { package_rtl $n $n [$f] } }
foreach n {tx_intf rx_intf side_ch xpu} { if {![file exists $REPO/$n/component.xml]} { package_rtl $n $n [dir_files $n] } }

create_project -force stage4 $BUILD/stage4 -part $PART
set bp [lindex [get_board_parts -quiet *zc702*] end]
if {$bp ne ""} { set_property board_part $bp [current_project]; puts "### board part: $bp" }
set_property ip_repo_paths $REPO [current_project]
update_ip_catalog -rebuild
create_bd_design sys_stage4

# ---------------- the 6 openwifi IPs, wired exactly like stage 3 ----------------
foreach {n v} {openofdm_tx_0 openofdm_tx tx_intf_0 tx_intf rx_intf_0 rx_intf openofdm_rx_0 openofdm_rx xpu_0 xpu side_ch_0 side_ch} {
    create_bd_cell -type ip -vlnv openwifi.local:user:$v:1.0 $n
}
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {2} CONFIG.IN0_WIDTH {16} CONFIG.IN1_WIDTH {16}] [get_bd_cells xlconcat_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 xlslice_0
set_property -dict [list CONFIG.DIN_WIDTH {32} CONFIG.DIN_FROM {31} CONFIG.DIN_TO {16} CONFIG.DOUT_WIDTH {16}] [get_bd_cells xlslice_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 xlslice_1
set_property -dict [list CONFIG.DIN_WIDTH {32} CONFIG.DIN_FROM {15} CONFIG.DIN_TO {0} CONFIG.DOUT_WIDTH {16}] [get_bd_cells xlslice_1]
set MINE {openofdm_tx_0 tx_intf_0 rx_intf_0 openofdm_rx_0 xpu_0 side_ch_0 xlconcat_0 xlslice_0 xlslice_1}
set fp [open $IP/openwifi_ip_ultra_scale.tcl r]; set ref [read $fp]; close $fp
set n_nets 0
foreach line [split $ref "\n"] {
    if {![string match "*connect_bd_net -net*" $line]} continue
    set pins {}
    foreach {all p} [regexp -all -inline {\[get_bd_pins ([^\]]+)\]} $line] {
        set cell [lindex [split $p /] 0]
        if {[lsearch $MINE $cell] >= 0 && [llength [get_bd_pins -quiet $p]]} { lappend pins [get_bd_pins $p] }
    }
    if {[llength $pins] >= 2} { connect_bd_net {*}$pins; incr n_nets }
}
puts "### copied $n_nets nets"
connect_bd_net [get_bd_pins xpu_0/channel] [get_bd_pins openofdm_rx_0/Fc_in_MHz]

# ---------------- Zynq PS7 with the ZC702 preset ----------------
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 ps7]
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable"} $ps
set_property -dict [list CONFIG.PCW_USE_S_AXI_HP0 {1} CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100} CONFIG.PCW_USE_M_AXI_GP0 {1}] $ps

# ---------------- 2 AXI DMA (same roles as openwifi) ----------------
foreach d {axi_dma_0 axi_dma_1} {
    create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 $d
    set_property -dict [list CONFIG.c_include_sg {1} CONFIG.c_sg_include_stscntrl_strm {0} CONFIG.c_m_axis_mm2s_tdata_width {64} \
        CONFIG.c_include_mm2s_dre {1} CONFIG.c_include_s2mm_dre {1} CONFIG.c_mm2s_burst_size {256} CONFIG.c_s2mm_burst_size {256} \
        CONFIG.c_m_axi_mm2s_data_width {64}] [get_bd_cells $d]
}
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins tx_intf_0/s00_axis]   ;# TX packets  PS -> tx_intf
connect_bd_intf_net [get_bd_intf_pins side_ch_0/m00_axis]    [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] ;# side channel -> PS
connect_bd_intf_net [get_bd_intf_pins axi_dma_1/M_AXIS_MM2S] [get_bd_intf_pins side_ch_0/s00_axis]
connect_bd_intf_net [get_bd_intf_pins rx_intf_0/m00_axis]    [get_bd_intf_pins axi_dma_1/S_AXIS_S2MM] ;# RX packets  rx_intf -> PS

# AXI-Lite registers of every block on M_AXI_GP0, DMA memory masters on S_AXI_HP0
foreach s {openofdm_tx_0/s00_axi tx_intf_0/s00_axi rx_intf_0/s00_axi openofdm_rx_0/s00_axi xpu_0/s00_axi side_ch_0/s00_axi axi_dma_0/S_AXI_LITE axi_dma_1/S_AXI_LITE} {
    apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config [list Clk_master {/ps7/FCLK_CLK0 (100 MHz)} Clk_slave {/ps7/FCLK_CLK0 (100 MHz)} Clk_xbar {/ps7/FCLK_CLK0 (100 MHz)} Master {/ps7/M_AXI_GP0} Slave /$s intc_ip {New AXI Interconnect} master_apm {0}] [get_bd_intf_pins $s]
}
foreach m {axi_dma_0/M_AXI_SG axi_dma_0/M_AXI_MM2S axi_dma_0/M_AXI_S2MM axi_dma_1/M_AXI_SG axi_dma_1/M_AXI_MM2S axi_dma_1/M_AXI_S2MM} {
    apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config [list Clk_master {/ps7/FCLK_CLK0 (100 MHz)} Clk_slave {/ps7/FCLK_CLK0 (100 MHz)} Clk_xbar {/ps7/FCLK_CLK0 (100 MHz)} Master /$m Slave {/ps7/S_AXI_HP0} intc_ip {Auto} master_apm {0}] [get_bd_intf_pins ps7/S_AXI_HP0]
}

# remaining clocks/resets of the openwifi IPs -> FCLK_CLK0 and the PS reset block
set rstpin [lindex [get_bd_pins -of [get_bd_cells -filter {VLNV =~ *proc_sys_reset*}] -filter {NAME == peripheral_aresetn}] 0]
foreach p [get_bd_pins -of [get_bd_cells $MINE] -filter {DIR == I}] {
    if {[llength [get_bd_nets -quiet -of $p]]} continue
    set nm [get_property NAME $p]
    if {[string match *aclk $nm] || $nm eq "clk" || $nm eq "ps_clk"} { connect_bd_net [get_bd_pins ps7/FCLK_CLK0] $p }
    if {[string match *aresetn $nm] || $nm eq "phy_tx_arestn"} { connect_bd_net $rstpin $p }
}

# radio side (AD9361 in openwifi) -> external ports
create_bd_port -dir I -type clk -freq_hz 40000000 adc_clk
connect_bd_net [get_bd_ports adc_clk] [get_bd_pins rx_intf_0/adc_clk]
foreach p {rx_intf_0/adc_data rx_intf_0/adc_valid rx_intf_0/gpio_status_rf tx_intf_0/dac_ready tx_intf_0/dac_data tx_intf_0/dac_valid} {
    make_bd_pins_external [get_bd_pins $p]
}
# adc_rst / dac_rst (active high, adc_clk domain) from a reset block on adc_clk
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_adc
connect_bd_net [get_bd_ports adc_clk] [get_bd_pins rst_adc/slowest_sync_clk]
connect_bd_net [get_bd_pins ps7/FCLK_RESET0_N] [get_bd_pins rst_adc/ext_reset_in]
set n [get_bd_nets -quiet -of [get_bd_pins rx_intf_0/adc_rst]]
if {[llength $n]} { connect_bd_net -net $n [get_bd_pins rst_adc/peripheral_reset] } \
else { connect_bd_net [get_bd_pins rst_adc/peripheral_reset] [get_bd_pins rx_intf_0/adc_rst] [get_bd_pins tx_intf_0/dac_rst] }

assign_bd_address
regenerate_bd_layout
validate_bd_design
save_bd_design
add_files -norecurse [make_wrapper -files [get_files sys_stage4.bd] -top]
set_property top sys_stage4_wrapper [get_filesets sources_1]
update_compile_order -fileset sources_1
puts "### STAGE 4 block design ready"
