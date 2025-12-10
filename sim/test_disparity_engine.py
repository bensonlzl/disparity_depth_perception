import cocotb
import os
import math
import random
import sys
import logging 
import numpy as np
from pathlib import Path 
from cocotb.triggers import Timer, RisingEdge, FallingEdge, ReadOnly, ClockCycles, First
from cocotb.utils import get_sim_time as gst 
from cocotb.runner import get_runner 
# from vicoco.vivado_runner import get_runner 
from cocotb.clock import Clock 

from disparity_model_gen import *

test_file = os.path.basename(__file__).replace(".py","")

random.seed(12346)
    

TILE_SIZE = 3
IMAGE_DEPTH = 16
SOSD_DEPTH = 32
IMAGE_ROWS = 180
IMAGE_COLS = 320
BATCH_ROWS = 18
DISPARITY_BUFFER_DEPTH = int(SOSD_DEPTH + math.ceil(math.log2(IMAGE_COLS)))
OFFSET_CUTOFF = IMAGE_COLS
SINGLE_IMAGE_RUNTIME = sum((IMAGE_COLS - i) + 2 * TILE_SIZE + 4 + 2 for i in range(0,OFFSET_CUTOFF+1)) + IMAGE_COLS * (BATCH_ROWS + 5) + 50

print(SINGLE_IMAGE_RUNTIME )

import numpy as np
import matplotlib.pyplot as plt


def plot_heatmap(data, title="Heatmap", xlabel="X", ylabel="Y", 
                 cmap="viridis", colorbar=True, figsize=(8, 6), 
                 vmin=None, vmax=None, annot=False, fmt=".2f"):
    
    print("Plotting...")
    # Convert to numpy array if needed
    data = np.array(data)
    
    # Create figure and axis
    fig, ax = plt.subplots(figsize=figsize)
    
    # Create heatmap
    im = ax.imshow(data, cmap=cmap, aspect='auto', vmin=vmin, vmax=vmax)
    
    # Add colorbar if requested
    if colorbar:
        cbar = plt.colorbar(im, ax=ax)
        cbar.ax.set_ylabel('Value', rotation=270, labelpad=15)
    
    # Set labels and title
    ax.set_xlabel(xlabel)
    ax.set_ylabel(ylabel)
    ax.set_title(title)
    
    # Annotate cells with values if requested
    if annot:
        for i in range(data.shape[0]):
            for j in range(data.shape[1]):
                text = ax.text(j, i, format(data[i, j], fmt),
                             ha="center", va="center", color="white" if data[i, j] < (data.max() + data.min()) / 2 else "black")
    
    plt.tight_layout()
    plt.show()
    return fig, ax


def generate_random_offset_images(offset = 5):
    left_image = [
        [encode_rgb565(random.randint(0,31),random.randint(0,63),random.randint(0,31)) for j in range(0,IMAGE_COLS)]
        for i in range(BATCH_ROWS)
    ]
    right_image = [
        left_image[i][5:] + [0 for _ in range(5)]
        for i in range(BATCH_ROWS)
    ]
    return left_image, right_image

def print_dut_state(dut):
    print("\n\nNEW CYCLE!!!!\n\n")

    print("INTERFACE SIGNALS\n")
    print("==================")
    print(f"{dut.valid_out.value=}")
    print(f"{dut.output_offset.value=}")
    print(f"{dut.left_image_buffer_read_index.value=}")
    print(f"{dut.right_image_buffer_read_index.value=}")
    print(f"{dut.disparity_read_index.value=}")
    print(f"{dut.disparity_write_index.value=}")
    print(f"{dut.disparity_write_value.value=}")
    print(f"{dut.disparity_write_en.value=}")
    print("==================")

    print("\n\n\n")

    print("FSM SIGNALS\n")
    print("==================")
    print(f"{dut.current_offset.value=}")
    print(f"{dut.iteration_limit.value=}")
    print(f"{dut.inner_loop_counter.value=}")
    print("==================")

    print("\n\n\n")


    print("INTERMEDIATE SIGNALS\n")
    print("==================")
    print(f"{dut.row_block_left_red.value=}")
    print(f"{dut.row_block_left_green.value=}")
    print(f"{dut.row_block_left_blue.value=}")
    print(f"{dut.row_block_right_red.value=}")
    print(f"{dut.row_block_right_green.value=}")
    print(f"{dut.row_block_right_blue.value=}")
    print(f"{dut.row_block_abs_diff_red.value=}")
    print(f"{dut.row_block_abs_diff_green.value=}")
    print(f"{dut.row_block_abs_diff_blue.value=}")

    print("")

    print(f"{dut.row_block_sq_diff_red.value=}")
    print(f"{dut.row_block_sq_diff_green.value=}")
    print(f"{dut.row_block_sq_diff_blue.value=}")

    print("")

    print(f"{dut.row_block_rgb_diff_accum.value=}")

    print("")

    print(f"{dut.cur_disparity_data.value=}")
    print(f"{dut.new_disparity_data.value=}")

    print("==================")

    print("\n\n\n")


        
