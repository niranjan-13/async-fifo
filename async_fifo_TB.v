`timescale 1ns/1ps

module async_fifo_TB;

  parameter DATA_WIDTH = 8;
  parameter DEPTH      = 8;
  parameter WCLK_HALF  = 10;   // 50 MHz write clock
  parameter RCLK_HALF  = 35;   // ~14.3 MHz read clock (swap to test the other ratio)

  reg  [DATA_WIDTH-1:0] data_in;
  reg                   w_en, r_en;
  reg                   wclk, rclk, wrst_n, rrst_n;
  wire [DATA_WIDTH-1:0] data_out;
  wire                  full, empty;

  asynchronous_fifo #(.DEPTH(DEPTH), .DATA_WIDTH(DATA_WIDTH)) dut (
    .wclk(wclk),     .wrst_n(wrst_n),
    .rclk(rclk),     .rrst_n(rrst_n),
    .w_en(w_en),     .r_en(r_en),
    .data_in(data_in),
    .data_out(data_out),
    .full(full),     .empty(empty)
  );

  // ---------------- clocks and resets ----------------
  initial begin wclk = 0; rclk = 0; end
  always #(WCLK_HALF) wclk = ~wclk;
  always #(RCLK_HALF) rclk = ~rclk;

  initial begin
    wrst_n = 0; rrst_n = 0;
    #200;
    @(posedge wclk) wrst_n <= 1;
    @(posedge rclk) rrst_n <= 1;
  end

  // ---------------- stimulus (percent probability per cycle) ----------------
  integer wr_prob = 0, rd_prob = 0;

  always @(posedge wclk) begin
    if (!wrst_n) begin
      w_en    <= 0;
      data_in <= 0;
    end else begin
      w_en    <= ($urandom_range(99) < wr_prob);   // asserted even when full: tests overflow protection
      data_in <= $urandom;
    end
  end

  always @(posedge rclk) begin
    if (!rrst_n) r_en <= 0;
    else         r_en <= ($urandom_range(99) < rd_prob);  // asserted even when empty: tests underflow protection
  end

  // ---------------- scoreboard ----------------
  reg [DATA_WIDTH-1:0] wdata_q[$];
  reg [DATA_WIDTH-1:0] expected;
  int  errors = 0, wr_count = 0, rd_count = 0;
  bit  saw_full = 0, saw_empty = 0;

  // Record only writes the FIFO actually accepts
  always @(posedge wclk) begin
    if (wrst_n && w_en && !full) begin
      wdata_q.push_back(data_in);
      wr_count++;
    end
  end

  // Check only reads the FIFO actually performs (data_out is first-word-fall-through)
  always @(posedge rclk) begin
    if (rrst_n && r_en && !empty) begin
      if (wdata_q.size() == 0) begin
        $error("%0t: read accepted but scoreboard is empty", $time);
        errors++;
      end else begin
        expected = wdata_q.pop_front();
        if (data_out !== expected) begin
          $error("%0t: MISMATCH expected=%h got=%h", $time, expected, data_out);
          errors++;
        end
        rd_count++;
      end
    end
  end

  // Flags must never lie in the unsafe direction
  always @(negedge wclk) if (wrst_n && rrst_n) begin
    if (wdata_q.size() == DEPTH && !full) begin
      $error("%0t: FIFO holds %0d entries but full=0", $time, DEPTH);
      errors++;
    end
    if (full) saw_full = 1;
  end

  always @(negedge rclk) if (wrst_n && rrst_n) begin
    if (wdata_q.size() == 0 && !empty) begin
      $error("%0t: FIFO is empty but empty=0", $time);
      errors++;
    end
    if (empty && rd_count > 0) saw_empty = 1;
  end

  // ---------------- test sequence ----------------
  task phase(input integer wp, input integer rp, input integer ncycles);
    begin
      wr_prob = wp; rd_prob = rp;
      repeat (ncycles) @(posedge wclk);
    end
  endtask

  initial begin
    wait (wrst_n && rrst_n);
    repeat (5) @(posedge wclk);

    phase(100,   0,  100);   // writes only: hit full, keep pushing against it
    phase(  0, 100,  600);   // reads only: drain, hit empty, keep reading
    phase( 70,  30,  600);   // write-heavy
    phase( 30,  70,  600);   // read-heavy
    phase( 50,  50, 2000);   // balanced random
    phase(  0, 100,    0);   // stop writes, keep reading
    repeat (100) @(posedge rclk);

    if (wdata_q.size() != 0) begin
      $error("scoreboard still holds %0d words", wdata_q.size());
      errors++;
    end
    if (!saw_full)  begin $error("full was never asserted");              errors++; end
    if (!saw_empty) begin $error("empty was never re-asserted after use"); errors++; end

    if (errors == 0) $display("TEST PASSED: %0d words written, %0d read", wr_count, rd_count);
    else             $display("TEST FAILED: %0d errors", errors);
    $finish;
  end

  // Watchdog: a stuck FIFO ends the simulation instead of hanging it
  initial begin
    #500_000;
    $error("TIMEOUT");
    $finish;
  end

endmodule