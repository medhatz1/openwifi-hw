`timescale 1ns/1ps
// STAGE 1 testbench: openofdm_tx IP -> rate_adapter -> openofdm_rx IP
// Sends the 100-byte MCS7 test packet and checks that the receiver decodes it (fcs_ok = 1)
module tb_stage1;
localparam VEC = "C:/Users/20103/Desktop/openwifi-hw/ip/openofdm_tx/unit_test/test_vec/ht_tx_intf_mem_mcs7_gi1_aggr0_byte100.mem";
localparam OUT = "C:/Users/20103/Desktop/openwifi-hw/ip/system_test/stage1/";

reg clk = 0, resetn = 0;
always #5 clk = ~clk;                       // 100 MHz

reg  [63:0] Memory [0:1023];
reg  [63:0] bram_din = 0;
wire [9:0]  bram_addr;
reg         phy_tx_start = 0;
always @(posedge clk) bram_din <= Memory[bram_addr];

// AXI-Lite: 0 = openofdm_tx, 1 = openofdm_rx
reg [6:0] awaddr0=0, awaddr1=0; reg [31:0] wdata0=0, wdata1=0;
reg awvalid0=0, wvalid0=0, bready0=0, awvalid1=0, wvalid1=0, bready1=0;
wire awready0, wready0, bvalid0, awready1, wready1, bvalid1;

sys_stage1_wrapper dut (
  .clk(clk), .resetn(resetn),
  .bram_addr_0(bram_addr), .bram_din_0(bram_din), .phy_tx_start_0(phy_tx_start), .Fc_in_MHz_0(16'd2412),
  .s00_axi_0_awaddr(awaddr0), .s00_axi_0_awprot(3'd0), .s00_axi_0_awvalid(awvalid0), .s00_axi_0_awready(awready0),
  .s00_axi_0_wdata(wdata0), .s00_axi_0_wstrb(4'hf), .s00_axi_0_wvalid(wvalid0), .s00_axi_0_wready(wready0),
  .s00_axi_0_bresp(), .s00_axi_0_bvalid(bvalid0), .s00_axi_0_bready(bready0),
  .s00_axi_0_araddr(7'd0), .s00_axi_0_arprot(3'd0), .s00_axi_0_arvalid(1'b0), .s00_axi_0_arready(),
  .s00_axi_0_rdata(), .s00_axi_0_rresp(), .s00_axi_0_rvalid(), .s00_axi_0_rready(1'b0),
  .s00_axi_1_awaddr(awaddr1), .s00_axi_1_awprot(3'd0), .s00_axi_1_awvalid(awvalid1), .s00_axi_1_awready(awready1),
  .s00_axi_1_wdata(wdata1), .s00_axi_1_wstrb(4'hf), .s00_axi_1_wvalid(wvalid1), .s00_axi_1_wready(wready1),
  .s00_axi_1_bresp(), .s00_axi_1_bvalid(bvalid1), .s00_axi_1_bready(bready1),
  .s00_axi_1_araddr(7'd0), .s00_axi_1_arprot(3'd0), .s00_axi_1_arvalid(1'b0), .s00_axi_1_arready(),
  .s00_axi_1_rdata(), .s00_axi_1_rresp(), .s00_axi_1_rvalid(), .s00_axi_1_rready(1'b0)
);

// receiver outputs, probed inside the block design
wire       rx_byte_stb = dut.sys_stage1_i.openofdm_rx_0.byte_out_strobe;
wire [7:0] rx_byte     = dut.sys_stage1_i.openofdm_rx_0.byte_out;
wire       rx_fcs_stb  = dut.sys_stage1_i.openofdm_rx_0.fcs_out_strobe;
wire       rx_fcs_ok   = dut.sys_stage1_i.openofdm_rx_0.fcs_ok;
wire       rx_hdr_stb  = dut.sys_stage1_i.openofdm_rx_0.pkt_header_valid_strobe;
wire       rx_hdr_ok   = dut.sys_stage1_i.openofdm_rx_0.pkt_header_valid;
wire [7:0] rx_rate     = dut.sys_stage1_i.openofdm_rx_0.pkt_rate;
wire [15:0] rx_len     = dut.sys_stage1_i.openofdm_rx_0.pkt_len;
wire       rx_spd      = dut.sys_stage1_i.openofdm_rx_0.short_preamble_detected;
wire       rx_lpd      = dut.sys_stage1_i.openofdm_rx_0.long_preamble_detected;


// monitor: samples fed to the receiver, and holes (transmitter not ready) inside the packet
wire        ad_take  = dut.sys_stage1_i.rate_adapter_0.sample_strobe;
wire [31:0] ad_samp  = dut.sys_stage1_i.rate_adapter_0.sample_out;
wire        tx_v     = dut.sys_stage1_i.openofdm_tx_0.result_iq_valid;
wire        tx_hold  = dut.sys_stage1_i.openofdm_tx_0.result_iq_hold;
wire        tx_st    = dut.sys_stage1_i.openofdm_tx_0.phy_tx_started;
wire        tx_dn    = dut.sys_stage1_i.openofdm_tx_0.phy_tx_done;
integer fd_s, in_pkt = 0, holes = 0, n_samp = 0, BAD = 0;
initial begin
  BAD = $test$plusargs("BADFCS");
  if (BAD) fd_s = $fopen({OUT, "rx_samples_badfcs.txt"}, "w"); else fd_s = $fopen({OUT, "rx_samples.txt"}, "w");
end

// +BADFCS: change one data nibble going into the transmitter's CRC32 only. The data on air is unchanged,
// so the packet goes out with a wrong FCS (its samples are saved for tb_rx_only).
`define TXC dut.sys_stage1_i.openofdm_tx_0.inst.dot11_tx
reg [3:0] crc_v;
initial begin
  #1; if (BAD) begin
    @(negedge clk); while (!`TXC.crc_en) @(negedge clk);
    crc_v = `TXC.crc_data; force `TXC.crc_data = ~crc_v; @(negedge clk); release `TXC.crc_data;
    $display("### %t BADFCS: CRC32 input nibble %h replaced by %h (air data unchanged)", $time, crc_v, ~crc_v);
  end
end
always @(posedge clk) begin
  if (tx_st) in_pkt = 1;
  if (tx_dn) begin if (in_pkt) $display("### TX done: %0d samples sent, %0d holes", n_samp, holes); in_pkt = 0; end
  if (in_pkt && !tx_hold) begin
    if (tx_v) begin n_samp = n_samp + 1; $fwrite(fd_s, "%0d %0d\n", $signed(dut.sys_stage1_i.openofdm_tx_0.result_i), $signed(dut.sys_stage1_i.openofdm_tx_0.result_q)); end
    else holes = holes + 1;
  end
end

task axi_wr0(input [4:0] r, input [31:0] v); begin
  @(posedge clk); awaddr0 <= {r,2'b00}; wdata0 <= v; awvalid0 <= 1; wvalid0 <= 1; bready0 <= 1;
  wait (awready0 && wready0); @(posedge clk); awvalid0 <= 0; wvalid0 <= 0; wait (bvalid0); @(posedge clk); bready0 <= 0;
end endtask
task axi_wr1(input [4:0] r, input [31:0] v); begin
  @(posedge clk); awaddr1 <= {r,2'b00}; wdata1 <= v; awvalid1 <= 1; wvalid1 <= 1; bready1 <= 1;
  wait (awready1 && wready1); @(posedge clk); awvalid1 <= 0; wvalid1 <= 0; wait (bvalid1); @(posedge clk); bready1 <= 0;
end endtask

integer fd, n_bytes = 0, fcs_seen = 0;
always @(posedge clk) begin
  if (rx_spd) $display("### %t short preamble detected", $time);
  if (rx_lpd) $display("### %t long preamble detected", $time);
  if (rx_hdr_stb) $display("### %t header valid=%0d rate=0x%02h len=%0d", $time, rx_hdr_ok, rx_rate, rx_len);
  if (rx_byte_stb) begin $fwrite(fd, "%02h\n", rx_byte); n_bytes = n_bytes + 1; end
  if (rx_fcs_stb) begin $display("### %t FCS strobe: fcs_ok=%0d, bytes=%0d", $time, rx_fcs_ok, n_bytes); fcs_seen = 1 + rx_fcs_ok; end
end

initial begin
  $readmemh(VEC, Memory);
  fd = $fopen({OUT, "rx_bytes.txt"}, "w");
  repeat (20) @(posedge clk); resetn = 1; repeat (20) @(posedge clk);
  // transmitter: scrambler seeds
  axi_wr0(1, 32'h7f); axi_wr0(2, 32'h7f);
  // the seeds are loaded into dot11_tx only at reset: soft-reset the core (reg0 bit0) so they take effect
  axi_wr0(0, 32'h1); axi_wr0(0, 32'h0);
  // receiver: same settings as dot11_tb / the openwifi driver defaults
  axi_wr1(1,  32'h00000001);   // force_ht_smoothing=1, threshold_scale on (bit8=0)
  axi_wr1(2,  32'h00400000);   // rx sensitivity th = 0, dc_running_sum_th = 64
  axi_wr1(3,  32'd100);        // min_plateau
  axi_wr1(4,  32'h06A4E001);   // soft_decoding=1, min_signal_len 14, max_signal_len 1700
  axi_wr1(5,  32'h00000304);   // fft_win_shift=4, small_eq_out_counter_th=48
  axi_wr1(18, 32'd22);         // phase_offset_abs_th
  #5000;                       // 5 us of zeros on the "air" before the packet
  // hold phy_tx_start until the transmitter confirms (its output FSM only moves when result_iq_hold is low)
  phy_tx_start <= 1; wait (tx_st); @(posedge clk); phy_tx_start <= 0;
  wait (fcs_seen != 0); #2000;
  $display("### RESULT: %s  fcs_ok=%0d (expected %0d, bytes received %0d)", ((fcs_seen==2) != BAD) ? "PASS" : "FAIL", fcs_seen==2, !BAD, n_bytes);
  $fclose(fd); $finish;
end
initial begin #400000; $display("### RESULT: FAIL (timeout, bytes %0d)", n_bytes); $fclose(fd); $finish; end
endmodule
