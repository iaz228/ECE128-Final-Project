`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/29/2026 03:32:27 PM
// Design Name: 
// Module Name: accumulator
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


`timescale 1ns / 1ps


module Accumulator_top (
    input  wire       clk,
    input  wire       reset,
    input  wire [2:0] addr_RAM,   // External switches to read C00..C11 after done
    output wire [7:0] result,     // Selected RAM output
    output wire       done,       // High when all 4 matrix elements are in RAM
    output wire [6:0] seg,
    output wire [3:0] an
);

  
    wire       w_rf, w_ram;
    wire       acc_en, acc_clear, acc_sel;
    wire [1:0] DA, SA1, SA2, SA3, SA4;
    wire [2:0] rom_addr;
    wire [2:0] cu_ram_addr;
    wire [3:0] st_out;


    wire [3:0] rom_data;
    wire [3:0] Data1, Data2, Data3, Data4;
    wire [7:0] acc_out;

 done
    wire [2:0] ram_addr_mux = done ? addr_RAM : cu_ram_addr;

    cu uut0 (
        .clk       (clk),
        .reset     (reset),
        .w_rf      (w_rf),
        .rom_addr  (rom_addr),
        .DA        (DA),
        .SA1       (SA1),
        .SA2       (SA2),
        .SA3       (SA3),
        .SA4       (SA4),
        .acc_clear (acc_clear),
        .acc_en    (acc_en),
        .acc_sel   (acc_sel),
        .w_ram     (w_ram),
        .ram_addr  (cu_ram_addr),
        .done      (done),
        .st_out    (st_out)
    );


    ROM uut1 (
        .addr (rom_addr),
        .data (rom_data)
    );


    RF uut2 (
        .Data1 (Data1),
        .Data2 (Data2),
        .Data3 (Data3),
        .Data4 (Data4),
        .SA1   (SA1),
        .SA2   (SA2),
        .SA3   (SA3),
        .SA4   (SA4),
        .D     (rom_data),
        .DA    (DA),
        .W     (w_rf),
        .rst   (reset),
        .clk   (clk)
    );

    Accumulator uut3 (
        .clk     (clk),
        .rst     (reset),
        .clear   (acc_clear),
        .en      (acc_en),
        .sel     (acc_sel),
        .Data1   (Data1),
        .Data2   (Data2),
        .Data3   (Data3),
        .Data4   (Data4),
        .acc_out (acc_out)
    );

    RAM uut4 (
        .i_clk        (clk),
        .i_rst        (reset),
        .i_addr       (ram_addr_mux),
        .i_write_data (acc_out),
        .i_write_en   (w_ram),
        .o_read_data  (result)
    );

    wire        ready;
    wire [15:0] convertedValue;
    wire [1:0]  smallCounterVal;
    wire [3:0]  muxOutput;
    wire [11:0] bcdInput = {4'b0000, result};
    wire        rst_n    = ~reset;

    reg [16:0] refresh_counter;
    always @(posedge clk or posedge reset) begin
        if (reset) refresh_counter <= 17'd0;
        else       refresh_counter <= refresh_counter + 1'b1;
    end

    wire refresh_clk = refresh_counter[16];

    bdc12to16bit converter (
        .clk    (clk),
        .rst    (reset),
        .en     (done),            
        .binary (bcdInput),
        .bcd    (convertedValue),
        .rdy    (ready)
    );

    smallCounter fastCounter (
        .clk   (refresh_clk),
        .rst_n (rst_n),
        .q     (smallCounterVal)
    );

    decoder2to4 dec24 (
        .in  (smallCounterVal),
        .out (an)
    );

    mux4to1 mux (
        .bdcInput     (convertedValue),
        .decoderInput (an),
        .anodeOutput  (muxOutput)
    );

    bcd_7seg_decoder decoder7seg (
        .bcd (muxOutput),
        .seg (seg)
    );

endmodule



module Accumulator (
    input  wire       clk,
    input  wire       rst,
    input  wire       clear,
    input  wire       en,    
    input  wire       sel,  
    input  wire [3:0] Data1,
    input  wire [3:0] Data2,
    input  wire [3:0] Data3,
    input  wire [3:0] Data4,
    output reg  [7:0] acc_out
);

    wire [3:0] op_a = sel ? Data3 : Data1;
    wire [3:0] op_b = sel ? Data4 : Data2;
    wire [7:0] mult_out;
    wire [7:0] adder_out;

    comb_mult u_mult (
        .a (op_a),
        .b (op_b),
        .p (mult_out)
    );

    assign adder_out = acc_out + mult_out;


    always @(posedge clk or posedge rst) begin
        if (rst)
            acc_out <= 8'd0;
        else if (clear)
            acc_out <= 8'd0;
        else if (en)
            acc_out <= adder_out;
    end

endmodule



module RF (
    output wire [3:0] Data1,
    output wire [3:0] Data2,
    output wire [3:0] Data3,
    output wire [3:0] Data4,
    input  wire [1:0] SA1,
    input  wire [1:0] SA2,
    input  wire [1:0] SA3,
    input  wire [1:0] SA4,
    input  wire [3:0] D,
    input  wire [1:0] DA,
    input  wire       W,
    input  wire       rst,
    input  wire       clk
);

    wire [3:0] load_enable;
    wire [3:0] R0, R1, R2, R3;

    Decoder2to4_en dec_w (.m(load_enable), .S(DA), .en(W));

    RegisterNbit #(.N(4)) reg0 (.D(D), .Q(R0), .L(load_enable[0]), .R(rst), .clock(clk));
    RegisterNbit #(.N(4)) reg1 (.D(D), .Q(R1), .L(load_enable[1]), .R(rst), .clock(clk));
    RegisterNbit #(.N(4)) reg2 (.D(D), .Q(R2), .L(load_enable[2]), .R(rst), .clock(clk));
    RegisterNbit #(.N(4)) reg3 (.D(D), .Q(R3), .L(load_enable[3]), .R(rst), .clock(clk));

    Mux4to1_4bit mux1 (.o(Data1), .i0(R0), .i1(R1), .i2(R2), .i3(R3), .s(SA1));
    Mux4to1_4bit mux2 (.o(Data2), .i0(R0), .i1(R1), .i2(R2), .i3(R3), .s(SA2));
    Mux4to1_4bit mux3 (.o(Data3), .i0(R0), .i1(R1), .i2(R2), .i3(R3), .s(SA3));
    Mux4to1_4bit mux4 (.o(Data4), .i0(R0), .i1(R1), .i2(R2), .i3(R3), .s(SA4));

endmodule

module Decoder2to4_en (
    output reg  [3:0] m,
    input  wire [1:0] S,
    input  wire       en
);
    always @(*) begin
        if (!en)
            m = 4'b0000;
        else begin
            case (S)
                2'd0: m = 4'b0001;
                2'd1: m = 4'b0010;
                2'd2: m = 4'b0100;
                2'd3: m = 4'b1000;
                default: m = 4'b0000;
            endcase
        end
    end
endmodule

module Mux4to1_4bit (
    output reg  [3:0] o,
    input  wire [3:0] i0, i1, i2, i3,
    input  wire [1:0] s
);
    always @(*) begin
        case (s)
            2'd0: o = i0;
            2'd1: o = i1;
            2'd2: o = i2;
            2'd3: o = i3;
            default: o = 4'd0;
        endcase
    end
endmodule


module cu (
    input  wire       clk,
    input  wire       reset,
    output reg        w_rf,
    output reg  [2:0] rom_addr,
    output reg  [1:0] DA,
    output reg  [1:0] SA1, SA2, SA3, SA4,
    output reg        acc_clear,
    output reg        acc_en,
    output reg        acc_sel,
    output reg        w_ram,
    output reg  [2:0] ram_addr,
    output reg        done,
    output reg  [3:0] st_out
);

    localparam S0_IDLE      = 4'd0,
               S1_LOAD_R0   = 4'd1,
               S2_LOAD_R1   = 4'd2,
               S3_LOAD_R2   = 4'd3,
               S4_LOAD_R3   = 4'd4,
               S5_MAC1      = 4'd5,
               S6_MAC2      = 4'd6,
               S7_WRITE_RAM = 4'd7,
               S8_DONE      = 4'd8;

    reg [3:0] PS, NS;
    reg [1:0] elem_cnt; // 0: C00, 1: C01, 2: C10, 3: C11


    wire row_i = elem_cnt[1];
    wire col_j = elem_cnt[0];


    always @(posedge clk or posedge reset) begin
        if (reset) begin
            PS       <= S0_IDLE;
            elem_cnt <= 2'd0;
        end else begin
            PS <= NS;
            if (PS == S7_WRITE_RAM && elem_cnt != 2'd3)
                elem_cnt <= elem_cnt + 2'd1;
        end
    end


    always @(*) begin
        // Defaults (prevent inferred latches)
        NS        = PS;
        w_rf      = 1'b0;
        rom_addr  = 3'd0;
        DA        = 2'd0;
        SA1       = 2'd0;
        SA2       = 2'd1;
        SA3       = 2'd2;
        SA4       = 2'd3;
        acc_clear = 1'b0;
        acc_en    = 1'b0;
        acc_sel   = 1'b0;
        w_ram     = 1'b0;
        ram_addr  = {1'b0, elem_cnt};
        done      = 1'b0;
        st_out    = PS;

        case (PS)
            S0_IDLE: begin
                acc_clear = 1'b1;
                NS        = S1_LOAD_R0;
            end

            S1_LOAD_R0: begin
              
                rom_addr  = {1'b0, row_i, 1'b0}; // Addr 0 or 2
                w_rf      = 1'b1;
                DA        = 2'd0;
                acc_clear = 1'b1;
                NS        = S2_LOAD_R1;
            end

            S2_LOAD_R1: begin
                // Load B[0][j] into R1
                rom_addr = {2'b10, col_j};       // Addr 4 or 5
                w_rf     = 1'b1;
                DA       = 2'd1;
                NS       = S3_LOAD_R2;
            end

            S3_LOAD_R2: begin
                // Load A[i][1] into R2
                rom_addr = {1'b0, row_i, 1'b1};  // Addr 1 or 3
                w_rf     = 1'b1;
                DA       = 2'd2;
                NS       = S4_LOAD_R3;
            end

            S4_LOAD_R3: begin
                // Load B[1][j] into R3
                rom_addr = {2'b11, col_j};       // Addr 6 or 7
                w_rf     = 1'b1;
                DA       = 2'd3;
                NS       = S5_MAC1;
            end

            S5_MAC1: begin
                // Accumulate A[i][0] * B[0][j]
                acc_sel = 1'b0;
                acc_en  = 1'b1;
                NS      = S6_MAC2;
            end

            S6_MAC2: begin
                // Accumulate + A[i][1] * B[1][j]
                acc_sel = 1'b1;
                acc_en  = 1'b1;
                NS      = S7_WRITE_RAM;
            end

            S7_WRITE_RAM: begin
                // Store C[i][j] into RAM[elem_cnt]
                w_ram    = 1'b1;
                ram_addr = {1'b0, elem_cnt};
                if (elem_cnt == 2'd3)
                    NS = S8_DONE;
                else
                    NS = S1_LOAD_R0;
            end

            S8_DONE: begin
                done = 1'b1;
                NS   = S8_DONE;
            end

            default: NS = S0_IDLE;
        endcase
    end

endmodule



module RAM(i_clk, i_rst,  i_addr, i_write_data,i_write_en, o_read_data);

parameter DATA_W = 8;
parameter SIZE = 8;
parameter ADDR_W = 3;

input i_clk, i_rst, i_write_en;
input [ADDR_W-1:0] i_addr;
input [DATA_W-1:0] i_write_data;
output reg [DATA_W-1:0] o_read_data;

reg [DATA_W-1:0] mem[0:SIZE-1];// 8 words, each has 4 bits

integer i;

always @(posedge i_clk) begin
	if(i_rst) begin
		for (i=0; i<SIZE;i=i+1) begin
			mem[i] <= 0;
		end
	end
	
	else begin
	if(i_write_en)
	  mem[i_addr] <= i_write_data;
	  else
	  o_read_data<=mem[i_addr];
		end
	end
endmodule	


module RegisterNbit(D, Q,  L, R, clock);
	parameter N = 4; // number of bits
	output reg [N-1:0]Q; // registered output
	input [N-1:0]D; // data input
	input L; // load enable
	input R; // positive logic asynchronous reset
	input clock; // positive edge clock
	
	always @(posedge clock or posedge R) begin
		if(R)
			Q <= 0;
		else if(L)
			Q <= D;
		else
			Q <= Q;
	end
endmodule

module Decoder1to2(m, S, en);
	input S; // select
	input en; // enable (positive logic)
	output [1:0]m; // 32 minterms
	
	assign m[0] = ~S&en;
	assign m[1] = S&en;
	
endmodule

module Mux2to1Nbit(o, i1,i2, s);
   input [3:0] i1,i2;
   input  s;
   output reg  [3:0] o;
 
always @(s or i1 or i2)
begin
   case (s)
      1'b0 : o = i1;
      1'b1 : o = i2;
      default : o = 4'b0;
   endcase
end
endmodule

module ROM (
    input [2:0] addr,
    output [3:0] data
);
    // 8 words, 4 bits wide
    reg [3:0] mem [0:7];


    initial begin
        $readmemh("rom_init.mem", mem);
    end

    assign data = mem[addr];

endmodule

module bcd_7seg_decoder(input [3:0] bcd, output reg [6:0] seg);

always @(bcd) begin
    case(bcd)
        4'd0: seg = 7'b1000000;
        4'd1: seg = 7'b1111001;
        4'd2: seg = 7'b0100100;
        4'd3: seg = 7'b0110000;
        4'd4: seg = 7'b0011001;
        4'd5: seg = 7'b0010010;
        4'd6: seg = 7'b0000010;
        4'd7: seg = 7'b1111000;
        4'd8: seg = 7'b0000000;
        4'd9: seg = 7'b0010000;
        default: seg = 7'b1111111;
    endcase
   end
endmodule

module bdc12to16bit(input  wire clk, input  wire rst, input wire en, input  wire [11:0] binary, output reg  [15:0] bcd, output reg rdy);

    // State Encoding
    localparam IDLE  = 3'd0;
    localparam SETUP = 3'd1;
    localparam ADD   = 3'd2;
    localparam SHIFT = 3'd3;
    localparam DONE  = 3'd4;

    reg [2:0]  state;
    reg [27:0] bcd_data;     // [27:24]=Thousands, [23:20]=Hundreds, [19:16]=Tens, [15:12]=Ones, [11:0]=Binary
    reg [3:0]  sh_counter;   // Counts up to 12 shifts
    reg [1:0]  add_counter;  // Cycles through 4 BCD digits (0 to 3)

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state       <= IDLE;
            bcd_data    <= 28'b0;
            sh_counter  <= 4'd0;
            add_counter <= 2'd0;
            rdy         <= 1'b0;
            bcd         <= 16'b0;
        end else begin
            case (state)
                IDLE: begin
                    rdy <= 1'b0;
                    if (en) begin
                        state <= SETUP;
                    end
                end

                SETUP: begin
                    bcd_data    <= {16'b0, binary};
                    sh_counter  <= 4'd0;
                    add_counter <= 2'd0;
                    rdy         <= 1'b0;
                    state       <= ADD;
                end

                ADD: begin
                    // Check each BCD digit sequentially; if > 4, add 3
                    case (add_counter)
                        2'd0: begin
                            if (bcd_data[15:12] > 4)
                                bcd_data[15:12] <= bcd_data[15:12] + 4'd3;
                            add_counter <= add_counter + 1'b1;
                        end
                        2'd1: begin
                            if (bcd_data[19:16] > 4)
                                bcd_data[19:16] <= bcd_data[19:16] + 4'd3;
                            add_counter <= add_counter + 1'b1;
                        end
                        2'd2: begin
                            if (bcd_data[23:20] > 4)
                                bcd_data[23:20] <= bcd_data[23:20] + 4'd3;
                            add_counter <= add_counter + 1'b1;
                        end
                        2'd3: begin
                            if (bcd_data[27:24] > 4)
                                bcd_data[27:24] <= bcd_data[27:24] + 4'd3;
                            add_counter <= 2'd0;
                            state       <= SHIFT;
                        end
                    endcase
                end

                SHIFT: begin
                    bcd_data   <= bcd_data << 1;     // Shift entire register left by 1
                    sh_counter <= sh_counter + 1'b1;

                    if (sh_counter == 4'd11) begin   // 12 shifts complete (0 through 11)
                        state <= DONE;
                    end else begin
                        state <= ADD;
                    end
                end

                DONE: begin
                    rdy   <= 1'b1;
                    bcd   <= bcd_data[27:12];        // Extract final 16-bit BCD result
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule


module t_ff (input  wire clk, input  wire rst_n, wire t, output reg  q);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            q <= 1'b0;
        end else begin
            if (t)
                q <= ~q;
            else
                q <= q;
        end
    end

endmodule

module smallCounter (input  wire clk, input  wire rst_n, output wire [1:0] q);

    wire [1:0] t;

    // Toggle logic equations
    assign t[0]  = 1'b1;
    assign t[1]  = q[0];
    
    t_ff ff0 (.clk(clk), .rst_n(rst_n), .t(t[0]), .q(q[0]));
    t_ff ff1 (.clk(clk), .rst_n(rst_n), .t(t[1]), .q(q[1]));

endmodule


module decoder2to4(input [1:0] in, output reg [3:0] out);

    always @(*) begin
        case(in)
            2'b00: out = 4'b1110;
            2'b01: out = 4'b1101;
            2'b10: out = 4'b1011;
            2'b11: out = 4'b0111;
            default: out = 4'b1110;
        endcase
    end
endmodule

module mux4to1(input [15:0] bdcInput, [3:0] decoderInput, output reg [3:0] anodeOutput);

    always @(*) begin
        case(decoderInput)
            4'b1110: anodeOutput = bdcInput[3:0];
            4'b1101: anodeOutput = bdcInput[7:4];
            4'b1011: anodeOutput = bdcInput [11:8];
            4'b0111: anodeOutput = bdcInput [15:12];
            default: anodeOutput = 4'd0;
        endcase
    end
endmodule

module comb_mult (
    input  [3:0] a,
    input  [3:0] b,
    output [7:0] p
);


    wire [7:0] m0 = {4'b0000, ({4{b[0]}} & a)};       // b[0] * a
    wire [7:0] m1 = {3'b000,  ({4{b[1]}} & a), 1'b0};  // b[1] * a shifted left 1
    wire [7:0] m2 = {2'b00,   ({4{b[2]}} & a), 2'b0};  // b[2] * a shifted left 2
    wire [7:0] m3 = {1'b0,    ({4{b[3]}} & a), 3'b0};  // b[3] * a shifted left 3

    // Sum partial products combinations
    wire [7:0] s1 = m0 + m1;
    wire [7:0] s2 = s1 + m2;
    wire [7:0] s3 = s2 + m3;

    assign p = s3;

endmodule
