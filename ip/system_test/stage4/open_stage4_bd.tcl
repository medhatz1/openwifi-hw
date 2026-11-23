# Open the full-system project and its block design (for the discussion)
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "stage4"} { catch {close_project}; open_project C:/Users/20103/Desktop/openwifi-hw/ip/system_test/build/stage4/stage4.xpr }
open_bd_design [get_files sys_stage4.bd]
