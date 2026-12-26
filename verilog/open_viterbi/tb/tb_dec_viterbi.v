`timescale 1ns/1ps
// Standalone test of the open-source (Creonic) Viterbi decoder as wired in openwifi.
// K=7 802.11 encoder (g0=133, g1=171 octal) -> 3-bit offset-binary soft values
// (openwifi format: bit1 -> 7, bit0 -> 0, flush = 3) -> dec_viterbi -> compare.
// plusargs: +RATE=12|34|56  +HOLD=1 (respect tready) | 0 (ignore it, like openwifi)
//           +SWAP=1 (swap A/B bytes)  +SOFT=1 (use weak values 3/4 instead of 0/7)
//           +NOISE<n>: add Gaussian noise, sigma = n/10 of the symbol amplitude, quantised like openwifi (7 levels)
module tb_dec_viterbi;
reg clk = 0; always #5 clk = ~clk;
reg aresetn = 0;
reg tvalid = 0; reg [15:0] tdata = 0; reg [7:0] tuser = 0; wire tready;
wire ovalid; wire [7:0] odata;

dec_viterbi dut (
  .aclk(clk), .aresetn(aresetn),
  .s_axis_input_tvalid(tvalid), .s_axis_input_tdata(tdata), .s_axis_input_tuser(tuser),
  .s_axis_input_tready(tready),
  .m_axis_output_tvalid(ovalid), .m_axis_output_tdata(odata));

integer rate, hold, swap, soft, N, seed, i, k, ap, nbits, noise10, raw;
integer n_out = 0, n_err = 0, first_err = -1, lost = 0, t_first_in = 0, t_first_out = -1;
reg [0:4095] bits;        // source bits (incl. 6 tail zeros)
reg [0:4095] A, B;        // encoded parity streams
reg [5:0] sr;
reg [2:0] va, vb; reg ea, eb;
reg done = 0;

function [2:0] sv; input b; input weak; begin sv = b ? (weak ? 3'd4 : 3'd7) : (weak ? 3'd3 : 3'd0); end endfunction
// noisy soft value: bit 1 -> -1000, bit 0 -> +1000, plus N(0, sigma); 7 thresholds at multiples of 250 like demodulate.v
function [2:0] nz; input b; begin
  raw = (b ? -1000 : 1000) + $dist_normal(seed, 0, noise10 * 100);
  nz = raw < -750 ? 3'd7 : raw < -500 ? 3'd6 : raw < -250 ? 3'd5 : raw < 0 ? 3'd4 :
       raw <  250 ? 3'd3 : raw <  500 ? 3'd2 : raw <  750 ? 3'd1 : 3'd0;
end endfunction
function [2:0] s2; input b; begin s2 = noise10 ? nz(b) : sv(b, soft); end endfunction

// one AXI-stream beat; if hold==0 push one per clock regardless of tready (openwifi behaviour)
task send; input [2:0] a; input [2:0] b; input ea_; input eb_; begin
  tvalid <= 1;
  tdata <= swap ? {5'b0, a, 5'b0, b} : {5'b0, b, 5'b0, a};
  tuser <= swap ? {6'b0, ea_, eb_} : {6'b0, eb_, ea_};
  @(posedge clk);
  if (hold) while (!tready) @(posedge clk);
  else if (!tready) lost = lost + 1;
end endtask

// output checker
always @(posedge clk) if (ovalid && !done) begin
  if (t_first_out < 0) t_first_out = $time;
  if (n_out < nbits) begin
    if (odata[0] !== bits[n_out]) begin n_err = n_err + 1; if (first_err < 0) first_err = n_out; end
  end
  n_out = n_out + 1;
end

initial begin
  // xsim.bat on Windows splits "A=B" args, so flags only: RATE34 RATE56 NOHOLD SWAP SOFT
  rate = $test$plusargs("RATE34") ? 34 : ($test$plusargs("RATE56") ? 56 : 12);
  hold = $test$plusargs("NOHOLD") ? 0 : 1;
  swap = $test$plusargs("SWAP") ? 1 : 0;
  soft = $test$plusargs("SOFT") ? 1 : 0;
  if (!$value$plusargs("NOISE%d", noise10)) noise10 = 0;
  N = noise10 ? 4000 : 600; seed = 1;
  nbits = N + 6;
  // random data + 6 tail zeros, K=7 encoder
  sr = 0;
  for (i = 0; i < nbits; i = i + 1) begin
    bits[i] = (i < N) ? $random(seed) : 1'b0;
    A[i] = bits[i] ^ sr[1] ^ sr[2] ^ sr[4] ^ sr[5]; // 133 octal
    B[i] = bits[i] ^ sr[0] ^ sr[1] ^ sr[2] ^ sr[5]; // 171 octal
    sr = {sr[4:0], bits[i]};
  end
  repeat (5) @(posedge clk);
  aresetn <= 1;
  repeat (5) @(posedge clk);
  t_first_in = $time;
  // feed pairs; punctured positions are erased (tuser bit) per 802.11 patterns
  i = 0;
  while (i < nbits) begin
    if (rate == 12) begin
      send(s2(A[i]), s2(B[i]), 0, 0); i = i + 1;
    end else if (rate == 34) begin // a1 b1 a2 b3 : pairs (a1,b1) (a2,E) (E,b3)
      send(s2(A[i]), s2(B[i]), 0, 0);
      send(s2(A[i+1]), 3'd3, 0, 1);
      send(3'd3, s2(B[i+2]), 1, 0); i = i + 3;
    end else begin // 5/6: a1 b1 a2 b3 a4 b5 : (a1,b1) (a2,E) (E,b3) (a4,E) (E,b5)
      send(s2(A[i]), s2(B[i]), 0, 0);
      send(s2(A[i+1]), 3'd3, 0, 1);
      send(3'd3, s2(B[i+2]), 1, 0);
      send(s2(A[i+3]), 3'd3, 0, 1);
      send(3'd3, s2(B[i+4]), 1, 0); i = i + 5;
    end
  end
  // flush like openwifi: constant (3,3), no erase, every clock
  for (k = 0; k < 600; k = k + 1) send(3'd3, 3'd3, 0, 0);
  tvalid <= 0;
  repeat (300) @(posedge clk);
  done = 1;
  $display("RESULT rate=%0d hold=%0d swap=%0d soft=%0d noise=%0d N=%0d : out=%0d err=%0d first_err=%0d lost_beats=%0d latency_ns=%0d",
           rate, hold, swap, soft, noise10, nbits, n_out, n_err, first_err, lost, t_first_out - t_first_in);
  $finish;
end
endmodule
