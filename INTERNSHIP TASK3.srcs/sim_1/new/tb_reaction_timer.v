`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 14.12.2026 15:31:26
// Design Name: 
// Module Name: tb_reaction_timer
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

`timescale 1ns / 1ps

module tb_reaction_timer;

    // Use a 10 kHz clock in simulation so 1 ms = 10 clock cycles (fast simulation)
    localparam SIM_CLK_FREQ = 10_000;
    localparam CLK_PERIOD   = 100_000; // 100 us = 10 kHz

    reg         clk;
    reg         rst;
    reg         btn_start;
    reg         btn_react;
    wire        led_stimulus;
    wire        led_false_start;
    wire [15:0] reaction_time_ms;

    // Instantiate the Unit Under Test (UUT)
    reaction_timer #(
        .CLK_FREQ_HZ(SIM_CLK_FREQ)
    ) uut (
        .clk(clk),
        .rst(rst),
        .btn_start(btn_start),
        .btn_react(btn_react),
        .led_stimulus(led_stimulus),
        .led_false_start(led_false_start),
        .reaction_time_ms(reaction_time_ms)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Helper task to simulate a button press
    task press_button(input integer button_id);
        begin
            if (button_id == 0) btn_start = 1;
            else                btn_react = 1;
            #(CLK_PERIOD * 4);
            if (button_id == 0) btn_start = 0;
            else                btn_react = 0;
            #(CLK_PERIOD * 4);
        end
    endtask

    // Stimulus sequence
    initial begin
        // Initialize waveforms for GTKWave / Vivado
        $dumpfile("reaction_timer.vcd");
        $dumpvars(0, tb_reaction_timer);

        // 1. Reset System
        rst       = 1;
        btn_start = 0;
        btn_react = 0;
        #(CLK_PERIOD * 5);
        rst = 0;
        #(CLK_PERIOD * 5);

        // ---------------------------------------------------------------------
        // Test Case 1: Normal Valid Reaction
        // ---------------------------------------------------------------------
        $display("--- Starting Test Case 1: Valid Reaction ---");
        press_button(0); // Press Start

        // Wait until the random timer finishes and led_stimulus turns ON
        wait (led_stimulus == 1'b1);
        $display("[%0t] Stimulus LED turned ON!", $time);

        // Simulate a 250 ms human reaction delay (250 ms * 10 cycles/ms = 2500 cycles)
        #(CLK_PERIOD * 2500);
        press_button(1); // Press React

        #(CLK_PERIOD * 5);
        $display("[%0t] Reaction Time Recorded: %0d ms (False Start: %b)", 
                 $time, reaction_time_ms, led_false_start);

        // ---------------------------------------------------------------------
        // Test Case 2: False Start (Pressing too early)
        // ---------------------------------------------------------------------
        #(CLK_PERIOD * 20);
        $display("--- Starting Test Case 2: False Start ---");
        press_button(0); // Press Start

        // Wait only 200 ms (minimum wait is 1000 ms, so this is guaranteed early)
        #(CLK_PERIOD * 2000);
        press_button(1); // Press React early

        #(CLK_PERIOD * 5);
        $display("[%0t] False Start Flag: %b | LED Output: 0x%h", 
                 $time, led_false_start, reaction_time_ms);

        // End simulation
        #(CLK_PERIOD * 20);
        $display("Simulation Completed.");
        $finish;
    end

endmodule
