# UART Transmitter and Receiver using Verilog HDL

A Verilog implementation of a Universal Asynchronous Receiver/Transmitter (UART) using the **8-N-1** frame format: one start bit, eight data bits, no parity bit, and one stop bit.

The design contains separate transmitter and receiver finite-state machines (FSMs), a top-level wrapper, and a self-checking loopback testbench.

## Features

- FSM-based UART transmitter and receiver
- 8-bit data payload, transmitted least-significant bit (LSB) first
- One start bit, one stop bit, and no parity (8-N-1)
- Configurable bit timing through `CLKS_PER_BIT`
- Two-flop synchronizer on the asynchronous receiver input
- Midpoint start-bit validation to reject false starts
- Stop-bit validation with `rx_framing_error` indication
- `tx_busy`, one-cycle `tx_done`, and one-cycle `rx_valid` status signals
- Self-checking loopback testbench with eight data patterns and an invalid-stop-bit test
- VCD waveform output for GTKWave

## Architecture

![UART architecture](docs/images/uart-architecture.svg)

`uart_top` instantiates `uart_tx` and `uart_rx`. In the testbench, the transmitter's serial output is looped back to the receiver's serial input. A second receiver instance is driven separately to test framing-error detection with an intentionally LOW stop bit.

## Project structure

```text
UART_Transmitter_Receiver/
├── src/
│   ├── uart_tx.v          # UART transmitter FSM
│   ├── uart_rx.v          # UART receiver FSM and synchronizer
│   └── uart_top.v         # Top-level TX/RX wrapper
├── testbench/
│   └── uart_tb.v          # Self-checking loopback and error testbench
├── simulation/            # Simulation output and generated VCD
├── docs/
│   └── images/
│       ├── uart-architecture.svg
│       ├── uart-waveform-overview.png
│       └── simulation-results.webp
├── run_simulation.sh
└── README.md
```

## Requirements

- Icarus Verilog (`iverilog` and `vvp`)
- GTKWave (optional, to inspect the VCD waveform)

On macOS with Homebrew:

```bash
brew install icarus-verilog
brew install --cask gtkwave
```

## Run the simulation

From the project root:

```bash
bash run_simulation.sh
```

The script compiles the transmitter, receiver, top-level module, and testbench, then runs the simulation. The testbench writes its waveform to `simulation/uart_waveform.vcd`.

To inspect the waveform:

```bash
gtkwave simulation/uart_waveform.vcd
```

Useful signals include `clk`, `rst_n`, `tx_start`, `tx_data`, `tx_serial`, `tx_busy`, `tx_done`, `rx_data`, `rx_valid`, and `rx_framing_error`.

## Simulation configuration and results

The RTL modules default to `CLKS_PER_BIT = 10417`, approximately 9600 baud with a 100 MHz clock. The testbench overrides this with `CLKS_PER_BIT = 16` to keep simulation short; this is a test setting, not the default hardware timing configuration.

The testbench exercises the following cases:

| Test | Transmitted data / condition | Expected result |
|---|---|---|
| 1 | `8'h41` | Received byte matches |
| 2 | `8'h42` | Received byte matches |
| 3 | `8'h55` | Received byte matches |
| 4 | `8'hAA` | Received byte matches |
| 5 | `8'hFF` | Received byte matches |
| 6 | `8'h00` | Received byte matches |
| 7 | `8'hF0` | Received byte matches |
| 8 | `8'h0F` | Received byte matches |
| 9 | `8'hA5` with an intentionally LOW stop bit | Framing error asserted; valid pulse not asserted |

The captured simulation output reports **9 tests passed and 0 failed**. The screenshots below are from the recorded simulation session.

### Simulation output

![Simulation test results](docs/images/simulation-results.webp)

### UART waveform

![UART waveform overview](docs/images/uart-waveform-overview.png)

## Timing parameter

The bit period is controlled by:

```text
CLKS_PER_BIT = clock_frequency / baud_rate
```

Choose the parameter for the target clock and baud rate, and use matching timing parameters in the transmitter and receiver.

## Scope and limitations

This is an educational RTL implementation, not a complete production UART IP core. The testbench covers eight loopback data patterns and one invalid-stop-bit framing-error case. Further verification should include false-start behavior, reset during active transmission/reception, baud-rate mismatch tolerance, and additional boundary conditions before hardware deployment.
