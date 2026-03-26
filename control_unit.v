`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 16.03.2026 16:51:07
// Design Name: 
// Module Name: control_unit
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


module control_unit(clk,reset,A0,opcode,PC_write,IR_write,A_write,B_write,ALUout_write,LMD_write,
                    mem_read,mem_write,reg_write, ALUsrc1,ALUsrc2,ALUcontrol,mem_to_reg,
                    reg_dst);

    input clk,reset;
    input A0;
    input [3:0] opcode;
    
    reg [3:0] state,next_state;
    parameter FETCH = 4'b0000, DECODE = 4'b0001, EX_R = 4'b0010, EX_I = 4'b0011, 
                EX_ADDR = 4'b0100, BRANCH = 4'b0101, MEMREAD = 4'b0110, MEMWRITE = 4'b0111, 
                WRITEBACK = 4'b1000, JUMP = 4'b1001, HALT = 4'b1111;
    parameter ADD = 3'b000, SUB = 3'b001, NAND = 3'b010, NOR = 3'b011, S_LEFT = 3'b100,
                S_RIGHT = 3'b101;
    
    //control signals
    output reg PC_write;
    output reg IR_write;
    output reg A_write, B_write;
    output reg ALUout_write;
    output reg LMD_write;
    output reg mem_read,mem_write; //data memory!!
    output reg reg_write;
    
    //multiplexer signals
    output reg ALUsrc1; //0 for A, 1 for PC
    output reg [1:0] ALUsrc2; //0 for B, 1 for immediate, 2 for value 1, 3 for target offset
    //output reg PC_src; //0 for PC+1, 1 for ALUout !!not required, but map ALUout to PC!!
    output reg mem_to_reg; //0 for ALUout, 1 for data out written into register file
    output reg [1:0] reg_dst; //0 for r-type, 1 for i-type, 2 for j-type(branch)
    
    output reg [2:0] ALUcontrol; //to control ALU operation
    
    
    initial begin
        state = FETCH;
    end
    
    always@(*) begin
        PC_write = 0; IR_write = 0; A_write = 0; B_write = 0; ALUout_write = 0;
        LMD_write = 0; mem_read = 0; mem_write = 0; reg_write = 0; ALUsrc1 = 0;
        //PC_src = 0; 
        mem_to_reg = 0;reg_dst = 2'b00;
        ALUsrc2 = 2'b00; ALUcontrol = 3'b000; 
        
        case(state)
            FETCH: begin //fetch state
                    next_state = DECODE;
                    IR_write = 1;
                    ALUsrc1 = 1;
                    ALUsrc2 = 2;
                    ALUcontrol = 3'b000;
                    PC_write = 1;
                    //PC_src = 0;
                    end
                    
            DECODE: begin //decode stage
                    A_write = 1;
                    B_write = 1;
                    case(opcode)
                        4'd0,4'd2,4'd4,4'd5: next_state = EX_R; //add sub nand nor
                        4'd1,4'd10,4'd11: next_state = EX_I; //addi sl sr
                        4'd6,4'd7: next_state = EX_ADDR; //load store
                        4'd8: next_state = BRANCH; //branch
                        4'd9: next_state = JUMP; //jump
                        4'd15: next_state = HALT; //halt
                        default: next_state = EX_R; 
                    endcase
                    end
                    
            EX_R: begin //execute R-type instruction
                    case(opcode)
                        4'd0: ALUcontrol = ADD;
                        4'd2: ALUcontrol = SUB;
                        4'd4: ALUcontrol = NAND;
                        4'd5: ALUcontrol = NOR;
                        default: ALUcontrol = ADD;
                    endcase
                    ALUout_write = 1;
                    ALUsrc1 = 0;
                    ALUsrc2 = 0;
                    next_state = WRITEBACK;
                    end
                    
            EX_I: begin //execute I-type instruction
                    case(opcode)
                        4'd1: ALUcontrol = ADD;
                        4'd10: ALUcontrol = S_LEFT;
                        4'd11: ALUcontrol = S_RIGHT;
                        default: ALUcontrol = ADD;
                    endcase
                    ALUout_write = 1;
                    ALUsrc1 = 0;
                    ALUsrc2 = 1;
                    next_state = WRITEBACK;
                    end
                    
            EX_ADDR: begin //execute address calculation
                    case(opcode)
                        4'd6: next_state = MEMREAD;
                        4'd7: next_state = MEMWRITE;
                        default: next_state = MEMREAD;
                    endcase
                    ALUout_write = 1;
                    ALUsrc2 = 1;
                    end
                    
            BRANCH: begin //to handle BEQZ instruction
                        ALUsrc1 = 1;
                        ALUsrc2 = 3;
                        ALUcontrol = ADD;
                        ALUout_write = 1;
                        //PC_src = 1;
                        PC_write = (A0 == 1);
                        next_state = FETCH;
                    end
                    
            JUMP: begin //to handle jump instruction
                    ALUsrc1 = 1;
                    ALUsrc2 = 3;
                    ALUcontrol = ADD;
                    ALUout_write = 1;
                    PC_write = 1;
                    next_state = FETCH;
                    end
                    
            MEMREAD: begin //read from memory
                        mem_read = 1;
                        LMD_write = 1;
                        next_state = WRITEBACK;
                        end
                        
            MEMWRITE: begin //store into memory
                        mem_write = 1;
                        next_state = FETCH;
                        end
                        
            WRITEBACK: begin //write data back into register file
                        case(opcode)
                            4'd0,4'd2,4'd4,4'd5: begin //add sub nand nor
                                                    reg_dst = 0; mem_to_reg = 0; end
                            4'd1,4'd10,4'd11: begin //addi sl sr
                                                reg_dst = 1; mem_to_reg = 0; end
                            4'd6: begin //load
                                    reg_dst = 1; mem_to_reg = 1; end
                            default: begin 
                                        reg_dst = 0; mem_to_reg = 0; end
                        endcase
                        reg_write = 1;
                        next_state = FETCH;
                        end
        endcase
    end
    
    always@(posedge clk or posedge reset) begin
        if(reset) state <= FETCH;
        else state <= next_state;
    end
    
endmodule
