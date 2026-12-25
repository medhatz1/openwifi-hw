# STAGE 2: openofdm_tx + tx_intf + rx_intf (internal loopback) + openofdm_rx
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
catch {close_sim -force}
catch {close_project}

package_rtl tx_intf tx_intf [dir_files tx_intf]
package_rtl rx_intf rx_intf [dir_files rx_intf]
if {![file exists $REPO/openofdm_tx/component.xml]} { package_rtl openofdm_tx openofdm_tx [tx_files] }
if {![file exists $REPO/openofdm_rx/component.xml]} { package_rtl openofdm_rx openofdm_rx [rx_files] }

create_project -force stage2 $BUILD/stage2 -part $PART
set_property ip_repo_paths $REPO [current_project]
update_ip_catalog -rebuild

create_bd_design sys_stage2
foreach {n v} {openofdm_tx_0 openofdm_tx tx_intf_0 tx_intf rx_intf_0 rx_intf openofdm_rx_0 openofdm_rx} {
    create_bd_cell -type ip -vlnv openwifi.local:user:$v:1.0 $n
}

# clocks / resets: 100 MHz baseband clock, 40 MHz radio (ADC/DAC) clock
create_bd_port -dir I -type clk -freq_hz 100000000 clk
create_bd_port -dir I -type clk -freq_hz 40000000 adc_clk
create_bd_port -dir I -type rst resetn
create_bd_port -dir I -type rst adc_rst
set_property CONFIG.POLARITY ACTIVE_LOW  [get_bd_ports resetn]
set_property CONFIG.POLARITY ACTIVE_HIGH [get_bd_ports adc_rst]
connect_bd_net [get_bd_ports clk] [get_bd_pins openofdm_tx_0/clk] [get_bd_pins openofdm_tx_0/s00_axi_aclk] \
    [get_bd_pins tx_intf_0/s00_axi_aclk] [get_bd_pins tx_intf_0/s00_axis_aclk] \
    [get_bd_pins rx_intf_0/s00_axi_aclk] [get_bd_pins rx_intf_0/m00_axis_aclk] [get_bd_pins openofdm_rx_0/s00_axi_aclk]
connect_bd_net [get_bd_ports resetn] [get_bd_pins openofdm_tx_0/phy_tx_arestn] [get_bd_pins openofdm_tx_0/s00_axi_aresetn] \
    [get_bd_pins tx_intf_0/s00_axi_aresetn] [get_bd_pins tx_intf_0/s00_axis_aresetn] \
    [get_bd_pins rx_intf_0/s00_axi_aresetn] [get_bd_pins rx_intf_0/m00_axis_aresetn] [get_bd_pins openofdm_rx_0/s00_axi_aresetn]
connect_bd_net [get_bd_ports adc_clk] [get_bd_pins rx_intf_0/adc_clk] [get_bd_pins tx_intf_0/dac_clk]
connect_bd_net [get_bd_ports adc_rst] [get_bd_pins rx_intf_0/adc_rst] [get_bd_pins tx_intf_0/dac_rst]

# same connections as openwifi's own block design (openwifi_ip_ultra_scale.tcl)
nets {
  {openofdm_tx_0/bram_addr tx_intf_0/bram_addr}
  {tx_intf_0/data_to_acc openofdm_tx_0/bram_din}
  {tx_intf_0/phy_tx_start openofdm_tx_0/phy_tx_start}
  {tx_intf_0/tx_hold openofdm_tx_0/result_iq_hold}
  {openofdm_tx_0/result_i tx_intf_0/rf_i_from_acc}
  {openofdm_tx_0/result_q tx_intf_0/rf_q_from_acc}
  {openofdm_tx_0/result_iq_valid tx_intf_0/rf_iq_valid_from_acc}
  {openofdm_tx_0/phy_tx_started tx_intf_0/tx_start_from_acc}
  {openofdm_tx_0/phy_tx_done tx_intf_0/tx_end_from_acc}
  {tx_intf_0/iq0_for_check rx_intf_0/iq0_from_tx_intf}
  {tx_intf_0/iq1_for_check rx_intf_0/iq1_from_tx_intf}
  {tx_intf_0/iq_valid_for_check rx_intf_0/iq_valid_from_tx_intf}
  {rx_intf_0/sample0 openofdm_rx_0/sample_in}
  {rx_intf_0/sample_strobe openofdm_rx_0/sample_in_strobe}
  {openofdm_rx_0/byte_count rx_intf_0/byte_count}
  {openofdm_rx_0/byte_out rx_intf_0/byte_in}
  {openofdm_rx_0/byte_out_strobe rx_intf_0/byte_in_strobe}
  {openofdm_rx_0/fcs_ok rx_intf_0/fcs_ok}
  {openofdm_rx_0/fcs_out_strobe rx_intf_0/fcs_in_strobe tx_intf_0/fcs_in_strobe}
  {openofdm_rx_0/ht_aggr rx_intf_0/ht_aggr}
  {openofdm_rx_0/ht_aggr_last rx_intf_0/ht_aggr_last}
  {openofdm_rx_0/ht_sgi rx_intf_0/ht_sgi}
  {openofdm_rx_0/ht_unsupport rx_intf_0/ht_unsupport}
  {openofdm_rx_0/pkt_header_valid rx_intf_0/pkt_header_valid}
  {openofdm_rx_0/pkt_header_valid_strobe rx_intf_0/pkt_header_valid_strobe}
  {openofdm_rx_0/pkt_len rx_intf_0/pkt_len}
  {openofdm_rx_0/pkt_rate rx_intf_0/pkt_rate}
}

# xpu is not in this stage: the testbench drives the xpu->tx_intf control signals
foreach p {tx_intf_0/slice_en tx_intf_0/backoff_done tx_intf_0/tx_control_state_idle tx_intf_0/dac_ready openofdm_rx_0/Fc_in_MHz} {
    make_bd_pins_external [get_bd_pins $p]
}
# AXI-Lite: 0 openofdm_tx, 1 tx_intf, 2 rx_intf, 3 openofdm_rx ; DMA streams
foreach i {openofdm_tx_0/s00_axi tx_intf_0/s00_axi rx_intf_0/s00_axi openofdm_rx_0/s00_axi tx_intf_0/s00_axis rx_intf_0/m00_axis} {
    make_bd_intf_pins_external [get_bd_intf_pins $i]
}

regenerate_bd_layout
validate_bd_design
save_bd_design
add_files -norecurse [make_wrapper -files [get_files sys_stage2.bd] -top]
set_property top sys_stage2_wrapper [get_filesets sources_1]
add_files -fileset sim_1 -norecurse [list $IP/system_test/stage2/tb_stage2.v $IP/system_test/axil_master.v]
set_property top tb_stage2 [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "### STAGE 2 project ready: $BUILD/stage2"
