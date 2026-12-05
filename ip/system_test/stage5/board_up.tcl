# Program the ZC702 with stage 5 and start the PS clocks (FCLK_CLK0 100 MHz, FCLK_CLK1 40 MHz).
# The bitstream alone is not enough: the PL clocks come from the PS, and ps7_init turns them on.
# Usage: D:\Xilin\2025.1\Vivado\bin\xsdb.bat board_up.tcl   (board in JTAG boot mode, USB-JTAG cable plugged in, power on)
set D [file dirname [file normalize [info script]]]
connect
puts "### targets:"; puts [targets]
targets -set -nocase -filter {name =~ "APU*"}
rst -system
after 1000
targets -set -nocase -filter {name =~ "xc7z020*"}
fpga -file $D/sys_stage5.bit
puts "### bitstream loaded"
targets -set -nocase -filter {name =~ "ARM*#0"}
source $D/ps7_init.tcl
ps7_init
ps7_post_config
puts "### ps7_init done: PL clocks running, AXI bus to PL open"
# side_ch reg11 (0x40005000 + 11*4): write a value and read it back. Same value back = PL alive on the bus.
mwr 0x4000502C 0x5
puts "### side_ch reg11 = [mrd -value 0x4000502C] (expect 5)"