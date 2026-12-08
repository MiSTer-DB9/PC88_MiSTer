//============================================================================
//  PC8801SR
//
//  Copyright (C) 2017,2020 Alexey Melnikov
//  Copyright (C) 2020 Puu
//
//  This program is free software; you can redistribute it and/or modify it
//  under the terms of the GNU General Public License as published by the Free
//  Software Foundation; either version 2 of the License, or (at your option)
//  any later version.
//
//  This program is distributed in the hope that it will be useful, but WITHOUT
//  ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
//  FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
//  more details.
//
//  You should have received a copy of the GNU General Public License along
//  with this program; if not, write to the Free Software Foundation, Inc.,
//  51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
//============================================================================
module emu
(
	//Master input clock
	input         CLK_50M,

	//Async reset from top-level module.
	//Can be used as initial reset.
	input         RESET,

	//Must be passed to hps_io module
	inout  [45:0] HPS_BUS,

	//Base video clock. Usually equals to CLK_SYS.
	output        CLK_VIDEO,

	//Multiple resolutions are supported using different CE_PIXEL rates.
	//Must be based on CLK_VIDEO
	output        CE_PIXEL,

	//Video aspect ratio for HDMI. Most retro systems have ratio 4:3.
	//if VIDEO_ARX[12] or VIDEO_ARY[12] is set then [11:0] contains scaled size instead of aspect ratio.
	output [12:0] VIDEO_ARX,
	output [12:0] VIDEO_ARY,

	output  [7:0] VGA_R,
	output  [7:0] VGA_G,
	output  [7:0] VGA_B,
	output        VGA_HS,
	output        VGA_VS,
	output        VGA_DE,    // = ~(VBlank | HBlank)
	output        VGA_F1,
	output [1:0]  VGA_SL,
	output        VGA_SCALER, // Force VGA scaler
	output        VGA_DISABLE, // analog out is off

	input  [11:0] HDMI_WIDTH,
	input  [11:0] HDMI_HEIGHT,
	output        HDMI_FREEZE,
	output        HDMI_BLACKOUT,
	output        HDMI_BOB_DEINT,

	input   [5:0] LFB_FMT,
	input  [31:0] LFB_BASE,
	input  [11:0] LFB_WIDTH,
	input  [11:0] LFB_HEIGHT,
	input  [13:0] LFB_STRIDE,

`ifdef MISTER_FB
	// Use framebuffer in DDRAM
	// FB_FORMAT:
	//    [2:0] : 011=8bpp(palette) 100=16bpp 101=24bpp 110=32bpp
	//    [3]   : 0=16bits 565 1=16bits 1555
	//    [4]   : 0=RGB  1=BGR (for 16/24/32 modes)
	//
	// FB_STRIDE either 0 (rounded to 256 bytes) or multiple of pixel size (in bytes)
	output        FB_EN,
	output  [4:0] FB_FORMAT,
	output [11:0] FB_WIDTH,
	output [11:0] FB_HEIGHT,
	output [31:0] FB_BASE,
	output [13:0] FB_STRIDE,
	input         FB_VBL,
	input         FB_LL,
	output        FB_FORCE_BLANK,

`ifdef MISTER_FB_PALETTE
	// Palette control for 8bit modes.
	// Ignored for other video modes.
	output        FB_PAL_CLK,
	output  [7:0] FB_PAL_ADDR,
	output [23:0] FB_PAL_DOUT,
	input  [23:0] FB_PAL_DIN,
	output        FB_PAL_WR,
`endif
`endif

	output        LED_USER,  // 1 - ON, 0 - OFF.

	// b[1]: 0 - LED status is system status OR'd with b[0]
	//       1 - LED status is controled solely by b[0]
	// hint: supply 2'b00 to let the system control the LED.
	output  [1:0] LED_POWER,
	output  [1:0] LED_DISK,

	// I/O board button press simulation (active high)
	// b[1]: user button
	// b[0]: osd button
	output  [1:0] BUTTONS,

	input         CLK_AUDIO, // 24.576 MHz
	output [15:0] AUDIO_L,
	output [15:0] AUDIO_R,
	output        AUDIO_S,   // 1 - signed audio samples, 0 - unsigned
	output  [1:0] AUDIO_MIX, // 0 - no mix, 1 - 25%, 2 - 50%, 3 - 100% (mono)

	//ADC
	inout   [3:0] ADC_BUS,

	//SD-SPI
	output        SD_SCK,
	output        SD_MOSI,
	input         SD_MISO,
	output        SD_CS,
	input         SD_CD,

	//High latency DDR3 RAM interface
	//Use for non-critical time purposes
	output        DDRAM_CLK,
	input         DDRAM_BUSY,
	output  [7:0] DDRAM_BURSTCNT,
	output [28:0] DDRAM_ADDR,
	input  [63:0] DDRAM_DOUT,
	input         DDRAM_DOUT_READY,
	output        DDRAM_RD,
	output [63:0] DDRAM_DIN,
	output  [7:0] DDRAM_BE,
	output        DDRAM_WE,

	//SDRAM interface with lower latency
	output        SDRAM_CLK,
	output        SDRAM_CKE,
	output [12:0] SDRAM_A,
	output  [1:0] SDRAM_BA,
	inout  [15:0] SDRAM_DQ,
	output        SDRAM_DQML,
	output        SDRAM_DQMH,
	output        SDRAM_nCS,
	output        SDRAM_nCAS,
	output        SDRAM_nRAS,
	output        SDRAM_nWE,

`ifdef MISTER_DUAL_SDRAM
	//Secondary SDRAM
	//Set all output SDRAM_* signals to Z ASAP if SDRAM2_EN is 0
	input         SDRAM2_EN,
	output        SDRAM2_CLK,
	output [12:0] SDRAM2_A,
	output  [1:0] SDRAM2_BA,
	inout  [15:0] SDRAM2_DQ,
	output        SDRAM2_nCS,
	output        SDRAM2_nCAS,
	output        SDRAM2_nRAS,
	output        SDRAM2_nWE,
`endif

	input         UART_CTS,
	output        UART_RTS,
	input         UART_RXD,
	output        UART_TXD,
	output        UART_DTR,
	input         UART_DSR,

	// Open-drain User port.
	// 0 - D+/RX
	// 1 - D-/TX
	// 2..6 - USR2..USR6
	// Set USER_OUT to 1 to read from USER_IN.
	// [MiSTer-DB9 BEGIN] - DB9/SNAC8 support: USER_OSD + USER_PP, USER_IN/OUT widened to 8 bits
	output        USER_OSD,
	output  [7:0] USER_PP,
	input   [7:0] USER_IN,
	output  [7:0] USER_OUT,
	// [MiSTer-DB9 END]

	input         OSD_STATUS
);
///////// Default values for ports not used in this core /////////

