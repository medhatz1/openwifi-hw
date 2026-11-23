# One-command transmitter demo: open project, run simulation, show TX_chain waveform
set ROOT C:/Users/20103/Desktop/openwifi-hw/ip/openofdm_tx
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "openofdm_tx"} {
    catch {close_project}
    open_project $ROOT/openofdm_tx/openofdm_tx.xpr
}
set_property top dot11_tx_tb [get_filesets sim_1]
set_property -name xsim.simulate.log_all_signals -value true -objects [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value 40us -objects [get_filesets sim_1]
launch_simulation
catch {open_wave_config $ROOT/TX_chain.wcfg}
