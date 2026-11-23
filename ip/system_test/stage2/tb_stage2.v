`timescale 1ns/1ps
// STAGE 2 testbench: openofdm_tx + tx_intf + rx_intf (FPGA internal loopback) + openofdm_rx
// The testbench plays the role of the Linux driver (register writes + TX DMA) and of xpu (permission to transmit).
module tb_stage2;
localparam VEC = "C:/Users/20103/Desktop/openwifi-hw/ip/openofdm_tx/unit_test/test_vec/ht_tx_intf_mem_mcs7_gi1_aggr0_byte100.mem";
localparam OUT = "C:/Users/20103/Desktop/openwifi-hw/ip/system_test/stage2/";

reg clk = 0, adc_clk = 0, resetn = 0, adc_rst = 1;
always #5    clk = ~clk;        // 100 MHz baseband
always #12.5 adc_clk = ~adc_clk; // 40 MHz radio clock (DAC/ADC)

wire m_tx_awready, m_tx_wready, m_tx_bvalid, m_tx_arready, m_tx_rvalid; wire [31:0] m_tx_rdata;
axil_master m_tx (.clk(clk), .awaddr(), .awvalid(), .awready(m_tx_awready), .wdata(), .wvalid(), .wready(m_tx_wready),
  .bvalid(m_tx_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_tx_arready), .rdata(m_tx_rdata), .rvalid(m_tx_rvalid), .rready());
wire m_txi_awready, m_txi_wready, m_txi_bvalid, m_txi_arready, m_txi_rvalid; wire [31:0] m_txi_rdata;
axil_master m_txi (.clk(clk), .awaddr(), .awvalid(), .awready(m_txi_awready), .wdata(), .wvalid(), .wready(m_txi_wready),
  .bvalid(m_txi_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_txi_arready), .rdata(m_txi_rdata), .rvalid(m_txi_rvalid), .rready());
wire m_rxi_awready, m_rxi_wready, m_rxi_bvalid, m_rxi_arready, m_rxi_rvalid; wire [31:0] m_rxi_rdata;
axil_master m_rxi (.clk(clk), .awaddr(), .awvalid(), .awready(m_rxi_awready), .wdata(), .wvalid(), .wready(m_rxi_wready),
  .bvalid(m_rxi_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_rxi_arready), .rdata(m_rxi_rdata), .rvalid(m_rxi_rvalid), .rready());
wire m_rx_awready, m_rx_wready, m_rx_bvalid, m_rx_arready, m_rx_rvalid; wire [31:0] m_rx_rdata;
axil_master m_rx (.clk(clk), .awaddr(), .awvalid(), .awready(m_rx_awready), .wdata(), .wvalid(), .wready(m_rx_wready),
  .bvalid(m_rx_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_rx_arready), .rdata(m_rx_rdata), .rvalid(m_rx_rvalid), .rready());

// TX DMA stream (PS -> tx_intf)
reg [63:0] s_tdata = 0; reg s_tvalid = 0, s_tlast = 0; wire s_tready;
// RX DMA stream (rx_intf -> PS)
wire [63:0] r_tdata; wire r_tvalid, r_tlast;

// xpu stand-in
reg [3:0] slice_en = 4'hf; reg backoff_done = 1, tx_ctrl_idle = 1;

sys_stage2_wrapper dut (
  .clk(clk), .resetn(resetn), .adc_clk(adc_clk), .adc_rst(adc_rst),
  .slice_en_0(slice_en), .backoff_done_0(backoff_done), .tx_control_state_idle_0(tx_ctrl_idle), .dac_ready_0(1'b1),
  .Fc_in_MHz_0(16'd2412),
  .s00_axi_0_awaddr(m_tx.awaddr), .s00_axi_0_awprot(3'd0), .s00_axi_0_awvalid(m_tx.awvalid), .s00_axi_0_awready(m_tx_awready),
  .s00_axi_0_wdata(m_tx.wdata), .s00_axi_0_wstrb(4'hf), .s00_axi_0_wvalid(m_tx.wvalid), .s00_axi_0_wready(m_tx_wready),
  .s00_axi_0_bresp(), .s00_axi_0_bvalid(m_tx_bvalid), .s00_axi_0_bready(m_tx.bready),
  .s00_axi_0_araddr(m_tx.araddr), .s00_axi_0_arprot(3'd0), .s00_axi_0_arvalid(m_tx.arvalid), .s00_axi_0_arready(m_tx_arready),
  .s00_axi_0_rdata(m_tx_rdata), .s00_axi_0_rresp(), .s00_axi_0_rvalid(m_tx_rvalid), .s00_axi_0_rready(m_tx.rready),
  .s00_axi_1_awaddr(m_txi.awaddr), .s00_axi_1_awprot(3'd0), .s00_axi_1_awvalid(m_txi.awvalid), .s00_axi_1_awready(m_txi_awready),
  .s00_axi_1_wdata(m_txi.wdata), .s00_axi_1_wstrb(4'hf), .s00_axi_1_wvalid(m_txi.wvalid), .s00_axi_1_wready(m_txi_wready),
  .s00_axi_1_bresp(), .s00_axi_1_bvalid(m_txi_bvalid), .s00_axi_1_bready(m_txi.bready),
  .s00_axi_1_araddr(m_txi.araddr), .s00_axi_1_arprot(3'd0), .s00_axi_1_arvalid(m_txi.arvalid), .s00_axi_1_arready(m_txi_arready),
  .s00_axi_1_rdata(m_txi_rdata), .s00_axi_1_rresp(), .s00_axi_1_rvalid(m_txi_rvalid), .s00_axi_1_rready(m_txi.rready),
  .s00_axi_2_awaddr(m_rxi.awaddr), .s00_axi_2_awprot(3'd0), .s00_axi_2_awvalid(m_rxi.awvalid), .s00_axi_2_awready(m_rxi_awready),
  .s00_axi_2_wdata(m_rxi.wdata), .s00_axi_2_wstrb(4'hf), .s00_axi_2_wvalid(m_rxi.wvalid), .s00_axi_2_wready(m_rxi_wready),
  .s00_axi_2_bresp(), .s00_axi_2_bvalid(m_rxi_bvalid), .s00_axi_2_bready(m_rxi.bready),
  .s00_axi_2_araddr(m_rxi.araddr), .s00_axi_2_arprot(3'd0), .s00_axi_2_arvalid(m_rxi.arvalid), .s00_axi_2_arready(m_rxi_arready),
  .s00_axi_2_rdata(m_rxi_rdata), .s00_axi_2_rresp(), .s00_axi_2_rvalid(m_rxi_rvalid), .s00_axi_2_rready(m_rxi.rready),
  .s00_axi_3_awaddr(m_rx.awaddr), .s00_axi_3_awprot(3'd0), .s00_axi_3_awvalid(m_rx.awvalid), .s00_axi_3_awready(m_rx_awready),
  .s00_axi_3_wdata(m_rx.wdata), .s00_axi_3_wstrb(4'hf), .s00_axi_3_wvalid(m_rx.wvalid), .s00_axi_3_wready(m_rx_wready),
  .s00_axi_3_bresp(), .s00_axi_3_bvalid(m_rx_bvalid), .s00_axi_3_bready(m_rx.bready),
  .s00_axi_3_araddr(m_rx.araddr), .s00_axi_3_arprot(3'd0), .s00_axi_3_arvalid(m_rx.arvalid), .s00_axi_3_arready(m_rx_arready),
  .s00_axi_3_rdata(m_rx_rdata), .s00_axi_3_rresp(), .s00_axi_3_rvalid(m_rx_rvalid), .s00_axi_3_rready(m_rx.rready),
  .s00_axis_0_tdata(s_tdata), .s00_axis_0_tlast(s_tlast), .s00_axis_0_tready(s_tready), .s00_axis_0_tstrb(8'hff), .s00_axis_0_tvalid(s_tvalid),
  .m00_axis_0_tdata(r_tdata), .m00_axis_0_tlast(r_tlast), .m00_axis_0_tready(1'b1), .m00_axis_0_tstrb(), .m00_axis_0_tvalid(r_tvalid)
);

`define BD dut.sys_stage2_i
wire tx_start = `BD.openofdm_tx_0.phy_tx_start, tx_st = `BD.openofdm_tx_0.phy_tx_started, tx_dn = `BD.openofdm_tx_0.phy_tx_done;
wire rx_spd = `BD.openofdm_rx_0.short_preamble_detected, rx_lpd = `BD.openofdm_rx_0.long_preamble_detected;
wire rx_hdr_stb = `BD.openofdm_rx_0.pkt_header_valid_strobe, rx_hdr_ok = `BD.openofdm_rx_0.pkt_header_valid;
wire [7:0] rx_rate = `BD.openofdm_rx_0.pkt_rate; wire [15:0] rx_len = `BD.openofdm_rx_0.pkt_len;
wire rx_byte_stb = `BD.openofdm_rx_0.byte_out_strobe; wire [7:0] rx_byte = `BD.openofdm_rx_0.byte_out;
wire rx_fcs_stb = `BD.openofdm_rx_0.fcs_out_strobe, rx_fcs_ok = `BD.openofdm_rx_0.fcs_ok;


// debug: tx_intf internal state machine
wire [3:0] hstate = `BD.tx_intf_0.inst.tx_bit_intf_i.high_tx_ctl_state;
wire [3:0] cfg_empty = `BD.tx_intf_0.inst.tx_bit_intf_i.tx_config_fifo_empty;
reg [3:0] hstate_d = 0, cfg_empty_d = 4'hf;
always @(posedge clk) begin
  hstate_d <= hstate; cfg_empty_d <= cfg_empty;
  if (hstate != hstate_d) $display("### %t tx_intf high_tx_ctl_state %0d -> %0d", $time, hstate_d, hstate);
  if (cfg_empty != cfg_empty_d) $display("### %t tx_config_fifo_empty = %b", $time, cfg_empty);
end

reg [63:0] Memory [0:1023];
integer fd_b, fd_d, n_bytes = 0, n_dma = 0, fcs_seen = 0, k;

always @(posedge clk) begin
  if (tx_start) ; 
  if (tx_st) $display("### %t openofdm_tx started (phy_tx_start came from tx_intf)", $time);
  if (tx_dn) $display("### %t openofdm_tx done", $time);
  if (rx_spd) $display("### %t short preamble detected", $time);
  if (rx_lpd) $display("### %t long preamble detected", $time);
  if (rx_hdr_stb) $display("### %t header valid=%0d rate=0x%02h len=%0d", $time, rx_hdr_ok, rx_rate, rx_len);
  if (rx_byte_stb) begin $fwrite(fd_b, "%02h\n", rx_byte); n_bytes = n_bytes + 1; end
  if (rx_fcs_stb) begin $display("### %t FCS strobe: fcs_ok=%0d bytes=%0d", $time, rx_fcs_ok, n_bytes); fcs_seen = 1 + rx_fcs_ok; end
  if (r_tvalid) begin $fwrite(fd_d, "%016h %0d\n", r_tdata, r_tlast); n_dma = n_dma + 1; end
end

initial begin
  $readmemh(VEC, Memory);
  fd_b = $fopen({OUT, "rx_bytes.txt"}, "w");
  fd_d = $fopen({OUT, "rx_dma.txt"}, "w");
  repeat (20) @(posedge clk); resetn = 1; adc_rst = 0; repeat (50) @(posedge clk);

  // ---- openofdm_tx (driver openofdm_tx.c hw_init) ----
  m_tx.wr(0, 0); m_tx.wr(0, 32'hffffffff); m_tx.wr(0, 0);
  m_tx.wr(1, 32'h7f); m_tx.wr(2, 32'h7f);
  m_tx.wr(0, 1); m_tx.wr(0, 0);              // reload the scrambler seeds (found in stage 1)

  // ---- tx_intf (driver tx_intf.c hw_init, mode BW20 at 0MHz ANT0) ----
  m_txi.wr(0, 0); m_txi.wr(0, 32'hffffffff); m_txi.wr(0, 0);
  m_txi.wr(11, 4096-420);                    // S_AXIS_FIFO_TH (small FPGA)
  m_txi.wr(5, 0);                            // CSI fuzzer off
  m_txi.wr(6, (160<<16)|160);                // CTS-to-self SIFS wait
  m_txi.wr(9, 8);                            // NUM_DMA_SYMBOL_TO_PS
  m_txi.wr(10, 0);                           // CFG_DATA_TO_ANT
  m_txi.wr(12, 420);                         // TX_HOLD_THRESHOLD
  m_txi.wr(14, 32'h30004);                   // interrupt select (disabled)
  m_txi.wr(13, 250);                         // BB_GAIN
  m_txi.wr(16, 1);                           // ANT_SEL = antenna 0
  m_txi.wr(2, (1<<3)|(2<<4));                // WIFI_TX_MODE: auto start
  m_txi.wr(0, 32'h434); m_txi.wr(0, 0);

  // ---- rx_intf (driver rx_intf.c hw_init) + FPGA internal loopback ----
  m_rxi.wr(12, 7000);
  m_rxi.wr(0, 0); m_rxi.wr(0, 32'hffffffff); m_rxi.wr(0, 0);
  m_rxi.wr(13, 300); m_rxi.wr(4, 0); m_rxi.wr(5, 32'h10025); m_rxi.wr(6, 1700<<16);
  m_rxi.wr(7, 0); m_rxi.wr(8, 8); m_rxi.wr(9, 8); m_rxi.wr(10, 1<<8); m_rxi.wr(11, 4); m_rxi.wr(16, 0);
  m_rxi.wr(2, 0);                            // interrupt enabled
  m_rxi.wr(3, 32'h100);                      // IQ_SRC_SEL bit8 = loopback from tx_intf

  // ---- openofdm_rx (driver openofdm_rx.c hw_init) ----
  m_rx.wr(0, 0); m_rx.wr(0, 32'hffffffff); m_rx.wr(0, 0);
  m_rx.wr(1, 1); m_rx.wr(2, 32'h00400000); m_rx.wr(3, 100); m_rx.wr(4, 32'h06A4E001); m_rx.wr(5, 32'h304); m_rx.wr(18, 22);
  #5000;

  // ---- send one packet, exactly like sdr.c openwifi_tx() ----
  m_txi.wr(4, 0);                                         // CTS_TOSELF_CONFIG
  m_txi.wr(8, 12);                                        // TX_CONFIG: queue 0, no ack, num_dma_symbol = 12
  m_txi.wr(17, (7<<16)|(1<<15)|(1<<14)|96);               // PHY_HDR_CONFIG: MCS7, HT, short GI, len_psdu 96 (hardware adds the 4-byte FCS)
  for (k = 0; k < 12; k = k + 1) begin                    // DMA: 12 x 64-bit words = 96 bytes
    @(negedge clk); s_tdata = Memory[k+2]; s_tvalid = 1; s_tlast = (k == 11);
    while (!s_tready) @(negedge clk);
    @(posedge clk);                                       // word accepted on this edge
  end
  @(negedge clk); s_tvalid = 0; s_tlast = 0;
  $display("### %t TX DMA done (12 words)", $time);

  wait (fcs_seen != 0); #20000;
  $display("### RX DMA words from rx_intf: %0d", n_dma);
  $display("### RESULT: %s (bytes %0d)", (fcs_seen==2) ? "PASS fcs_ok=1" : "FAIL fcs_ok=0", n_bytes);
  $fclose(fd_b); $fclose(fd_d); $finish;
end
initial begin #600000; $display("### RESULT: FAIL (timeout, bytes %0d)", n_bytes); $finish; end
endmodule
