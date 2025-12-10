module buffered_pixel_reconstruct #(
	 parameter HCOUNT_WIDTH = 11,
	 parameter VCOUNT_WIDTH = 10
)(
    input wire          clk_pixel,
    input wire          clk_camera,
    input wire          rst,
    input wire [7:0]    camera_d,
    input wire          cam_pclk,
    input wire          cam_h_sync,
    input wire          cam_v_sync,
    input wire          clk_camera_locked,
    output logic                    sys_rst_pixel,
    output logic                    sys_rst_camera,
    output logic 					pixel_valid_out,
    output logic [HCOUNT_WIDTH-1:0] pixel_hcount_out,
    output logic [VCOUNT_WIDTH-1:0] pixel_vcount_out,
    output logic [15:0] 			pixel_data_out
);
    // synchronizers to prevent metastability
    logic [7:0]     camera_d_buf [1:0];
    logic           cam_h_sync_buf [1:0];
    logic           cam_v_sync_buf [1:0];
    logic           cam_pclk_buf [1:0];

    logic           sys_rst_camera_buf [1:0];
    logic           sys_rst_pixel_buf [1:0];

    always_ff @(posedge clk_pixel )begin
        sys_rst_pixel_buf <= {rst, sys_rst_pixel_buf[1]};
    end
    assign sys_rst_pixel = sys_rst_pixel_buf[0];

    always_ff @(posedge clk_camera) begin
        camera_d_buf <= {camera_d, camera_d_buf[1]};
        cam_pclk_buf <= {cam_pclk, cam_pclk_buf[1]};
        cam_h_sync_buf <= {cam_h_sync, cam_h_sync_buf[1]};
        cam_v_sync_buf <= {cam_v_sync, cam_v_sync_buf[1]};
        sys_rst_camera_buf <= {rst, sys_rst_camera_buf[1]};
    end

    assign sys_rst_camera = sys_rst_camera_buf[0] || !clk_camera_locked;
    // assign sys_rst_camera =  !clk_camera_locked;

    
    pixel_reconstruct pix_recon (
        .clk_in(clk_camera),
        .rst_in(sys_rst_camera),
        .camera_pclk_in(cam_pclk_buf[0]),
        .camera_hs_in(cam_h_sync_buf[0]),
        .camera_vs_in(cam_v_sync_buf[0]),
        .camera_data_in(camera_d_buf[0]),
        .pixel_valid_out(pixel_valid_out),
        .pixel_hcount_out(pixel_hcount_out),
        .pixel_vcount_out(pixel_vcount_out),
        .pixel_data_out(pixel_data_out)
    );

endmodule