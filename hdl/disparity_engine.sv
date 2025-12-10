`timescale 1ns / 1ps
`default_nettype none

module disparity_engine #(
    parameter int TILE_SIZE = 3,
    parameter int IMAGE_DEPTH = 16,
    parameter int SOSD_DEPTH = 23,
    parameter int IMAGE_ROWS = 180,
    parameter int IMAGE_COLS = 320,
    parameter int BATCH_ROWS = 18,
    parameter int OFFSET_CUTOFF = 64
) (
    input wire clk,
    input wire rst,
    
    // 
    input wire trigger,

    // This module will be producing 
    output logic valid_out,
    output logic [$clog2(IMAGE_COLS) - 1 : 0] output_offset,
    output logic done,
    

    // Reads from left and right camera buffers
    output logic [$clog2(IMAGE_COLS) - 1 : 0] left_image_buffer_read_index,
    input wire [IMAGE_DEPTH - 1 : 0] left_image_buffer_read_data [BATCH_ROWS - 1 : 0],

    output logic [$clog2(IMAGE_COLS) - 1 : 0] right_image_buffer_read_index,
    input wire [IMAGE_DEPTH - 1 : 0] right_image_buffer_read_data [BATCH_ROWS - 1 : 0],

    // Reads and writes from disparity buffer
    output logic [$clog2(IMAGE_COLS) - 1 : 0] disparity_read_index,
    input wire [DISPARITY_BUFFER_DEPTH - 1 : 0] disparity_read_value [BATCH_ROWS - 1 : 0], // two cycle latency!
    output logic [$clog2(IMAGE_COLS) - 1 : 0] disparity_write_index,
    output logic [DISPARITY_BUFFER_DEPTH - 1 : 0] disparity_write_value [BATCH_ROWS - 1 : 0],
    output logic disparity_write_en,

    // Breakout signals

    output logic [ABS_DIFF_DEPTH - 1 : 0]  breakout_row_block_left_red,
    output logic [ABS_DIFF_DEPTH - 1 : 0]  breakout_left_image_buffer_read_data,
    output logic [ABS_DIFF_DEPTH - 1 : 0]  breakout_row_block_right_red,
    output logic [ABS_DIFF_DEPTH - 1 : 0]  breakout_right_image_buffer_read_data,
    output logic [ABS_DIFF_DEPTH - 1 : 0] breakout_row_block_abs_diff_red,
    output logic [SQ_DIFF_DEPTH - 1 : 0] breakout_row_block_sq_diff_red,
    output logic [RGB_ACCUM_DEPTH - 1 : 0] breakout_row_block_rgb_diff_accum,
    output logic [ROW_ACCUM_DEPTH - 1 : 0] breakout_row_block_row_accum_first,
    output logic [ROW_ACCUM_DEPTH - 1 : 0] breakout_row_block_row_accum_last,
    output logic [COL_ACCUM_DEPTH - 1 : 0] breakout_row_block_col_accum_first,
    output logic [COL_ACCUM_DEPTH - 1 : 0] breakout_row_block_col_accum_last,
    output logic [DISPARITY_BUFFER_DEPTH - 1 : 0] breakout_cur_disparity_data,
    output logic [DISPARITY_BUFFER_DEPTH - 1 : 0] breakout_new_disparity_data


);

    localparam int breakout_index = 0; 
    // Breakout signals
    always_comb begin 
        breakout_row_block_left_red = row_block_left_red[breakout_index];
        breakout_left_image_buffer_read_data = left_image_buffer_read_data[breakout_index];
        breakout_row_block_right_red = row_block_right_red[breakout_index];
        breakout_right_image_buffer_read_data = right_image_buffer_read_data[breakout_index];
        breakout_row_block_abs_diff_red = row_block_abs_diff_red[breakout_index];
        breakout_row_block_sq_diff_red = row_block_sq_diff_red[breakout_index];
        breakout_row_block_rgb_diff_accum = row_block_rgb_diff_accum[breakout_index];
        breakout_row_block_row_accum_first = row_block_row_accum[0][breakout_index];
        breakout_row_block_row_accum_last = row_block_row_accum[TILE_SIZE - 1][breakout_index];
        breakout_row_block_col_accum_first = row_block_col_accum[0][breakout_index];
        breakout_row_block_col_accum_last = row_block_col_accum[TILE_SIZE - 1][breakout_index];
        breakout_cur_disparity_data = cur_disparity_data[breakout_index];
        breakout_new_disparity_data = new_disparity_data[breakout_index];
    end


    localparam RED_DEPTH = 5;
    localparam GREEN_DEPTH = 6;
    localparam BLUE_DEPTH = 5;

    localparam OFFSET_DEPTH = $clog2(IMAGE_COLS);
    localparam DISPARITY_BUFFER_DEPTH = SOSD_DEPTH + OFFSET_DEPTH;

    
    reg [OFFSET_DEPTH - 1 : 0] left_image_buffer_read_index_reg;
    reg [OFFSET_DEPTH - 1 : 0] right_image_buffer_read_index_reg;
    reg [$clog2(IMAGE_COLS) - 1 : 0] disparity_read_index_reg;
    reg [$clog2(IMAGE_COLS) - 1 : 0] disparity_write_index_reg;
    reg disparity_write_en_reg;
    reg valid_out_reg;
    reg done_reg;
    reg [$clog2(IMAGE_COLS) - 1 : 0] output_offset_reg;

    // Wiring output signals to registers
    always_comb begin 
        left_image_buffer_read_index = left_image_buffer_read_index_reg;
        right_image_buffer_read_index = right_image_buffer_read_index_reg;
        disparity_read_index = disparity_read_index_reg;
        disparity_write_index = disparity_write_index_reg;
        disparity_write_en = disparity_write_en_reg;
        valid_out = valid_out_reg;
        output_offset = output_offset_reg;
        done = done_reg;
    end

    enum { IDLE, PROCESSING_OFFSET, OUTPUT_DISPARITY } disparity_engine_state;

    localparam READ_DELAY = 2;
    localparam WRITEBACK_DELAY = 3 + 2 * TILE_SIZE;

    // Computation of the nth offset starts on cycle n+2 (0-indexed)
    // Computation of the nth offset ends on cycle n+2+3+2*tile = n + 5 + 2*tile. 
    // For tile = 3, this is cycle n+11
    // Thus, address to the image buffer must occur on cycle n, address to the disparity must occur on cycle n+9

    logic [OFFSET_DEPTH - 1 : 0] current_offset;  // counting up, outer loop
    logic [OFFSET_DEPTH - 1 : 0] iteration_limit;  // counting down, outer loop
    logic [OFFSET_DEPTH + 1 : 0] inner_loop_counter;  // also counting up, inner loop

    logic [$clog2(BATCH_ROWS) + 1 : 0] output_row_counter;
    logic [$clog2(IMAGE_COLS) + 1 : 0] output_col_counter;
    logic [$clog2(BATCH_ROWS * IMAGE_COLS + READ_DELAY + 2) + 1: 0] output_state_counter;


    always_ff @(posedge clk) begin : DISPARITY_FSM

        // reset all control signals
        if (rst) begin 
            current_offset <= 0;
            inner_loop_counter <= 0;
            iteration_limit <= IMAGE_COLS;
            disparity_engine_state <= IDLE;
            left_image_buffer_read_index_reg <= 0;
            right_image_buffer_read_index_reg <= 0;
            disparity_read_index_reg <= 0;
            disparity_write_index_reg <= 0;
            disparity_write_en_reg <= 0;
            valid_out_reg <= 0;
            output_offset_reg <= 0;
            output_row_counter <= 0;
            output_col_counter <= 0;
            output_state_counter <= 0;
            done_reg <= 0;
        end else begin 
            case (disparity_engine_state)
                // If in the idle state, keep all signals to a reset state.
                IDLE: begin
                    if (trigger) begin 
                        current_offset <= 0;
                        inner_loop_counter <= 0;
                        iteration_limit <= IMAGE_COLS;
                        disparity_engine_state <= PROCESSING_OFFSET;
                    end else begin 
                        current_offset <= 0;
                        inner_loop_counter <= 0;
                        iteration_limit <= 0;
                        disparity_engine_state <= IDLE;
                    end
                    left_image_buffer_read_index_reg <= 0;
                    right_image_buffer_read_index_reg <= 0;
                    disparity_read_index_reg <= 0;
                    disparity_write_index_reg <= 0;
                    disparity_write_en_reg <= 0;
                    valid_out_reg <= 0;
                    output_offset_reg <= 0;
                    output_row_counter <= 0;
                    output_col_counter <= 0;
                    output_state_counter <= 0;
                    done_reg <= 0;

                end 
                // In the processing state, we iterate one offset level at a time to perform the pipelined processing
                
                // The outer most loop that controls the offset between the left and right images is handled by iteration limit and current_offset
                // by maintaining the invariant that iteration_limit + current_offset = IMAGE_COLS

                // The inner loop is conteolled by the inner loop counter
                // In cycles [0,iteration_limit), we send a read to both image BRAMS
                // In cylces [WRITEBACK_DELAY,WRITEBACK_DELAY+iteration_limit), we send a read to the disparity BRAMS
                // In cycles [WRITEBACK_DELAY + READ_DELAY, WRITEBACK_DELAY + READ_DELAY + iteration_limit], we send a write to the disparity BRAMS
                PROCESSING_OFFSET: begin
                    if (inner_loop_counter < iteration_limit) begin // on cycle n, start a read for pixel n
                        left_image_buffer_read_index_reg <= inner_loop_counter + current_offset;
                        right_image_buffer_read_index_reg <= inner_loop_counter;
                    end else begin 
                        left_image_buffer_read_index_reg <= 0;
                        right_image_buffer_read_index_reg <= 0;
                    end

                    if (inner_loop_counter >= WRITEBACK_DELAY && inner_loop_counter < iteration_limit + WRITEBACK_DELAY) begin  // on cycle n+9, start a read for disparity for pixel n
                        disparity_read_index_reg <= inner_loop_counter - WRITEBACK_DELAY;
                    end else begin 
                        disparity_read_index_reg <= 0;
                    end

                    if (inner_loop_counter >= WRITEBACK_DELAY + READ_DELAY && inner_loop_counter < iteration_limit + WRITEBACK_DELAY + READ_DELAY) begin // on cycle n+11, start a write to disparity for pixel n
                        disparity_write_index_reg <= inner_loop_counter - (WRITEBACK_DELAY + READ_DELAY);
                        disparity_write_en_reg <= 1;
                    end else begin 
                        disparity_write_index_reg <= 0;
                        disparity_write_en_reg <= 0;
                    end

                    if (inner_loop_counter == iteration_limit + WRITEBACK_DELAY + READ_DELAY) begin // we are done, move to next row
                        if (current_offset + 1 == OFFSET_CUTOFF) begin // done with this row block
                            disparity_engine_state <= OUTPUT_DISPARITY;
                            current_offset <= 0;
                            iteration_limit <= 0;
                        end else begin 
                            disparity_engine_state <= PROCESSING_OFFSET;
                            current_offset <= current_offset + 1;
                            iteration_limit <= iteration_limit - 1;
                        end
                        inner_loop_counter <= 0;
                end else begin 
                        inner_loop_counter <= inner_loop_counter + 1;
                    end
                    output_row_counter <= 0;
                    output_col_counter <= 0;
                    done_reg <= 0;
                end
                OUTPUT_DISPARITY: begin
                    disparity_read_index_reg <= output_col_counter;
                    if (output_state_counter + 1 == IMAGE_COLS * BATCH_ROWS + READ_DELAY + 2) begin 
                        output_state_counter <= 0;
                        done_reg <= 1;
                        disparity_engine_state <= IDLE;
                    end else begin 
                        done_reg <= 0;
                        output_state_counter <= output_state_counter + 1;
                        disparity_engine_state <= OUTPUT_DISPARITY;
                    end

                    if (output_state_counter >= READ_DELAY && output_state_counter < IMAGE_COLS * BATCH_ROWS + READ_DELAY) begin 
                        valid_out_reg <= 1;
                        output_offset_reg <= disparity_read_value[output_row_counter];
                    end else begin 
                        valid_out_reg <= 0;
                        output_offset_reg <= 0;
                    end

                    if (output_col_counter + 1 == IMAGE_COLS) begin 
                        if (output_row_counter + 1 == BATCH_ROWS) begin 
                            output_row_counter <= 0;
                        end else begin 
                            output_row_counter <= output_row_counter + 1;
                        end
                        output_col_counter <= 0;
                    end else begin 
                        output_col_counter <= output_col_counter + 1;
                    end
                end 
            endcase
        end
    end
    


    // First stage of the pipeline computes the absolute difference between the RGB values of the left and right pixels
    localparam ABS_DIFF_DEPTH = 8;

    logic [ABS_DIFF_DEPTH - 1 : 0] row_block_left_red [BATCH_ROWS - 1 : 0];
    logic [ABS_DIFF_DEPTH - 1 : 0] row_block_left_green [BATCH_ROWS - 1 : 0];
    logic [ABS_DIFF_DEPTH - 1 : 0] row_block_left_blue [BATCH_ROWS - 1 : 0];

    logic [ABS_DIFF_DEPTH - 1 : 0] row_block_right_red [BATCH_ROWS - 1 : 0];
    logic [ABS_DIFF_DEPTH - 1 : 0] row_block_right_green [BATCH_ROWS - 1 : 0];
    logic [ABS_DIFF_DEPTH - 1 : 0] row_block_right_blue [BATCH_ROWS - 1 : 0];

    logic row_block_left_larger_red [BATCH_ROWS - 1 : 0];
    logic row_block_left_larger_green [BATCH_ROWS - 1 : 0];
    logic row_block_left_larger_blue [BATCH_ROWS - 1 : 0];

    logic [ABS_DIFF_DEPTH - 1 : 0] row_block_abs_diff_red [BATCH_ROWS - 1 : 0];
    logic [ABS_DIFF_DEPTH - 1 : 0] row_block_abs_diff_green [BATCH_ROWS - 1 : 0];
    logic [ABS_DIFF_DEPTH - 1 : 0] row_block_abs_diff_blue [BATCH_ROWS - 1 : 0];

    // generate
    //     genvar rgb_i;
    always_comb begin
        for (int rgb_i=0; rgb_i <BATCH_ROWS; rgb_i=rgb_i+1) begin //: RGB_SPLIT
            if (rst) begin 
                row_block_left_red[rgb_i] = 0; //{2'b0, left_image_buffer_read_data[rgb_i][4 : 0], 1'b0};
                row_block_right_red[rgb_i] = 0; //{2'b0, right_image_buffer_read_data[rgb_i][4 : 0], 1'b0};
                row_block_left_green[rgb_i] = 0; //{2'b0, left_image_buffer_read_data[rgb_i][10 : 5]};
                row_block_right_green[rgb_i] = 0; //{2'b0, right_image_buffer_read_data[rgb_i][10 : 5]};
                row_block_left_blue[rgb_i] = 0; //{2'b0, left_image_buffer_read_data[rgb_i][15 : 11], 1'b0};
                row_block_right_blue[rgb_i] = 0; //{2'b0, right_image_buffer_read_data[rgb_i][15 : 11], 1'b0};
                row_block_left_larger_red[rgb_i] = 0; //(row_block_left_red[rgb_i] > row_block_right_red[rgb_i]);
                row_block_left_larger_green[rgb_i] = 0; //(row_block_left_green[rgb_i] > row_block_right_green[rgb_i]);
                row_block_left_larger_blue[rgb_i] = 0; //(row_block_left_blue[rgb_i] > row_block_right_blue[rgb_i]);
            end else begin 
                row_block_left_red[rgb_i] = {2'b0, left_image_buffer_read_data[rgb_i][4 : 0], 1'b0};
                row_block_right_red[rgb_i] = {2'b0, right_image_buffer_read_data[rgb_i][4 : 0], 1'b0};

                row_block_left_green[rgb_i] = {2'b0, left_image_buffer_read_data[rgb_i][10 : 5]};
                row_block_right_green[rgb_i] = {2'b0, right_image_buffer_read_data[rgb_i][10 : 5]};

                row_block_left_blue[rgb_i] = {2'b0, left_image_buffer_read_data[rgb_i][15 : 11], 1'b0};
                row_block_right_blue[rgb_i] = {2'b0, right_image_buffer_read_data[rgb_i][15 : 11], 1'b0};

                row_block_left_larger_red[rgb_i] = (row_block_left_red[rgb_i] > row_block_right_red[rgb_i]);
                row_block_left_larger_green[rgb_i] = (row_block_left_green[rgb_i] > row_block_right_green[rgb_i]);
                row_block_left_larger_blue[rgb_i] = (row_block_left_blue[rgb_i] > row_block_right_blue[rgb_i]);

            end
            
        end
    end
    // endgenerate

    // generate
        // genvar abs_i;
        always_ff @(posedge clk) begin //: ABS_DIFF_SEQ
            if (rst) begin 
                for (int abs_i=0; abs_i <BATCH_ROWS; abs_i=abs_i+1) begin    
                    row_block_abs_diff_red[abs_i] <= 0;
                    row_block_abs_diff_green[abs_i] <= 0;
                    row_block_abs_diff_blue[abs_i] <= 0;
                end
            end else begin 
                for (int abs_i=0; abs_i <BATCH_ROWS; abs_i=abs_i+1) begin    
                    row_block_abs_diff_red[abs_i] <= (
                        row_block_left_larger_red[abs_i] ? 
                        row_block_left_red[abs_i] - row_block_right_red[abs_i] : 
                        row_block_right_red[abs_i] - row_block_left_red[abs_i]
                    );

                    row_block_abs_diff_green[abs_i] <= (
                        row_block_left_larger_green[abs_i] ? 
                        row_block_left_green[abs_i] - row_block_right_green[abs_i] : 
                        row_block_right_green[abs_i] - row_block_left_green[abs_i]
                    );

                    row_block_abs_diff_blue[abs_i] <= (
                        row_block_left_larger_blue[abs_i] ? 
                        row_block_left_blue[abs_i] - row_block_right_blue[abs_i] : 
                        row_block_right_blue[abs_i] - row_block_left_blue[abs_i]
                    );
                end
            end
        end
    // endgenerate

    // Second stage of the pipeline computes the squared differences for each of the RGB channels
    localparam SQ_DIFF_DEPTH = 16;

    (* use_dsp = "yes" *) logic [SQ_DIFF_DEPTH - 1 : 0] row_block_sq_diff_red [BATCH_ROWS - 1 : 0];
    (* use_dsp = "yes" *) logic [SQ_DIFF_DEPTH - 1 : 0] row_block_sq_diff_green [BATCH_ROWS - 1 : 0];
    (* use_dsp = "yes" *) logic [SQ_DIFF_DEPTH - 1 : 0] row_block_sq_diff_blue [BATCH_ROWS - 1 : 0];

    // generate
        // genvar sq_i;
        always_ff @(posedge clk) begin//: SQ_DIFF_SEQ
            for (int sq_i=0; sq_i <BATCH_ROWS; sq_i=sq_i+1) begin  
                if (rst) begin 
                    row_block_sq_diff_red[sq_i] <= 0;
                    row_block_sq_diff_green[sq_i] <= 0;
                    row_block_sq_diff_blue[sq_i] <= 0;
                end else begin   
                    row_block_sq_diff_red[sq_i] <= row_block_abs_diff_red[sq_i] * row_block_abs_diff_red[sq_i];
                    row_block_sq_diff_green[sq_i] <= row_block_abs_diff_green[sq_i] * row_block_abs_diff_green[sq_i];
                    row_block_sq_diff_blue[sq_i] <= row_block_abs_diff_blue[sq_i] * row_block_abs_diff_blue[sq_i];
                end
            end
        end
    // endgenerate

    // Third stage of the pipeline accumulates the squared differences in RGB values
    localparam RGB_ACCUM_DEPTH = 16;
    logic [RGB_ACCUM_DEPTH - 1 : 0] row_block_rgb_diff_accum [BATCH_ROWS - 1 : 0];

    // generate
        // genvar rgb_accum_i;
        always_ff @(posedge clk) begin //: RGB_ACCUM_SEQ
            for (int rgb_accum_i=0; rgb_accum_i <BATCH_ROWS; rgb_accum_i=rgb_accum_i+1) begin    
                if (rst) begin 
                    row_block_rgb_diff_accum[rgb_accum_i] <= 0;
                end else begin 
                    row_block_rgb_diff_accum[rgb_accum_i] <= row_block_sq_diff_red[rgb_accum_i] + row_block_sq_diff_green[rgb_accum_i] + row_block_sq_diff_blue[rgb_accum_i];
                end
            end
        end
    // endgenerate


    // Next TILE_SIZE stages accumulate within a row
    localparam ROW_ACCUM_DEPTH = 19;

    logic [ROW_ACCUM_DEPTH - 1 : 0] row_block_row_accum [TILE_SIZE - 1 : 0][BATCH_ROWS - 1 : 0];

    // generate
        // genvar row_accum_i;
        // genvar row_accum_j;
        always_ff @(posedge clk) begin //: ROW_ACCUM_SEQ_I
            if (rst) begin 
                for (int row_accum_i=0; row_accum_i <BATCH_ROWS; row_accum_i=row_accum_i+1) begin  
                    row_block_row_accum[0][row_accum_i] <= 0;
                    for (int row_accum_j=1; row_accum_j <TILE_SIZE; row_accum_j=row_accum_j+1) begin    
                        // always_ff @(posedge clk) begin : ROW_ACCUM_SEQ_J
                            row_block_row_accum[row_accum_j][row_accum_i] <= 0;
                        // end
                    end
                end
            end else begin 
                for (int row_accum_i=0; row_accum_i <BATCH_ROWS; row_accum_i=row_accum_i+1) begin  
                    row_block_row_accum[0][row_accum_i] <= row_block_rgb_diff_accum[row_accum_i];
                    for (int row_accum_j=1; row_accum_j <TILE_SIZE; row_accum_j=row_accum_j+1) begin    
                        // always_ff @(posedge clk) begin : ROW_ACCUM_SEQ_J
                            row_block_row_accum[row_accum_j][row_accum_i] <= row_block_row_accum[row_accum_j-1][row_accum_i] + row_block_rgb_diff_accum[row_accum_i];
                        // end
                    end
                end
            end 
        end
    // endgenerate

    // Next TILE_SIZE stages accumulate within a column
    localparam COL_ACCUM_DEPTH = SOSD_DEPTH;
    logic [COL_ACCUM_DEPTH - 1 : 0] row_block_col_accum [TILE_SIZE - 1 : 0][BATCH_ROWS - 1 : 0];

    // generate
        // genvar i;
        // genvar j;
        always_ff @(posedge clk) begin //: COL_ACCUM_SEQ_I
            if (rst) begin 
                for (int i=0; i <BATCH_ROWS; i=i+1) begin    
                    row_block_col_accum[0][i] <= 0;
                    for (int j=1; j <TILE_SIZE; j=j+1) begin    
                        row_block_col_accum[j][i] <= 0;
                    end
                end
            end else begin 
                for (int i=0; i <BATCH_ROWS; i=i+1) begin    
                    row_block_col_accum[0][i] <= row_block_row_accum[TILE_SIZE - 1][i];
                    for (int j=1; j <TILE_SIZE; j=j+1) begin    
                    // always_ff @(posedge clk) begin : COL_ACCUM_SEQ_J
                        if (i + 1 < BATCH_ROWS) begin 
                            row_block_col_accum[j][i] <= row_block_col_accum[j-1][i+1] + row_block_col_accum[j-1][i];
                        end else begin 
                            row_block_col_accum[j][i] <= row_block_col_accum[j-1][i];
                        end
                    end
                end
            end
        end
    // endgenerate

    // Last stage, read from disparity buffer and update it
    logic [DISPARITY_BUFFER_DEPTH - 1 : 0] cur_disparity_data [BATCH_ROWS - 1 : 0];
    logic [SOSD_DEPTH - 1 : 0] cur_disparity_value [BATCH_ROWS - 1 : 0];
    logic [OFFSET_DEPTH - 1 : 0] cur_disparity_offset [BATCH_ROWS - 1 : 0];

    logic [DISPARITY_BUFFER_DEPTH - 1 : 0] new_disparity_data [BATCH_ROWS - 1 : 0];

    // generate
        // genvar disp_read_i;
        always_comb begin 
            for (int disp_read_i=0; disp_read_i <BATCH_ROWS; disp_read_i=disp_read_i+1) begin   
                if (rst) begin 
                    cur_disparity_data[disp_read_i] = 0; //disparity_read_value[disp_read_i]; 
                    cur_disparity_offset[disp_read_i] = 0; //cur_disparity_data[disp_read_i][DISPARITY_BUFFER_DEPTH - 1 : SOSD_DEPTH];
                    cur_disparity_value[disp_read_i] = 0; //cur_disparity_data[disp_read_i][SOSD_DEPTH - 1 : 0];
                    disparity_write_value[disp_read_i] = 0; //new_disparity_data[disp_read_i];
                end else begin 
                    cur_disparity_data[disp_read_i] = disparity_read_value[disp_read_i]; 
                    cur_disparity_offset[disp_read_i] = cur_disparity_data[disp_read_i][OFFSET_DEPTH - 1 : 0];
                    cur_disparity_value[disp_read_i] = cur_disparity_data[disp_read_i][DISPARITY_BUFFER_DEPTH - 1 : OFFSET_DEPTH];
                    disparity_write_value[disp_read_i] = new_disparity_data[disp_read_i];
                end
                
            end
        end
    // endgenerate


    // generate
        // genvar disp_write_i;
        always_comb begin //: DISPARITY_WRITEBACK
            for (int disp_write_i=0; disp_write_i <BATCH_ROWS; disp_write_i=disp_write_i+1) begin
                if (rst) begin 
                    new_disparity_data[disp_write_i] = 0;
                end else begin     
                    if (current_offset == 0 || cur_disparity_value[disp_write_i] > row_block_col_accum[TILE_SIZE - 1][disp_write_i]) begin 
                        new_disparity_data[disp_write_i] = {row_block_col_accum[TILE_SIZE - 1][disp_write_i], current_offset};
                    end else begin 
                        new_disparity_data[disp_write_i] = cur_disparity_data[disp_write_i];
                    end
                end
            end
        end
    // endgenerate


endmodule




`default_nettype wire

