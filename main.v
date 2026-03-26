`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 16.03.2026 16:34:13
// Design Name: 
// Module Name: main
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


module main(clk,reset);
    input clk,reset;
    
    
    //ir registers
    wire [3:0] opcode;
    wire [2:0] rs,rt,rd;
    wire [15:0] imm_extend,target_offset;
    wire [15:0] instr_mem_out;
    
    //datapath registers for multi-cycle operation
    reg [7:0] PC;
    reg [15:0] IR,A,B,ALUout,LMD;
    
    //alu
    wire [15:0] aluin1,aluin2,aluresult;
    wire [2:0] ALUcontrol;
    wire Z,C,N;
    
    //register file
    wire [15:0] write_data,read_data1,read_data2;
    wire [2:0] write_addr;
    //wire [2:0] read_addr1,read_addr2;
    
    //data memory
    wire [7:0] data_addr;
    wire [15:0] data_in,data_out;
    
    //control unit
    wire PC_write, IR_write, A_write, B_write, ALUout_write, LMD_write, mem_read, mem_write, reg_write;
    wire ALUsrc1, mem_to_reg;
    wire [1:0] ALUsrc2,reg_dst;
    
    //others
    wire A0; //to check if A is 0, used for BEQZ
    
    //decoding IR
    assign opcode = IR[15:12];
    assign rs = IR[11:9];
    assign rt = IR[8:6];
    assign rd = IR[5:3];
    
    //assigning immediates
    assign imm_extend = {{10{IR[5]}},IR[5:0]};
    assign target_offset = {{7{IR[8]}},IR[8:0]};
    
    //all other assignments
    assign aluin1 = (ALUsrc1)?{8'b0,PC}:A;
    assign aluin2 = (ALUsrc2 == 2'b00)?B:
                    (ALUsrc2 == 2'b01)?imm_extend:
                    (ALUsrc2 == 2'b10)?16'd1:target_offset;
    assign write_addr = (reg_dst == 2'b00)? rd:
                        (reg_dst == 2'b01)? rt:3'b000;
    assign write_data = (mem_to_reg)?LMD:ALUout;
    assign data_addr = ALUout[7:0];
    assign data_in = B;
    assign A0 = (A == 0);
    
    
    //input is PC, output is instruction
    instruction_mem IM(.PC(PC),.IR(instr_mem_out));
    
    //inputs are clk and opcode, outputs all control signals
    control_unit CU(.clk(clk),.reset(reset),.A0(A0),.opcode(opcode),.PC_write(PC_write),
                    .IR_write(IR_write),.A_write(A_write),.B_write(B_write),
                    .ALUout_write(ALUout_write), .LMD_write(LMD_write),.mem_read(mem_read),
                    .mem_write(mem_write),.reg_write(reg_write),.ALUsrc1(ALUsrc1),
                    .ALUsrc2(ALUsrc2),.ALUcontrol(ALUcontrol),.mem_to_reg(mem_to_reg),
                    .reg_dst(reg_dst));
    
    //inputs are clk, write enable, two read addresses and one write address
    //outputs are two read data
    register_file RF(.clk(clk),.write_enable(reg_write),.read_addr1(rs),
                    .read_addr2(rt),.read_data1(read_data1),.read_data2(read_data2),
                    .write_addr(write_addr),.write_data(write_data));
                 
     //inputs are A,B,ALUcontrol. outputs are result, z, n, c, v              
    alu alunit(.A(aluin1),.B(aluin2),.ALUcontrol(ALUcontrol),.result(aluresult),.Z(Z),.N(N),.C(C));
    
    //inputs are clk, memread, memwrite, data addr, data in. output is data out
    data_memory DM(.clk(clk),.data_addr(data_addr),.data_in(data_in),.data_out(data_out),
                    .mem_read(mem_read),.mem_write(mem_write));
                    
    
    always@(posedge clk or posedge reset) begin
        if(reset) begin
            PC <= 8'b0;
            IR <= 15'b0;
            A <= 15'b0;
            B <= 15'b0;
            ALUout <= 15'b0;
            LMD <= 15'b0;
        end
        else begin
            if(PC_write)
                PC <= aluresult[7:0];
            if (IR_write)
                IR <= instr_mem_out;
            if(A_write)
                A <= read_data1;
            if(B_write)
                B <= read_data2;
            if(ALUout_write)
                ALUout <= aluresult;
            if(LMD_write)
                LMD <= data_out;
        end
    end
    
endmodule
