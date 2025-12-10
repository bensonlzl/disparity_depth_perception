module camera_controller #(
    parameter int RAW_IMAGE_WIDTH = 1280,
    parameter int RAW_IMAGE_HEIGHT = 720,
    parameter int DISPARITY_IMAGE_WIDTH = 320,
    parameter int DISPARITY_IMAGE_HEIGHT = 180
)(
    input wire                              clk_100mhz,
    input wire                              clk_camera,
    input wire                              rst,
    input wire                              force_cam_init,
    input wire [7:0]                        camera_d, // 8 parallel data wires
    output logic                            cam_xclk, // XC driving camera
    input wire                              cam_h_sync, // camera h_sync wire
    input wire                              cam_v_sync, // camera v_sync wire
    input wire                              cam_pclk, // camera pixel clock
    inout wire                              i2c_scl, // i2c inout clock
    inout wire                              i2c_sda, // i2c inout data
    input wire                              clk_pixel,
    input wire                              clk_xc,
    input wire                              clk_camera_locked,
    output logic [LOG_BATCH_ROWS - 1: 0]    camera_write_index,
    output logic [BUFFER_DEPTH - 1: 0]      camera_write_address,
    output logic [PIXEL_DEPTH - 1 : 0]      camera_write_data,
    output logic [LOG_NUM_BUFFERS - 1 : 0]  buffer_index_raw,
    output logic                            buffer_index,
    output logic [$clog2(RAW_IMAGE_HEIGHT) - 1 : 0]         breakout_cdc_v_count,
    output logic [$clog2(RAW_IMAGE_WIDTH) - 1 : 0]          breakout_cdc_h_count,
    output logic [PIXEL_DEPTH - 1 : 0]                      breakout_cdc_pixel,
    output logic                                            breakout_cdc_valid,
    output logic [$clog2(RAW_IMAGE_HEIGHT) - 1 : 0]         breakout_f0_v_count,
    output logic [$clog2(RAW_IMAGE_WIDTH) - 1 : 0]          breakout_f0_h_count,
    output logic [PIXEL_DEPTH - 1 : 0]                      breakout_f0_pixel,
    output logic                                            breakout_f0_valid,
    output logic [$clog2(RAW_IMAGE_HEIGHT) - 1 : 0]         breakout_ds0_v_count,
    output logic [$clog2(RAW_IMAGE_WIDTH) - 1 : 0]          breakout_ds0_h_count,
    output logic [PIXEL_DEPTH - 1 : 0]                      breakout_ds0_pixel,
    output logic                                            breakout_ds0_valid,
    output logic [$clog2(RAW_IMAGE_HEIGHT) - 1 : 0]         breakout_f1_v_count,
    output logic [$clog2(RAW_IMAGE_WIDTH) - 1 : 0]          breakout_f1_h_count,
    output logic [PIXEL_DEPTH - 1 : 0]                      breakout_f1_pixel,
    output logic                                            breakout_f1_valid,
    output logic [$clog2(DISPARITY_IMAGE_HEIGHT) - 1 : 0]    breakout_ds1_v_count,
    output logic [$clog2(DISPARITY_IMAGE_WIDTH) - 1 : 0]     breakout_ds1_h_count,
    output logic [PIXEL_DEPTH - 1 : 0]                     breakout_ds1_pixel,
    output logic                                           breakout_ds1_valid
);

    localparam BATCH_ROWS = 18;
    // localparam RAW_IMAGE_WIDTH = 1280;
    // localparam RAW_IMAGE_HEIGHT = 720;

    localparam LOG_BATCH_ROWS = $clog2(2 * BATCH_ROWS);
    localparam BUFFER_DEPTH = $clog2(DISPARITY_IMAGE_WIDTH);
    localparam PIXEL_DEPTH = 16;


    localparam DOWNSAMPLED_1_IMAGE_WIDTH = RAW_IMAGE_WIDTH / 2;
    localparam DOWNSAMPLED_1_IMAGE_HEIGHT = RAW_IMAGE_HEIGHT / 2;

    localparam DOWNSAMPLED_2_IMAGE_WIDTH = DOWNSAMPLED_1_IMAGE_WIDTH / 2;
    localparam DOWNSAMPLED_2_IMAGE_HEIGHT = DOWNSAMPLED_1_IMAGE_HEIGHT / 2;

    localparam NUM_BUFFERS = DISPARITY_IMAGE_HEIGHT / BATCH_ROWS;
    localparam LOG_NUM_BUFFERS = $clog2(NUM_BUFFERS);

    // localparam DISPARITY_IMAGE_WIDTH = DOWNSAMPLED_2_IMAGE_WIDTH;
    // localparam DISPARITY_IMAGE_HEIGHT = DOWNSAMPLED_2_IMAGE_HEIGHT;
    
    logic          sys_rst_pixel;
    logic          sys_rst_camera;

    // ** Handling input from the camera **

    logic [10:0]    camera_h_count;
    logic [9:0]     camera_v_count;
    logic [15:0]    camera_pixel;
    logic           camera_valid;

    assign cam_xclk = clk_xc;


    buffered_pixel_reconstruct bp_recon (
        .clk_pixel(clk_pixel),
        .clk_camera(clk_camera),
        .rst(rst),
        .camera_d(camera_d),
        .cam_pclk(cam_pclk),
        .cam_h_sync(cam_h_sync),
        .cam_v_sync(cam_v_sync),
        .clk_camera_locked(clk_camera_locked),
        .sys_rst_pixel(sys_rst_pixel),
        .sys_rst_camera(sys_rst_camera),
        .pixel_valid_out(camera_valid),
        .pixel_hcount_out(camera_h_count),
        .pixel_vcount_out(camera_v_count),
        .pixel_data_out(camera_pixel)
    );

    // FIFOs for clock domain crossing

    logic           empty;
    logic           cdc_valid;
    logic [15:0]    cdc_pixel;
    logic [10:0]    cdc_h_count;
    logic [9:0]     cdc_v_count;


    xpm_fifo_async #(
       .CASCADE_HEIGHT(0),            // DECIMAL
       .CDC_SYNC_STAGES(2),           // DECIMAL
       .DOUT_RESET_VALUE("0"),        // String
       .ECC_MODE("no_ecc"),           // String
       .EN_SIM_ASSERT_ERR("warning"), // String
       .FIFO_MEMORY_TYPE("auto"),     // String
       .FIFO_READ_LATENCY(1),         // DECIMAL
       .FIFO_WRITE_DEPTH(64),       // DECIMAL
       .FULL_RESET_VALUE(0),          // DECIMAL
       .PROG_EMPTY_THRESH(10),        // DECIMAL
       .PROG_FULL_THRESH(10),         // DECIMAL
       .RD_DATA_COUNT_WIDTH(1),       // DECIMAL
       .READ_DATA_WIDTH(37),          // DECIMAL
       .READ_MODE("std"),             // String
       .RELATED_CLOCKS(0),            // DECIMAL
       .SIM_ASSERT_CHK(0),            // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
       .USE_ADV_FEATURES("0707"),     // String
       .WAKEUP_TIME(0),               // DECIMAL
       .WRITE_DATA_WIDTH(37),         // DECIMAL
       .WR_DATA_COUNT_WIDTH(1)        // DECIMAL
    )
    cdc_fifo (
        .wr_clk(clk_camera),
        .full(),
        .din({camera_h_count, camera_v_count, camera_pixel}),
        .wr_en(camera_valid),
        .rd_clk(clk_pixel),
        .empty(empty),
        .dout({cdc_h_count, cdc_v_count, cdc_pixel}),
        .rd_en(1) //always read
    );

    assign cdc_valid = ~empty; //watch when empty. Ready immediately if something there


    //----
    //Filter 0: 1280x720 convolution of gaussian blur
    logic [10:0]        f0_h_count;  //h_count from filter0 module
    logic [9:0]         f0_v_count; //v_count from filter0 module
    logic [15:0]        f0_pixel; //pixel data from filter0 module
    logic               f0_valid; //valid signals for filter0 module
    //full resolution filter
    filter #(.K_SELECT(1),.HRES(RAW_IMAGE_WIDTH),.VRES(RAW_IMAGE_HEIGHT)) filter0(
        .clk_in(clk_pixel),
        .rst_in(sys_rst_pixel),
        .data_valid_in(cdc_valid),
        .pixel_data_in(cdc_pixel),
        .hcount_in(cdc_h_count),
        .vcount_in(cdc_v_count),
        .data_valid_out(f0_valid),
        .pixel_data_out(f0_pixel),
        .hcount_out(f0_h_count),
        .vcount_out(f0_v_count)
    );

    //----
    //A line buffer that, in conjunction with the control signal will down sample
    //the camera (or f0 filter) values from 1280x720 to 640x360
    //in reality we could get by without this, but it does make things a little easier
    //and we've also added it since it gives us a means of testing the line buffer
    //design outside of the filter.

    //----
    logic [10:0]        ds0_h_count;  //h_count to filter modules
    logic [9:0]         ds0_v_count; //v_count to filter modules
    logic [15:0]        ds0_pixel; //pixel data to filter modules
    logic               ds0_valid; //valid signals to filter modules
    logic [2:0][15:0]   ds0_buffs; //grab output of down sample line buffer
    logic               ds0_control; //controlling when to write (every second pixel and line)
    
    assign ds0_control = f0_valid&&(f0_h_count[0]==1'b0)&&(f0_v_count[0]==1'b0);
    line_buffer #(.HRES(DOWNSAMPLED_1_IMAGE_WIDTH), .VRES(DOWNSAMPLED_1_IMAGE_HEIGHT)) ds_lbuff0 (
        .clk_in(clk_pixel),
        .rst_in(sys_rst_pixel),
        .data_valid_in(ds0_control),
        .pixel_data_in(f0_pixel),
        .hcount_in(f0_h_count[10:1]),
        .vcount_in(f0_v_count[9:1]),
        .data_valid_out(ds0_valid),
        .line_buffer_out(ds0_buffs),
        .hcount_out(ds0_h_count),
        .vcount_out(ds0_v_count)
    );

    assign ds0_pixel = ds0_buffs[1]; //pass on only the middle one.

    //----
    //Filter 0: 640x360 convolution of gaussian blur
    logic [10:0]        f1_h_count;  //h_count from filter0 module
    logic [9:0]         f1_v_count; //v_count from filter0 module
    logic [15:0]        f1_pixel; //pixel data from filter0 module
    logic               f1_valid; //valid signals for filter0 module
    //full resolution filter
    filter #(.K_SELECT(1),.HRES(DOWNSAMPLED_1_IMAGE_WIDTH),.VRES(DOWNSAMPLED_1_IMAGE_HEIGHT)) filter1(
        .clk_in(clk_pixel),
        .rst_in(sys_rst_pixel),
        .data_valid_in(ds0_valid),
        .pixel_data_in(ds0_pixel),
        .hcount_in(ds0_h_count),
        .vcount_in(ds0_v_count),
        .data_valid_out(f1_valid),
        .pixel_data_out(f1_pixel),
        .hcount_out(f1_h_count),
        .vcount_out(f1_v_count)
    );

    logic [10:0]        ds1_h_count;  //h_count to filter modules
    logic [9:0]         ds1_v_count; //v_count to filter modules
    logic [15:0]        ds1_pixel; //pixel data to filter modules
    logic               ds1_valid; //valid signals to filter modules
    logic [2:0][15:0]   ds1_buffs; //grab output of down sample line buffer
    logic               ds1_control; //controlling when to write (every second pixel and line)
    
    assign ds1_control = f1_valid&&(f1_h_count[0]==1'b0)&&(f1_v_count[0]==1'b0);
    line_buffer #(.HRES(DOWNSAMPLED_2_IMAGE_WIDTH), .VRES(DOWNSAMPLED_2_IMAGE_HEIGHT)) ds_lbuff1 (
        .clk_in(clk_pixel),
        .rst_in(sys_rst_pixel),
        .data_valid_in(ds1_control),
        .pixel_data_in(f1_pixel),
        .hcount_in(f1_h_count[10:1]),
        .vcount_in(f1_v_count[9:1]),
        .data_valid_out(ds1_valid),
        .line_buffer_out(ds1_buffs),
        .hcount_out(ds1_h_count),
        .vcount_out(ds1_v_count)
    );

    assign ds1_pixel = ds1_buffs[1]; //pass on only the middle one. The final pixel!


    always_comb begin
        camera_write_address = ds1_h_count;
        camera_write_index = ds1_v_count % BATCH_ROWS;
        buffer_index = (ds1_v_count / BATCH_ROWS) % 2;
        buffer_index_raw = (ds1_v_count / BATCH_ROWS);
        camera_write_data = ds1_pixel;
    end

    always_comb begin 
        breakout_ds1_v_count = ds1_v_count;
        breakout_ds1_h_count = ds1_h_count;
        breakout_ds1_pixel = ds1_pixel;
        breakout_ds1_valid = ds1_valid;
        breakout_cdc_v_count = cdc_v_count;
        breakout_cdc_h_count = cdc_h_count;
        breakout_cdc_pixel = cdc_pixel;
        breakout_cdc_valid = cdc_valid;
    end



    // Nothing To Touch Down Here:
    // register writes to the camera

    // The OV5640 has an I2C bus connected to the board, which is used
    // for setting all the hardware settings (gain, white balance,
    // compression, image quality, etc) needed to start the camera up.
    // We've taken care of setting these all these values for you:
    // "rom.mem" holds a sequence of bytes to be sent over I2C to get
    // the camera up and running, and we've written a design that sends
    // them just after a reset completes.

    // If the camera is not giving data, press your reset button.

    logic  busy, bus_active;
    logic  cr_init_valid, cr_init_ready;

    logic request_config;
    logic sent_config;

    localparam DELAY_CLOCK_CYCLES = 2_000_000 * 1;
    logic [$clog2(DELAY_CLOCK_CYCLES):0] count_delay;

    always_ff @(posedge clk_camera) begin
        if (sys_rst_camera || force_cam_init) begin
            request_config <= 1'b0;
            cr_init_valid  <= 1'b0;
            count_delay <= 'b0;
            sent_config <= 1'b0;
        end else begin
            if (sent_config == 1'b0) begin 
                request_config <= 1'b1;
                sent_config <= 1'b1;
            end
            if (request_config) begin
                if (count_delay >= DELAY_CLOCK_CYCLES) begin
                    cr_init_valid  <= 1'b1;
                    request_config <= 1'b0;
                    count_delay <= 'b0;
                end else begin
                    count_delay <= count_delay + 1;
                end
            end else if (cr_init_valid && cr_init_ready) begin
                cr_init_valid <= 1'b0;
                count_delay <= 'b0;
            end
        end
    end

    logic [23:0] bram_dout;
    logic [7:0]  bram_addr;

    // ROM holding pre-built camera settings to send
    xilinx_single_port_ram_read_first
    #(
        .RAM_WIDTH(24),
        .RAM_DEPTH(256),
        .RAM_PERFORMANCE("HIGH_PERFORMANCE"),
        .INIT_FILE("rom_1280x720.mem")
    ) registers
    (
        .addra(bram_addr),     // Address bus, width determined from RAM_DEPTH
        .dina(24'b0),          // RAM input data, width determined from RAM_WIDTH
        .clka(clk_camera),     // Clock
        .wea(1'b0),            // Write enable
        .ena(1'b1),            // RAM Enable, for additional power savings, disable port when not in use
        .rsta(sys_rst_camera), // Output reset (does not affect memory contents)
        .regcea(1'b1),         // Output register enable
        .douta(bram_dout)      // RAM output data, width determined from RAM_WIDTH
    );

    logic [23:0] registers_dout;
    logic [7:0]  registers_addr;
    assign registers_dout = bram_dout;
    assign bram_addr = registers_addr;

    logic       con_scl_i, con_scl_o, con_scl_t;
    logic       con_sda_i, con_sda_o, con_sda_t;

    // NOTE these also have pullup specified in the xdc file!
    // access our inouts properly as tri-state pins
    IOBUF IOBUF_scl (.I(con_scl_o), .IO(i2c_scl), .O(con_scl_i), .T(con_scl_t) );
    IOBUF IOBUF_sda (.I(con_sda_o), .IO(i2c_sda), .O(con_sda_i), .T(con_sda_t) );

    // provided module to send data BRAM -> I2C
    camera_registers crw
    (   .clk_in(clk_camera),
        .rst_in(sys_rst_camera),
        .init_valid(cr_init_valid),
        .init_ready(cr_init_ready),
        .scl_i(con_scl_i),
        .scl_o(con_scl_o),
        .scl_t(con_scl_t),
        .sda_i(con_sda_i),
        .sda_o(con_sda_o),
        .sda_t(con_sda_t),
        .bram_dout(registers_dout),
        .bram_addr(registers_addr)
    );
endmodule