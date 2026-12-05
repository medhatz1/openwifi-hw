`timescale 1ns/1ps
// Receiver-only testbench: openofdm_rx alone, fed IQ samples from a file at 20 Msps (no transmitter in the design).
//   +SAMPLES=<file>  one "I Q" pair (signed decimal) per line, e.g. rx_samples.txt or rx_samples_badfcs.txt from tb_stage1
//   +OUTB=<file>     where to write the bytes the receiver outputs (one hex byte per line)
// Prints what the receiver does: preamble, header, bytes, FCS strobe and fcs_ok.
module tb_rx_only;
reg clk = 0, resetn = 0;
always #5 clk = ~clk;                       // 100 MHz, one sample every 5 clocks = 20 Msps

reg [31:0] sample_in = 0; reg strobe = 0;
reg [6:0] awaddr = 0; reg [31:0] wdata = 0; reg awvalid = 0, wvalid = 0, bready = 0;
wire awready, wready, bvalid;
wire spd, lpd, hdr_ok, hdr_stb, byte_stb, fcs_stb, fcs_ok; wire [7:0] rate, byte_out; wire [15:0] len;

sys_stage1_openofdm_rx_0_0 rx (
  .trigger_mode_setting_en(1'b0), .para_valid(1'b0), .para_rx_sensitivity_th(10'd0), .rssi_half_db(11'd0),
  .sample_in(sample_in), .sample_in_strobe(strobe), .Fc_in_MHz(16'd2412),
  .short_preamble_detected(spd), .long_preamble_detected(lpd), .pkt_header_valid(hdr_ok), .pkt_header_valid_strobe(hdr_stb),
  .pkt_rate(rate), .pkt_len(len), .byte_out_strobe(byte_stb), .byte_out(byte_out), .fcs_out_strobe(fcs_stb), .fcs_ok(fcs_ok),
  .s00_axi_aclk(clk), .s00_axi_aresetn(resetn),
  .s00_axi_awaddr(awaddr), .s00_axi_awprot(3'd0), .s00_axi_awvalid(awvalid), .s00_axi_awready(awready),
  .s00_axi_wdata(wdata), .s00_axi_wstrb(4'hf), .s00_axi_wvalid(wvalid), .s00_axi_wready(wready),
  .s00_axi_bresp(), .s00_axi_bvalid(bvalid), .s00_axi_bready(bready),
  .s00_axi_araddr(7'd0), .s00_axi_arprot(3'd0), .s00_axi_arvalid(1'b0), .s00_axi_arready(),
  .s00_axi_rdata(), .s00_axi_rresp(), .s00_axi_rvalid(), .s00_axi_rready(1'b0)
);

task axi_wr(input [4:0] r, input [31:0] v); begin
  @(posedge clk); awaddr <= {r,2'b00}; wdata <= v; awvalid <= 1; wvalid <= 1; bready <= 1;
  wait (awready && wready); @(posedge clk); awvalid <= 0; wvalid <= 0; wait (bvalid); @(posedge clk); bready <= 0;
end endtask

task send(input signed [15:0] i, input signed [15:0] q); begin
  repeat (4) @(posedge clk); sample_in <= {i, q}; strobe <= 1; @(posedge clk); strobe <= 0;
end endtask

integer fd_b, n_bytes = 0, fcs_seen = 0;
always @(posedge clk) begin
  if (spd) $display("### %t short preamble detected", $time);
  if (lpd) $display("### %t long preamble detected", $time);
  if (hdr_stb) $display("### %t header valid=%0d rate=0x%02h len=%0d", $time, hdr_ok, rate, len);
  if (byte_stb) begin $fwrite(fd_b, "%02h\n", byte_out); n_bytes = n_bytes + 1; end
  if (fcs_stb) begin $display("### %t FCS strobe: fcs_ok=%0d after %0d bytes", $time, fcs_ok, n_bytes); fcs_seen = 1 + fcs_ok; end
end

reg [8*300:1] fin, fout; integer fd, r, n = 0, si, sq;
initial begin
  if (!$value$plusargs("SAMPLES=%s", fin)) begin $display("### need +SAMPLES=<file>"); $finish; end
  if (!$value$plusargs("OUTB=%s", fout)) fout = "rx_only_bytes.txt";
  fd = $fopen(fin, "r"); fd_b = $fopen(fout, "w");
  if (fd == 0) begin $display("### cannot open %0s", fin); $finish; end
  repeat (20) @(posedge clk); resetn = 1; repeat (20) @(posedge clk);
  axi_wr(1, 32'h00000001); axi_wr(2, 32'h00400000); axi_wr(3, 32'd100);   // same receiver settings as tb_stage1
  axi_wr(4, 32'h06A4E001); axi_wr(5, 32'h00000304); axi_wr(18, 32'd22);
  repeat (100) send(0, 0);                                                 // 5 us of silence
  while (!$feof(fd)) begin r = $fscanf(fd, "%d %d\n", si, sq); if (r == 2) begin send(si, sq); n = n + 1; end end
  $display("### fed %0d samples from %0s", n, fin);
  repeat (2000) send(0, 0);                                                // 100 us of silence for the decoder to finish
  $display("### RESULT: fcs_strobe=%0d fcs_ok=%0d bytes=%0d", fcs_seen != 0, fcs_seen == 2, n_bytes);
  $fclose(fd_b); $finish;
end
endmodule
