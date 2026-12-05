#!/bin/bash
set -e
mkdir -p simulation
iverilog -g2012 -o simulation/uart_sim \
  src/uart_tx.v \
  src/uart_rx.v \
  src/uart_top.v \
  testbench/uart_tb.v
vvp simulation/uart_sim
