# Drive adc_rst / dac_rst (radio clock domain resets, active high) from a reset block on adc_clk
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
if {[catch {current_project} p] || $p ne "stage4"} { catch {close_project}; open_project $BUILD/stage4/stage4.xpr }
open_bd_design [get_files sys_stage4.bd]
if {[llength [get_bd_cells -quiet rst_adc]] == 0} {
    create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_adc
    connect_bd_net [get_bd_ports adc_clk] [get_bd_pins rst_adc/slowest_sync_clk]
    connect_bd_net [get_bd_pins ps7/FCLK_RESET0_N] [get_bd_pins rst_adc/ext_reset_in]
    set n [get_bd_nets -of [get_bd_pins rx_intf_0/adc_rst]]
    if {[llength $n]} { connect_bd_net -net $n [get_bd_pins rst_adc/peripheral_reset] } \
    else { connect_bd_net [get_bd_pins rst_adc/peripheral_reset] [get_bd_pins rx_intf_0/adc_rst] [get_bd_pins tx_intf_0/dac_rst] }
}
validate_bd_design
save_bd_design
puts "### adc_rst / dac_rst now driven by rst_adc/peripheral_reset"
