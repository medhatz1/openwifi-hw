# STAGE 1: openofdm_tx IP -> rate_adapter -> openofdm_rx IP, in one block design
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
catch {close_sim -force}
catch {close_project}

package_rtl openofdm_tx openofdm_tx [tx_files]
package_rtl openofdm_rx openofdm_rx [rx_files]

create_project -force stage1 $BUILD/stage1 -part $PART
set_property ip_repo_paths $REPO [current_project]
update_ip_catalog -rebuild
add_files -norecurse $IP/system_test/stage1/rate_adapter.v
update_compile_order -fileset sources_1

create_bd_design sys_stage1
create_bd_cell -type ip -vlnv openwifi.local:user:openofdm_tx:1.0 openofdm_tx_0
create_bd_cell -type ip -vlnv openwifi.local:user:openofdm_rx:1.0 openofdm_rx_0
create_bd_cell -type module -reference rate_adapter rate_adapter_0

create_bd_port -dir I -type clk -freq_hz 100000000 clk
create_bd_port -dir I -type rst resetn
set_property CONFIG.POLARITY ACTIVE_LOW [get_bd_ports resetn]
connect_bd_net [get_bd_ports clk] [get_bd_pins openofdm_tx_0/clk] [get_bd_pins openofdm_tx_0/s00_axi_aclk] \
    [get_bd_pins openofdm_rx_0/s00_axi_aclk] [get_bd_pins rate_adapter_0/clk]
connect_bd_net [get_bd_ports resetn] [get_bd_pins openofdm_tx_0/phy_tx_arestn] [get_bd_pins openofdm_tx_0/s00_axi_aresetn] \
    [get_bd_pins openofdm_rx_0/s00_axi_aresetn] [get_bd_pins rate_adapter_0/rstn]

# transmitter -> rate adapter -> receiver
connect_bd_net [get_bd_pins openofdm_tx_0/result_i]        [get_bd_pins rate_adapter_0/tx_i]
connect_bd_net [get_bd_pins openofdm_tx_0/result_q]        [get_bd_pins rate_adapter_0/tx_q]
connect_bd_net [get_bd_pins openofdm_tx_0/result_iq_valid] [get_bd_pins rate_adapter_0/tx_valid]
connect_bd_net [get_bd_pins rate_adapter_0/tx_hold]        [get_bd_pins openofdm_tx_0/result_iq_hold]
connect_bd_net [get_bd_pins rate_adapter_0/sample_out]     [get_bd_pins openofdm_rx_0/sample_in]
connect_bd_net [get_bd_pins rate_adapter_0/sample_strobe]  [get_bd_pins openofdm_rx_0/sample_in_strobe]

foreach p {openofdm_tx_0/phy_tx_start openofdm_tx_0/bram_din openofdm_tx_0/bram_addr openofdm_rx_0/Fc_in_MHz} {
    make_bd_pins_external [get_bd_pins $p]
}
make_bd_intf_pins_external [get_bd_intf_pins openofdm_tx_0/s00_axi]
make_bd_intf_pins_external [get_bd_intf_pins openofdm_rx_0/s00_axi]

regenerate_bd_layout
validate_bd_design
save_bd_design
add_files -norecurse [make_wrapper -files [get_files sys_stage1.bd] -top]
set_property top sys_stage1_wrapper [get_filesets sources_1]

add_files -fileset sim_1 -norecurse $IP/system_test/stage1/tb_stage1.v
set_property top tb_stage1 [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "### STAGE 1 project ready: $BUILD/stage1"
