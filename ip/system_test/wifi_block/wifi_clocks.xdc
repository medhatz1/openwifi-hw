# Stage 5 (ZC702, no AD9361): the radio domain clock is PS FCLK_CLK1 (40 MHz), the rest is FCLK_CLK0 (100 MHz).
# Same bus crossings as upstream boards/zc702_fmcs2/src/system.xdc:31,39-40, written with -hier so the BD path does not matter.
# The xpm_cdc_* primitives bring their own constraints.

# tx_intf: 32-bit I/Q from the 100 MHz FIFO side into the 40 MHz DAC side
set_max_delay 5 -datapath_only \
    -from [get_cells -hier -filter {NAME =~ *tx_intf_0/inst/tx_iq_intf_i/csi_fuzzer_i/iq_out_reg*}] \
    -to   [get_cells -hier -filter {NAME =~ *tx_intf_0/inst/dac_intf_i/data_from_acc_stage1_reg*}]

# rx_intf: ADC side (40 MHz) into the 100 MHz baseband side
set_max_delay 5 -datapath_only \
    -from [get_cells -hier -filter {NAME =~ *rx_intf_0/inst/adc_intf_i/adc_data_shift_reg*}] \
    -to   [get_cells -hier -filter {NAME =~ *rx_intf_0/inst/adc_intf_i/adc_data_shift_stage1_reg*}]
set_max_delay 5 -datapath_only \
    -from [get_cells -hier -filter {NAME =~ *rx_intf_0/inst/adc_intf_i/adc_valid_count_reg_inv*}] \
    -to   [get_cells -hier -filter {NAME =~ *rx_intf_0/inst/adc_intf_i/adc_valid_decimate_stage1_reg*}]
