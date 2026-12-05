# UART Transmitter and Receiver using Verilog HDL

A Verilog implementation of a UART transmitter and receiver with an 8-bit
payload, one start bit, one stop bit, and no parity (8-N-1).

## Features

- FSM-based UART transmitter and receiver
- Configurable clock cycles per bit (`CLKS_PER_BIT`)
- LSB-first data transmission
- Two-flop synchronization of the asynchronous RX input
- Start-bit validation
- Stop-bit / framing-error detection
- TX busy and completion indicators
- RX valid pulse
- Loopback testbench with eight data patterns
- VCD waveform generation for GTKWave

## Project structure

```text
UART_Transmitter_Receiver/
├── src/
│   ├── uart_tx.v
│   ├── uart_rx.v
│   └── uart_top.v
├── testbench/
│   └── uart_tb.v
├── simulation/
└── README.md
```

## Requirements

- Icarus Verilog (`iverilog` and `vvp`)
- GTKWave (optional, for viewing waveforms)

On macOS with Homebrew:

```bash
brew install icarus-verilog
brew install --cask gtkwave
```

## Compile and run

Run these commands from the project root:

```bash
mkdir -p simulation

iverilog -g2012 -o simulation/uart_sim \
  src/uart_tx.v \
  src/uart_rx.v \
  src/uart_top.v \
  testbench/uart_tb.v

vvp simulation/uart_sim
```

The testbench uses `CLKS_PER_BIT=16` to keep simulation quick. This is a
simulation setting, not the default 9600-baud hardware configuration.

## View waveform

```bash
gtkwave simulation/uart_waveform.vcd
```

Useful signals include `tx_start`, `tx_data`, `tx_serial`, `tx_busy`,
`tx_done`, `rx_data`, `rx_valid`, and `rx_framing_error`.

## Default timing parameter

The RTL modules default to `CLKS_PER_BIT=10417`, which is approximately
9600 baud with a 100 MHz input clock:

`CLKS_PER_BIT = clock_frequency / baud_rate`

For a different clock frequency or baud rate, calculate and set this
parameter accordingly. The transmitter and receiver must use matching
timing parameters.

## Scope and limitations

This is a learning / demonstration RTL design. The receiver uses a
two-flop synchronizer and midpoint start-bit validation. It is not a
complete industrial UART IP core. The current testbench demonstrates
loopback functionality and selected data patterns; further verification
should cover framing errors, false starts, reset during activity, and
baud-rate tolerance before hardware deployment.
