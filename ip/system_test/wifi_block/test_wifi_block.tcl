# Check the hand-off like the other team will use it: a NEW ZC702 project with only a Zynq PS, add the wifi block
# with add_openwifi_wifi.tcl, build. The .bit/.hwh go to this folder as sys_wifitest.* for a board run
# (copy them as sys_stage5.bit/.hwh next to the board scripts, then pynq_tx.py / pynq_rx.py as usual).
# Usage: vivado -mode batch -source test_wifi_block.tcl   (after make_wifi_block.tcl)
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
set OUT [file dirname [file normalize [info script]]]
catch {close_project}
create_project -force wifitest $BUILD/wifitest -part $PART
set bp [lindex [get_board_parts -quiet *zc702*] end]
if {$bp ne ""} { set_property board_part $bp [current_project] }
create_bd_design system
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 ps7]
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable"} $ps

source $OUT/add_openwifi_wifi.tcl

# the register map must be exactly the stage5 one
foreach a $WIFI_ADDR {
    lassign $a seg off rng
    set s [get_bd_addr_segs -of [get_bd_addr_spaces ps7/Data] -filter "OFFSET == $off"]
    if {[llength $s] != 1} { error "no segment at $off for $seg" }
}
puts "### addresses match stage5"
save_bd_design
add_files -norecurse [make_wrapper -files [get_files system.bd] -top]
set_property top system_wrapper [get_filesets sources_1]
update_compile_order -fileset sources_1
set_property strategy Performance_ExplorePostRoutePhysOpt [get_runs impl_1]
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
puts "### synth [get_property STATUS [get_runs synth_1]] / impl [get_property STATUS [get_runs impl_1]]"
open_run impl_1
puts "### WNS: [get_property SLACK [get_timing_paths -max_paths 1 -setup]]  WHS: [get_property SLACK [get_timing_paths -max_paths 1 -hold]]"
file copy -force [lindex [glob $BUILD/wifitest/wifitest.runs/impl_1/*.bit] 0] $OUT/sys_wifitest.bit
file copy -force [lindex [glob $BUILD/wifitest/wifitest.gen/sources_1/bd/system/hw_handoff/*.hwh] 0] $OUT/sys_wifitest.hwh
puts "### sys_wifitest.bit / .hwh in $OUT"
