import numpy as np
from PIL import Image
import matplotlib.pyplot as plt

def encode_rgb565(r, g, b):
    assert r < 32
    assert g < 64
    assert b < 32
    return (r % 32) + ((g % 64) << 5) + ((b % 32) << 11)

class RGB565Image:
    """
    This class should contain a single RGB image in 565 resolution
    Class variables should include
    - image_height
    - image_width
    - red_channel
    - green_channel
    - blue_channel

    The datatype in each channel should be a numpy int32
    """
    def __init__(self, height: int, width: int):
        self.image_height = height
        self.image_width = width
        self.red_channel = np.zeros((height, width), dtype=np.int32)
        self.green_channel = np.zeros((height, width), dtype=np.int32)
        self.blue_channel = np.zeros((height, width), dtype=np.int32)

    def to_python_array(self):
        return [
            [encode_rgb565(
                int(self.red_channel[i][j]),
                int(self.green_channel[i][j]),
                int(self.blue_channel[i][j]),
            ) for j in range(self.image_width)]
            for i in range(self.image_height)
        ]

def single_channel_gaussian_blur_3x3(image_channel):
    kernel = np.array([
        [1, 2, 1],
        [2, 4, 2],
        [1, 2, 1]
    ], dtype=np.int32)
     
    padded = np.pad(image_channel.astype(np.int32), 1, mode='constant', constant_values=0)
    res = np.zeros(image_channel.shape)

    for i in range(image_channel.shape[0]):
        for j in range(image_channel.shape[1]):
            # Extract 3x3 window
            window = padded[i:i+3, j:j+3]
            
            # Multiply by kernel, sum, divide by 16, floor
            res[i, j] = np.floor(np.sum(window * kernel) / 16).astype(np.int32)
    
    return res

def single_channel_downsmaple(image_channel, row_down, col_down):
    return image_channel[::row_down, ::col_down]

def single_channel_downsmaple_2x2(image_channel):
    return single_channel_downsmaple(image_channel,2,2)

def single_channel_on_rgb_image(rgb565_image : RGB565Image, filter) -> RGB565Image:
    new_red_channel = filter(rgb565_image.red_channel)
    new_green_channel = filter(rgb565_image.green_channel)
    new_blue_channel = filter(rgb565_image.blue_channel)

    result = RGB565Image(new_red_channel.shape[0], new_red_channel.shape[1])
    result.red_channel = new_red_channel
    result.green_channel = new_green_channel
    result.blue_channel = new_blue_channel

    return result



def gaussian_blur_3x3(rgb565_image : RGB565Image) -> RGB565Image:
    """
    Perform a 3x3  blue of the image with the following kernel (6.2050 kernel)
    with 0 padding on the outside of the image.

    [
        [1/16, 2/16, 1/16],
        [2/16, 4/16, 2/16],
        [1/16, 2/16, 1/16]
    ]

    This should be done by multiplying by the numerators, then dividing by 16
    and taking the floor of the result.

    The resulting image should have the same size as the original
    """
    return single_channel_on_rgb_image(rgb565_image,single_channel_gaussian_blur_3x3)
    

def downsample_2x2(rgb565_image : RGB565Image) -> RGB565Image:
    """
    Perform a 2x2 downsample of the image. 
    Just take even index pixels (0-indexed) for both dimensions 

    The resulting image should have half the size of the original in each dimensionj
    """
    return single_channel_on_rgb_image(rgb565_image,single_channel_downsmaple_2x2)


