# Transmitter chain waveform, ordered stage by stage
set P /dot11_tx_tb/dot11_tx_inst
proc grp {name} { return [add_wave_group $name] }
set g [grp "0_control"]
add_wave -into $g $P/clk $P/phy_tx_start $P/phy_tx_started $P/phy_tx_done
add_wave -into $g -radix unsigned $P/state1 $P/state11 $P/state2 $P/state3
set g [grp "1_BRAM_input"]
add_wave -into $g -radix unsigned $P/bram_addr
add_wave -into $g -radix hex $P/bram_din
set g [grp "2_CRC32"]
add_wave -into $g $P/crc_en
add_wave -into $g -radix hex $P/crc_data $P/pkt_fcs
set g [grp "3_Scrambler"]
add_wave -into $g $P/bit_scram
add_wave -into $g -radix hex $P/data_scram_state
set g [grp "4_Conv_encoder"]
add_wave -into $g $P/enc_en
add_wave -into $g -radix bin $P/bits_enc
set g [grp "5_bits_enc_fifo"]
add_wave -into $g $P/bits_enc_fifo_ovalid $P/bits_enc_fifo_oready
add_wave -into $g -radix bin $P/bits_enc_fifo_odata
set g [grp "6_Puncture_Interleave"]
add_wave -into $g -radix bin $P/punc_info
add_wave -into $g $P/punc_bit $P/bits_ram_en
add_wave -into $g -radix unsigned $P/bits_ram_waddr
set g [grp "7_Modulation"]
add_wave -into $g -radix bin $P/bits_to_mod
add_wave -into $g -radix hex $P/mod_IQ
set g [grp "8_IFFT"]
add_wave -into $g -radix unsigned $P/iq_cnt
add_wave -into $g $P/ifft_ce
add_wave -into $g -radix hex $P/ifft_iq
add_wave -into $g $P/ifft_o_sync
add_wave -into $g -radix hex $P/ifft_o_result
set g [grp "9_CP_fifo"]
add_wave -into $g $P/CP_fifo_ivalid $P/CP_fifo_ovalid
add_wave -into $g -radix hex $P/CP_fifo_odata
set g [grp "10_Output_IQ"]
add_wave -into $g $P/result_iq_valid $P/result_iq_ready
add_wave -into $g -radix dec $P/result_i $P/result_q
