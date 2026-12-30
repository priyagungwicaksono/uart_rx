// UART Receiver (8N1) - subsistem UART Command Interface
// Nama : Priyagung Wicaksono | NIM : 101032400059 | Kelas : TK4805
//
// CLKS_PER_BIT = f_clk / baud  (50 MHz / 115200 = 434)
`timescale 1ns/1ps
`default_nettype none

module uart_rx #(
    parameter CLKS_PER_BIT = 434
) (
    input  wire       clk,
    input  wire       rst_n,      // reset asinkron, aktif LOW
    input  wire       rx,         // jalur serial, idle HIGH
    output reg  [7:0] rx_data,
    output reg        rx_valid,   // pulsa 1 siklus: rx_data baru
    output reg        frame_err   // pulsa 1 siklus: stop bit salah
);
    localparam [2:0] IDLE  = 3'd0,
                     START = 3'd1,
                     DATA  = 3'd2,
                     STOP  = 3'd3,
                     WAIT  = 3'd4;

    localparam [15:0] FULL = CLKS_PER_BIT - 1;
    localparam [15:0] HALF = (CLKS_PER_BIT - 1) / 2;

    reg        rx_meta, rx_sync;   // sinkronisasi 2 flip-flop
    reg [2:0]  state;
    reg [15:0] cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  shift;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= IDLE;
            cnt       <= 16'd0;
            bit_idx   <= 3'd0;
            shift     <= 8'd0;
            rx_data   <= 8'd0;
            rx_valid  <= 1'b0;
            frame_err <= 1'b0;
        end else begin
            rx_valid  <= 1'b0;
            frame_err <= 1'b0;
            case (state)
                IDLE: begin
                    cnt     <= 16'd0;
                    bit_idx <= 3'd0;
                    if (!rx_sync) state <= START;
                end
                START: begin   // cek ulang di tengah start bit (tolak glitch)
                    if (cnt == HALF) begin
                        cnt   <= 16'd0;
                        state <= rx_sync ? IDLE : DATA;
                    end else cnt <= cnt + 16'd1;
                end
                DATA: begin    // sampling di tengah bit, LSB lebih dulu
                    if (cnt == FULL) begin
                        cnt     <= 16'd0;
                        shift   <= {rx_sync, shift[7:1]};
                        bit_idx <= bit_idx + 3'd1;
                        if (bit_idx == 3'd7) state <= STOP;
                    end else cnt <= cnt + 16'd1;
                end
                STOP: begin
                    if (cnt == FULL) begin
                        cnt <= 16'd0;
                        if (rx_sync) begin
                            rx_data  <= shift;
                            rx_valid <= 1'b1;
                            state    <= IDLE;
                        end else begin
                            frame_err <= 1'b1;
                            state     <= WAIT;
                        end
                    end else cnt <= cnt + 16'd1;
                end
                WAIT: if (rx_sync) state <= IDLE;   // tunggu jalur idle lagi
                default: state <= IDLE;
            endcase
        end
    end
endmodule

`default_nettype wire