async def reset(dut):
    print(f"{gst("ns")}ns: RESETING")
    dut.rst.value = 1
    await ClockCycles(dut.clk,5)
    dut.rst.value = 0
    print(f"{gst("ns")}ns: RESET COMPLETE")



async def image_buffer_model(clk, address_wire, out_data_wire, done_wire, image):
    # await ClockCycles(clk,5);

    data_pipeline = [
        [0 for _ in range(BATCH_ROWS)], 
        [0 for _ in range(BATCH_ROWS)]
    ]
    while True:
        await FallingEdge(clk)
        col = address_wire.value.integer
        # print(type(out_data_wire))
        # for i in range(BATCH_ROWS):
            # out_data_wire.value[i *9 : (i+1)*9 - 1] = data_pipeline[1][i]
        out_data_wire.value = data_pipeline[1]
        # data_pipeline[1] = data_pipeline[0]
        data_pipeline[1] = [image[row][col] for row in range(0,BATCH_ROWS)][::-1] # reverse! endianness
        # print(f"{col} : {data_pipeline[0]}")

        if done_wire.value == 1:
            return
        
        # print("IMAGE PIPELINE\n")
        # print(f"{data_pipeline=}")
        # print(f"{col=}")


async def disparity_storage_model(clk, read_address_wire, read_data_wire, write_address_wire, write_data_wire, write_enable, done_wire):
    memory_block = [[0 for _ in range(IMAGE_COLS)] for _ in range(BATCH_ROWS)]
    # await ClockCycles(clk,5);

    read_data_pipeline = [
        [0 for _ in range(BATCH_ROWS)], 
        [0 for _ in range(BATCH_ROWS)]
    ]
    write_data_pipeline = [
        [0 for _ in range(BATCH_ROWS)], 
        [0 for _ in range(BATCH_ROWS)]
    ]
    read_address_pipeline = [
        0,0
    ]
    write_address_pipeline = [
        0,0
    ]
    write_enable_pipeline = [
        False, False
    ]
    while True:
        await FallingEdge(clk)

        # for i in range(BATCH_ROWS):
        #     read_data_wire.value[i * DISPARITY_BUFFER_DEPTH : (i+1)*DISPARITY_BUFFER_DEPTH - 1] = read_data_pipeline[1][i]

        read_data_wire.value = read_data_pipeline[1]

        # read_data_pipeline[1] = read_data_pipeline[0]
        read_data_pipeline[1] = [memory_block[row][read_address_wire.value] for row in range(0,BATCH_ROWS)][::-1] # reverse!


        if write_enable_pipeline[1]:
            for row in range(0,BATCH_ROWS):
                memory_block[row][write_address_pipeline[1]] = write_data_pipeline[1][row].integer

        # write_data_pipeline[1] = write_data_pipeline[0]
        # for i in range(BATCH_ROWS):
            # write_data_pipeline[0][i] = write_data_wire.value[i * DISPARITY_BUFFER_DEPTH : (i+1)*DISPARITY_BUFFER_DEPTH - 1]
            # read_data_wire.value[i * DISPARITY_BUFFER_DEPTH : (i+1)*DISPARITY_BUFFER_DEPTH - 1] = read_data_pipeline[1][i]
        write_data_pipeline[1] = write_data_wire.value[::-1] # reverse !

        # write_address_pipeline[1] = write_address_pipeline[0]
        write_address_pipeline[1] = write_address_wire.value.integer

        # write_enable_pipeline[1] = write_enable_pipeline[0]
        write_enable_pipeline[1] = (write_enable.value == 1)

        # print("MEMORY STATE")
        # for row in memory_block:
        #     for v in row:
        #         print(v,end='\t')
        #     print()

        # print(f"{read_data_pipeline=}")
        # print(f"{read_address_pipeline=}")
        # print(f"{write_data_pipeline=}")
        # print(f"{write_address_pipeline=}")
        # print(f"{write_enable_pipeline=}")

        # if done_wire.value == 1:
        #     return


