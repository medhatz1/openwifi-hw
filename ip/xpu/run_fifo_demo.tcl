# One-command xpu FIFO demo: fifo_sample_delay_tb with FIFO_explained waveform
set ROOT C:/Users/20103/Desktop/openwifi-hw/ip/xpu
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "xpu"} {
    catch {close_project}
    open_project $ROOT/xpu/xpu.xpr
}
set_property top fifo_sample_delay_tb [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value 20us -objects [get_filesets sim_1]
launch_simulation
catch {open_wave_config $ROOT/xpu/FIFO_explained.wcfg}