def compute_disparity_pipeline(rgb565_image_left : RGB565Image, rgb565_image_right : RGB565Image, tile_size = 3, OFFSET_CUTOFF = 320):
    """
    Computes the disparity at every point in the image in a tile_size x tile_size area with the top left pixel 
    """
    NUM_DSP = 90
    NUM_ROWS_PARALLEL = 30
    NUM_ROWS_WRITE = NUM_ROWS_PARALLEL - tile_size

    # OFFSET_CUTOFF = 320

    num_multiplies = 0

    # assert rgb565_image_left.image_height == 180
    # assert rgb565_image_left.image_width == 320
    # assert rgb565_image_right.image_height == 180
    # assert rgb565_image_right.image_width == 320
    disparity_sosd = np.zeros((rgb565_image_left.image_height,rgb565_image_left.image_width),np.int32)      # global image
    disparity_offset = np.zeros((rgb565_image_left.image_height,rgb565_image_left.image_width),np.int32)    # global offset

    disparity_sosd_buffer = np.zeros((NUM_ROWS_PARALLEL,rgb565_image_left.image_width),np.int32) # NUM_ROWS_PARALLEL separate BRAMs
    disparity_offset_buffer = np.zeros((NUM_ROWS_PARALLEL,rgb565_image_left.image_width),np.int32) # NUM_ROWS_PARALLEL separate BRAMs

    num_row_blocks = int(rgb565_image_left.image_height // NUM_ROWS_PARALLEL)

    for row_block in range(0,num_row_blocks): 

        # print(f"Processing {row_block=}")
        # row block 0 -> [0,29], row block 1 -> [30,59], ...
        for offset in range(0,min(rgb565_image_left.image_width,OFFSET_CUTOFF)):
            # print(f"Processing {offset=}")

            # for col in range(0,rgb565_image_left.image_height):

            # set up pipeline variables
            row_block_abs_diff_red = np.zeros((NUM_ROWS_PARALLEL,),np.int32)
            row_block_abs_diff_green = np.zeros((NUM_ROWS_PARALLEL,),np.int32)
            row_block_abs_diff_blue = np.zeros((NUM_ROWS_PARALLEL,),np.int32)
            row_block_sq_diff_red = np.zeros((NUM_ROWS_PARALLEL,),np.int32)
            row_block_sq_diff_green = np.zeros((NUM_ROWS_PARALLEL,),np.int32)
            row_block_sq_diff_blue = np.zeros((NUM_ROWS_PARALLEL,),np.int32)
            row_block_sq_diff_accum = np.zeros((NUM_ROWS_PARALLEL,),np.int32)
            row_block_accumulators = [np.zeros((NUM_ROWS_PARALLEL,),np.int32) for i in range(0,tile_size)]

            row_block_vertical_accumulators =  [np.zeros((NUM_ROWS_PARALLEL,),np.int32) for i in range(0,tile_size)]

            for row_pipeline in range(0,rgb565_image_left.image_width-offset + 2 * tile_size + 3):
                # Backwards to deal with hardware sequential logic

                # Stage 2 * tile_size + 3: Update disparity buffers
                if (row_pipeline >= 2 * tile_size + 3):
                    update_col_index = row_pipeline - (2 * tile_size + 3)
                    for update_row_index in range(0,NUM_ROWS_PARALLEL):

                        cur_sosd_value = row_block_vertical_accumulators[tile_size-1][update_row_index]
                        old_sosd_value = disparity_sosd_buffer[update_row_index][update_col_index]
                        # print(f"Writing to {row_block=}, {offset=}, {row_pipeline=}, {update_row_index=}. {cur_sosd_value=}")
                        if (offset == 0 or cur_sosd_value < old_sosd_value):
                            disparity_sosd_buffer[update_row_index][update_col_index] = cur_sosd_value
                            disparity_offset_buffer[update_row_index][update_col_index] = offset

                # Stage tile_size + 3 to 2 * tile_size + 2: Accumulate over tiles in a column
                # for v_row_index in range(0,NUM_ROWS_PARALLEL-tile_size):
                #     row_block_vertical_accumulators[v_row_index] = 0
                #     for col_accumulate in (0,tile_size-1): # if tile size is 3, this should be doable in one clock cycle
                #         row_block_vertical_accumulators[v_row_index] += row_block_accumulators[tile_size-1][v_row_index + col_accumulate]
                for i in range(0,tile_size-1):
                    accumulator_index = tile_size - i - 1
                    for v_col_index in range(0,NUM_ROWS_PARALLEL-1): 
                        row_block_vertical_accumulators[accumulator_index][v_col_index] = row_block_vertical_accumulators[accumulator_index-1][v_col_index] + row_block_vertical_accumulators[accumulator_index-1][v_col_index+1] 
                    row_block_vertical_accumulators[accumulator_index][NUM_ROWS_PARALLEL-1] = row_block_vertical_accumulators[accumulator_index-1][NUM_ROWS_PARALLEL-1];
                row_block_vertical_accumulators[0] = row_block_accumulators[tile_size-1]


                # Stage 3 to tile_size + 2: Accumulate across tiles in a row
                for i in range(0,tile_size-1):
                    accumulator_index = tile_size - i - 1
                    row_block_accumulators[accumulator_index] = row_block_accumulators[accumulator_index-1] + row_block_sq_diff_accum
                row_block_accumulators[0] = row_block_sq_diff_accum

                # Stage 2: Accumulate across RGB
                row_block_sq_diff_accum = row_block_sq_diff_red + row_block_sq_diff_green + row_block_sq_diff_blue

                # Stage 1: Squared diff
                row_block_sq_diff_red = row_block_abs_diff_red * row_block_abs_diff_red
                row_block_sq_diff_green = row_block_abs_diff_green * row_block_abs_diff_green
                row_block_sq_diff_blue = row_block_abs_diff_blue * row_block_abs_diff_blue

                num_multiplies += 3 * row_block_sq_diff_red.size

                # Stage 0: Absolute diff
                if (row_pipeline < rgb565_image_left.image_width-offset):
                    row_block_abs_diff_red = abs(
                        2 * rgb565_image_left.red_channel[NUM_ROWS_PARALLEL * row_block : NUM_ROWS_PARALLEL * (row_block  + 1), row_pipeline + offset] -
                        2 * rgb565_image_right.red_channel[NUM_ROWS_PARALLEL * row_block : NUM_ROWS_PARALLEL * (row_block  + 1), row_pipeline]
                    )
                    row_block_abs_diff_green = abs(
                        rgb565_image_left.green_channel[NUM_ROWS_PARALLEL * row_block : NUM_ROWS_PARALLEL * (row_block  + 1), row_pipeline + offset] -
                        rgb565_image_right.green_channel[NUM_ROWS_PARALLEL * row_block : NUM_ROWS_PARALLEL * (row_block  + 1), row_pipeline]
                    )
                    row_block_abs_diff_blue = abs(
                        2 * rgb565_image_left.blue_channel[NUM_ROWS_PARALLEL * row_block : NUM_ROWS_PARALLEL * (row_block  + 1), row_pipeline + offset] -
                        2 * rgb565_image_right.blue_channel[NUM_ROWS_PARALLEL * row_block : NUM_ROWS_PARALLEL * (row_block  + 1), row_pipeline]
                    )

                # print("Current state")
                # print(f"{row_block_abs_diff_red=},{row_block_abs_diff_green=},{row_block_abs_diff_blue=}")
                # print(f"{row_block_sq_diff_red=},{row_block_sq_diff_green=},{row_block_sq_diff_blue=}")
                # print(f"{row_block_sq_diff_accum=}")
                # print(f"{row_block_accumulators=}")
                # print(f"{row_block_vertical_accumulators=}")

            # print(disparity_sosd_buffer)
        # TODO: replace with pipelined write to DRAM
        disparity_sosd[NUM_ROWS_PARALLEL * row_block : NUM_ROWS_PARALLEL * (row_block  + 1)] = disparity_sosd_buffer
        disparity_offset[NUM_ROWS_PARALLEL * row_block : NUM_ROWS_PARALLEL * (row_block  + 1)] = disparity_offset_buffer

    print(f"{num_multiplies=}")
    return disparity_sosd, disparity_offset

def rescale_to_1280_by_720(rgb565_image : RGB565Image) -> RGB565Image:
    """
    Rescales the image to 1280 by 720 using PIL
    """
    # Convert to PIL Image
    rgb_array = np.stack([
        rgb565_image.red_channel.astype(np.int32),
        rgb565_image.green_channel.astype(np.int32),
        rgb565_image.blue_channel.astype(np.int32)
    ], axis=-1)
    
    pil_img = Image.fromarray(rgb_array, mode='RGB')
    
    # Resize to 1280x720
    resized = pil_img.resize((1280, 720), Image.BILINEAR)
    
    # Convert back to RGB565Image
    result = RGB565Image(720, 1280)
    resized_array = np.array(resized)
    result.red_channel = resized_array[:, :, 0].astype(np.int32)
    result.green_channel = resized_array[:, :, 1].astype(np.int32)
    result.blue_channel = resized_array[:, :, 2].astype(np.int32)
    
    return result

def get_image_from_file(img_filename : str):
    """Load image from file using PIL."""
    img = Image.open(img_filename)
    if img.mode != 'RGB':
        img = img.convert('RGB')
    return img

def convert_image_to_rgb565(pil_image : Image.Image) -> RGB565Image:
    """Convert PIL Image to RGB565Image format."""
    img_array = np.array(pil_image)
    height, width = img_array.shape[:2]
    
    result = RGB565Image(height, width)
    
    # Extract channels and convert to int32, with appropriate division
    result.red_channel = img_array[:, :, 0].astype(np.int32) // 8
    result.green_channel = img_array[:, :, 1].astype(np.int32) // 4
    result.blue_channel = img_array[:, :, 2].astype(np.int32) // 8

    return result

def prep_images(left_img_filename, right_img_filename):
    """Load stereo pair, compute disparity, and display results."""
    # Load images
    # print(f"{left_img_filename=}")
    # print(f"{right_img_filename=}")
    left_pil = get_image_from_file(left_img_filename)
    right_pil = get_image_from_file(right_img_filename)

    # print("Loaded images")
    
    # Resize to 1280x720
    left_pil = left_pil.resize((1280, 720), Image.BILINEAR)
    right_pil = right_pil.resize((1280, 720), Image.BILINEAR)

    # print("Scaled to 1280 x 720")
    
    # Convert to RGB565
    left_rgb565 = convert_image_to_rgb565(left_pil)
    right_rgb565 = convert_image_to_rgb565(right_pil)

    # print("Converted to RGB565")

    filters = [gaussian_blur_3x3,downsample_2x2,gaussian_blur_3x3,downsample_2x2]
    # filters = [gaussian_blur_3x3,downsample_2x2]
    # filters = []

    left_final = left_rgb565
    right_final = right_rgb565
    for filter in filters:
        left_final = filter(left_final)
        right_final = filter(right_final)
    
    # print(f"Final size: {left_final.image_height}x{left_final.image_width}")

    return left_final, right_final

def display_disparity_offset(left_img_filename, right_img_filename, tile_size = 3, OFFSET_CUTOFF = 320):
   
    left_final, right_final = prep_images(left_img_filename,right_img_filename)
    # Compute disparity
    disparity_sosd, disparity_offset = compute_disparity_pipeline(left_final, right_final, tile_size=tile_size, OFFSET_CUTOFF=OFFSET_CUTOFF)

    scaled_disparity_offset = (disparity_offset / left_final.image_width)
    return left_final.to_python_array(), right_final.to_python_array(), disparity_offset, left_final, right_final


image_names = [
    "artroom1",
    "artroom2",
    "bandsaw1",
    "bandsaw2",
    "chess1",
    "chess2",
    "chess3",
    "curule1",
    "curule2",
    "curule3",
    "ladder1",
    "ladder2",
    "octogons1",
    "octogons2",
]
image_dirs = [
    f"../images/{image_name}"
    for image_name in image_names
]

im0_names = [f"{image_dir}/im0.png" for image_dir in image_dirs]
im1_names = [f"{image_dir}/im1.png" for image_dir in image_dirs]


def main():
    image_files = im0_names
    tile_size = 3

    for im_left,im_right in zip(im0_names, im1_names):
        print(im_left,im_right)
        display_disparity_offset(im_left,im_right)


if __name__ == "__main__":
    main()