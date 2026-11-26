`include "synchronizer.v"
`include "wptr_handler.v"
`include "rptr_handler.v"
`include "fifo_mem.v"
module asynchronous_fifo #(
  parameter DEPTH      = 8,
  parameter DATA_WIDTH = 8
)(
  input                   wclk, wrst_n,
  input                   rclk, rrst_n,
  input                   w_en, r_en,
  input  [DATA_WIDTH-1:0] data_in,
  output [DATA_WIDTH-1:0] data_out,
  output                  full,
  output                  empty
);

  localparam PTR_WIDTH = $clog2(DEPTH);

  wire [PTR_WIDTH:0] g_wptr_sync, g_rptr_sync;
  wire [PTR_WIDTH:0] b_wptr, b_rptr;
  wire [PTR_WIDTH:0] g_wptr, g_rptr;

  // write pointer -> read clock domain
  synchronizer #(PTR_WIDTH) sync_wptr (
    rclk, rrst_n, g_wptr, g_wptr_sync
  );

  // read pointer -> write clock domain
  synchronizer #(PTR_WIDTH) sync_rptr (
    wclk, wrst_n, g_rptr, g_rptr_sync
  );

  wptr_handler #(PTR_WIDTH) wptr_h (
    wclk, wrst_n, w_en, g_rptr_sync, b_wptr, g_wptr, full
  );

  rptr_handler #(PTR_WIDTH) rptr_h (
    rclk, rrst_n, r_en, g_wptr_sync, b_rptr, g_rptr, empty
  );

  fifo_mem #(DEPTH, DATA_WIDTH, PTR_WIDTH) fifom (
    wclk, w_en, rclk, r_en, b_wptr, b_rptr, data_in, full, empty, data_out
  );

endmodule