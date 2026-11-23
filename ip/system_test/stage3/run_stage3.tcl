source C:/Users/20103/Desktop/openwifi-hw/ip/system_test/common_pkg.tcl
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "stage3"} { catch {close_project}; open_project $BUILD/stage3/stage3.xpr }
launch_simulation