// [MiSTer-DB9 BEGIN] - DB9/SNAC8 support: USER_PP driver
assign USER_PP = USER_PP_DRIVE;
// [MiSTer-DB9 END]

// [MiSTer-DB9 BEGIN] - DB9/SNAC8 support: joydb wrapper
wire         CLK_JOY = CLK_50M;                 // Assign clock between 40-50Mhz
wire   [1:0] joy_type_raw    = status[127:126]; // 0=Off, 1=Saturn, 2=DB9MD, 3=DB15
wire         joy_2p          = status[125];     // 2P core: UserIO Players selector
wire         snac_active     = 1'b0;
wire         mt32_primary_active = 1'b0;
wire   [1:0] joy_type        = snac_active ? 2'd0 : joy_type_raw;
wire         joy_db9md_en    = (joy_type == 2'd2);
wire         joy_db15_en     = (joy_type == 2'd3);
wire         joy_any_en      = |joy_type;
// [MiSTer-DB9 END]

// [MiSTer-DB9-Pro BEGIN] - Saturn key gate
wire         saturn_unlocked;                   // driven by hps_io UIO_DB9_KEY (0xFE)
// [MiSTer-DB9-Pro END]

// [MiSTer-DB9 BEGIN] - DB9/SNAC8 support: joydb wrapper wires + instance
wire   [7:0] USER_OUT_DRIVE;
wire   [7:0] USER_PP_DRIVE;
wire  [15:0] joydb_1, joydb_2;
wire         joydb_1ena, joydb_2ena;
wire         pad_1_6btn, pad_2_6btn;
wire  [15:0] joy_raw_payload;

// [MiSTer-DB9 BEGIN] - DB9 programmable-remap matrix wires
// joydb_*_mapped = MiSTer-standard joystick words (consumed in Layer B);
// db9_remap_* = 0xFD selector stream driven by the hps_io instance.
wire  [15:0] joydb_1_mapped, joydb_2_mapped;
wire         db9_remap_cmd;
wire   [5:0] db9_remap_byte_cnt;
wire  [15:0] db9_remap_din;
// [MiSTer-DB9 END]
// [MiSTer-DB9 BEGIN] - DB9 remap factory default (used until Main_MiSTer streams UIO 0xFD)
// Derived from CONF_STR J1, same rule as db9_map.cpp; lets the core work on a stock MiSTer binary.
// DB15:  Fire 1=A, Fire 2=B
// DB9MD: Fire 1=B, Fire 2=C
wire  [35:0] db9_remap_default_db15  = 36'hFFFFFFF54;
wire  [35:0] db9_remap_default_db9md = 36'hFFFFFFF65;
// [MiSTer-DB9 END]
joydb joydb (
  .clk             ( CLK_JOY         ),
  .clk_sys         ( clk_sys            ),
  .USER_IN         ( USER_IN         ),
  .OSD_STATUS          ( OSD_STATUS          ),
  .snac_active         ( snac_active         ),
  .mt32_primary_active ( mt32_primary_active ),
  .joy_type        ( joy_type        ),
  .joy_2p          ( joy_2p          ),
  .saturn_unlocked ( saturn_unlocked ),
  .USER_OUT_DRIVE  ( USER_OUT_DRIVE  ),
  .USER_PP_DRIVE   ( USER_PP_DRIVE   ),
  .USER_OSD        ( USER_OSD        ),
  .joydb_1         ( joydb_1         ),
  .joydb_2         ( joydb_2         ),
  .joydb_1ena      ( joydb_1ena      ),
  .joydb_2ena      ( joydb_2ena      ),
  .remap_cmd       ( db9_remap_cmd      ),
  .remap_byte_cnt  ( db9_remap_byte_cnt ),
  .remap_din       ( db9_remap_din      ),
  .remap_default_db15  ( db9_remap_default_db15  ),
  .remap_default_db9md ( db9_remap_default_db9md ),
  .joydb_1_mapped  ( joydb_1_mapped     ),
  .joydb_2_mapped  ( joydb_2_mapped     ),
  .pad_1_6btn      ( pad_1_6btn      ),
  .pad_2_6btn      ( pad_2_6btn      ),
  .joy_raw         ( joy_raw_payload )
);

assign USER_OUT = USER_OUT_DRIVE;
// [MiSTer-DB9 END]

assign {UART_RTS, UART_DTR} = 0;
assign {SD_SCK, SD_MOSI, SD_CS} = 'Z;
assign {DDRAM_CLK, DDRAM_BURSTCNT, DDRAM_ADDR, DDRAM_DIN, DDRAM_BE, DDRAM_RD, DDRAM_WE} = '0;  

assign VGA_F1 = 0;
wire video24k; // 24kHz or 15kHz video timing, taken at reset
assign VGA_SCALER = 0; // 24kHz, 15kHz: VGA as set in MiSTer.ini (vga_scaler)

assign LED_POWER = 0;
assign BUTTONS = 0;
assign AUDIO_MIX = status[30:29];
assign HDMI_FREEZE = 0;
assign HDMI_BLACKOUT = 0;
assign HDMI_BOB_DEINT = 0;
assign VGA_DISABLE = 0;
assign UART_TXD = 0;

//////////////////////////////////////////////////////////////////
wire mist_active = |dsk_rd[2:0] || |dsk_wr[2:0];   // before the arbiter, so a waiting disk request still lights it
assign LED_USER  = disk_led;
assign LED_DISK  = {1'b0, mist_active};

wire [1:0] ar = status[2:1];

`include "build_id.v" 
parameter CONF_STR = {
	"PC8801;;",
	"-;",
	"S0,D88,FDD0;",
	"S1,D88,FDD1;",
	"S4,CMTT88,Tape;",
	"OE,Tape Record,Off,On;",
	"RF,SYNC FD0;",
	"RG,SYNC FD1;",
	"-;",
	"O78,Mode,N88V2,N88V1H,N88V1S,N;",
	"O9,Speed,4MHz,8MHz;",
	"-;",
	"P1,Audio & Video;",
	"P1-;",
	"P1O12,Aspect ratio,Original,Full Screen,[ARC1],[ARC2];",
	"P1O34,Scale,Normal,V-Integer,Narrower HV-Integer,Wider HV-Integer;",
	"P1OHJ,Scandoubler Fx,None,HQ2x,CRT 25%,CRT 50%,CRT 75%;",
	"P1OOP,Video timing,31kHz,24kHz,15kHz;",
	"P1OS,Color levels,Linear,Real PC-88;",
	"P1-;",
	"P1OLM,Sound Board,Normal(SR),OnBoard(FA/MA+),Add-on (SB2);",
	"P1OTU,Stereo Mix,None,25%,50%,100%;",
	"P2,Hardware;",
	"P2-;",
	"P2OQR,RAM,Fx (SR/FR/FH/FA),Mx (MR/MH/MA/MC),512KB,1MB;",
	"P2FC1,ROM,Dictionary ROM;",
	"P2FC0,ROM,BIOS ROM;",
	"P2-;",
	"P2OK,Input,Joypad,Mouse;",
	"P2ON,Keyboard layout,JP,US;",
	"P2O[34],Arrow keys,Cursor,Numpad 8/2/4/6;",
	"P2O[33:32],SNAC,Off,Keyboard;",
	"P2-;",
	"P2OA,Basic mode,Basic,Terminal;",
	"P2OB,Cols,80,40;",
	"P2OC,Lines,25,20;",
	"P2OD,Disk boot,Enable,Disable;",
	"-;",
	"R6,Reset;",
	// [MiSTer-DB9-Pro BEGIN] - Saturn-first joy_type (canonical bit notation)
	"-;",
	"O[127:126],UserIO Joystick,Off,Saturn,DB9MD,DB15;",
	"O[125],UserIO Players,1 Player,2 Players;",
	// [MiSTer-DB9-Pro END]
	"J,Fire 1,Fire 2;",
	"I,",
	"Tape: recording,",
	"Tape: saved,",
	"Tape: OVERRUN - stopped,",
	"Tape: image full - stopped,",
	"Tape: image changed - stopped,",
	"Tape: no writable image,",
	"Tape: image is read-only,",
	"Tape: not a .t88 image,",
	"Tape: image too small,",
	"Tape: unsupported serial mode;",
	"V,v",`BUILD_DATE
};

/////////////////  CLOCKS  ////////////////////////

wire clk_ram, clk_sys, clk_emu;
wire pll_locked;

pll pll
(
	.refclk(CLK_50M),
	.rst(0),
	.outclk_0(clk_ram),
	.outclk_1(clk_sys),
	.outclk_2(clk_emu),
	.locked(pll_locked)
);

altddio_out
#(
	.extend_oe_disable("OFF"),
	.intended_device_family("Cyclone V"),
	.invert_output("OFF"),
	.lpm_hint("UNUSED"),
	.lpm_type("altddio_out"),
	.oe_reg("UNREGISTERED"),
	.power_up_high("OFF"),
	.width(1)
)
sdramclk_ddr
(
	.datain_h(1'b0),
	.datain_l(1'b1),
	.outclock(clk_ram),
	.dataout(SDRAM_CLK),
	.aclr(1'b0),
	.aset(1'b0),
	.oe(1'b1),
	.outclocken(1'b1),
	.sclr(1'b0),
	.sset(1'b0)
);

/////////////////  HPS  ///////////////////////////

// [MiSTer-DB9 BEGIN] - DB9/SNAC8 support: status widened to 128 bits for joy_type
wire [127:0] status;
// [MiSTer-DB9 END]
wire  [1:0] buttons;

// [MiSTer-DB9 BEGIN] - DB9/SNAC8 support: USB-side joysticks renamed + joydb mux
wire [15:0] joystick_0_USB, joystick_1_USB;
wire [15:0] joystick_0 = joydb_1ena ? (OSD_STATUS ? 16'b0 : joydb_1_mapped[15:0]) : joystick_0_USB;
wire [15:0] joystick_1 = joydb_2ena ? (OSD_STATUS ? 16'b0 : joydb_2_mapped[15:0]) : (joydb_1ena ? joystick_0_USB : joystick_1_USB);
// [MiSTer-DB9 END]

wire  [5:0] joyA = ~{joystick_0[5:4],joystick_0[0],joystick_0[1],joystick_0[2],joystick_0[3]};
wire  [5:0] joyB = ~{joystick_1[5:4],joystick_1[0],joystick_1[1],joystick_1[2],joystick_1[3]};

wire        ioctl_download;
wire [15:0] ioctl_index;
wire        ioctl_wr;
wire [24:0] ioctl_addr;
wire  [7:0] ioctl_dout;
reg  [19:0] ldr_addr;
reg   [7:0] ldr_dout;

wire        ps2_kbd_clk_out;
wire        ps2_kbd_data_out;
wire        ps2_kbd_clk_in;
wire        ps2_kbd_data_in;
wire        ps2_mouse_clk_out;
wire        ps2_mouse_data_out;
wire        ps2_mouse_clk_in;
wire        ps2_mouse_data_in;

wire  [31:0] sd_lba;
wire   [4:0] sd_rd;
wire   [4:0] sd_wr;
// The disk requests and acknowledges, on the core side of cmt_arb.
wire   [3:0] dsk_rd;
wire   [3:0] dsk_wr;
wire   [3:0] dsk_ack;
// The tape image's SD requests (slot 4), before and after cmt_arb.
wire  [31:0] cmt_lba, cmt_host_lba;
wire         cmt_rd, cmt_wr, cmt_ack;
wire   [7:0] cmt_buff_din;
wire         cmt_info_req;
wire   [7:0] cmt_info;
wire         own_disk, own_tape;

wire  [4:0] sd_ack;
wire  [8:0] sd_buff_addr;
wire  [7:0] sd_buff_dout;
wire  [7:0] sd_buff_din;
wire        sd_buff_wr;
wire  [4:0] img_mounted;
wire  [3:0] img_readonly;
wire [63:0] img_size;

wire [65:0] ps2_key;
wire [24:0] ps2_mouse;
wire [64:0] sysrtc;
wire [21:0] gamma_bus;
wire  [7:0] uart1_mode;
wire [31:0] uart1_speed;

hps_io #(.CONF_STR(CONF_STR), .PS2DIV(600), .PS2WE(1), .VDNUM(5)) hps_io
(
	.clk_sys(clk_sys),
	.HPS_BUS(HPS_BUS),

	.buttons(buttons),
	.status(status),
	.status_menumask({en400p}),

	.sd_lba('{sd_lba,sd_lba,sd_lba,sd_lba,cmt_host_lba}),
	.sd_rd(sd_rd),
	.sd_wr(sd_wr),
	.sd_ack(sd_ack),
	.sd_buff_addr(sd_buff_addr),
	.sd_buff_dout(sd_buff_dout),
	.sd_buff_din('{sd_buff_din,sd_buff_din,sd_buff_din,sd_buff_din,cmt_buff_din}),
	.sd_buff_wr(sd_buff_wr),
	.info_req(cmt_info_req),
	.info(cmt_info),
 
	.img_mounted(img_mounted),
	.img_readonly(img_readonly),
	.img_size(img_size),

	.gamma_bus(gamma_bus),

	.ioctl_download(ioctl_download),
	.ioctl_index(ioctl_index),
	.ioctl_wr(ioctl_wr),
	.ioctl_addr(ioctl_addr),
	.ioctl_dout(ioctl_dout),
	.ioctl_wait(ldr_wr),

	.ps2_kbd_clk_out(ps2_kbd_clk_out),
	.ps2_kbd_data_out(ps2_kbd_data_out),
	.ps2_kbd_clk_in(ps2_kbd_clk_in),
	.ps2_kbd_data_in(ps2_kbd_data_in),

	.ps2_key(ps2_key),
	.ps2_mouse(ps2_mouse),
	
	.RTC(sysrtc),

	// [MiSTer-DB9 BEGIN] - DB9/SNAC8 support: USB-side joysticks renamed
	.joystick_0(joystick_0_USB),
	.joystick_1(joystick_1_USB),
	// [MiSTer-DB9 END]
	// [MiSTer-DB9 BEGIN] - DB9/SNAC8 support: joy_raw for OSD autodetect
	.joy_raw(joy_raw_payload),
	// programmable remap matrix selector load (UIO_DB9_MAP 0xFD)
	.db9_remap_cmd(db9_remap_cmd),
	.db9_remap_byte_cnt(db9_remap_byte_cnt),
	.db9_remap_din(db9_remap_din),
	// [MiSTer-DB9 END]
	// [MiSTer-DB9-Pro BEGIN] - Saturn key gate
	.saturn_unlocked(saturn_unlocked)
	// [MiSTer-DB9-Pro END]
);

/////////////////  RESET  /////////////////////////

reg reset_n = 0;
always @(posedge clk_sys) begin
	reg old_download;
	
	old_download <= ioctl_download;
	if(~old_download & ioctl_download) reset_n <= 1;
end

wire reset = buttons[1] | status[6];
///////////////////////////////////////////////////

wire [1:0] basicmode=~status[8:7];
wire clkmode=status[9];
wire cBT		=~status[10];
wire	c40C	=status[11];
wire	c20L	=status[12];
wire	cDisk	=status[13];
wire	MTSAVE	=1;
wire [1:0]FDsync=status[16:15];
wire	cInDev	=status[20];
wire	cKbUS	=status[23];
wire	cSnacKb	=status[33:32]==2'd1;
// [MiSTer-DB9 BEGIN] - upstream's "assign USER_OUT = {6'b0, 1'b1};" removed: USER_OUT is owned by
// the DB9 driver (assign USER_OUT = USER_OUT_DRIVE; above), whose idle value 8'hFF releases USER_IO[0]
// exactly as upstream intends, so a SNAC keyboard is not held low while SNAC is Off.
// [MiSTer-DB9 END]
wire [1:0]cSB	=status[22:21];
wire [1:0]cVtiming=status[25:24];

assign CLK_VIDEO = clk_ram;
assign AUDIO_S = 1;

wire disk_led;

wire [7:0] red, green, blue;

// Color levels: the core gives each of R, G and B as a 3-bit level repeated to 8 bits.
// "Real PC-88" maps the levels to what a PC-8801FH puts out, measured through the same
// capture chain as the core: level 0 is black and levels 1-7 rise in even steps from 75.
// The OSD bit is on clk_sys and the colors on CLK_VIDEO, so the bit passes two registers
// first; only color_real is used.
reg color_real_s1 = 0, color_real = 0;
always @(posedge CLK_VIDEO) begin
	color_real_s1 <= status[28];
	color_real    <= color_real_s1;
end
function [7:0] real_level(input [7:0] c);
	case (c[7:5])
		3'd0: real_level = 8'd0;
		3'd1: real_level = 8'd75;
		3'd2: real_level = 8'd105;
		3'd3: real_level = 8'd135;
		3'd4: real_level = 8'd167;
		3'd5: real_level = 8'd197;
		3'd6: real_level = 8'd227;
		default: real_level = 8'd255;
	endcase
endfunction
wire [7:0] red_o   = color_real ? real_level(red)   : red;
wire [7:0] green_o = color_real ? real_level(green) : green;
wire [7:0] blue_o  = color_real ? real_level(blue)  : blue;
wire HSync, VSync, ce_pix, vid_de;

//////////////////  CASSETTE (CMT) INPUT  ///////////////////

// The tape reaches the 8251 as an asynchronous serial line, either from an image in the
// Tape slot or from the ADC, where only the tone is decoded.
localparam CLK_SYS_HZ = 18973214;

wire       cmt_mton;
wire [1:0] cmt_bs;
wire       cmt_cds;
wire [7:0] cmt_mode;   // 8251 mode written by the CPU

// Port 30h is written in the CPU clock domain. The bits are synchronized in two
// stages, and the four are taken as one word only after two equal samples: if
// the bits written by one OUT arrive one clock apart, a mix of old and new bits
// (motor on with the old cassette selection) must not reach the tape logic.
// Writes are at least 1 us apart.
reg [3:0] cmt_port30_s1 = 0, cmt_port30_s2 = 0, cmt_port30_s3 = 0, cmt_port30_s = 0;
always @(posedge clk_sys) begin
	cmt_port30_s1 <= {cmt_mton, cmt_bs, cmt_cds};
	cmt_port30_s2 <= cmt_port30_s1;
	cmt_port30_s3 <= cmt_port30_s2;
	if (cmt_port30_s3 == cmt_port30_s2) cmt_port30_s <= cmt_port30_s3;
end

wire tape_motor = cmt_port30_s[3];      // 30h bit3
wire tape_sel   = ~cmt_port30_s[2];     // 30h bit5: 0 selects the cassette, 1 RS-232C
wire tape_1200  = cmt_port30_s[1];      // 30h bit4: 1 = 1200 baud, 0 = 600
wire tape_cds   = cmt_port30_s[0];      // 30h bit2

wire tape_on  = tape_sel;
wire tape_run = tape_on & tape_motor;

wire tape_level;
ltc2308_tape #(.CLK_RATE(CLK_SYS_HZ)) tape_adc
(
	.reset(1'b0),
	.clk(clk_sys),

	.ADC_BUS(ADC_BUS),

	.dout(tape_level)
);

wire tape_rxd, tape_mark, tape_space;
cmt_demod #(.CLK_HZ(CLK_SYS_HZ)) tape_demod
(
	.clk(clk_sys),
	.reset(1'b0),

	.level(tape_level),
	.rxd(tape_rxd),
	.tone_mark(tape_mark),
	.tone_space(tape_space)
);

// Tape image playback (SD slot 4 -> 8251 RxD) and recording (8251 TxD -> SD slot 4).
wire cmt_rst_n = reset_n & ~reset;
wire cmt_rec_on = status[14];   // OSD "Tape Record"

// The frame shape comes from the mode the CPU wrote, so the image is sent the way the
// program expects to receive it.
wire [3:0] cmt_data_bits  = 4'd5 + {2'b0, cmt_mode[5:4]};
wire       cmt_parity_en  = cmt_mode[3];
wire       cmt_parity_odd = ~cmt_mode[2];
// e8251 counts stop bits in halves and its receiver checks only one, so round up.
wire [1:0] cmt_stop_bits  = cmt_mode[1] ? 2'd2 : 2'd1;
// Only the x16 factor is supported: x1 cannot reach 1200 baud with an 11-bit divisor,
// and at x64 the receiver samples at the end of the start bit.
wire cmt_mode_ok = (cmt_mode[7:6] == 2'b10);

// Must match SYSCLK in PC88MiSTer.vhd; CMT_DIV_9600 is the core's own RS-232C divisor.
localparam int CMT_SYSCLK_HZ = CLK_SYS_HZ;
localparam int CMT_OVERSAMP  = 16;
localparam [10:0] CMT_DIV_9600 = 11'(CMT_SYSCLK_HZ/(2*CMT_OVERSAMP*9600) - 1);
localparam [10:0] CMT_DIV_1200 = 11'(CMT_SYSCLK_HZ/(2*CMT_OVERSAMP*1200) - 1);
localparam [10:0] CMT_DIV_600  = 11'(CMT_SYSCLK_HZ/(2*CMT_OVERSAMP*600)  - 1);

// img_mounted can stay high for a while; cmt_file wants a single-clock pulse.
// MiSTer signals an eject with a size of 0. A reset keeps the image in (cmt_file rewinds it).
reg cmt_mnt_d   = 1'b0;
reg cmt_present = 1'b0;
wire cmt_mnt_pulse = img_mounted[4] & ~cmt_mnt_d;
always @(posedge clk_sys) begin
	if (!cmt_rst_n) cmt_mnt_d <= 1'b0;
	else            cmt_mnt_d <= img_mounted[4];
	if (cmt_rst_n && cmt_mnt_pulse) cmt_present <= |img_size;
end

wire cmt_txd, cmt_ser_busy, cmt_cap_busy;
wire cmt_mark, cmt_space;   // a .t88 MARK or SPACE is playing
wire cmt_play_run, cmt_rec_run, cmt_rec_active;

// Playback and recording are exclusive; Tape Record selects which one the motor runs.
cmt_deck cmt_deck_i
(
	.clk(clk_sys),
	.rst_n(cmt_rst_n),
	.mton(tape_motor),
	.cmt_sel(tape_on),
	.rec_enable(cmt_rec_on),
	.file_mounted(cmt_present),
	.play_run(cmt_play_run),
	.tape_run(),
	.rec_run(cmt_rec_run),
	.rec_active(cmt_rec_active)
);

// The serializer finishes the byte it is sending after the motor stops, and the capture
// finishes the byte it is receiving, so the line and the USART clock selection stay with
// the tape until that frame is through. While recording, the line idles at mark.
wire cmt_line_hold = cmt_play_run | cmt_rec_run | cmt_ser_busy | cmt_cap_busy;

// Rate and shape are taken only while no frame is being sent; the CPU may rewrite them at
// any time. A change by the CPU while frames follow each other waits until the line is idle,
// so a .cmt image and the 8251's clock change together.
reg       cmt_baud_hold  = 1'b0;
// A .t88 image is sent at the rate written in its data block, a .cmt image at the CPU's rate.
// The 8251 always receives at the CPU's rate, so a 600 baud image read with CAS1: fails as on
// a PC-8801FH.
wire      cmt_is_t88, cmt_t88_speed1200;
wire      cmt_tx_1200 = cmt_is_t88 ? cmt_t88_speed1200 : tape_1200;
reg       cmt_tx_hold    = 1'b0;
reg [3:0] cmt_fmt_bits_h = 4'd8;
reg       cmt_fmt_pen_h  = 1'b0;
reg       cmt_fmt_podd_h = 1'b0;
reg [1:0] cmt_fmt_stop_h = 2'd2;
always @(posedge clk_sys) begin
	if (!cmt_rst_n) begin
		cmt_baud_hold  <= 1'b0;
		cmt_tx_hold    <= 1'b0;
		cmt_fmt_bits_h <= 4'd8;
		cmt_fmt_pen_h  <= 1'b0;
		cmt_fmt_podd_h <= 1'b0;
		cmt_fmt_stop_h <= 2'd2;
	end
	else if (!cmt_ser_busy) begin
		cmt_baud_hold  <= tape_1200;
		cmt_tx_hold    <= cmt_tx_1200;
		cmt_fmt_bits_h <= cmt_data_bits;
		cmt_fmt_pen_h  <= cmt_parity_en;
		cmt_fmt_podd_h <= cmt_parity_odd;
		cmt_fmt_stop_h <= cmt_stop_bits;
	end
end

// No frame starts on the clock the held values change. When a .t88 image's rate changes,
// the next frame also waits for the line to go idle, since data blocks may follow without a gap
// (and so does a .cmt mounted while the last .t88 rate is still held). cmt_tx_wait is the real
// gate: cmt_cfg_new only stops a frame on an idle clock, and the next block can start while busy.
wire cmt_tx_new  = (cmt_tx_1200 != cmt_tx_hold);
wire cmt_tx_wait = cmt_is_t88 ? cmt_tx_new : (cmt_tx_hold != cmt_baud_hold);
wire cmt_cfg_new = (tape_1200 != cmt_baud_hold) | cmt_tx_new | (cmt_data_bits != cmt_fmt_bits_h) |
                   (cmt_parity_en != cmt_fmt_pen_h) | (cmt_parity_odd != cmt_fmt_podd_h) |
                   (cmt_stop_bits != cmt_fmt_stop_h);
wire cmt_run_frame = cmt_play_run & cmt_mode_ok & ~(~cmt_ser_busy & cmt_cfg_new);
wire cmt_run       = cmt_run_frame & ~cmt_tx_wait;

// clocks per bit, minus one: (D+1) x 2 x 16
wire [10:0] cmt_com_div = (cmt_line_hold & cmt_mode_ok) ? (cmt_baud_hold ? CMT_DIV_1200 : CMT_DIV_600)
                                                       : CMT_DIV_9600;
wire [15:0] cmt_div     = ((16'(cmt_com_div) + 16'd1) << 5) - 16'd1;
wire [10:0] cmt_tx_com_div = (cmt_line_hold & cmt_mode_ok) ? (cmt_tx_hold ? CMT_DIV_1200 : CMT_DIV_600)
                                                          : CMT_DIV_9600;
wire [15:0] cmt_tx_div     = ((16'(cmt_tx_com_div) + 16'd1) << 5) - 16'd1;

// The USART clock follows the image while it holds the line, otherwise the ADC tape
// while its motor runs, otherwise the RS-232C rate as before.
wire [1:0] cmt_clk_sel = (cmt_line_hold & cmt_mode_ok) ? (cmt_baud_hold ? 2'b10 : 2'b01)
                       : tape_run                      ? (tape_1200     ? 2'b10 : 2'b01)
                       : 2'b00;

// With no image mounted and Tape Record off this is the ADC path exactly as before. A
// mounted image idles at mark, and ejecting it hands the line back to the ADC once neither
// playback nor recording holds it. With RS-232C selected nothing is connected, and the
// line idles at mark as on a PC-8801FH.
wire cmt_line_mark = cmt_present & tape_on;
wire cmt_rxd = cmt_line_hold ? cmt_txd : (cmt_line_mark | ~tape_on) ? 1'b1 : tape_run ? tape_rxd : 1'b0;

// Port 40h bit 2, measured on a PC-8801FH: 0 while the motor is off or RS-232C is
// selected. Otherwise 1 after a mark (2400 Hz) and 0 after a space (1200 Hz), kept
// through silence; until the first tone it is the inverse of the 30h bit 2 written with
// the OUT that turned this on. An image gives the bits it sends and, for a .t88, its MARK
// and SPACE records.
// A frame still being sent comes before the record that follows it.
wire img_mark  = cmt_ser_busy ?  cmt_txd : cmt_mark;
wire img_space = cmt_ser_busy ? ~cmt_txd : cmt_space;
wire dcd_mark  = cmt_line_mark ? cmt_run_frame & img_mark  : tape_mark;
wire dcd_space = cmt_line_mark ? cmt_run_frame & img_space : tape_space;
reg  dcd_hold = 1'b0, cmt_dcd = 1'b0, tape_run_d = 1'b0;
always @(posedge clk_sys) begin
	tape_run_d <= tape_run;
	if (!tape_run_d)    dcd_hold <= ~tape_cds;
	else if (dcd_mark)  dcd_hold <= 1'b1;
	else if (dcd_space) dcd_hold <= 1'b0;
	cmt_dcd <= tape_run & dcd_hold;
end

// diskemu takes the shared sd_buff_wr without looking at its ack, so tape and disk
// transfers must not overlap. cmt_arb lets one side at a time through to the host.
cmt_arb cmt_arb_i
(
	.clk(clk_sys),
	.rst_n(cmt_rst_n),

	.dsk_rd(dsk_rd),
	.dsk_wr(dsk_wr),
	.dsk_ack(dsk_ack),

	.tap_rd(cmt_rd),
	.tap_wr(cmt_wr),
	.tap_ack(cmt_ack),
	.tap_lba(cmt_lba),
	.host_lba(cmt_host_lba),

	.host_rd(sd_rd),
	.host_wr(sd_wr),
	.host_ack(sd_ack),

	.own_disk(own_disk),
	.own_tape(own_tape)
);

wire [31:0] cmt_play_lba;
wire        cmt_play_rd, cmt_play_ack;

cmt_play #(.TICK_CLK(CMT_SYSCLK_HZ/4800)) cmt_play_i
(
	.clk(clk_sys),
	.rst_n(cmt_rst_n),

	.run(cmt_run),

	.mounted(cmt_mnt_pulse),
	.img_size(img_size),

	.sd_lba(cmt_play_lba),
	.sd_rd(cmt_play_rd),
	.sd_ack(cmt_play_ack),
	.sd_buff_addr(sd_buff_addr),
	.sd_buff_dout(sd_buff_dout),
	.sd_buff_wr(sd_buff_wr & own_tape),

	.div(cmt_tx_div),
	.data_bits(cmt_fmt_bits_h),
	.parity_en(cmt_fmt_pen_h),
	.parity_odd(cmt_fmt_podd_h),
	.stop_bits(cmt_fmt_stop_h),

	.txd(cmt_txd),
	.ser_busy(cmt_ser_busy),
	.ser_load(),

	.is_t88(cmt_is_t88),
	.eof(),
	.no_file(),
	.carrier(cmt_mark),
	.space(cmt_space),
	.t88_done(),
	.t88_bad_tag(),
	.t88_speed_1200(cmt_t88_speed1200)
);

// Recording: the 8251's transmit line is captured byte by byte and written to the mounted
// .t88 as DATA blocks. cmt_rec also merges the playback requests into the one SD port.
wire       cmt_txd_8251;
wire       cmt_ev_req;
wire [3:0] cmt_ev_code;

cmt_rec #(.TICK_CLK(CMT_SYSCLK_HZ/4800), .FLUSH_CLK(CMT_SYSCLK_HZ)) cmt_rec_i
(
	.clk(clk_sys),
	.rst_n(cmt_rst_n),

	.txd(cmt_txd_8251),
	.div(cmt_div),
	.data_bits(cmt_fmt_bits_h),
	.parity_en(cmt_fmt_pen_h),
	.parity_odd(cmt_fmt_podd_h),
	.cap_busy(cmt_cap_busy),

	.rec_run(cmt_rec_run & cmt_mode_ok),
	.rec_active(cmt_rec_active),
	.rec_enable(cmt_rec_on),
	.speed_1200(cmt_baud_hold),
	.mode_ok(cmt_mode_ok),

	.mounted(cmt_mnt_pulse),
	.img_size(img_size),
	.img_ro(img_readonly[0]),

	.play_lba(cmt_play_lba),
	.play_rd(cmt_play_rd),
	.play_ack(cmt_play_ack),

	.sd_lba(cmt_lba),
	.sd_rd(cmt_rd),
	.sd_wr(cmt_wr),
	.sd_ack(cmt_ack),
	.sd_buff_addr(sd_buff_addr),
	.sd_buff_dout(sd_buff_dout),
	.sd_buff_wr(sd_buff_wr & own_tape),
	.sd_buff_din(cmt_buff_din),

	.ev_req(cmt_ev_req),
	.ev_code(cmt_ev_code)
);

// INFO_BASE is the position of the first tape line in the "I," list of CONF_STR.
cmt_ev #(.INFO_BASE(8'd1)) cmt_ev_i
(
	.clk(clk_sys),
	.rst_n(cmt_rst_n),
	.ev_req(cmt_ev_req),
	.ev_code(cmt_ev_code),
	.info_req(cmt_info_req),
	.info(cmt_info)
);

PC88MiSTer PC88_top
(
	.clk21m(clk_sys),
	.rclk(clk_ram),
	.emuclk(clk_emu),
	.plllocked(pll_locked),
	
	.sysrtc(sysrtc),

	.LOADER_ADR(ldr_addr),
	.LOADER_WDAT(ldr_dout),
	.LOADER_OE((ioctl_download | ldr_wr) & ~ldr_done),
	.LOADER_WR(ldr_wr),
	.LOADER_ACK(ldr_ack),
	.LOADER_DONE(ldr_done),
	.JISYO_EN(ldr_jisyo),
	.RAMTYPE(status[27:26]),

	.pMemCke(SDRAM_CKE),
	.pMemCs_n(SDRAM_nCS),
	.pMemRas_n(SDRAM_nRAS),
	.pMemCas_n(SDRAM_nCAS),
	.pMemWe_n(SDRAM_nWE),
	.pMemUdq(SDRAM_DQMH),
	.pMemLdq(SDRAM_DQML),
	.pMemBa1(SDRAM_BA[1]),
	.pMemBa0(SDRAM_BA[0]),
	.pMemAdr(SDRAM_A),
	.pMemDat(SDRAM_DQ),

	.pPs2Clkin(ps2_kbd_clk_out),
	.pPs2Clkout(ps2_kbd_clk_in),
	.pPs2Datin(ps2_kbd_data_out),
	.pPs2Datout(ps2_kbd_data_in),

	.ps2_mouse(ps2_mouse),

	.pJoyA(joyA),
	.pJoyB(joyB),

	.mist_mounted(img_mounted[3:0]),
	.mist_readonly(img_readonly),
	.mist_imgsize(img_size),

	.mist_lba(sd_lba),
	.mist_rd(dsk_rd),
	.mist_wr(dsk_wr),
	.mist_ack({dsk_ack[3:2], |dsk_ack[1:0], |dsk_ack[1:0]}),

	.mist_buffaddr(sd_buff_addr),
	.mist_buffdout(sd_buff_dout),
	.mist_buffdin(sd_buff_din),
	.mist_buffwr(sd_buff_wr & own_disk),

	.pFd_sync(FDsync),

	.pLed(disk_led),
	.pDip({clkmode,2'b0,cDisk,c20L,c40C,MTSAVE,cBT,basicmode}),
	.pCoreConfig({cKbUS,cVtiming,cSB,cInDev}),
	.pNumArrow(status[34]),
	.pPsw(2'b11),

	.pVideoR(red),
	.pVideoG(green),
	.pVideoB(blue),
	.pVideoHS(HSync),
	.pVideoVS(VSync),
	.pVideoEN(vid_de),
	.pVideoClk(ce_pix),
	.pVideo24k(video24k),

	.pSndL(AUDIO_L),
	.pSndR(AUDIO_R),

	.cmt_mton(cmt_mton),
	.cmt_bs(cmt_bs),
	.cmt_cds(cmt_cds),
	.cmt_dcd(cmt_dcd),
	.cmt_clk_sel(cmt_clk_sel),
	.cmt_mode(cmt_mode),
	.pCOM_RxD(cmt_rxd),
	.pCOM_TxD(cmt_txd_8251),

	.pSnacKbEn(cSnacKb),
	.pSnacKbRxd(USER_IN[0]),

	.rstn(reset_n & ~reset)
);

wire ldr_ack;
reg ldr_wr = 0;
reg ldr_end = 0;
reg ldr_done = 0;
wire ldr_idx0 = (ioctl_index == 16'h0000);	// boot.rom, or FC0 in CONF_STR
wire ldr_idx1 = (ioctl_index[5:0] == 6'd1);	// FC1 in CONF_STR
wire ldr_in1 = ~|ioctl_addr[24:19];	// within the 512KB of the dictionary
// The dictionary is used only when the file is 512KB: its last byte came and
// nothing after it. Main_MiSTer sends it at start before boot.rom, so before
// the CPU runs. It also comes before a BIOS ROM chosen in the OSD, as FC1 is
// before FC0 in CONF_STR: Main sends them in that order and ldr_done is set
// at the end of the first index 0 download. A file chosen while the core runs
// comes after ldr_done and is not taken until the core is loaded again.
reg ldr_jisyo = 0;
reg jisyo_last = 0;
reg jisyo_over = 0;
always @(posedge clk_sys) begin
	reg old_ack, old_download;

	old_download <= ioctl_download;
	old_ack <= ldr_ack;

	if(~old_ack & ldr_ack & ldr_wr) ldr_wr <= 0;
	// The address and data are held until the write is acknowledged: at the end
	// of the download hps_io moves ioctl_addr on without waiting for ioctl_wait.
	// boot.rom or the BIOS ROM chosen in the OSD (FC0: index 0, and Main does not
	// send boot.rom then), and the dictionary ROM of the MA chosen in the OSD
	// (FC1: index 1 in the low 6 bits, the extension number above them).
	if(ioctl_wr & ~ldr_done & (ldr_idx0 | (ldr_idx1 & ldr_in1))) begin
		ldr_wr <= 1;
		ldr_addr <= {ldr_idx1, ioctl_addr[18:0]};
		ldr_dout <= ioctl_dout;
	end

	if(~old_download & ioctl_download & ldr_idx1) begin
		jisyo_last <= 0;
		jisyo_over <= 0;
	end
	if(ioctl_wr & ~ldr_done & ldr_idx1) begin
		if(~ldr_in1) jisyo_over <= 1;
		if(ioctl_addr == 25'h7FFFF) jisyo_last <= 1;
	end
	if(old_download & ~ioctl_download & ldr_idx1 & ~ldr_done) ldr_jisyo <= jisyo_last & ~jisyo_over;

	// Done only when the last write is acknowledged. Until then LOADER_OE keeps
	// the loader on the SDRAM port, so the last byte is not lost.
	if(old_download & ~ioctl_download & ldr_idx0) ldr_end <= 1;
	if(ldr_end & ~ldr_wr & ~ioctl_wr) ldr_done <= 1;
end


//////////////////   SD LED   ///////////////////
// reg sd_act;

always @(posedge clk_sys) begin
	reg old_mosi, old_miso;
	integer timeout = 0;

	old_mosi <= SD_MOSI;
	old_miso <= SD_MISO;

	// sd_act <= 0;
	if(timeout < 1000000) begin
		timeout <= timeout + 1;
		// sd_act <= 1;
	end

	if((old_mosi ^ SD_MOSI) || (old_miso ^ SD_MISO)) timeout <= 0;
end

////////////////////////////  VIDEO  ////////////////////////////////////


assign VGA_SL = sl[1:0];
reg en400p = 0;
always @(posedge CLK_VIDEO) en400p <= (HDMI_HEIGHT == 1080 &&  !scale);

wire vga_de;

video_freak video_freak
(
    .*,
    .VGA_DE_IN(vga_de),
    .ARX((!ar) ? 12'd16 : (ar - 1'd1)),
    .ARY((!ar) ? 12'd10 : 12'd0),
    .CROP_SIZE((en400p & ~video24k) ? 10'd400 : 10'd0),
    .CROP_OFF(0),
    .SCALE(status[4:3])
);


wire [2:0] scale = status[19:17];
wire [2:0] sl = scale ? scale - 1'd1 : 3'd0;

// wire freeze = 0;
wire freeze_sync;

assign CE_PIXEL=ce_pix;

gamma_fast gamma
(
    .clk_vid(CLK_VIDEO),
    .ce_pix(CE_PIXEL),

    .gamma_bus(gamma_bus),

    .HSync(HSync),
    .VSync(VSync),
    .DE(vid_de),
    .RGB_in( {red_o,green_o,blue_o}),
   

    .HSync_out(VGA_HS),
    .VSync_out(VGA_VS),
    .DE_out(vga_de),
    .RGB_out({VGA_R,VGA_G,VGA_B})
);

endmodule
