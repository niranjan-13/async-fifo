module wptr_handler #(
  parameter PTR_WIDTH = 3
)(
  input                    wclk, wrst_n, w_en,
  input  [PTR_WIDTH:0]     g_rptr_sync,
  output reg [PTR_WIDTH:0] b_wptr, g_wptr,
  output reg               full
);

  // Full detection needs the top two Gray bits to be inverted: DEPTH >= 4
  initial if (PTR_WIDTH < 2)
    $error("wptr_handler: DEPTH must be >= 4 (PTR_WIDTH >= 2)");

  wire [PTR_WIDTH:0] b_wptr_next;
  wire [PTR_WIDTH:0] g_wptr_next;
  wire               wfull;

  assign b_wptr_next = b_wptr + (w_en & ~full);
  assign g_wptr_next = (b_wptr_next >> 1) ^ b_wptr_next;

  // Full when next write Gray pointer equals the synchronized read Gray
  // pointer with its two MSBs inverted
  assign wfull = (g_wptr_next ==
                 {~g_rptr_sync[PTR_WIDTH:PTR_WIDTH-1],
                   g_rptr_sync[PTR_WIDTH-2:0]});

  always @(posedge wclk or negedge wrst_n) begin
    if (!wrst_n) begin
      b_wptr <= 0;
      g_wptr <= 0;
      full   <= 1'b0;
    end else begin
      b_wptr <= b_wptr_next;
      g_wptr <= g_wptr_next;
      full   <= wfull;
    end
  end

endmodule