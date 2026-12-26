# Shared helpers for the system_test stages
set IP    [file normalize [file join [file dirname [file normalize [info script]]] ..]]  ;# this repo's ip/ folder
set PART  xc7z020clg484-1          ;# ZC702. For ZC706 use xc7z045ffg900-2
set REPO  $IP/ip_repo_local
set BUILD $IP/system_test/build

proc package_rtl {name top files} {
    global PART REPO BUILD
    create_project -force pkg_$name $BUILD/pkg_$name -part $PART
    add_files -norecurse $files
    foreach p [get_files -quiet *open_viterbi/pkg_*.vhd] { set_property library dec_viterbi $p }   ;# Creonic packages live in library dec_viterbi
    set_property top $top [current_fileset]
    update_compile_order -fileset sources_1
    ipx::package_project -root_dir $REPO/$name -vendor openwifi.local -library user \
        -taxonomy /UserIP -import_files -set_current true -force
    set c [ipx::current_core]
    set_property display_name $name $c
    ipx::create_xgui_files $c
    ipx::update_checksums $c
    ipx::save_core $c
    ipx::unload_core $c
    close_project
    puts "### packaged $name into $REPO/$name"
}

proc rx_files {} {
    global IP
    set R $IP/openofdm_rx
    set f {}
    foreach v [glob $R/verilog/*.v] {
        set b [file tail $v]
        if {[string match *_tb.v $b] || $b eq "viterbi.v"} continue
        lappend f $v
    }
    lappend f $IP/rx_intf/src/byte_to_word_fcs_sn_insert.v $IP/xpu/src/phy_rx_parse.v $R/ip_repo/div_gen_new/src/div_gen.v
    foreach x {atan_lut/atan_lut.xci complex_multiplier/complex_multiplier.xci deinter_lut/deinter_lut.xci
               div_for_rotafft/div_for_rotafft.xci div_gen_csi_over_nova/div_gen_csi_over_nova.xci
               div_gen_new/src/div_gen_div_gen_0_0/div_gen_div_gen_0_0.xci div_gen_new/src/div_gen_xlslice_0_0/div_gen_xlslice_0_0.xci
               rot_lut/rot_lut.xci xfft/xfft_v9.xci} { lappend f $R/ip_repo/$x }
    # open Viterbi decoder (Creonic, GPL) instead of the AMD viterbi_v7_0 IP; selected in common_params.v
    foreach v [glob $R/verilog/open_viterbi/*.vhd] { lappend f $v }
    return $f
}

proc tx_files {} {
    global IP
    set f {}
    foreach v [glob $IP/openofdm_tx/src/*.v $IP/openofdm_tx/src/*.mem] { if {![string match *_tb.v $v]} {lappend f $v} }
    return $f
}

# AXI-Lite write helper is in the testbenches (tb_axi_tasks.vh)

proc dir_files {sub} {
    global IP
    set f {}
    foreach v [glob $IP/$sub/src/*.v] { if {![string match *_tb.v $v]} {lappend f $v} }
    return $f
}

# connect a list of "srcpin dstpin dstpin..." nets
proc nets {lst} {
    foreach n $lst {
        set pins {}
        foreach p $n { lappend pins [get_bd_pins $p] }
        connect_bd_net {*}$pins
    }
}
