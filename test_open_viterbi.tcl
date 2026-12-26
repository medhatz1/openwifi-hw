# Switch the receiver to the open-source Viterbi and run the receiver test
# Look in the waveform for fcs_ok = 1 near 54 us (works = decoder fixed)
set HERE [file dirname [file normalize [info script]]]
source $HERE/use_open_viterbi.tcl
source $HERE/run_rx_demo.tcl
