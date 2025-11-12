`timescale 1ns / 1ps
module sudoku_solver_tb;

    // Inputs
    reg clk;
    reg reset;
    reg [323:0] puzzle;

    // Outputs
    wire [323:0] solution;
    wire solved;

    // Loop variables
    integer i;

    // Instantiate the UUT
    sudoku_solver uut (
        .clk(clk),
        .reset(reset),
        .puzzle(puzzle),
        .solution(solution),
        .solved(solved)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // Clock period = 10ns
    end

    // Test sequence
    initial begin
        reset = 1;
        puzzle = 324'b0;
        i = 0;
        $display("Simulation started. Reset asserted.");
        #10;
        reset = 0;
        $display("Reset deasserted. Puzzle loading...");

       puzzle = {4'd5, 4'd3, 4'd4, 4'd6, 4'd7, 4'd8, 4'd9, 4'd0, 4'd0,  // Row 0
          4'd6, 4'd7, 4'd2, 4'd1, 4'd9, 4'd5, 4'd3, 4'd0, 4'd0,  // Row 1
          4'd1, 4'd9, 4'd8, 4'd3, 4'd4, 4'd0, 4'd0, 4'd6, 4'd0,  // Row 2
          4'd8, 4'd5, 4'd9, 4'd7, 4'd6, 4'd0, 4'd0, 4'd0, 4'd3,  // Row 3
          4'd4, 4'd2, 4'd6, 4'd8, 4'd5, 4'd3, 4'd0, 4'd0, 4'd1,  // Row 4
          4'd7, 4'd1, 4'd3, 4'd0, 4'd2, 4'd0, 4'd0, 4'd0, 4'd6,  // Row 5
          4'd9, 4'd6, 4'd0, 4'd0, 4'd0, 4'd0, 4'd2, 4'd8, 4'd4,  // Row 6
          4'd2, 4'd0, 4'd0, 4'd4, 4'd1, 4'd9, 4'd0, 4'd0, 4'd5,  // Row 7
          4'd0, 4'd0, 4'd0, 4'd0, 4'd8, 4'd0, 4'd0, 4'd7, 4'd9}; // Row 8
// Time: #20000 (20,000ns)
        $display("Puzzle loaded. Waiting for solver...");

        #20000   // 100,000ns for 20 empty cells

        $display("Simulation time: 20000ns reached. Solved = %b", solved);
        
        // Display input puzzle
        $display("Input Sudoku Puzzle:");
        $display("+-------+-------+-------+");
        for (i = 0; i < 81; i = i + 1) begin
            if (i % 9 == 0) $write("| ");
            $write("%1d ", puzzle[323 - i * 4 -: 4]);
            if (i % 3 == 2 && i % 9 != 8) $write("| ");
            if (i % 9 == 8) begin
                $write("|\n");
                if (i / 9 == 2 || i / 9 == 5) $display("+-------+-------+-------+");
            end
        end
        $display("+-------+-------+-------+");

        // Display solved puzzle (or attempted solution)
        $display("Solved Sudoku Grid (Solved = %b):", solved);
        $display("+-------+-------+-------+");
        for (i = 0; i < 81; i = i + 1) begin
            if (i % 9 == 0) $write("| ");
            $write("%1d ", solution[323 - i * 4 -: 4]);
            if (i % 3 == 2 && i % 9 != 8) $write("| ");
            if (i % 9 == 8) begin
                $write("|\n");
                if (i / 9 == 2 || i / 9 == 5) $display("+-------+-------+-------+");
            end
        end
        $display("+-------+-------+-------+");

        if (!solved) $display("The Sudoku puzzle could not be solved.");
        
        $stop;
    end

    // Monitor solved signal
    always @(solved) begin
        $display("Time: %0t ns | Solved signal changed to %b", $time, solved);
    end

    // Dump waveforms
    initial begin
        $dumpfile("sudoku_solver_tb.vcd");
        $dumpvars(0, sudoku_solver_tb);
    end

endmodule
