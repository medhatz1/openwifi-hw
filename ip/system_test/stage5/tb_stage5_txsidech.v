`timescale 1ns/1ps
// STAGE 5 TX -> side_ch testbench: same full openwifi PL as stage 3, but side_ch captures the TRANSMITTER samples.
// +SRC=1: side_ch source = openofdm_tx output (iq_source_select 1). +SRC=2: tx_intf output at 20 Msps (iq_source_select 2).
// It also records what side_ch is tapping, so compare_txsidech.py can check side_ch delivered every sample, in order, once.
// The testbench plays the Linux driver: register init (driver hw_init) + one TX DMA, then reads the RX DMA and the side channel.
module tb_stage5_txsidech;
// +VEC=<file> +NW=<64-bit words> +PLEN=<PSDU bytes without FCS>: another packet (words 0,1 of the file are skipped, as in
// the upstream vector). Default: the upstream 100-byte MCS7 vector (96 + 4 FCS).
reg [8*300:1] VEC = "C:/Users/20103/Desktop/openwifi-hw/ip/openofdm_tx/unit_test/test_vec/ht_tx_intf_mem_mcs7_gi1_aggr0_byte100.mem";
integer NW = 12, PLEN = 96;
localparam OUT = "C:/Users/20103/Desktop/openwifi-hw/ip/system_test/stage5/sim/";
integer SRC = 2;
// +RXIN=<file> +RXN=<lines>: RX input test instead of TX. Each line of <file> is one 20 Msps sample {Q16,I16} in hex
// (e.g. ref_txintf_1052.txt). The samples go through rx_iq_dma_in (the DMA -> adc_data block) into rx_intf's AD9361
// port, loopback off, nothing transmitted. Checks the receiver decodes them like it did over the loopback.
reg [8*300:1] RXIN = ""; integer RXON = 0, RXN = 4000;
reg [31:0] RXV [0:8191]; reg [63:0] i_tdata = 0; reg i_tvalid = 0; wire i_tready; wire [63:0] blk_adc; wire blk_v;

reg clk = 0, adc_clk = 0, resetn = 0, adc_rst = 1;
always #5    clk = ~clk;         // 100 MHz baseband
always #12.5 adc_clk = ~adc_clk; // 40 MHz radio clock

rx_iq_dma_in rxin (.s00_axis_aclk(clk), .s00_axis_aresetn(resetn), .s00_axis_tdata(i_tdata), .s00_axis_tvalid(i_tvalid),
  .s00_axis_tlast(1'b0), .s00_axis_tready(i_tready), .adc_clk(adc_clk), .adc_rst(adc_rst), .adc_data(blk_adc), .adc_valid(blk_v));
wire m_tx_awready, m_tx_wready, m_tx_bvalid, m_tx_arready, m_tx_rvalid; wire [31:0] m_tx_rdata;
axil_master #(.AW(7)) m_tx (.clk(clk), .awaddr(), .awvalid(), .awready(m_tx_awready), .wdata(), .wvalid(), .wready(m_tx_wready),
  .bvalid(m_tx_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_tx_arready), .rdata(m_tx_rdata), .rvalid(m_tx_rvalid), .rready());
wire m_txi_awready, m_txi_wready, m_txi_bvalid, m_txi_arready, m_txi_rvalid; wire [31:0] m_txi_rdata;
axil_master #(.AW(7)) m_txi (.clk(clk), .awaddr(), .awvalid(), .awready(m_txi_awready), .wdata(), .wvalid(), .wready(m_txi_wready),
  .bvalid(m_txi_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_txi_arready), .rdata(m_txi_rdata), .rvalid(m_txi_rvalid), .rready());
wire m_rxi_awready, m_rxi_wready, m_rxi_bvalid, m_rxi_arready, m_rxi_rvalid; wire [31:0] m_rxi_rdata;
axil_master #(.AW(7)) m_rxi (.clk(clk), .awaddr(), .awvalid(), .awready(m_rxi_awready), .wdata(), .wvalid(), .wready(m_rxi_wready),
  .bvalid(m_rxi_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_rxi_arready), .rdata(m_rxi_rdata), .rvalid(m_rxi_rvalid), .rready());
wire m_rx_awready, m_rx_wready, m_rx_bvalid, m_rx_arready, m_rx_rvalid; wire [31:0] m_rx_rdata;
axil_master #(.AW(7)) m_rx (.clk(clk), .awaddr(), .awvalid(), .awready(m_rx_awready), .wdata(), .wvalid(), .wready(m_rx_wready),
  .bvalid(m_rx_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_rx_arready), .rdata(m_rx_rdata), .rvalid(m_rx_rvalid), .rready());
wire m_xpu_awready, m_xpu_wready, m_xpu_bvalid, m_xpu_arready, m_xpu_rvalid; wire [31:0] m_xpu_rdata;
axil_master #(.AW(8)) m_xpu (.clk(clk), .awaddr(), .awvalid(), .awready(m_xpu_awready), .wdata(), .wvalid(), .wready(m_xpu_wready),
  .bvalid(m_xpu_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_xpu_arready), .rdata(m_xpu_rdata), .rvalid(m_xpu_rvalid), .rready());
wire m_sc_awready, m_sc_wready, m_sc_bvalid, m_sc_arready, m_sc_rvalid; wire [31:0] m_sc_rdata;
axil_master #(.AW(7)) m_sc (.clk(clk), .awaddr(), .awvalid(), .awready(m_sc_awready), .wdata(), .wvalid(), .wready(m_sc_wready),
  .bvalid(m_sc_bvalid), .bready(), .araddr(), .arvalid(), .arready(m_sc_arready), .rdata(m_sc_rdata), .rvalid(m_sc_rvalid), .rready());

reg [63:0] s_tdata = 0; reg s_tvalid = 0, s_tlast = 0; wire s_tready;   // TX DMA (PS -> tx_intf)
wire [63:0] r_tdata; wire r_tvalid, r_tlast;                           // RX DMA (rx_intf -> PS)
wire [63:0] c_tdata; wire c_tvalid, c_tlast;                           // side channel DMA (side_ch -> PS)

sys_stage3_wrapper dut (
  .clk(clk), .resetn(resetn), .adc_clk(adc_clk), .adc_rst(adc_rst), .dac_ready_0(1'b1),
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
  .s00_axi_4_awaddr(m_xpu.awaddr), .s00_axi_4_awprot(3'd0), .s00_axi_4_awvalid(m_xpu.awvalid), .s00_axi_4_awready(m_xpu_awready),
  .s00_axi_4_wdata(m_xpu.wdata), .s00_axi_4_wstrb(4'hf), .s00_axi_4_wvalid(m_xpu.wvalid), .s00_axi_4_wready(m_xpu_wready),
  .s00_axi_4_bresp(), .s00_axi_4_bvalid(m_xpu_bvalid), .s00_axi_4_bready(m_xpu.bready),
  .s00_axi_4_araddr(m_xpu.araddr), .s00_axi_4_arprot(3'd0), .s00_axi_4_arvalid(m_xpu.arvalid), .s00_axi_4_arready(m_xpu_arready),
  .s00_axi_4_rdata(m_xpu_rdata), .s00_axi_4_rresp(), .s00_axi_4_rvalid(m_xpu_rvalid), .s00_axi_4_rready(m_xpu.rready),
  .s00_axi_5_awaddr(m_sc.awaddr), .s00_axi_5_awprot(3'd0), .s00_axi_5_awvalid(m_sc.awvalid), .s00_axi_5_awready(m_sc_awready),
  .s00_axi_5_wdata(m_sc.wdata), .s00_axi_5_wstrb(4'hf), .s00_axi_5_wvalid(m_sc.wvalid), .s00_axi_5_wready(m_sc_wready),
  .s00_axi_5_bresp(), .s00_axi_5_bvalid(m_sc_bvalid), .s00_axi_5_bready(m_sc.bready),
  .s00_axi_5_araddr(m_sc.araddr), .s00_axi_5_arprot(3'd0), .s00_axi_5_arvalid(m_sc.arvalid), .s00_axi_5_arready(m_sc_arready),
  .s00_axi_5_rdata(m_sc_rdata), .s00_axi_5_rresp(), .s00_axi_5_rvalid(m_sc_rvalid), .s00_axi_5_rready(m_sc.rready),
  .s00_axis_0_tdata(s_tdata), .s00_axis_0_tlast(s_tlast), .s00_axis_0_tready(s_tready), .s00_axis_0_tstrb(8'hff), .s00_axis_0_tvalid(s_tvalid),
  .s00_axis_1_tdata(64'd0), .s00_axis_1_tlast(1'b0), .s00_axis_1_tready(), .s00_axis_1_tstrb(8'h00), .s00_axis_1_tvalid(1'b0),
  .m00_axis_0_tdata(r_tdata), .m00_axis_0_tlast(r_tlast), .m00_axis_0_tready(1'b1), .m00_axis_0_tstrb(), .m00_axis_0_tvalid(r_tvalid),
  .m00_axis_1_tdata(c_tdata), .m00_axis_1_tlast(c_tlast), .m00_axis_1_tready(1'b1), .m00_axis_1_tstrb(), .m00_axis_1_tvalid(c_tvalid)
);

`define BD dut.sys_stage3_i
wire tx_st = `BD.openofdm_tx_0.phy_tx_started, tx_dn = `BD.openofdm_tx_0.phy_tx_done;
wire rx_spd = `BD.openofdm_rx_0.short_preamble_detected, rx_lpd = `BD.openofdm_rx_0.long_preamble_detected;
wire rx_hdr_stb = `BD.openofdm_rx_0.pkt_header_valid_strobe, rx_hdr_ok = `BD.openofdm_rx_0.pkt_header_valid;
wire [7:0] rx_rate = `BD.openofdm_rx_0.pkt_rate; wire [15:0] rx_len = `BD.openofdm_rx_0.pkt_len;
wire rx_byte_stb = `BD.openofdm_rx_0.byte_out_strobe; wire [7:0] rx_byte = `BD.openofdm_rx_0.byte_out;
wire rx_fcs_stb = `BD.openofdm_rx_0.fcs_out_strobe, rx_fcs_ok = `BD.openofdm_rx_0.fcs_ok;
wire xpu_backoff = `BD.xpu_0.backoff_done, xpu_try_cmp = `BD.xpu_0.tx_try_complete, xpu_blk_v = `BD.xpu_0.block_rx_dma_to_ps_valid, xpu_blk = `BD.xpu_0.block_rx_dma_to_ps;
wire [3:0] xpu_slice = `BD.xpu_0.slice_en;

reg [63:0] Memory [0:1023];
integer fd_r1, fd_r2, fd_r3; wire tx_v = `BD.openofdm_tx_0.result_iq_valid, tx_h = `BD.openofdm_tx_0.result_iq_hold;
wire [15:0] tx_i = `BD.openofdm_tx_0.result_i, tx_q = `BD.openofdm_tx_0.result_q;
wire [31:0] ti_iq = `BD.tx_intf_0.iq0_for_check; wire ti_v = `BD.tx_intf_0.iq_valid_for_check; reg tx_on = 0;
integer fd_b, fd_d, fd_c, n_bytes = 0, n_dma = 0, n_sc = 0, fcs_seen = 0, k, t_dma_done = 0;
reg [31:0] rd; reg bo_d = 0, slice_said = 0;

// +BADFCS: change one data nibble going into the transmitter's CRC32 only, so the packet goes out with a wrong FCS
// (same trick as tb_stage1). Used to see what rx_intf / xpu / the RX DMA do with an fcs_ok=0 packet.
integer BAD = 0; reg [3:0] crc_v;
`define TXC `BD.openofdm_tx_0.inst.dot11_tx
initial begin
  #1; BAD = $test$plusargs("BADFCS");
  if (BAD) begin
    @(negedge clk); while (!`TXC.crc_en) @(negedge clk);
    crc_v = `TXC.crc_data; force `TXC.crc_data = ~crc_v; @(negedge clk); release `TXC.crc_data;
    $display("### %t BADFCS: CRC32 input nibble %h replaced by %h (air data unchanged)", $time, crc_v, ~crc_v);
  end
end

always @(posedge clk) begin
  bo_d <= xpu_backoff;
  if (!slice_said && xpu_slice != 0 && resetn) begin $display("### %t xpu slice_en = %b", $time, xpu_slice); slice_said <= 1; end
  if (xpu_backoff && !bo_d && t_dma_done) $display("### %t xpu: backoff_done (CSMA/CA says the channel is free)", $time);
  if (tx_st) $display("### %t openofdm_tx started", $time);
  if (tx_dn) $display("### %t openofdm_tx done", $time);
  if (xpu_try_cmp) $display("### %t xpu: tx_try_complete", $time);
  if (rx_spd) $display("### %t short preamble detected", $time);
  if (rx_lpd) $display("### %t long preamble detected", $time);
  if (rx_hdr_stb) $display("### %t header valid=%0d rate=0x%02h len=%0d", $time, rx_hdr_ok, rx_rate, rx_len);
  if (xpu_blk_v) $display("### %t xpu filter: block_rx_dma_to_ps=%0d", $time, xpu_blk);
  if (rx_byte_stb) begin $fwrite(fd_b, "%02h\n", rx_byte); n_bytes = n_bytes + 1; end
  if (rx_fcs_stb) begin $display("### %t FCS strobe: fcs_ok=%0d bytes=%0d", $time, rx_fcs_ok, n_bytes); fcs_seen = 1 + rx_fcs_ok; end
  if (r_tvalid) begin $fwrite(fd_d, "%016h %0d\n", r_tdata, r_tlast); n_dma = n_dma + 1; if (r_tlast) $display("### %t RX DMA packet to PS: %0d words", $time, n_dma); end
  if (tx_st) tx_on <= 1;
  if (tx_v)          $fwrite(fd_r1, "%04h%04h\n", tx_q, tx_i);   // every cycle openofdm_tx says valid (what side_ch source 1 sees)
  if (tx_v && !tx_h) $fwrite(fd_r2, "%04h%04h\n", tx_q, tx_i);   // real transfers to tx_intf (valid and not held)
  if (tx_on && ti_v) $fwrite(fd_r3, "%08h\n", ti_iq);             // tx_intf output at 20 Msps (what side_ch source 2 sees)
  if (c_tvalid) begin $fwrite(fd_c, "%016h %0d\n", c_tdata, c_tlast); n_sc = n_sc + 1; end
end

initial begin
  if ($value$plusargs("VEC=%s", VEC)) ; if ($value$plusargs("NW=%d", NW)) ; if ($value$plusargs("PLEN=%d", PLEN)) ;
  $display("### packet: %0d DMA words, PSDU %0d bytes + 4 FCS, from %0s", NW, PLEN, VEC);
  $readmemh(VEC, Memory);
  RXON = $value$plusargs("RXIN=%s", RXIN); if ($value$plusargs("RXN=%d", RXN)) ;
  if (RXON) begin
    $readmemh(RXIN, RXV); $display("### RX input mode: %0d samples from %0s via rx_iq_dma_in -> rx_intf adc_data", RXN, RXIN);
    force `BD.rx_intf_0.adc_data = blk_adc; force `BD.rx_intf_0.adc_valid = blk_v;
  end
  fd_b = $fopen({OUT, "rx_bytes.txt"}, "w"); fd_d = $fopen({OUT, "rx_dma.txt"}, "w"); if ($value$plusargs("SRC=%d", SRC)) ; $display("### side_ch source select = %0d", SRC);
  fd_c = $fopen({OUT, "sidech.txt"}, "w");   // run_txsidech_sim.ps1 copies it to sidech_src<N>.txt
  fd_r1 = $fopen({OUT, "ref_tx_valid.txt"}, "w"); fd_r2 = $fopen({OUT, "ref_tx_xfer.txt"}, "w"); fd_r3 = $fopen({OUT, "ref_txintf.txt"}, "w");
  repeat (20) @(posedge clk); resetn = 1; adc_rst = 0; repeat (50) @(posedge clk);

  // ---- rx_intf / tx_intf / openofdm_tx / openofdm_rx / xpu : same order as sdr.c openwifi_start() ----
  m_rxi.wr(12, 7000); m_rxi.wr(0, 0); m_rxi.wr(0, 32'hffffffff); m_rxi.wr(0, 0); m_rxi.wr(0, 32'h10);  // hold M AXIS
  m_rxi.wr(2, 32'h100); m_rxi.wr(13, 300); m_rxi.wr(4, 0); m_rxi.wr(5, 32'h10025); m_rxi.wr(6, 1700<<16);
  m_rxi.wr(7, 0); m_rxi.wr(8, 8); m_rxi.wr(9, 8); m_rxi.wr(10, 1<<8); m_rxi.wr(11, RXON ? 0 : 4); m_rxi.wr(16, 0);  // reg11 bb_gain: no shift, samples are already 16 bit
  m_rxi.wr(3, RXON ? 0 : 32'h100);                            // FPGA internal loopback tx_intf -> rx_intf (off in RX input mode)

  m_txi.wr(0, 0); m_txi.wr(0, 32'hffffffff); m_txi.wr(0, 0);
  m_txi.wr(11, 4096-420); m_txi.wr(5, 0); m_txi.wr(6, (160<<16)|160); m_txi.wr(9, 8); m_txi.wr(10, 0);
  m_txi.wr(12, 420); m_txi.wr(14, 32'h30004); m_txi.wr(13, 250); m_txi.wr(16, 1); m_txi.wr(2, (1<<3)|(2<<4));
  m_txi.wr(0, 32'h434); m_txi.wr(0, 0);

  m_tx.wr(0, 0); m_tx.wr(0, 32'hffffffff); m_tx.wr(0, 0); m_tx.wr(1, 32'h7f); m_tx.wr(2, 32'h7f);
  m_tx.wr(0, 1); m_tx.wr(0, 0);                            // reload scrambler seeds (stage 1 finding)

  m_rx.wr(0, 0); m_rx.wr(0, 32'hffffffff); m_rx.wr(0, 0);
  m_rx.wr(1, 1); m_rx.wr(2, 32'h00400000); m_rx.wr(3, 100); m_rx.wr(4, 32'h06A4E001); m_rx.wr(5, 32'h304); m_rx.wr(18, 22);

  // xpu hw_init (xpu.c)
  for (k = 0; k < 8; k = k + 1) m_xpu.wr(0, 0);
  for (k = 0; k < 32; k = k + 1) m_xpu.wr(0, 32'hffffffff);
  for (k = 0; k < 8; k = k + 1) m_xpu.wr(0, 0);
  m_xpu.wr(26, 32'hB<<16);                                  // CTS_TO_RTS_CONFIG
  m_xpu.wr(10, (16<<24)|(0<<16)|(26<<8)|9);                 // BB_RF_DELAY
  for (k = 0; k < 4; k = k + 1) begin m_xpu.wr(20, (k<<20)|16); m_xpu.wr(21, (k<<20)|0); m_xpu.wr(22, (k<<20)|16); end  // time slices: always on
  m_xpu.wr(0, 1<<7); m_xpu.wr(0, 0);
  m_xpu.wr(7, 32'h80000000|((150<<16)|39)); m_xpu.wr(7, (150<<16)|39);   // RSSI_DB_CFG
  m_xpu.wr(8, 1023);                                        // LBT_TH: maximum. Driver uses 174 (-62 dBm), but with no radio/AGC (gain 0) the RSSI estimate reads 211 and the channel would look busy forever
  m_xpu.wr(6, (1<<26)|75);                                  // FORCE_IDLE_MISC
  m_xpu.wr(9, 0);                                           // CSMA_DEBUG
  m_xpu.wr(18, (51<<16)|51);                                // SEND_ACK_WAIT_TOP
  m_xpu.wr(16, (1<<31)|(565<<16)|13); m_xpu.wr(17, (1<<31)|(565<<16)|13);  // RECV_ACK_COUNT_TOP0/1
  m_xpu.wr(5, (1700<<16)|2);                                // DIFS_ADVANCE
  m_xpu.wr(30, 32'h33221100); m_xpu.wr(31, 32'h5544);       // MAC address 00:11:22:33:44:55
  m_xpu.wr(4, (0<<24)|(1<<16)|2412);                        // band 2.4 GHz, channel 2412 MHz
  m_xpu.wr(19, 0);                                          // CSMA_CFG: smallest contention window
  m_xpu.wr(27, ((~32'h40)<<16) | (1<<13));                  // FILTER_FLAG: MONITOR_ALL (send every packet to the PS)

  // side_ch: capture the TRANSMITTED IQ (trigger: phy_tx_started, ACK check off)
  m_sc.wr(4, 32'h10); m_sc.wr(5, SRC << 1);                  // reg4[4]: ignore tx_pkt_need_ack; reg5[2:1]: iq_source_select
  m_sc.wr(8, 22);                                           // trigger 22 = phy_tx_started & (need_ack | disable_check)
  m_sc.wr(11, 0); m_sc.wr(12, 4000);                        // no pre-trigger, up to 4000 samples (side_ch limit 4095)
  m_sc.wr(1, 32'h01); m_sc.wr(3, 32'h11);                   // m_axis start on reg2 write; IQ capture, word = {iq1,iq0}

  // openwifi_start: enable interrupts, release RX M AXIS
  m_rxi.wr(2, 0); m_txi.wr(14, 32'h4); m_rxi.wr(0, 0);
  #20000;

  if (RXON) begin  // ---- RX input: play the samples like axi_dma_1 MM2S would, with random gaps and FIFO back-pressure ----
    for (k = 0; k < RXN; k = k + 1) begin
      @(negedge clk); i_tvalid = 0; while (($random & 7) == 0) @(negedge clk);
      i_tdata = {32'd0, RXV[k]}; i_tvalid = 1;
      while (!i_tready) @(negedge clk);
      @(posedge clk);
    end
    @(negedge clk); i_tvalid = 0; t_dma_done = 1;
    $display("### %t RX input DMA done (%0d samples)", $time, RXN);
  end else begin
  // ---- send one packet like sdr.c openwifi_tx() ----
  m_txi.wr(4, 0); m_txi.wr(8, NW); m_txi.wr(17, (7<<16)|(1<<15)|(1<<14)|PLEN);
  for (k = 0; k < NW; k = k + 1) begin
    @(negedge clk); s_tdata = Memory[k+2]; s_tvalid = 1; s_tlast = (k == NW-1);
    while (!s_tready) @(negedge clk);
    @(posedge clk);
  end
  @(negedge clk); s_tvalid = 0; s_tlast = 0; t_dma_done = 1;
  $display("### %t TX DMA done (%0d words); waiting for xpu to allow the transmission", $time, NW);
  end

  wait (fcs_seen != 0); #250000;                            // let source 2 (20 Msps) fill its 4000 samples
  m_sc.rd(20, rd); $display("### side_ch FIFO words after the packet: %0d", rd);
  if (rd != 0) begin m_sc.wr(2, rd); #(rd*10 + 2000); end
  $display("### side_ch words read: %0d", n_sc);
  $display("### RX DMA words to PS: %0d", n_dma);
  $display("### RESULT: %s fcs_ok=%0d (expected %0d, bytes %0d)", ((fcs_seen==2) != BAD) ? "PASS" : "FAIL", fcs_seen==2, !BAD, n_bytes);
  $fclose(fd_b); $fclose(fd_d); $fclose(fd_c); $fclose(fd_r1); $fclose(fd_r2); $fclose(fd_r3); $finish;
end
initial begin #2000000; $display("### RESULT: FAIL (timeout, bytes %0d)", n_bytes); $finish; end
endmodule
