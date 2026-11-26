# Asynchronous FIFO in Verilog

Dual-clock FIFO that safely passes data between two clock domains, using Gray-code pointers and 2-flop synchronizers.

## Features
- Parameterized: `DEPTH = 8`, `DATA_WIDTH = 8`
- Gray-code read/write pointers to avoid multi-bit CDC errors
- Two-flip-flop synchronizers for pointer crossing
- Full and empty detection logic

## Modules
| File | Purpose |
|---|---|
| asynchronous_fifo.v | Top module |
| wptr_handler.v | Write pointer, Gray conversion, full flag |
| rptr_handler.v | Read pointer, Gray conversion, empty flag |
| synchronizer.v | 2-FF CDC synchronizer |
| fifo_mem.v | Dual-port memory |

## Simulation
Run `tb/tb_async_fifo.v` in Vivado (Behavioral Simulation) with different write/read clock frequencies.
Verified: data order preserved, no overflow when full, no underflow when empty.


## Tools
Verilog, Xilinx Vivado [version]