# Full openwifi PL system (6 IPs, loopback) - simulation with an organised waveform
# Use: source C:/Users/20103/Desktop/openwifi-hw/ip/system_test/stage3/run_stage3_waves.tcl
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "stage3"} { catch {close_project}; open_project $BUILD/stage3/stage3.xpr }
set_property -name xsim.simulate.log_all_signals -value true -objects [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_1]
launch_simulation

set T  /tb_stage3
set BD /tb_stage3/dut/sys_stage3_i
proc grp {name} { return [add_wave_group $name] }

set g [grp "1_DRIVER_TX_DMA (PS -> tx_intf)"]
add_wave -into $g $T/clk $T/resetn $T/s_tvalid $T/s_tready $T/s_tlast
add_wave -into $g -radix hex $T/s_tdata

set g [grp "2_XPU (CSMA/CA, low MAC)"]
add_wave -into $g $T/xpu_backoff $T/xpu_try_cmp $T/xpu_blk_v $T/xpu_blk

set g [grp "3_TRANSMITTER openofdm_tx"]
add_wave -into $g $T/tx_st $T/tx_dn $BD/openofdm_tx_0/result_iq_valid
add_wave -into $g -radix dec $BD/openofdm_tx_0/result_i $BD/openofdm_tx_0/result_q

set g [grp "4_RECEIVER input (after loopback)"]
add_wave -into $g $BD/openofdm_rx_0/sample_in_strobe
add_wave -into $g -radix hex $BD/openofdm_rx_0/sample_in

set g [grp "5_RECEIVER openofdm_rx"]
add_wave -into $g $T/rx_spd $T/rx_lpd $T/rx_hdr_stb $T/rx_hdr_ok
add_wave -into $g -radix hex $T/rx_rate
add_wave -into $g -radix unsigned $T/rx_len
add_wave -into $g $T/rx_byte_stb
add_wave -into $g -radix hex $T/rx_byte
add_wave -into $g $T/rx_fcs_stb $T/rx_fcs_ok

set g [grp "6_RX_DMA to PS (rx_intf -> driver)"]
add_wave -into $g $T/r_tvalid $T/r_tlast
add_wave -into $g -radix hex $T/r_tdata

set g [grp "7_SIDE_CHANNEL to PS"]
add_wave -into $g $T/c_tvalid $T/c_tlast
add_wave -into $g -radix hex $T/c_tdata

catch {save_wave_config C:/Users/20103/Desktop/openwifi-hw/ip/system_test/stage3/stage3_system.wcfg}
puts "### waveform ready: look for fcs_ok = 1 around 133 us, then the RX DMA burst"
