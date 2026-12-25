# Turn the stage5 design into a hand-off package: the whole WiFi system as ONE block ("wifi" hierarchy)
# that another Vivado 2025.1 project adds with one command (add_openwifi_wifi.tcl).
# Needs the stage5 project (stage5/build_stage5_board.tcl). Stage5 itself is not changed: we work on a copy.
# Usage: vivado -mode batch -source make_wifi_block.tcl
# Output, all in this folder (zip the folder for the other project):
#   wifi_hier.tcl      proc create_hier_cell_wifi: every WiFi cell and net (write_bd_tcl -hier_blks)
#   wifi_addr.tcl      the register addresses our Python scripts use (pynq_common.py), to be kept
#   ip_repo/           the packaged openwifi IPs        rx_iq_dma_in.v   RX sample input (module reference)
#   wifi_clocks.xdc    100 <-> 40 MHz bus crossings (stage5_board.xdc)
source [file join [file dirname [file normalize [info script]]] .. common_pkg.tcl]
set OUT [file dirname [file normalize [info script]]]
catch {close_project}
open_project $BUILD/stage5/stage5.xpr
save_project_as -force wifiblk $BUILD/wifiblk
open_bd_design [get_files sys_stage4.bd]

# register addresses as seen from the PS, recorded by slave segment path (relative to the BD top)
set addr {}
foreach s [get_bd_addr_segs -of [get_bd_addr_spaces ps7/Data]] {
    set slave [get_bd_addr_segs -of $s]                    ;# e.g. /axi_dma_0/S_AXI_LITE/Reg (the object name is its path)
    if {[string match /ps7/* $slave]} continue
    lappend addr [list $slave [format 0x%08X [get_property OFFSET $s]] [get_property RANGE $s]]
}
puts "### register map: $addr"
if {[llength $addr] != 8} { error "expected 8 register segments (6 openwifi IPs + 2 DMAs), got [llength $addr]" }

# everything except the PS goes into one hierarchy
group_bd_cells wifi {*}[get_bd_cells -filter {NAME != ps7}]

# give the boundary pins plain names, found through the PS pin each one connects to
foreach {psp new} {M_AXI_GP0 S_AXI S_AXI_HP0 M_AXI} {
    set hp [get_bd_intf_pins -of [get_bd_intf_nets -of [get_bd_intf_pins ps7/$psp]] -filter {PATH =~ /wifi/*}]
    set hp [lsearch -all -inline -regexp $hp {^/wifi/[^/]+$}]
    if {[llength $hp] != 1} { error "ps7/$psp: expected one wifi boundary pin, got '$hp'" }
    set_property NAME $new $hp
}
foreach {psp new} {FCLK_CLK0 clk_100 FCLK_CLK1 clk_40 FCLK_RESET0_N resetn} {
    set hp [lsearch -all -inline -regexp [get_bd_pins -of [get_bd_nets -of [get_bd_pins ps7/$psp]]] {^/wifi/[^/]+$}]
    if {[llength $hp] != 1} { error "ps7/$psp: expected one wifi boundary pin, got '$hp'" }
    set_property NAME $new $hp
}
set left [lsearch -all -inline -not -regexp [concat [get_bd_pins wifi/*] [get_bd_intf_pins wifi/*]] \
          {^/wifi/(S_AXI|M_AXI|S_AXI_.*|M_AXI_.*|clk_100|clk_40|resetn)$}]   ;# S_AXI_* / M_AXI_* = signals of the two buses
set left [lsearch -all -inline -regexp $left {^/wifi/[^/]+$}]
if {[llength $left]} { error "wifi has boundary pins nobody planned for: $left" }
validate_bd_design
save_bd_design

write_bd_tcl -force -hier_blks [get_bd_cells /wifi] $OUT/wifi_hier.tcl
set f [open $OUT/wifi_addr.tcl w]
puts $f "# Register map of the wifi block as the PS sees it (same as stage5 / pynq_common.py): {slave segment, offset, range}"
puts $f "set WIFI_ADDR {"
foreach a $addr { puts $f "    {$a}" }
puts $f "}"
close $f
file delete -force $OUT/ip_repo
file copy -force $REPO $OUT/ip_repo
file copy -force $IP/rx_iq_dma_in/src/rx_iq_dma_in.v $OUT/rx_iq_dma_in.v
file copy -force $IP/system_test/stage5/stage5_board.xdc $OUT/wifi_clocks.xdc
puts "### wifi block written to $OUT"