async def model_disparity_engine(dut, done_wire, received_disparity):
    rising_clk_edge = RisingEdge(dut.clk)
    falling_clk_edge = FallingEdge(dut.clk)
    read_only = ReadOnly()

    print(f"{gst("ns")}ns: STARTING DISPARITY ENGINE MODEL")
    # Trigger engine
    

    while True:
        await FallingEdge(dut.clk)
        if dut.valid_out.value == 1:
            received_disparity.append(dut.output_offset.value.integer)

        # if done_wire.value == 1:
        #     return

async def initialize_all_models(
    dut,
    left_img,
    right_img,
    received_disparity
):
    assert np.array(left_img).shape == (BATCH_ROWS, IMAGE_COLS)
    assert np.array(right_img).shape == (BATCH_ROWS, IMAGE_COLS)
    cocotb.start_soon( 
        image_buffer_model(
            dut.clk,
            dut.left_image_buffer_read_index,
            dut.left_image_buffer_read_data,
            dut.done,
            left_img
        )
    )
    cocotb.start_soon( 
        image_buffer_model(
            dut.clk, 
            dut.right_image_buffer_read_index,
            dut.right_image_buffer_read_data,
            dut.done,
            right_img
        )
    )

    cocotb.start_soon( 
        disparity_storage_model(
            dut.clk,
            dut.disparity_read_index,
            dut.disparity_read_value,
            dut.disparity_write_index,
            dut.disparity_write_value,
            dut.disparity_write_en,
            dut.done
        )
    )
    cocotb.start_soon( model_disparity_engine(dut, dut.done, received_disparity))

async def trigger_dut(dut):
    falling_clk_edge = FallingEdge(dut.clk)
    await falling_clk_edge
    dut.trigger.value = 1
    await falling_clk_edge
    dut.trigger.value = 0

# @cocotb.test()
async def disparity_test_simple(dut):
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start(start_high=False))
    # rising_clk_edge = RisingEdge(dut.clk)
    # falling_clk_edge = FallingEdge(dut.clk)
    # read_only = ReadOnly()
    received_disparity = []
    left_img, right_img = generate_random_offset_images()

    await reset(dut)


    await initialize_all_models(
        dut,
        left_img,
        right_img,
        received_disparity
    )

    await reset(dut)


    await trigger_dut(dut)
    await ClockCycles(dut.clk, SINGLE_IMAGE_RUNTIME);

    assert len(received_disparity) == IMAGE_COLS * BATCH_ROWS

    # print(received_disparity)

