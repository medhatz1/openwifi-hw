#!/bin/bash
# Standalone xsim test of dec_viterbi (Git Bash, Windows). Usage: run_tb.sh [RATE34|RATE56] [NOHOLD] [SWAP] [SOFT]
# Set XILINX_VIVADO if Vivado is not at D:/Xilin/2025.1/Vivado.
set -e
V=${XILINX_VIVADO:-D:/Xilin/2025.1/Vivado}/bin
cd "$(dirname "$0")"; SRC=..
"$V/xvhdl.bat" -work dec_viterbi $SRC/pkg_param.vhd $SRC/pkg_helper.vhd $SRC/pkg_param_derived.vhd $SRC/pkg_types.vhd $SRC/pkg_trellis.vhd $SRC/pkg_components.vhd > compile.log
"$V/xvhdl.bat" -L dec_viterbi $SRC/generic_sp_ram.vhd $SRC/axi4s_buffer.vhd $SRC/branch_distance.vhd $SRC/acs.vhd $SRC/ram_ctrl.vhd $SRC/traceback.vhd $SRC/reorder.vhd $SRC/recursion.vhd $SRC/dec_viterbi.vhd >> compile.log
"$V/xvlog.bat" tb_dec_viterbi.v >> compile.log
"$V/xelab.bat" -L dec_viterbi tb_dec_viterbi -s tb >> compile.log
args=""; for a in "$@"; do args="$args -testplusarg $a"; done
"$V/xsim.bat" tb -R $args 2>&1 | grep -E "RESULT|Error|Fatal"
rm -rf xsim.dir compile.log xelab.log xvhdl.log xvlog.log xsim*.jou xsim*.log *.pb dfx_runtime.txt .Xil
