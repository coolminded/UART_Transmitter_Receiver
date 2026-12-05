`timescale 1ns/1ps

module uart_tb;

    localparam integer CLKS_PER_BIT = 16;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg tx_start = 1'b0;
    reg [7:0] tx_data = 8'h00;

    wire tx_serial;
    wire tx_busy;
    wire tx_done;
    wire [7:0] rx_data;
    wire rx_valid;
    wire rx_framing_error;

    // Separate receiver input used to deliberately inject a bad stop bit.
    reg error_rx_serial = 1'b1;
    wire [7:0] error_rx_data;
    wire error_rx_valid;
    wire error_rx_framing_error;

    integer passed = 0;
    integer failed = 0;
    integer i;

    uart_top #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .rx_serial(tx_serial),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .rx_framing_error(rx_framing_error)
    );

    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) error_receiver (
        .clk(clk),
        .rst_n(rst_n),
        .rx_serial(error_rx_serial),
        .rx_data(error_rx_data),
        .rx_valid(error_rx_valid),
        .rx_framing_error(error_rx_framing_error)
    );

    always #5 clk = ~clk;

    task send_byte;
        input [7:0] value;
        begin
            wait (tx_busy == 1'b0);
            @(negedge clk);
            tx_data = value;
            tx_start = 1'b1;
            @(negedge clk);
            tx_start = 1'b0;

            wait (rx_valid || rx_framing_error);

            if (rx_valid && (rx_data === value)) begin
                $display("PASS: Loopback Sent=%02h Received=%02h", value, rx_data);
                passed = passed + 1;
            end else begin
                $display("FAIL: Loopback Sent=%02h Received=%02h FramingError=%b",
                         value, rx_data, rx_framing_error);
                failed = failed + 1;
            end
            @(negedge clk);
        end
    endtask

    // Sends a deliberately malformed UART frame: valid start and data,
    // but the stop bit is held LOW instead of HIGH.
    task send_bad_stop_frame;
        input [7:0] value;
        begin
            @(negedge clk);
            error_rx_serial = 1'b0; // Start bit
            repeat (CLKS_PER_BIT) @(negedge clk);

            for (i = 0; i < 8; i = i + 1) begin
                error_rx_serial = value[i]; // LSB first
                repeat (CLKS_PER_BIT) @(negedge clk);
            end

            error_rx_serial = 1'b0; // Invalid stop bit

            // Catch the one-cycle status pulse while the stop bit is active.
            wait (error_rx_valid || error_rx_framing_error);

            if (error_rx_framing_error && !error_rx_valid) begin
                $display("PASS: Framing error detected for invalid stop bit");
                passed = passed + 1;
            end else begin
                $display("FAIL: Invalid stop bit was not reported correctly");
                failed = failed + 1;
            end

            repeat (2) @(negedge clk);
            error_rx_serial = 1'b1; // Return line to UART idle state
            repeat (CLKS_PER_BIT) @(negedge clk);
        end
    endtask

    initial begin
        $dumpfile("simulation/uart_waveform.vcd");
        $dumpvars(0, uart_tb);

        repeat (5) @(negedge clk);
        rst_n = 1'b1;
        repeat (5) @(negedge clk);

        $display("---------------------------------------");
        $display(" UART TRANSMITTER / RECEIVER VERIFICATION ");
        $display("---------------------------------------");

        // Eight valid loopback patterns.
        send_byte(8'h41);
        send_byte(8'h42);
        send_byte(8'h55);
        send_byte(8'hAA);
        send_byte(8'hFF);
        send_byte(8'h00);
        send_byte(8'hF0);
        send_byte(8'h0F);

        // One intentionally corrupted frame to test receiver error detection.
        send_bad_stop_frame(8'hA5);

        $display("---------------------------------------");
        $display("FINAL SUMMARY: Passed=%0d Failed=%0d", passed, failed);
        $display("---------------------------------------");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED");

        #50;
        $finish;
    end

    initial begin
        #200000;
        $display("ERROR: Simulation timeout.");
        $finish;
    end

endmodule
