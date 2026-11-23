source C:/Users/20103/Desktop/openwifi-hw/ip/system_test/common_pkg.tcl
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "stage1"} { catch {close_project}; open_project $BUILD/stage1/stage1.xpr }
launch_simulation