async def disparity_test_images(dut, image_name):
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start(start_high=False))

    # print(os.getcwd())
    image_dir = f"../../images/{image_name}"
    left_img_name = f"{image_dir}/im0.png"
    right_img_name = f"{image_dir}/im1.png"
    received_disparity = []

    left_img_array, right_img_array, model_disparity_offset, left_final, right_final = display_disparity_offset(
        left_img_filename=left_img_name,
        right_img_filename=right_img_name,
        tile_size=TILE_SIZE,
        OFFSET_CUTOFF=OFFSET_CUTOFF
    )

    # print(model_disparity_offset)

    await reset(dut)

    

    cocotb.start_soon( 
        disparity_storage_model(
            dut.clk,
            dut.disparity_read_index,
            dut.disparity_read_value,
            dut.disparity_write_index,
            dut.disparity_write_value,
            dut.disparity_write_en,
            dut.done
        )
    )
    cocotb.start_soon( model_disparity_engine(dut, dut.done, received_disparity))
    

    # for row_block in range(1):
    for row_block in range(0,int(IMAGE_ROWS / BATCH_ROWS)):
        left_img_block = left_img_array[row_block * BATCH_ROWS : (row_block + 1) * BATCH_ROWS]
        right_img_block = right_img_array[row_block * BATCH_ROWS : (row_block + 1) * BATCH_ROWS]
        cocotb.start_soon( 
            image_buffer_model(
                dut.clk,
                dut.left_image_buffer_read_index,
                dut.left_image_buffer_read_data,
                dut.done,
                left_img_block
            )
        )
        cocotb.start_soon( 
            image_buffer_model(
                dut.clk, 
                dut.right_image_buffer_read_index,
                dut.right_image_buffer_read_data,
                dut.done,
                right_img_block
            )
        )
        await trigger_dut(dut)

        await ClockCycles(dut.clk, SINGLE_IMAGE_RUNTIME)
        # print(f"cycle {row_block} completed")


    received_reshaped = np.reshape(received_disparity, (IMAGE_ROWS,IMAGE_COLS))

    disparity_diff = abs(model_disparity_offset - received_reshaped)

    # Display results
    # fig, axes = plt.subplots(2  , 3, figsize=(16, 9))
    fig, axes = plt.subplots(2  , 2, figsize=(16, 9))
    
    # Show left image
    left_display = np.stack([
        8 * left_final.red_channel.astype(np.int32),
        4 * left_final.green_channel.astype(np.int32),
        8 * left_final.blue_channel.astype(np.int32)
    ], axis=-1)
    axes[0][0].imshow(left_display)
    axes[0][0].set_title('Left Image (320x180)')
    axes[0][0].axis('off')

    right_display = np.stack([
        8 * right_final.red_channel.astype(np.int32),
        4 * right_final.green_channel.astype(np.int32),
        8 * right_final.blue_channel.astype(np.int32)
    ], axis=-1)
    axes[1][0].imshow(right_display)
    axes[1][0].set_title('Right Image (320x180)')
    axes[1][0].axis('off')
    
    im2 = axes[0][1].imshow(model_disparity_offset,  cmap='gray')
    axes[0][1].set_title('Python Disparity')
    plt.colorbar(im2, ax=axes[0][1])

    im3 = axes[1][1].imshow(received_reshaped,  cmap='gray')
    axes[1][1].set_title('Verilog Disparity')
    plt.colorbar(im3, ax=axes[1][1])

    # im4 = axes[0][2].imshow(disparity_diff,  cmap='gray')
    # axes[0][2].set_title('Disparity Diff')
    # plt.colorbar(im4, ax=axes[0][2])
    
    
    plt.tight_layout()
    plt.show()

    # plot_heatmap(
    #     data=disparity_diff,
    #     title="Disparity Diff"
    # )
    # print(received_disparity)
    def rmse(a, b):
        return np.sqrt(np.mean(np.square(a-b)))
    

    rmse_val = rmse(model_disparity_offset,received_reshaped)

    assert rmse_val < 2

    print(f"RMSE: {rmse_val}")





@cocotb.test()
async def disparity_test_artroom1(dut):
    await disparity_test_images(dut,"artroom1")

@cocotb.test()
async def disparity_test_bandsaw1(dut):
    await disparity_test_images(dut,"bandsaw1")

@cocotb.test()
async def disparity_test_chess1(dut):
    await disparity_test_images(dut,"chess1")

@cocotb.test()
async def disparity_test_curule1(dut):
    await disparity_test_images(dut,"curule1")

@cocotb.test()
async def disparity_test_ladder1(dut):
    await disparity_test_images(dut,"ladder1")

@cocotb.test()
async def disparity_test_podium1(dut):
    await disparity_test_images(dut,"podium1")

@cocotb.test()
async def disparity_test_traproom1(dut):
    await disparity_test_images(dut,"traproom1")

def disparity_enginer_runner():
    hdl_toplevel_lang = os.getenv("HDL_TOPLEVEL_LANG","verilog")
    sim = os.getenv("SIM","icarus")
    # sim = os.getenv('SIM','vivado')
    proj_path = Path(__file__).resolve().parent.parent
    sys.path.append(str(proj_path / "sim" / "model"))
    sources = [proj_path / "hdl" / "disparity_engine.sv"]
    hdl_toplevel = "disparity_engine"
    # build_test_args = ["-Wall"]
    build_test_args = []
    parameters = {
        "TILE_SIZE": TILE_SIZE,
        "IMAGE_DEPTH": IMAGE_DEPTH,
        "SOSD_DEPTH": SOSD_DEPTH,
        "IMAGE_ROWS": IMAGE_ROWS,
        "IMAGE_COLS": IMAGE_COLS,
        "BATCH_ROWS": BATCH_ROWS,
        "OFFSET_CUTOFF": OFFSET_CUTOFF
    }
    sys.path.append(str(proj_path / "sim"))
    runner = get_runner(sim)
    runner.build(
        sources=sources,
        hdl_toplevel=hdl_toplevel,
        always=True,
        build_args=build_test_args,
        parameters=parameters,
        timescale = ('1ns','1ps'),
        waves=True
    )
    run_test_args = []
    runner.test(
        hdl_toplevel=hdl_toplevel,
        test_module=test_file,
        test_args=run_test_args,
        waves=True
    )

if __name__ == "__main__":
    disparity_enginer_runner()

    