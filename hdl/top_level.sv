module top_level (
    // clk
    input wire clk_100mhz,

    // led signals
    output logic [7:0] led,

    // btn signals
    input wire btn,

    // left camera signals
    input wire [7:0]    left_camera_d, // 8 parallel data wires
    output logic        left_cam_xclk, // XC driving camera
    input wire          left_cam_hsync, // camera h_sync wire
    input wire          left_cam_vsync, // camera v_sync wire
    input wire          left_cam_pclk, // camera pixel clock
    inout wire          left_i2c_scl, // i2c inout clock
    inout wire          left_i2c_sda, // i2c inout data

    // right camera signals 
    input wire [7:0]    right_camera_d, // 8 parallel data wires
    output logic        right_cam_xclk, // XC driving camera
    input wire          right_cam_hsync, // camera h_sync wire
    input wire          right_cam_vsync, // camera v_sync wire
    input wire          right_cam_pclk, // camera pixel clock
    inout wire          right_i2c_scl, // i2c inout clock
    inout wire          right_i2c_sda, // i2c inout data

    // hdmi signals
    output logic [2:0]  hdmi_tx_p, //hdmi output signals (positives) (blue, green, red)
    output logic [2:0]  hdmi_tx_n, //hdmi output signals (negatives) (blue, green, red)
    output logic        hdmi_clk_p, hdmi_clk_n //differential hdmi clock
);
    localparam BATCH_ROWS = 18;
    localparam RAW_IMAGE_WIDTH = 1280;
    localparam RAW_IMAGE_HEIGHT = 720;
    // localparam RAW_IMAGE_WIDTH = 640;
    // localparam RAW_IMAGE_HEIGHT = 360;


    localparam DOWNSAMPLED_1_IMAGE_WIDTH = RAW_IMAGE_WIDTH / 2;
    localparam DOWNSAMPLED_1_IMAGE_HEIGHT = RAW_IMAGE_HEIGHT / 2;

    localparam DOWNSAMPLED_2_IMAGE_WIDTH = DOWNSAMPLED_1_IMAGE_WIDTH / 2;
    localparam DOWNSAMPLED_2_IMAGE_HEIGHT = DOWNSAMPLED_1_IMAGE_HEIGHT / 2;

    localparam DISPARITY_IMAGE_WIDTH = DOWNSAMPLED_2_IMAGE_WIDTH;
    localparam DISPARITY_IMAGE_HEIGHT = DOWNSAMPLED_2_IMAGE_HEIGHT;

    localparam PIXEL_DEPTH = 16;

    localparam LOG_BATCH_ROWS = $clog2(2 * BATCH_ROWS);
    localparam BUFFER_DEPTH = $clog2(DISPARITY_IMAGE_WIDTH);

    localparam NUM_BUFFERS = DISPARITY_IMAGE_HEIGHT / BATCH_ROWS;
    localparam LOG_NUM_BUFFERS = $clog2(NUM_BUFFERS);


    // Clock and Reset Signals
    logic          true_rst;
    assign true_rst = !btn; // buttons is active low

    logic          sys_rst_camera;

    logic          clk_camera;
    logic          clk_pixel;
    logic          clk_5x;
    logic          clk_xc;

    logic          clk_camera_locked;

    logic          clk_100_passthrough;

    cw_hdmi_clk_wiz wizard_hdmi(
        .sysclk(clk_100_passthrough),
        .clk_pixel(clk_pixel),
        .clk_tmds(clk_5x),
        .reset(0)
    );

    cw_fast_clk_wiz wizard_migcam(
        .clk_in1(clk_100mhz),
        .clk_camera(clk_camera),
        .locked(clk_camera_locked),
        .clk_xc(clk_xc),
        .clk_100(clk_100_passthrough),
        .reset(0)
    );

    logic [$clog2(DISPARITY_IMAGE_HEIGHT) - 1: 0]    left_breakout_vcount;
    logic [$clog2(DISPARITY_IMAGE_WIDTH) - 1: 0]     left_breakout_hcount;
    logic [PIXEL_DEPTH - 1 : 0]                     left_breakout_pixel;
    logic                                           left_breakout_valid;

    logic [$clog2(DISPARITY_IMAGE_HEIGHT) - 1: 0]   right_breakout_vcount;
    logic [$clog2(DISPARITY_IMAGE_WIDTH) - 1: 0]    right_breakout_hcount;
    logic [PIXEL_DEPTH - 1 : 0]                     right_breakout_pixel;
    logic                                           right_breakout_valid;

    logic force_cam_init;

    camera_controller left_cam_controller (
        .clk_100mhz(clk_100mhz),
        .clk_camera(clk_camera),
        .rst(true_rst),
        .force_cam_init(force_cam_init),
        .camera_d(left_camera_d), 
        .cam_xclk(left_cam_xclk), 
        .cam_h_sync(left_cam_hsync), 
        .cam_v_sync(left_cam_vsync), 
        .cam_pclk(left_cam_pclk), 
        .i2c_scl(left_i2c_scl), 
        .i2c_sda(left_i2c_sda), 
        .clk_pixel(clk_pixel),
        .clk_xc(clk_xc),
        .clk_camera_locked(clk_camera_locked),
        .camera_write_index(left_camera_write_index),
        .camera_write_address(left_camera_write_address),
        .camera_write_data(left_camera_write_data),
        .buffer_index(left_buffer_index),
        .buffer_index_raw(left_buffer_index_raw),
        .breakout_ds1_v_count(left_breakout_vcount),
        .breakout_ds1_h_count(left_breakout_hcount),
        .breakout_ds1_pixel(left_breakout_pixel),
        .breakout_ds1_valid(left_breakout_valid)
    );

    camera_controller right_cam_controller (
        .clk_100mhz(clk_100mhz),
        .clk_camera(clk_camera),
        .rst(true_rst),
        .force_cam_init(force_cam_init),
        .camera_d(right_camera_d), 
        .cam_xclk(right_cam_xclk), 
        .cam_h_sync(right_cam_hsync), 
        .cam_v_sync(right_cam_vsync), 
        .cam_pclk(right_cam_pclk), 
        .i2c_scl(right_i2c_scl), 
        .i2c_sda(right_i2c_sda), 
        .clk_pixel(clk_pixel),
        .clk_xc(clk_xc),
        .clk_camera_locked(clk_camera_locked),
        .camera_write_index(right_camera_write_index),
        .camera_write_address(right_camera_write_address),
        .camera_write_data(right_camera_write_data),
        .buffer_index(right_buffer_index),
        .buffer_index_raw(right_buffer_index_raw),
        .breakout_ds1_v_count(right_breakout_vcount),
        .breakout_ds1_h_count(right_breakout_hcount),
        .breakout_ds1_pixel(right_breakout_pixel),
        .breakout_ds1_valid(right_breakout_valid)
    );


   
   
    


    // buffer_index indicates which of the two buffers is currently begin written to
    // this means that ~buffer_index is the buffer being read by the disparity engine.
    logic left_buffer_index;
    logic right_buffer_index;

    logic [LOG_NUM_BUFFERS - 1 : 0] left_buffer_index_raw;
    logic [LOG_NUM_BUFFERS - 1 : 0] right_buffer_index_raw;
    logic [LOG_NUM_BUFFERS - 1 : 0] prev_left_buffer_index_raw;
    logic [LOG_NUM_BUFFERS - 1 : 0] prev_right_buffer_index_raw;

    logic left_buffer_swap;
    logic right_buffer_swap;

    always_ff @(posedge clk_pixel ) begin
        prev_left_buffer_index_raw <= left_buffer_index_raw;
        prev_right_buffer_index_raw <= right_buffer_index_raw;
    end

    logic left_buffer_change;
    logic right_buffer_change;
    logic trigger;
    logic [LOG_NUM_BUFFERS - 1 : 0] processed_buffer_index;
    assign left_buffer_change = (left_buffer_index_raw != prev_left_buffer_index_raw);
    assign right_buffer_change = (right_buffer_index_raw != prev_right_buffer_index_raw);
    assign trigger = (left_buffer_index_raw == right_buffer_index_raw) && (left_buffer_change || right_buffer_change); 
    always_ff @(posedge clk_pixel ) begin 
        if (trigger) begin 
            if (left_buffer_change) begin 
                processed_buffer_index <= prev_left_buffer_index_raw;
            end else begin 
                processed_buffer_index <= prev_right_buffer_index_raw;
            end
        end 
    end

    localparam MAX_TRIGGER_DELAY = 5_000_000;
    localparam FORCE_INIT_HOLD = 100;
    logic [$clog2(MAX_TRIGGER_DELAY) : 0] trigger_timer;
    always_ff @(posedge clk_pixel) begin
        if (trigger) begin 
            trigger_timer <= 0;
            force_cam_init <= 0;
        end else begin 
            if (force_cam_init == 1'b1) begin 
                if (trigger_timer + 1 == FORCE_INIT_HOLD) begin 
                    force_cam_init <= 1;
                    trigger_timer <= trigger_timer + 1;
                end else begin 
                    force_cam_init <= 0;
                    trigger_timer <= 0;
                end 
            end else begin 
                if (trigger_timer + 1 == MAX_TRIGGER_DELAY) begin 
                    force_cam_init <= 1;
                    trigger_timer <= 0;
                end else begin 
                    trigger_timer <= trigger_timer + 1;
                    force_cam_init <= 0;
                end 
            end
        end
    end


    // Each camera has
    // - write_index: the row that the pixel_reconstructor is currently writing to
    // - write_address: the pixel in the row that the pixel reconstructor is currently writing to
    // - write_data: pixel data that is being written into the image buffer
    // - read_address: the column that is currently being read by the disparity engine
    // - read_data_raw: the data being returned by the memory for the disparity engine
    // - read_data_processed: selected data from the correct buffer that is being read from 
    logic [LOG_BATCH_ROWS - 1: 0] left_camera_write_index;
    logic [BUFFER_DEPTH - 1: 0] left_camera_write_address;
    logic [PIXEL_DEPTH - 1 : 0] left_camera_write_data;
    logic [BUFFER_DEPTH - 1: 0] left_camera_read_address;
    logic [PIXEL_DEPTH - 1 : 0] left_camera_read_data_raw [1 : 0][BATCH_ROWS - 1 : 0];
    logic [PIXEL_DEPTH - 1 : 0] left_camera_read_data_processed [BATCH_ROWS - 1 : 0];
    

    logic [LOG_BATCH_ROWS - 1: 0] right_camera_write_index;
    logic [BUFFER_DEPTH - 1: 0] right_camera_write_address;
    logic [PIXEL_DEPTH - 1 : 0] right_camera_write_data;
    logic [BUFFER_DEPTH - 1: 0] right_camera_read_address;
    logic [PIXEL_DEPTH - 1 : 0] right_camera_read_data_raw [1 : 0][BATCH_ROWS - 1 : 0];
    logic [PIXEL_DEPTH - 1 : 0] right_camera_read_data_processed [BATCH_ROWS - 1 : 0];
    
    // genvar buffer_b;
    genvar batch_row_i;

    for (batch_row_i=0; batch_row_i <BATCH_ROWS; batch_row_i=batch_row_i+1) begin    
        xilinx_true_dual_port_read_first_1_clock_ram # (
            .RAM_WIDTH(PIXEL_DEPTH),
            .RAM_DEPTH(IMAGE_COLS),
            .RAM_PERFORMANCE("HIGH_PERFORMANCE")
        ) left_buffer (
            .addra(left_camera_write_address),  // Port A address bus, width determined from RAM_DEPTH
            .addrb(left_camera_read_address),   // Port B address bus, width determined from RAM_DEPTH
            .dina(left_camera_write_data),      // Port A RAM input data
            .dinb(0),                           // Port B RAM input data
            .clka(clk_pixel),                  // Clock
            .wea(left_buffer_index == 0 && left_camera_write_index == batch_row_i), // Only enable a write on the address we want to write to
            .web(0),                            // Port B write enable
            .ena(left_buffer_index == 0),            // Port A RAM Enable, for additional power savings, disable port when not in use
            .enb(1),                            // Port B RAM Enable, for additional power savings, disable port when not in use
            .rsta(0),                           // Port A output reset (does not affect memory contents)
            .rstb(0),                           // Port B output reset (does not affect memory contents)
            .regcea(1),                         // Port A output register enable
            .regceb(1),                         // Port B output register enable
            .douta(),                           // Port A RAM output data
            .doutb(left_camera_read_data_raw[0][batch_row_i])       // Port B RAM output data
        );
    end

    for (batch_row_i=0; batch_row_i <BATCH_ROWS; batch_row_i=batch_row_i+1) begin    
        xilinx_true_dual_port_read_first_1_clock_ram # (
            .RAM_WIDTH(PIXEL_DEPTH),
            .RAM_DEPTH(IMAGE_COLS),
            .RAM_PERFORMANCE("HIGH_PERFORMANCE")
        ) right_buffer (
            .addra(right_camera_write_address),  // Port A address bus, width determined from RAM_DEPTH
            .addrb(right_camera_read_address),   // Port B address bus, width determined from RAM_DEPTH
            .dina(right_camera_write_data),      // Port A RAM input data
            .dinb(0),                           // Port B RAM input data
            .clka(clk_pixel),                  // Clock
            .wea(right_buffer_index == 0 && right_camera_write_index == batch_row_i), // Only enable a write on the address we want to write to
            .web(0),                            // Port B write enable
            .ena(right_buffer_index == 0),            // Port A RAM Enable, for additional power savings, disable port when not in use
            .enb(1),                            // Port B RAM Enable, for additional power savings, disable port when not in use
            .rsta(0),                           // Port A output reset (does not affect memory contents)
            .rstb(0),                           // Port B output reset (does not affect memory contents)
            .regcea(1),                         // Port A output register enable
            .regceb(1),                         // Port B output register enable
            .douta(),                           // Port A RAM output data
            .doutb(right_camera_read_data_raw[0][batch_row_i])       // Port B RAM output data
        );
    end

    for (batch_row_i=0; batch_row_i <BATCH_ROWS; batch_row_i=batch_row_i+1) begin    
        xilinx_true_dual_port_read_first_1_clock_ram # (
            .RAM_WIDTH(PIXEL_DEPTH),
            .RAM_DEPTH(IMAGE_COLS),
            .RAM_PERFORMANCE("HIGH_PERFORMANCE")
        ) left_buffer (
            .addra(left_camera_write_address),  // Port A address bus, width determined from RAM_DEPTH
            .addrb(left_camera_read_address),   // Port B address bus, width determined from RAM_DEPTH
            .dina(left_camera_write_data),      // Port A RAM input data
            .dinb(0),                           // Port B RAM input data
            .clka(clk_pixel),                  // Clock
            .wea(left_buffer_index == 1 && left_camera_write_index == batch_row_i), // Only enable a write on the address we want to write to
            .web(0),                            // Port B write enable
            .ena(left_buffer_index == 1),            // Port A RAM Enable, for additional power savings, disable port when not in use
            .enb(1),                            // Port B RAM Enable, for additional power savings, disable port when not in use
            .rsta(0),                           // Port A output reset (does not affect memory contents)
            .rstb(0),                           // Port B output reset (does not affect memory contents)
            .regcea(1),                         // Port A output register enable
            .regceb(1),                         // Port B output register enable
            .douta(),                           // Port A RAM output data
            .doutb(left_camera_read_data_raw[1][batch_row_i])       // Port B RAM output data
        );
    end

    for (batch_row_i=0; batch_row_i <BATCH_ROWS; batch_row_i=batch_row_i+1) begin    
        xilinx_true_dual_port_read_first_1_clock_ram # (
            .RAM_WIDTH(PIXEL_DEPTH),
            .RAM_DEPTH(IMAGE_COLS),
            .RAM_PERFORMANCE("HIGH_PERFORMANCE")
        ) right_buffer (
            .addra(right_camera_write_address),  // Port A address bus, width determined from RAM_DEPTH
            .addrb(right_camera_read_address),   // Port B address bus, width determined from RAM_DEPTH
            .dina(right_camera_write_data),      // Port A RAM input data
            .dinb(0),                           // Port B RAM input data
            .clka(clk_pixel),                  // Clock
            .wea(right_buffer_index == 1 && right_camera_write_index == batch_row_i), // Only enable a write on the address we want to write to
            .web(0),                            // Port B write enable
            .ena(right_buffer_index == 1),            // Port A RAM Enable, for additional power savings, disable port when not in use
            .enb(1),                            // Port B RAM Enable, for additional power savings, disable port when not in use
            .rsta(0),                           // Port A output reset (does not affect memory contents)
            .rstb(0),                           // Port B output reset (does not affect memory contents)
            .regcea(1),                         // Port A output register enable
            .regceb(1),                         // Port B output register enable
            .douta(),                           // Port A RAM output data
            .doutb(right_camera_read_data_raw[1][batch_row_i])       // Port B RAM output data
        );
    end
    always_comb begin 
        for (int i=0; i <BATCH_ROWS; i=i+1) begin    
            left_camera_read_data_processed[i] = (left_buffer_index == 0 ? left_camera_read_data_raw[1][i] : left_camera_read_data_raw[0][i]);
            right_camera_read_data_processed[i] = (right_buffer_index == 0 ? right_camera_read_data_raw[1][i] : right_camera_read_data_raw[0][i]);
        end
    end
    

    localparam TILE_SIZE = 5;
    localparam IMAGE_DEPTH = 16;
    localparam SOSD_DEPTH = 23;
    localparam IMAGE_ROWS = 180;
    localparam IMAGE_COLS = 320;
    localparam OFFSET_CUTOFF = 64;
    localparam OFFSET_DEPTH = $clog2(IMAGE_COLS);
    localparam DISPARITY_BUFFER_DEPTH = SOSD_DEPTH + OFFSET_DEPTH;

    logic [$clog2(IMAGE_COLS) - 1 : 0] disparity_read_index;
    logic [DISPARITY_BUFFER_DEPTH - 1 : 0] disparity_read_value [BATCH_ROWS - 1 : 0];
    logic [$clog2(IMAGE_COLS) - 1 : 0] disparity_write_index;
    logic [DISPARITY_BUFFER_DEPTH - 1 : 0] disparity_write_value [BATCH_ROWS - 1 : 0];
    logic disparity_write_en;

    logic disparity_valid_out;
    logic [$clog2(DISPARITY_IMAGE_WIDTH) - 1 : 0] disparity_offset_out;
    logic disparity_done;

    genvar disp_i;
    for (disp_i=0; disp_i <BATCH_ROWS; disp_i=disp_i+1) begin    
        xilinx_true_dual_port_read_first_1_clock_ram # (
            .RAM_WIDTH(DISPARITY_BUFFER_DEPTH),
            .RAM_DEPTH(IMAGE_COLS),
            .RAM_PERFORMANCE("HIGH_PERFORMANCE")
        ) disparity_buffer (
            .addra(disparity_read_index),  // Port A address bus, width determined from RAM_DEPTH
            .addrb(disparity_write_index),   // Port B address bus, width determined from RAM_DEPTH
            .dina(),                            // Port A RAM input data
            .dinb(disparity_write_value[disp_i]),                           // Port B RAM input data
            .clka(clk_pixel),                  // Clock
            .wea(0),                            // Only enable a write on the address we want to write to
            .web(disparity_write_en),                            // Port B write enable
            .ena(1),            // Port A RAM Enable, for additional power savings, disable port when not in use
            .enb(1),                            // Port B RAM Enable, for additional power savings, disable port when not in use
            .rsta(0),                           // Port A output reset (does not affect memory contents)
            .rstb(0),                           // Port B output reset (does not affect memory contents)
            .regcea(1),                         // Port A output register enable
            .regceb(1),                         // Port B output register enable
            .douta(disparity_read_value[disp_i]),                           // Port A RAM output data
            .doutb()       // Port B RAM output data
        );
    end 
    
    disparity_engine #(
        .TILE_SIZE(TILE_SIZE),
        .IMAGE_DEPTH(IMAGE_DEPTH),
        .SOSD_DEPTH(SOSD_DEPTH),
        .IMAGE_ROWS(IMAGE_ROWS),
        .IMAGE_COLS(IMAGE_COLS),
        .BATCH_ROWS(BATCH_ROWS),
        .OFFSET_CUTOFF(OFFSET_CUTOFF)
    ) disp_eng (
        .clk(clk_pixel),
        .rst(true_rst),
        .trigger(trigger),
        .valid_out(disparity_valid_out),
        .output_offset(disparity_offset_out),
        .done(disparity_done),
        .left_image_buffer_read_index(left_camera_read_address),
        .left_image_buffer_read_data(left_camera_read_data_processed),
        .right_image_buffer_read_index(right_camera_read_address),
        .right_image_buffer_read_data(right_camera_read_data_processed),
        .disparity_read_index(disparity_read_index),
        .disparity_read_value(disparity_read_value),
        .disparity_write_index(disparity_write_index),
        .disparity_write_value(disparity_write_value),
        .disparity_write_en(disparity_write_en),
        .breakout_row_block_left_red(),
        .breakout_left_image_buffer_read_data(),
        .breakout_row_block_right_red(),
        .breakout_right_image_buffer_read_data(),
        .breakout_row_block_abs_diff_red(),
        .breakout_row_block_sq_diff_red(),
        .breakout_row_block_rgb_diff_accum(),
        .breakout_row_block_row_accum_first(),
        .breakout_row_block_row_accum_last(),
        .breakout_row_block_col_accum_first(),
        .breakout_row_block_col_accum_last(),
        .breakout_cur_disparity_data(),
        .breakout_new_disparity_data()
    );

    localparam IMAGE_SIZE = IMAGE_COLS * IMAGE_ROWS;
    localparam LOG_IMAGE_SIZE = $clog2(IMAGE_SIZE);

    logic [$clog2(IMAGE_COLS) - 1 : 0] disparity_frame_write_hcount;
    logic [$clog2(IMAGE_ROWS) - 1 : 0] disparity_frame_write_vcount;
    logic [LOG_IMAGE_SIZE - 1 : 0] disparity_frame_write_addr;
    logic [OFFSET_DEPTH - 1 : 0] disparity_frame_write_value;
    logic                       disparity_frame_write_en;

    logic [1:0] bypass;
    assign bypass = 2'b00;

    always_comb begin
        case (bypass)
            2'b00: begin 
                disparity_frame_write_value = disparity_offset_out;
                disparity_frame_write_en = disparity_valid_out;
            end
            2'b01 : begin 
                disparity_frame_write_value = {left_breakout_pixel[10:5], 2'b0};
                disparity_frame_write_en = left_breakout_valid;
            end
            2'b10 : begin 
                disparity_frame_write_value = {right_breakout_pixel[10:5], 2'b0};
                disparity_frame_write_en = right_breakout_valid;
            end 
        endcase
    end

    always_ff @(posedge clk_pixel) begin
        if (true_rst) begin 
            disparity_frame_write_hcount <= 0;
            disparity_frame_write_vcount <= 0;
        end else begin 
            if (bypass == 2'b01) begin 
                disparity_frame_write_hcount <= left_breakout_hcount;
                disparity_frame_write_vcount <= left_breakout_vcount;
            end else if (bypass == 2'b10) begin
                disparity_frame_write_hcount <= right_breakout_hcount;
                disparity_frame_write_vcount <= right_breakout_vcount;
            end else begin 
                if (disparity_valid_out) begin 
                    if (disparity_frame_write_hcount + 1 == IMAGE_COLS) begin
                        disparity_frame_write_hcount <= 0;
                        if (disparity_frame_write_vcount + 1 == IMAGE_ROWS) begin 
                            disparity_frame_write_vcount <= 0;
                        end else begin 
                            disparity_frame_write_vcount <= disparity_frame_write_vcount + 1;
                        end
                    end else begin 
                        disparity_frame_write_hcount <= disparity_frame_write_hcount + 1;
                        disparity_frame_write_vcount <= disparity_frame_write_vcount;
                    end
                end else begin 
                    disparity_frame_write_hcount <= 0;
                    disparity_frame_write_vcount <= 0;
                end
            end
        end
    end
    

    xilinx_true_dual_port_read_first_1_clock_ram # (
            .RAM_WIDTH(OFFSET_DEPTH),
            .RAM_DEPTH(IMAGE_SIZE),
            .RAM_PERFORMANCE("HIGH_PERFORMANCE"),
            .INIT_FILE("disp_init.mem")
    ) disparity_frame_buffer (
        .addra(disparity_frame_write_addr),  // Port A address bus, width determined from RAM_DEPTH
        .addrb(disparity_frame_read_addr),   // Port B address bus, width determined from RAM_DEPTH
        .dina(disparity_frame_write_value),                            // Port A RAM input data
        .dinb(),                           // Port B RAM input data
        .clka(clk_pixel),                  // Clock
        .wea(disparity_frame_write_en),                            // Only enable a write on the address we want to write to
        .web(0),                            // Port B write enable
        .ena(1),            // Port A RAM Enable, for additional power savings, disable port when not in use
        .enb(1),                            // Port B RAM Enable, for additional power savings, disable port when not in use
        .rsta(0),                           // Port A output reset (does not affect memory contents)
        .rstb(0),                           // Port B output reset (does not affect memory contents)
        .regcea(1),                         // Port A output register enable
        .regceb(1),                         // Port B output register enable
        .douta(),                           // Port A RAM output data
        .doutb(disparity_frame_read_value)       // Port B RAM output data
    );

     // video signal generator signals
    logic           h_sync_hdmi;
    logic           v_sync_hdmi;
    logic [10:0]    h_count_hdmi;
    logic [9:0]     v_count_hdmi;
    logic           active_draw_hdmi;
    logic           new_frame_hdmi;
    logic [5:0]     frame_count_hdmi;

    // HDMI video signal generator
    video_sig_gen  #(
        .ACTIVE_H_PIXELS(RAW_IMAGE_WIDTH),
        .ACTIVE_LINES(RAW_IMAGE_HEIGHT)
    ) vsg
    (
        .pixel_clk_in(clk_pixel),
        .rst_in(true_rst),
        .hcount_out(h_count_hdmi),
        .vcount_out(v_count_hdmi),
        .vs_out(v_sync_hdmi),
        .hs_out(h_sync_hdmi),
        .nf_out(new_frame_hdmi),
        .ad_out(active_draw_hdmi),
        .fc_out(frame_count_hdmi)
    );

    logic [LOG_IMAGE_SIZE - 1 : 0] disparity_frame_read_addr;
    logic [OFFSET_DEPTH - 1 : 0] disparity_frame_read_value;
    always_comb begin 
        disparity_frame_write_addr = (processed_buffer_index * BATCH_ROWS + disparity_frame_write_vcount) * IMAGE_COLS + disparity_frame_write_hcount;
        disparity_frame_read_addr = (v_count_hdmi >> 2) * IMAGE_COLS + (h_count_hdmi >> 2);
    end


    logic [7:0]     red,green,blue;
    // assign red = {disparity_frame_read_value[1:0], 6'b0};
    // assign green = {disparity_frame_read_value[4:2], 5'b0};
    // assign blue = {disparity_frame_read_value[7:5], 5'b0};

    logic [7:0] disp_hdmi_val;
    assign disp_hdmi_val = (disparity_frame_read_value >= (1 << 6) ? 255 : (disparity_frame_read_value << 2));

    assign red = disparity_frame_read_value << 2;
    assign green = disparity_frame_read_value << 2;
    assign blue = disparity_frame_read_value << 2;

    // HDMI Output: just like before!

    logic [9:0] tmds_10b [0:2]; //output of each TMDS encoder!
    logic       tmds_signal [2:0]; //output of each TMDS serializer!

    //three tmds_encoders (blue, green, red)
    //note green should have no control signal like red
    //the blue channel DOES carry the two sync signals:
    //  * control[0] = horizontal sync signal
    //  * control[1] = vertical sync signal

    tmds_encoder tmds_red(
        .clk_in(clk_pixel),
        .rst_in(true_rst),
        .data_in(red),
        .control_in(2'b0),  
        .ve_in(active_draw_hdmi),
        .tmds_out(tmds_10b[2])
    );
    tmds_encoder tmds_green(
        .clk_in(clk_pixel),
        .rst_in(true_rst),
        .data_in(green),
        .control_in(2'b0),
        .ve_in(active_draw_hdmi),
        .tmds_out(tmds_10b[1])
    );
    tmds_encoder tmds_blue(
        .clk_in(clk_pixel),
        .rst_in(true_rst),
        .data_in(blue),
        .control_in({v_sync_hdmi,h_sync_hdmi}),
        .ve_in(active_draw_hdmi),
        .tmds_out(tmds_10b[0])
    );


    //three tmds_serializers (blue, green, red):
    //MISSING: two more serializers for the green and blue tmds signals.
    tmds_serializer red_ser(
        .clk_pixel_in(clk_pixel),
        .clk_5x_in(clk_5x),
        .rst_in(true_rst),
        .tmds_in(tmds_10b[2]),
        .tmds_out(tmds_signal[2])
    );
    tmds_serializer green_ser(
        .clk_pixel_in(clk_pixel),
        .clk_5x_in(clk_5x),
        .rst_in(true_rst),
        .tmds_in(tmds_10b[1]),
        .tmds_out(tmds_signal[1])
    );
    tmds_serializer blue_ser(
        .clk_pixel_in(clk_pixel),
        .clk_5x_in(clk_5x),
        .rst_in(true_rst),
        .tmds_in(tmds_10b[0]),
        .tmds_out(tmds_signal[0])
    );


    //output buffers generating differential signals:
    //three for the r,g,b signals and one that is at the pixel clock rate
    //the HDMI receivers use recover logic coupled with the control signals asserted
    //during blanking and sync periods to synchronize their faster bit clocks off
    //of the slower pixel clock (so they can recover a clock of about 742.5 MHz from
    //the slower 74.25 MHz clock)
    OBUFDS OBUFDS_blue (.I(tmds_signal[0]), .O(hdmi_tx_p[0]), .OB(hdmi_tx_n[0]));
    OBUFDS OBUFDS_green(.I(tmds_signal[1]), .O(hdmi_tx_p[1]), .OB(hdmi_tx_n[1]));
    OBUFDS OBUFDS_red  (.I(tmds_signal[2]), .O(hdmi_tx_p[2]), .OB(hdmi_tx_n[2]));
    OBUFDS OBUFDS_clock(.I(clk_pixel), .O(hdmi_clk_p), .OB(hdmi_clk_n));


     // Connect outputs to prevent optimization
    assign led[0] = 1;
    assign led[1] = 0;
    assign led[2] = clk_camera_locked;
    assign led[3] = left_buffer_index;
    assign led[4] = right_buffer_index;
    assign led[5] = right_buffer_index;
    assign led[6] = 1;
    assign led[7] = 0;

endmodule