module uart_rx #(
    parameter integer CLKS_PER_BIT = 10417
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx_serial,
    output reg  [7:0] rx_data,
    output reg        rx_valid,
    output reg        rx_framing_error
);

    localparam [1:0] IDLE  = 2'b00;
    localparam [1:0] START = 2'b01;
    localparam [1:0] DATA  = 2'b10;
    localparam [1:0] STOP  = 2'b11;

    reg [1:0]  state;
    reg [31:0] clk_count;
    reg [2:0]  bit_index;
    reg [7:0]  data_reg;

    // Two-flop synchronizer for the asynchronous RX input.
    reg rx_sync1;
    reg rx_sync2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;
        end else begin
            rx_sync1 <= rx_serial;
            rx_sync2 <= rx_sync1;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state            <= IDLE;
            clk_count        <= 0;
            bit_index        <= 0;
            data_reg         <= 0;
            rx_data          <= 0;
            rx_valid         <= 1'b0;
            rx_framing_error <= 1'b0;
        end else begin
            rx_valid         <= 1'b0;
            rx_framing_error <= 1'b0;

            case (state)
                IDLE: begin
                    clk_count <= 0;
                    bit_index <= 0;
                    if (rx_sync2 == 1'b0) begin
                        state <= START;
                    end
                end

                // Confirm the start bit at approximately its midpoint.
                START: begin
                    if (clk_count == (CLKS_PER_BIT / 2) - 1) begin
                        clk_count <= 0;
                        if (rx_sync2 == 1'b0) begin
                            state <= DATA;
                        end else begin
                            state <= IDLE; // False start.
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                // Sample each data bit once per bit period.
                DATA: begin
                    if (clk_count == CLKS_PER_BIT - 1) begin
                        clk_count <= 0;
                        data_reg[bit_index] <= rx_sync2;

                        if (bit_index == 3'd7) begin
                            bit_index <= 0;
                            state <= STOP;
                        end else begin
                            bit_index <= bit_index + 1'b1;
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                STOP: begin
                    if (clk_count == CLKS_PER_BIT - 1) begin
                        clk_count <= 0;
                        rx_data <= data_reg;

                        if (rx_sync2 == 1'b1) begin
                            rx_valid <= 1'b1;
                        end else begin
                            rx_framing_error <= 1'b1;
                        end

                        state <= IDLE;
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                default: begin
                    state <= IDLE;
                    clk_count <= 0;
                end
            endcase
        end
    end

    initial begin
        if (CLKS_PER_BIT < 4) begin
            $error("CLKS_PER_BIT must be at least 4.");
        end
    end

endmodule
