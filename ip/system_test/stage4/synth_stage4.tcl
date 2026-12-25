# Synthesis of the full stage-4 system and utilization report (no pin constraints yet -> synthesis only)
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
if {[catch {current_project} p] || $p ne "stage4"} { catch {close_project}; open_project $BUILD/stage4/stage4.xpr }
generate_target all [get_files sys_stage4.bd]
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
open_run synth_1
report_utilization -file $IP/system_test/stage4/utilization.txt
report_utilization -hierarchical -hierarchical_depth 2 -file $IP/system_test/stage4/utilization_hier.txt
puts "### STAGE 4 synthesis done: [get_property STATUS [get_runs synth_1]]"
