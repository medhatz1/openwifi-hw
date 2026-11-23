# One-command receiver demo: open project, run simulation, show RX_result waveform
set ROOT C:/Users/20103/Desktop/openwifi-hw/ip/openofdm_rx
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "openofdm_rx"} {
    catch {close_project}
    open_project $ROOT/openofdm_rx/openofdm_rx.xpr
}
set_property top dot11_tb [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value 60us -objects [get_filesets sim_1]
launch_simulation
catch {open_wave_config $ROOT/openofdm_rx/RX_result.wcfg}
