# Run the openofdm_tx -> side_ch testbench on the tx_sidech block design
set P C:/Users/20103/Desktop/openwifi-hw/ip
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "tx_sidech"} { catch {close_project}; open_project $P/tx_sidech_build/tx_sidech/tx_sidech.xpr }
if {[llength [get_files -quiet $P/tx_sidech_tb/tb_tx_sidech.v]] == 0} { add_files -fileset sim_1 -norecurse $P/tx_sidech_tb/tb_tx_sidech.v }
set_property top tb_tx_sidech [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_1]
update_compile_order -fileset sim_1
launch_simulation
