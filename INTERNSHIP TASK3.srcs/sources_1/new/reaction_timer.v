`timescale 1ns / 1ps

module reaction_timer #(
    parameter CLK_FREQ_HZ = 50_000_000 // EDGE Artix 7 onboard clock is 50 MHz
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        btn_start,
    input  wire        btn_react,
    output reg         led_stimulus,
    output reg         led_false_start,
    output reg  [13:0] reaction_time_ms // CHANGED: [15:0] -> [13:0] to match 14 LEDs
);

    // -------------------------------------------------------------------------
    // 1. Button Synchronization & Rising-Edge Detection
    // -------------------------------------------------------------------------
    reg [2:0] start_sync;
    reg [2:0] react_sync;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            start_sync <= 3'b000;
            react_sync <= 3'b000;
        end else begin
            start_sync <= {start_sync[1:0], btn_start};
            react_sync <= {react_sync[1:0], btn_react};
        end
    end

    wire start_pulse = start_sync[1] & ~start_sync[2];
    wire react_pulse = react_sync[1] & ~react_sync[2];

    // -------------------------------------------------------------------------
    // 2. 1 Millisecond Tick Generator
    // -------------------------------------------------------------------------
    localparam MS_TICKS = CLK_FREQ_HZ / 1000;
    reg [31:0] ms_counter;
    wire       ms_tick = (ms_counter == MS_TICKS - 1);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ms_counter <= 32'd0;
        end else if (ms_tick) begin
            ms_counter <= 32'd0;
        end else begin
            ms_counter <= ms_counter + 32'd1;
        end
    end

    // -------------------------------------------------------------------------
    // 3. 16-bit LFSR for Pseudo-Random Delay (1000 ms to 5095 ms)
    // -------------------------------------------------------------------------
    reg [15:0] lfsr;
    wire feedback = lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            lfsr <= 16'hACE1; // Non-zero seed
        end else begin
            lfsr <= {lfsr[14:0], feedback};
        end
    end

    // -------------------------------------------------------------------------
    // 4. Finite State Machine (FSM)
    // -------------------------------------------------------------------------
    localparam [1:0] S_IDLE   = 2'b00,
                     S_WAIT   = 2'b01,
                     S_COUNT  = 2'b10,
                     S_RESULT = 2'b11;

    reg [1:0]  state;
    reg [15:0] wait_timer_ms;
    reg [15:0] target_wait_ms;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state            <= S_IDLE;
            led_stimulus     <= 1'b0;
            led_false_start  <= 1'b0;
            reaction_time_ms <= 14'd0; // CHANGED: 16'd0 -> 14'd0
            wait_timer_ms    <= 16'd0;
            target_wait_ms   <= 16'd2000;
        end else begin
            case (state)
                S_IDLE: begin
                    led_stimulus     <= 1'b0;
                    led_false_start  <= 1'b0;
                    reaction_time_ms <= 14'd0; // CHANGED: 16'd0 -> 14'd0
                    if (start_pulse) begin
                        // Latch random wait between 1000 ms and 5095 ms
                        target_wait_ms <= 16'd1000 + {4'd0, lfsr[11:0]};
                        wait_timer_ms  <= 16'd0;
                        state          <= S_WAIT;
                    end
                end

                S_WAIT: begin
                    if (react_pulse) begin
                        // Player pressed too early!
                        led_false_start  <= 1'b1;
                        reaction_time_ms <= 14'h3FFF; // CHANGED: 16'hFFFF -> 14'h3FFF
                        state            <= S_RESULT;
                    end else if (ms_tick) begin
                        if (wait_timer_ms >= target_wait_ms) begin
                            led_stimulus     <= 1'b1;
                            reaction_time_ms <= 14'd0; // CHANGED: 16'd0 -> 14'd0
                            state            <= S_COUNT;
                        end else begin
                            wait_timer_ms <= wait_timer_ms + 16'd1;
                        end
                    end
                end

                S_COUNT: begin
                    if (react_pulse) begin
                        // Player reacted; freeze counter and turn off stimulus LED
                        led_stimulus <= 1'b0;
                        state        <= S_RESULT;
                    end else if (ms_tick) begin
                        // Increment reaction time up to max 16383 ms
                        if (reaction_time_ms < 14'h3FFF) begin // CHANGED: 16'hFFFF -> 14'h3FFF
                            reaction_time_ms <= reaction_time_ms + 14'd1; // CHANGED: 16'd1 -> 14'd1
                        end
                    end
                end

                S_RESULT: begin
                    // Hold score/false-start LEDs until player starts a new round
                    if (start_pulse) begin
                        led_stimulus     <= 1'b0;
                        led_false_start  <= 1'b0;
                        reaction_time_ms <= 14'd0; // CHANGED: 16'd0 -> 14'd0
                        target_wait_ms   <= 16'd1000 + {4'd0, lfsr[11:0]};
                        wait_timer_ms    <= 16'd0;
                        state            <= S_WAIT;
                    end
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule