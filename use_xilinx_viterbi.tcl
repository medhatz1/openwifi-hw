# Switch openofdm_rx back to the AMD Viterbi IP
foreach fs {sources_1 sim_1} {
    set d [get_property verilog_define [get_filesets $fs]]
    set i [lsearch $d OPEN_VITERBI]
    if {$i >= 0} { set_property verilog_define [lreplace $d $i $i] [get_filesets $fs] }
    set d [get_property verilog_define [get_filesets $fs]]
    if {[lsearch $d USE_XILINX_VITERBI] < 0} { set_property verilog_define [concat $d USE_XILINX_VITERBI] [get_filesets $fs] }   ;# common_params.v defaults to OPEN_VITERBI
}
foreach x [get_files -quiet -all *viterbi_v7_0.xci] { set_property is_enabled true $x }
foreach f [get_files -quiet */open_viterbi/*.vhd] { set_property is_enabled false $f }
update_compile_order -fileset sources_1
puts "Back to AMD viterbi_v7_0"
