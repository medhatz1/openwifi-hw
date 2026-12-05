# Generate (do not run) the xsim scripts for the TX -> side_ch testbench.
# Used when Vivado in batch mode cannot spawn compile.bat; run_txsidech_sim.ps1 then runs the scripts.
source C:/Users/20103/Desktop/openwifi-hw/ip/system_test/common_pkg.tcl
set S5 $IP/system_test/stage5
file mkdir $S5/sim
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "stage3"} { catch {close_project}; open_project $BUILD/stage3/stage3.xpr }
if {[llength [get_filesets -quiet sim_tx]] == 0} {
    create_fileset -simset sim_tx
    add_files -fileset sim_tx -norecurse [list $S5/tb_stage5_txsidech.v $IP/system_test/axil_master.v]
}
set_property top tb_stage5_txsidech [get_filesets sim_tx]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_tx]
set_property -name xsim.simulate.xsim.more_options -value "-testplusarg SRC=1" -objects [get_filesets sim_tx]
update_compile_order -fileset sim_tx
launch_simulation -simset sim_tx -mode behavioral -scripts_only
puts "### SCRIPTS READY in [get_property DIRECTORY [current_project]]/stage3.sim/sim_tx/behav/xsim"
