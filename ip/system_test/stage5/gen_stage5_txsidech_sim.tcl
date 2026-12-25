# Generate (do not run) the xsim scripts for the TX -> side_ch testbench.
# Used when Vivado in batch mode cannot spawn compile.bat; run_txsidech_sim.ps1 then runs the scripts.
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
set S5 $IP/system_test/stage5
file mkdir $S5/sim
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "stage3"} { catch {close_project}; open_project $BUILD/stage3/stage3.xpr }
# IPs repackaged after stage3 was built come up locked; upgrade them like build_stage5_board.tcl reuse mode does
set old [get_ips -quiet -filter {IS_LOCKED}]
if {[llength $old]} { upgrade_ip $old; generate_target all [get_files sys_stage3.bd] }
if {[llength [get_filesets -quiet sim_tx]] == 0} {
    create_fileset -simset sim_tx
    add_files -fileset sim_tx -norecurse [list $S5/tb_stage5_txsidech.v $IP/system_test/axil_master.v]
}
set rxin $IP/rx_iq_dma_in/src/rx_iq_dma_in.v   ;# RX input block, used by the +RXIN mode
if {[llength [get_files -quiet -of [get_filesets sim_tx] $rxin]] == 0} { add_files -fileset sim_tx -norecurse $rxin }
set_property XPM_LIBRARIES {XPM_CDC XPM_FIFO XPM_MEMORY} [current_project]
set_property top tb_stage5_txsidech [get_filesets sim_tx]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_tx]
set_property -name xsim.simulate.xsim.more_options -value "-testplusarg SRC=1" -objects [get_filesets sim_tx]
update_compile_order -fileset sim_tx
launch_simulation -simset sim_tx -mode behavioral -scripts_only
puts "### SCRIPTS READY in [get_property DIRECTORY [current_project]]/stage3.sim/sim_tx/behav/xsim"
