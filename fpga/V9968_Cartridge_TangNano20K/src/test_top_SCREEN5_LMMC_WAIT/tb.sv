// -----------------------------------------------------------------------------
//	Test of LMMC/HMMC R#44 write hold (/WAIT while TR=0)
//	Copyright (C)2026 Takayuki Hara (HRA!)
//
//	CPU が TR をポーリングせずに R#44 を連続で書いても、TR=0 の間は /WAIT で
//	待たされ、全バイトが VRAM に書き込まれることを確認する。
// --------------------------------------------------------------------

module tb ();
	localparam			clk_base		= 1_000_000_000/85_909_080;	//	ns
	localparam			c_t				= 279;						//	Z80 1T (3.58MHz) [ns]

	localparam			vdp_io0			= 8'h88;
	localparam			vdp_io1			= vdp_io0 + 8'h01;
	localparam			vdp_io2			= vdp_io0 + 8'h02;
	localparam			vdp_io3			= vdp_io0 + 8'h03;

	reg				clk_dummy;
	reg				clk14m;
	reg				slot_reset_n;
	reg				slot_iorq_n;
	reg				slot_rd_n;
	reg				slot_wr_n;
	wire			slot_wait;
	wire			slot_intr;
	wire			slot_data_dir;
	reg		[7:0]	slot_a;
	wire	[7:0]	slot_d;
	wire			oe_n;
	reg		[1:0]	dipsw;
	wire			ws2812_led;
	reg		[1:0]	button;

	wire			tmds_clk_p;
	wire	[2:0]	tmds_d_p;

	wire			O_sdram_clk;
	wire			O_sdram_cke;
	wire			O_sdram_cs_n;
	wire			O_sdram_ras_n;
	wire			O_sdram_cas_n;
	wire			O_sdram_wen_n;
	wire	[31:0]	IO_sdram_dq;
	wire	[10:0]	O_sdram_addr;
	wire	[ 1:0]	O_sdram_ba;
	wire	[ 3:0]	O_sdram_dqm;

	reg		[7:0]	ff_slot_data;
	reg		[7:0]	rdata;
	reg		[7:0]	colors [0:31];
	reg		[7:0]	expected;
	integer			gap_t;					//	I/O サイクル間の空き [T]
	integer			wait_count;
	integer			wait_count_start;
	integer			error_count;
	integer			i;
	integer			y;
	integer			x;

	// --------------------------------------------------------------------
	//	DUT
	// --------------------------------------------------------------------
	tangnano20k_vdp_cartridge u_vdp_cartridge (
		.clk					( clk_dummy				),
		.clk14m					( clk14m				),
		.slot_reset_n			( slot_reset_n			),
		.slot_iorq_n			( slot_iorq_n			),
		.slot_rd_n				( slot_rd_n				),
		.slot_wr_n				( slot_wr_n				),
		.slot_wait				( slot_wait				),
		.slot_intr				( slot_intr				),
		.slot_data_dir			( slot_data_dir			),
		.slot_a					( slot_a				),
		.slot_d					( slot_d				),
		.oe_n					( oe_n					),
		.dipsw					( dipsw					),
		.ws2812_led				( ws2812_led			),
		.button					( button				),
		.i2s_bclk				( 1'b0					),
		.i2s_lrclk				( 1'b0					),
		.i2s_din				( 1'b0					),
		.i2s_en					( 1'b0					),
		.tmds_clk_p				( tmds_clk_p			),
		.tmds_d_p				( tmds_d_p				),
		.O_sdram_clk			( O_sdram_clk			),
		.O_sdram_cke			( O_sdram_cke			),
		.O_sdram_cs_n			( O_sdram_cs_n			),
		.O_sdram_ras_n			( O_sdram_ras_n			),
		.O_sdram_cas_n			( O_sdram_cas_n			),
		.O_sdram_wen_n			( O_sdram_wen_n			),
		.IO_sdram_dq			( IO_sdram_dq			),
		.O_sdram_addr			( O_sdram_addr			),
		.O_sdram_ba				( O_sdram_ba			),
		.O_sdram_dqm			( O_sdram_dqm			)
	);

	assign slot_d	= slot_data_dir ? 8'hZZ : ff_slot_data;

	always #(clk_base/2) begin
		clk14m <= ~clk14m;
	end

	mt48lc2m32b2 u_sdram (
		.Dq					( IO_sdram_dq				),
		.Addr				( O_sdram_addr				),
		.Ba					( O_sdram_ba				),
		.Clk				( O_sdram_clk				),
		.Cke				( O_sdram_cke				),
		.Cs_n				( O_sdram_cs_n				),
		.Ras_n				( O_sdram_ras_n				),
		.Cas_n				( O_sdram_cas_n				),
		.We_n				( O_sdram_wen_n				),
		.Dqm				( O_sdram_dqm				)
	);

	// --------------------------------------------------------------------
	//	Z80 I/O cycle (T1, T2, TW, T3) honoring /WAIT at the falling edge of TW
	// --------------------------------------------------------------------
	task io_access(
		input	[7:0]	address,
		input			is_write,
		input	[7:0]	wdata,
		output	[7:0]	rd
	);
		slot_a			= address;
		ff_slot_data	= is_write ? wdata : 8'hFF;
		#(c_t);
		slot_iorq_n		= 1'b0;
		if( is_write ) begin
			slot_wr_n	= 1'b0;
		end
		else begin
			slot_rd_n	= 1'b0;
		end
		#(c_t + c_t / 2);
		while( slot_wait ) begin
			wait_count	= wait_count + 1;
			#(c_t);
		end
		#(c_t);
		rd				= slot_d;
		slot_iorq_n		= 1'b1;
		slot_rd_n		= 1'b1;
		slot_wr_n		= 1'b1;
		#(c_t / 2 + c_t * gap_t);
	endtask

	task write_io(
		input	[7:0]	address,
		input	[7:0]	wdata
	);
		reg		[7:0]	dummy;
		io_access( address, 1'b1, wdata, dummy );
	endtask

	task read_io(
		input	[7:0]	address,
		output	[7:0]	rd
	);
		io_access( address, 1'b0, 8'h00, rd );
	endtask

	task write_reg(
		input	[5:0]	num,
		input	[7:0]	wdata
	);
		write_io( vdp_io1, wdata );
		write_io( vdp_io1, 8'h80 | num );
	endtask

	task wait_vdp_command;
		reg		[7:0]	st;
		integer			time_out;

		write_reg( 6'd15, 8'd2 );
		time_out = 10000;
		forever begin
			read_io( vdp_io1, st );
			if( st[0] == 1'b0 ) begin
				break;
			end
			time_out = time_out - 1;
			if( time_out == 0 ) begin
				$error( "Time out in wait_vdp_command" );
				$finish;
			end
		end
		write_reg( 6'd15, 8'd0 );
	endtask

	task check_vram(
		input	[16:0]	address,
		input	[7:0]	exp_data
	);
		reg		[7:0]	rd;
		write_reg( 6'd14, { 6'd0, address[15:14] } );
		write_io( vdp_io1, address[7:0] );
		write_io( vdp_io1, { 2'b00, address[13:8] } );
		read_io( vdp_io0, rd );
		if( rd !== exp_data ) begin
			$display( "[ERROR] VRAM[%05X] = %02X (expected %02X)", address, rd, exp_data );
			error_count = error_count + 1;
		end
	endtask

	// --------------------------------------------------------------------
	//	Test bench
	// --------------------------------------------------------------------
	initial begin
		clk_dummy		= 0;
		clk14m			= 0;
		slot_reset_n	= 0;
		slot_iorq_n		= 1;
		slot_rd_n		= 1;
		slot_wr_n		= 1;
		slot_a			= 0;
		ff_slot_data	= 8'hFF;
		dipsw			= 0;
		button			= 0;
		wait_count		= 0;
		error_count		= 0;
		gap_t			= 2;

		for( i = 0; i < 32; i = i + 1 ) begin
			colors[i] = ((i * 5) + 3) & 15;
		end

		repeat(10) @( posedge clk14m );
		slot_reset_n = 1;
		repeat(10) @( posedge clk14m );
		$display( "[test---] Wait initialization" );
		while( slot_wait == 1'b1 ) begin
			@( posedge clk14m );
		end
		repeat(10) @( posedge clk14m );

		//	SCREEN5
		write_reg( 6'd0, 8'h06 );
		write_reg( 6'd1, 8'h40 );
		write_reg( 6'd2, 8'h1F );
		write_reg( 6'd8, 8'h0A );
		write_reg( 6'd9, 8'h00 );

		// ----------------------------------------------------------------
		$display( "[test001] LMMC: R#44 via port#3 without TR polling" );
		write_reg( 6'd17, 8'd36 );				//	R#17 = 36 (auto increment)
		write_io( vdp_io3, 8'd0 );				//	R#36 DXl
		write_io( vdp_io3, 8'd0 );				//	R#37 DXh
		write_io( vdp_io3, 8'd0 );				//	R#38 DYl
		write_io( vdp_io3, 8'd0 );				//	R#39 DYh
		write_io( vdp_io3, 8'd8 );				//	R#40 NXl
		write_io( vdp_io3, 8'd0 );				//	R#41 NXh
		write_io( vdp_io3, 8'd4 );				//	R#42 NYl
		write_io( vdp_io3, 8'd0 );				//	R#43 NYh
		write_io( vdp_io3, colors[0] );			//	R#44 CLR (1st pixel)
		write_io( vdp_io3, 8'd0 );				//	R#45 ARG
		write_io( vdp_io3, 8'hB0 );				//	R#46 LMMC, IMP
		write_reg( 6'd17, 8'h80 | 8'd44 );		//	R#17 = 44 (no increment)

		wait_count_start = wait_count;
		for( i = 1; i < 32; i = i + 1 ) begin
			write_io( vdp_io3, colors[i] );
		end
		$display( "[test001] /WAIT count = %0d", wait_count - wait_count_start );
		if( wait_count == wait_count_start ) begin
			$display( "[ERROR] /WAIT was never asserted during LMMC" );
			error_count = error_count + 1;
		end
		wait_vdp_command();

		for( y = 0; y < 4; y = y + 1 ) begin
			for( x = 0; x < 4; x = x + 1 ) begin
				expected = { colors[y * 8 + x * 2][3:0], colors[y * 8 + x * 2 + 1][3:0] };
				check_vram( y * 128 + x, expected );
			end
		end

		// ----------------------------------------------------------------
		$display( "[test002] LMMC: R#44 via port#1 without TR polling" );
		write_reg( 6'd36, 8'd0 );				//	DX = 0
		write_reg( 6'd37, 8'd0 );
		write_reg( 6'd38, 8'd8 );				//	DY = 8
		write_reg( 6'd39, 8'd0 );
		write_reg( 6'd40, 8'd8 );				//	NX = 8 (4 bytes)
		write_reg( 6'd41, 8'd0 );
		write_reg( 6'd42, 8'd2 );				//	NY = 2
		write_reg( 6'd43, 8'd0 );
		write_reg( 6'd44, colors[0] );			//	1st pixel
		write_reg( 6'd45, 8'd0 );
		write_reg( 6'd46, 8'hB0 );				//	LMMC, IMP

		gap_t = 0;
		wait_count_start = wait_count;
		for( i = 1; i < 16; i = i + 1 ) begin
			write_reg( 6'd44, colors[i] );
		end
		gap_t = 2;
		$display( "[test002] /WAIT count = %0d", wait_count - wait_count_start );
		if( wait_count == wait_count_start ) begin
			$display( "[ERROR] /WAIT was never asserted during LMMC (port#1)" );
			error_count = error_count + 1;
		end
		wait_vdp_command();

		for( y = 0; y < 2; y = y + 1 ) begin
			for( x = 0; x < 4; x = x + 1 ) begin
				expected = { colors[y * 8 + x * 2][3:0], colors[y * 8 + x * 2 + 1][3:0] };
				check_vram( (8 + y) * 128 + x, expected );
			end
		end

		if( error_count == 0 ) begin
			$display( "[test---] PASS" );
		end
		else begin
			$display( "[test---] FAIL: %0d errors", error_count );
		end
		repeat( 100 ) @( posedge clk14m );
		$finish;
	end
endmodule
