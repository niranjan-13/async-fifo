module fifo_mem #(
  parameter DEPTH      = 8,
  parameter DATA_WIDTH = 8,
  parameter PTR_WIDTH  = 3
)(
  input                   wclk, w_en, rclk, r_en,
  input  [PTR_WIDTH:0]    b_wptr, b_rptr,
  input  [DATA_WIDTH-1:0] data_in,
  input                   full, empty,
  output [DATA_WIDTH-1:0] data_out
);

  (* ram_style = "distributed" *)
  reg [DATA_WIDTH-1:0] fifo [0:DEPTH-1];

  // Write port (write clock domain)
  always @(posedge wclk) begin
    if (w_en & ~full)
      fifo[b_wptr[PTR_WIDTH-1:0]] <= data_in;
  end

  // Asynchronous (first-word-fall-through) read: valid whenever !empty
  assign data_out = fifo[b_rptr[PTR_WIDTH-1:0]];

endmodule