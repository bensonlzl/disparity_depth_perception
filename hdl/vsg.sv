`default_nettype none

module evt_counter_wrap #(parameter MAX_EVENT = 40000) (
    input wire clk_in,
    input wire rst_in,
    input wire evt_in,
    output logic[$clog2(MAX_EVENT)-1:0] count_out
);
    logic prev_evt_val;
    always_ff @(posedge clk_in) begin
        if (rst_in) begin
            count_out <= 0;
        end else begin 
            if (evt_in) begin
                if (count_out + 1 == MAX_EVENT) begin 
                    count_out <= 0;
                end
                else begin 
                    count_out <= count_out + 1;
                end
            end else begin
                count_out <= count_out;
            end
        end
        prev_evt_val <= evt_in;

    end
endmodule

`default_nettype wire

module counter_with_out_and_tick #(parameter MAX_COUNT=2**32)(     
    input wire clk_in,
    input wire rst_in,
    input wire [$clog2(MAX_COUNT)-1:0] period_in,
    output logic [$clog2(MAX_COUNT)-1:0] count_out,
    output logic tick
);
    
    //your code here

  always_ff @(posedge clk_in) begin 
    if ((rst_in == 1'b1) || (count_out + 1) == period_in) begin
      count_out <= 0;
    end else begin 
      count_out <= count_out + 1;
    end
  end

  always_comb begin
    if (((count_out + 1) == period_in) && rst_in == 1'b0) begin
        tick = 1;
    end else begin
        tick = 0;
    end
  end
endmodule


module video_sig_gen
#(
  parameter ACTIVE_H_PIXELS = 1280,
  parameter H_FRONT_PORCH = 110,
  parameter H_SYNC_WIDTH = 40,
  parameter H_BACK_PORCH = 220,
  parameter ACTIVE_LINES = 720,
  parameter V_FRONT_PORCH = 5,
  parameter V_SYNC_WIDTH = 5,
  parameter V_BACK_PORCH = 20,
  parameter FPS = 60)
(
  input wire pixel_clk_in,
  input wire rst_in,
  output logic [$clog2(TOTAL_PIXELS)-1:0] hcount_out,
  output logic [$clog2(TOTAL_LINES)-1:0] vcount_out,
  output logic vs_out, //vertical sync out
  output logic hs_out, //horizontal sync out
  output logic ad_out,
  output logic nf_out, //single cycle enable signal
  output logic [5:0] fc_out); //frame

  localparam TOTAL_LINES = ACTIVE_LINES + V_FRONT_PORCH + V_SYNC_WIDTH + V_BACK_PORCH; //figure this out
    localparam TOTAL_PIXELS = ACTIVE_H_PIXELS + H_FRONT_PORCH + H_SYNC_WIDTH + H_BACK_PORCH;

    logic [$clog2(TOTAL_PIXELS)-1:0] line_width_var = TOTAL_PIXELS;
    logic [$clog2(TOTAL_LINES)-1:0] line_num_var = TOTAL_LINES;

    logic line_tick;

    counter_with_out_and_tick #(.MAX_COUNT(TOTAL_PIXELS)) horizontal_counter(
        .clk_in(pixel_clk_in),
        .rst_in(rst_in),
        .period_in(line_width_var),
        .count_out(hcount_out),
        .tick(line_tick)
    );

    evt_counter_wrap #(.MAX_EVENT(TOTAL_LINES)) line_counter(
        .clk_in(pixel_clk_in),
        .rst_in(rst_in),
        .evt_in(line_tick),
        .count_out(vcount_out)
    );

    evt_counter_wrap #(.MAX_EVENT(FPS)) frame_counter(
        .clk_in(pixel_clk_in),
        .rst_in(rst_in),
        .evt_in(nf_out),
        .count_out(fc_out)
    );

    always_comb begin 
        if (rst_in) begin
            ad_out = 0;
            vs_out = 0;
            hs_out = 0;
            nf_out = 0;
        end else begin 
            ad_out = ((hcount_out < ACTIVE_H_PIXELS) && (vcount_out < ACTIVE_LINES));
            vs_out = (
                (!(vcount_out < ACTIVE_LINES + V_FRONT_PORCH)) && (vcount_out < ACTIVE_LINES + V_FRONT_PORCH + V_SYNC_WIDTH)
            );
            hs_out = (
                (!(hcount_out < ACTIVE_H_PIXELS + H_FRONT_PORCH)) && (hcount_out < ACTIVE_H_PIXELS + H_FRONT_PORCH + H_SYNC_WIDTH)
            );
            nf_out = ((hcount_out == ACTIVE_H_PIXELS) && (vcount_out == ACTIVE_LINES));
        end
        
    end


  

endmodule
