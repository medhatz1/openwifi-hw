# STAGE 3: the full openwifi PL (6 IPs) without the radio and the ARM:
#   openofdm_tx, tx_intf, rx_intf (internal loopback), openofdm_rx, xpu, side_ch
# Wiring is copied automatically from openwifi's own block design script (openwifi_ip_ultra_scale.tcl)
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
catch {close_sim -force}
catch {close_project}

package_rtl xpu xpu [dir_files xpu]
foreach {n f} {openofdm_tx tx_files openofdm_rx rx_files} {
    if {![file exists $REPO/$n/component.xml]} { package_rtl $n $n [$f] }
}
foreach n {tx_intf rx_intf side_ch} {
    if {![file exists $REPO/$n/component.xml]} { package_rtl $n $n [dir_files $n] }
}

create_project -force stage3 $BUILD/stage3 -part $PART
set_property ip_repo_paths $REPO [current_project]
update_ip_catalog -rebuild
create_bd_design sys_stage3

set CELLS {openofdm_tx_0 openofdm_tx tx_intf_0 tx_intf rx_intf_0 rx_intf openofdm_rx_0 openofdm_rx xpu_0 xpu side_ch_0 side_ch}
foreach {n v} $CELLS { create_bd_cell -type ip -vlnv openwifi.local:user:$v:1.0 $n }
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {2} CONFIG.IN0_WIDTH {16} CONFIG.IN1_WIDTH {16}] [get_bd_cells xlconcat_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 xlslice_0
set_property -dict [list CONFIG.DIN_WIDTH {32} CONFIG.DIN_FROM {31} CONFIG.DIN_TO {16} CONFIG.DOUT_WIDTH {16}] [get_bd_cells xlslice_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 xlslice_1
set_property -dict [list CONFIG.DIN_WIDTH {32} CONFIG.DIN_FROM {15} CONFIG.DIN_TO {0} CONFIG.DOUT_WIDTH {16}] [get_bd_cells xlslice_1]
set MINE {openofdm_tx_0 tx_intf_0 rx_intf_0 openofdm_rx_0 xpu_0 side_ch_0 xlconcat_0 xlslice_0 xlslice_1}

# ---- copy every net between our cells from openwifi's block design script ----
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
puts "### copied $n_nets nets from openwifi_ip_ultra_scale.tcl"
# openofdm_rx/Fc_in_MHz has no connection in openwifi_ip_ultra_scale.tcl (a newer port). Left at 0 it breaks the
# receiver's phase tracking (rot_after_fft divides by Fc). xpu/channel carries the RF frequency in MHz (XPU_REG_BAND_CHANNEL).
connect_bd_net [get_bd_pins xpu_0/channel] [get_bd_pins openofdm_rx_0/Fc_in_MHz]

# ---- clocks and resets ----
create_bd_port -dir I -type clk -freq_hz 100000000 clk
create_bd_port -dir I -type clk -freq_hz 40000000 adc_clk
create_bd_port -dir I -type rst resetn
create_bd_port -dir I -type rst adc_rst
set_property CONFIG.POLARITY ACTIVE_LOW  [get_bd_ports resetn]
set_property CONFIG.POLARITY ACTIVE_HIGH [get_bd_ports adc_rst]
connect_bd_net [get_bd_ports clk]     [get_bd_pins openofdm_tx_0/clk]
connect_bd_net [get_bd_ports clk]     [get_bd_pins xpu_0/ps_clk]
connect_bd_net [get_bd_ports resetn]  [get_bd_pins openofdm_tx_0/phy_tx_arestn]
connect_bd_net [get_bd_ports adc_clk] [get_bd_pins rx_intf_0/adc_clk]
connect_bd_net [get_bd_ports adc_rst] [get_bd_pins rx_intf_0/adc_rst]
# any clock/reset pin still without a driver goes to clk / resetn
foreach p [get_bd_pins -of [get_bd_cells $MINE] -filter {DIR == I}] {
    if {[llength [get_bd_nets -quiet -of $p]]} continue
    set nm [get_property NAME $p]
    if {[string match *aclk $nm] || $nm eq "clk"} { connect_bd_net [get_bd_ports clk] $p }
    if {[string match *aresetn $nm]} { connect_bd_net [get_bd_ports resetn] $p }
}

# ---- what the radio would drive ----
make_bd_pins_external [get_bd_pins tx_intf_0/dac_ready]
# ---- PS side: AXI-Lite (0 openofdm_tx, 1 tx_intf, 2 rx_intf, 3 openofdm_rx, 4 xpu, 5 side_ch) and DMA streams ----
foreach i {openofdm_tx_0/s00_axi tx_intf_0/s00_axi rx_intf_0/s00_axi openofdm_rx_0/s00_axi xpu_0/s00_axi side_ch_0/s00_axi
           tx_intf_0/s00_axis rx_intf_0/m00_axis side_ch_0/m00_axis side_ch_0/s00_axis} {
    make_bd_intf_pins_external [get_bd_intf_pins $i]
}

regenerate_bd_layout
validate_bd_design
save_bd_design
add_files -norecurse [make_wrapper -files [get_files sys_stage3.bd] -top]
set_property top sys_stage3_wrapper [get_filesets sources_1]
add_files -fileset sim_1 -norecurse [list $IP/system_test/stage3/tb_stage3.v $IP/system_test/axil_master.v]
set_property top tb_stage3 [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "### STAGE 3 project ready: $BUILD/stage3"
