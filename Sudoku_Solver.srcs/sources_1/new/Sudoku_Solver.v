`timescale 1ns / 1ps
module sudoku_solver (
    input clk,
    input reset,
    input [323:0] puzzle,          // 324-bit flattened puzzle (4 bits per cell, 81 cells)
    output reg [323:0] solution,   // 324-bit flattened solution
    output reg solved
);

    reg [3:0] grid[0:80];          // Flattened 81-cell grid, 4 bits each
    reg [7:0] stack_row[0:80];     // Stack for backtracking
    reg [7:0] stack_col[0:80];
    reg [7:0] stack_num[0:80];     // Store tried numbers
    reg [6:0] pos;                 // Position counter (0-80)
    reg [6:0] stack_ptr;           // Stack pointer (0-80)
    reg [3:0] num;                 // Number to try (1-9)
    reg found_valid;

    // Convert pos to row/col
    wire [3:0] row = pos / 9;
    wire [3:0] col = pos % 9;

    // Combinational validation signals (no loops)
    reg valid_row, valid_col, valid_box;
    wire [3:0] box_row_start = (row / 3) * 3;
    wire [3:0] box_col_start = (col / 3) * 3;

    always @(*) begin
        // Check row (explicitly list all 9 positions)
        valid_row = (grid[row * 9 + 0] != num || col == 0) &&
                    (grid[row * 9 + 1] != num || col == 1) &&
                    (grid[row * 9 + 2] != num || col == 2) &&
                    (grid[row * 9 + 3] != num || col == 3) &&
                    (grid[row * 9 + 4] != num || col == 4) &&
                    (grid[row * 9 + 5] != num || col == 5) &&
                    (grid[row * 9 + 6] != num || col == 6) &&
                    (grid[row * 9 + 7] != num || col == 7) &&
                    (grid[row * 9 + 8] != num || col == 8);

        // Check column (explicitly list all 9 positions)
        valid_col = (grid[0 * 9 + col] != num || row == 0) &&
                    (grid[1 * 9 + col] != num || row == 1) &&
                    (grid[2 * 9 + col] != num || row == 2) &&
                    (grid[3 * 9 + col] != num || row == 3) &&
                    (grid[4 * 9 + col] != num || row == 4) &&
                    (grid[5 * 9 + col] != num || row == 5) &&
                    (grid[6 * 9 + col] != num || row == 6) &&
                    (grid[7 * 9 + col] != num || row == 7) &&
                    (grid[8 * 9 + col] != num || row == 8);

        // Check 3x3 subgrid (explicitly list all 9 positions)
        valid_box = (grid[(box_row_start + 0) * 9 + (box_col_start + 0)] != num || (row == box_row_start + 0 && col == box_col_start + 0)) &&
                    (grid[(box_row_start + 0) * 9 + (box_col_start + 1)] != num || (row == box_row_start + 0 && col == box_col_start + 1)) &&
                    (grid[(box_row_start + 0) * 9 + (box_col_start + 2)] != num || (row == box_row_start + 0 && col == box_col_start + 2)) &&
                    (grid[(box_row_start + 1) * 9 + (box_col_start + 0)] != num || (row == box_row_start + 1 && col == box_col_start + 0)) &&
                    (grid[(box_row_start + 1) * 9 + (box_col_start + 1)] != num || (row == box_row_start + 1 && col == box_col_start + 1)) &&
                    (grid[(box_row_start + 1) * 9 + (box_col_start + 2)] != num || (row == box_row_start + 1 && col == box_col_start + 2)) &&
                    (grid[(box_row_start + 2) * 9 + (box_col_start + 0)] != num || (row == box_row_start + 2 && col == box_col_start + 0)) &&
                    (grid[(box_row_start + 2) * 9 + (box_col_start + 1)] != num || (row == box_row_start + 2 && col == box_col_start + 1)) &&
                    (grid[(box_row_start + 2) * 9 + (box_col_start + 2)] != num || (row == box_row_start + 2 && col == box_col_start + 2));
    end

    wire is_valid = valid_row & valid_col & valid_box;

    reg [2:0] state;
    parameter INIT = 0, LOAD = 1, FIND_EMPTY = 2, TRY_NUM = 3, STORE = 4, DONE = 5;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= INIT;
            solved <= 0;
            stack_ptr <= 0;
            pos <= 0;
            num <= 0;
            $display("Reset: State = INIT, pos = %d, stack_ptr = %d", pos, stack_ptr);
        end else begin
            case (state)
                INIT: begin
                    state <= LOAD;
                    pos <= 0;
                    $display("Time: %0t ns | State = INIT -> LOAD", $time);
                end

                LOAD: begin
                    grid[pos] <= puzzle[323 - pos * 4 -: 4];
                    pos <= pos + 1;
                    if (pos == 80) begin
                        state <= FIND_EMPTY;
                        pos <= 0;
                        $display("Time: %0t ns | State = LOAD -> FIND_EMPTY, pos = %d", $time, pos);
                    end
                end

                FIND_EMPTY: begin
                    $display("Time: %0t ns | FIND_EMPTY: pos = %d, grid[pos] = %d", $time, pos, grid[pos]);
                    if (pos > 80) begin
                        state <= STORE;
                        solved <= 1;
                        pos <= 0;
                        $display("Time: %0t ns | State = FIND_EMPTY -> STORE, pos = %d, solved = %b", $time, pos, solved);
                    end else if (grid[pos] == 0) begin
                        state <= TRY_NUM;
                        num <= (stack_ptr > 0 && stack_row[stack_ptr-1] == row && stack_col[stack_ptr-1] == col) ? stack_num[stack_ptr-1] + 1 : 1;
                        $display("Time: %0t ns | State = FIND_EMPTY -> TRY_NUM, pos = %d, row = %d, col = %d, num = %d, stack_ptr = %d", $time, pos, row, col, num, stack_ptr);
                    end else begin
                        pos <= pos + 1;
                    end
                end

                TRY_NUM: begin
                    found_valid <= 0;
                    $display("Time: %0t ns | TRY_NUM: pos = %d, num = %d, is_valid = %b", $time, pos, num, is_valid);
                    if (num <= 9) begin
                        if (is_valid) begin
                            grid[pos] <= num;
                            stack_row[stack_ptr] <= row;
                            stack_col[stack_ptr] <= col;
                            stack_num[stack_ptr] <= num;
                            stack_ptr <= stack_ptr + 1;
                            pos <= pos + 1;
                            state <= FIND_EMPTY;
                            found_valid <= 1;
                            $display("Time: %0t ns | State = TRY_NUM -> FIND_EMPTY, pos = %d, num = %d, stack_ptr = %d", $time, pos, num, stack_ptr);
                        end
                        num <= num + 1;
                    end
                    if (num > 9 && !found_valid) begin
                        if (stack_ptr == 0) begin
                            state <= DONE;
                            solved <= 0;
                            $display("Time: %0t ns | State = TRY_NUM -> DONE (unsolvable), pos = %d, stack_ptr = %d", $time, pos, stack_ptr);
                        end else begin
                            stack_ptr <= stack_ptr - 1;
                            grid[pos] <= 0;
                            pos <= stack_row[stack_ptr] * 9 + stack_col[stack_ptr];  // Fixed stack_ptr-1 to stack_ptr
                            state <= TRY_NUM;
                            num <= stack_num[stack_ptr] + 1;  // Fixed stack_ptr-1 to stack_ptr
                            $display("Time: %0t ns | Backtrack: pos = %d, stack_ptr = %d, num = %d", $time, pos, stack_ptr, num);
                        end
                    end
                end

                STORE: begin
                    solution[323 - pos * 4 -: 4] <= grid[pos];
                    pos <= pos + 1;
                    $display("Time: %0t ns | STORE: pos = %d, solution[%d:%d] = %d", $time, pos, 323 - pos * 4, 323 - pos * 4 - 3, grid[pos]);
                    if (pos == 80) begin
                        state <= DONE;
                        $display("Time: %0t ns | State = STORE -> DONE, pos = %d", $time, pos);
                    end
                end

                DONE: begin
                    $display("Time: %0t ns | State = DONE, solved = %b", $time, solved);
                end

                default: begin
                    state <= INIT;
                    solved <= 0;
                    $display("Time: %0t ns | State = default -> INIT", $time);
                end
            endcase
        end
    end
endmodule