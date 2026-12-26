# Switch openofdm_rx to the open-source Viterbi decoder (no AMD license needed)
set ROOT [file dirname [file normalize [info script]]]
set VDIR $ROOT/verilog/open_viterbi
catch {close_sim -force}
if {[catch {current_project} p] || $p ne "openofdm_rx"} {
    catch {close_project}
    open_project $ROOT/openofdm_rx/openofdm_rx.xpr
}
# 1. add the VHDL sources (once)
foreach f [glob $VDIR/*.vhd] {
    if {[llength [get_files -quiet $f]] == 0} { add_files -norecurse -fileset sources_1 $f }
    set_property is_enabled true [get_files $f]
}
# 2. the packages live in library dec_viterbi
foreach f [glob $VDIR/pkg_*.vhd] { set_property library dec_viterbi [get_files $f] }
# 3. select the open decoder in ofdm_decoder.v
foreach fs {sources_1 sim_1} {
    set d [get_property verilog_define [get_filesets $fs]]
    if {[lsearch $d OPEN_VITERBI] < 0} { set_property verilog_define [concat $d OPEN_VITERBI] [get_filesets $fs] }
    set d [get_property verilog_define [get_filesets $fs]]
    set i [lsearch $d USE_XILINX_VITERBI]
    if {$i >= 0} { set_property verilog_define [lreplace $d $i $i] [get_filesets $fs] }
}
# 4. disable the licensed AMD Viterbi IP
foreach x [get_files -quiet -all *viterbi_v7_0.xci] { set_property is_enabled false $x }
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "OPEN_VITERBI enabled: [get_property verilog_define [get_filesets sim_1]]"
