# Package openofdm_tx and side_ch as IPs, then connect them in a block design
# Usage (Vivado Tcl Console): source C:/Users/20103/Desktop/openwifi-hw/ip/build_tx_sidech_bd.tcl
set IP    C:/Users/20103/Desktop/openwifi-hw/ip
set PART  xc7z020clg484-1          ;# ZC702. For ZC706 use xc7z045ffg900-2
set REPO  $IP/ip_repo_local
set BUILD $IP/tx_sidech_build

catch {close_sim -force}
catch {close_project}

# ---------- 1. package one RTL folder as an IP ----------
proc package_rtl {name top files} {
    global PART REPO BUILD
    create_project -force pkg_$name $BUILD/pkg_$name -part $PART
    add_files -norecurse $files
    set_property top $top [current_fileset]
    update_compile_order -fileset sources_1
    ipx::package_project -root_dir $REPO/$name -vendor openwifi.local -library user \
        -taxonomy /UserIP -import_files -set_current true -force
    set c [ipx::current_core]
    set_property display_name $name $c
    set_property core_revision 1 $c
    ipx::create_xgui_files $c
    ipx::update_checksums $c
    ipx::save_core $c
    ipx::unload_core $c
    close_project
    puts "### packaged $name into $REPO/$name"
}

set tx_files {}
foreach f [glob $IP/openofdm_tx/src/*.v $IP/openofdm_tx/src/*.mem] {
    if {[string match *_tb.v $f]} continue
    lappend tx_files $f
}
package_rtl openofdm_tx openofdm_tx $tx_files
package_rtl side_ch side_ch [glob $IP/side_ch/src/*.v]

# ---------- 2. project + block design ----------
create_project -force tx_sidech $BUILD/tx_sidech -part $PART
set_property ip_repo_paths $REPO [current_project]
update_ip_catalog -rebuild

create_bd_design tx_sidech
set tx [create_bd_cell -type ip -vlnv openwifi.local:user:openofdm_tx:1.0 openofdm_tx_0]
set sc [create_bd_cell -type ip -vlnv openwifi.local:user:side_ch:1.0 side_ch_0]
set cc [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0]
set_property -dict [list CONFIG.NUM_PORTS {2} CONFIG.IN0_WIDTH {16} CONFIG.IN1_WIDTH {16}] $cc

# clock and reset (100 MHz, same clock for both, as in openwifi)
create_bd_port -dir I -type clk -freq_hz 100000000 clk
create_bd_port -dir I -type rst resetn
set_property CONFIG.POLARITY ACTIVE_LOW [get_bd_ports resetn]
connect_bd_net [get_bd_ports clk] [get_bd_pins openofdm_tx_0/clk] [get_bd_pins openofdm_tx_0/s00_axi_aclk] \
    [get_bd_pins side_ch_0/s00_axi_aclk] [get_bd_pins side_ch_0/m00_axis_aclk] [get_bd_pins side_ch_0/s00_axis_aclk]
connect_bd_net [get_bd_ports resetn] [get_bd_pins openofdm_tx_0/phy_tx_arestn] [get_bd_pins openofdm_tx_0/s00_axi_aresetn] \
    [get_bd_pins side_ch_0/s00_axi_aresetn] [get_bd_pins side_ch_0/m00_axis_aresetn] [get_bd_pins side_ch_0/s00_axis_aresetn]

# THE CONNECTION: transmitter output -> side channel (same as openwifi's own block design)
connect_bd_net [get_bd_pins openofdm_tx_0/result_i] [get_bd_pins xlconcat_0/In0]
connect_bd_net [get_bd_pins openofdm_tx_0/result_q] [get_bd_pins xlconcat_0/In1]
connect_bd_net [get_bd_pins xlconcat_0/dout] [get_bd_pins side_ch_0/openofdm_tx_iq0]
connect_bd_net [get_bd_pins openofdm_tx_0/result_iq_valid] [get_bd_pins side_ch_0/openofdm_tx_iq_valid]
connect_bd_net [get_bd_pins openofdm_tx_0/phy_tx_started] [get_bd_pins side_ch_0/phy_tx_started]
connect_bd_net [get_bd_pins openofdm_tx_0/phy_tx_done] [get_bd_pins side_ch_0/phy_tx_done]

# transmitter inputs come from outside (in openwifi they come from tx_intf)
foreach p {phy_tx_start bram_din bram_addr result_iq_hold result_iq_valid result_i result_q phy_tx_done phy_tx_started} {
    make_bd_pins_external [get_bd_pins openofdm_tx_0/$p]
}
# AXI buses go outside (in openwifi: ARM processor and DMA)
foreach i {openofdm_tx_0/s00_axi side_ch_0/s00_axi side_ch_0/m00_axis side_ch_0/s00_axis} {
    make_bd_intf_pins_external [get_bd_intf_pins $i]
}

regenerate_bd_layout
validate_bd_design
save_bd_design
set bdf [get_files tx_sidech.bd]
add_files -norecurse [make_wrapper -files $bdf -top]
update_compile_order -fileset sources_1
puts "### DONE: block design tx_sidech created in $BUILD/tx_sidech"
