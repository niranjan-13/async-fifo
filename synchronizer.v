module synchronizer #(
  parameter WIDTH = 3          // vector is [WIDTH:0], i.e. PTR_WIDTH+1 bits
)(
  input              clk,
  input              rst_n,
  input  [WIDTH:0]   d_in,
  output [WIDTH:0]   d_out
);

  (* ASYNC_REG = "TRUE" *) reg [WIDTH:0] q1;
  (* ASYNC_REG = "TRUE" *) reg [WIDTH:0] q2;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      q1 <= {(WIDTH+1){1'b0}};
      q2 <= {(WIDTH+1){1'b0}};
    end else begin
      q1 <= d_in;   // may go metastable
      q2 <= q1;     // resolved value
    end
  end

  assign d_out = q2;

endmodule