import isa_pkg::*;
import tcore_pkg::*;

module tcore_tb;
    timeunit 1ns;
    timeprecision 1ps;

    typedef logic [XLEN-1:0] word_t;
    logic clk = 0;
    logic rst = 1;
    word_t imem_addr, imem_instr, dmem_addr, dmem_wdata, dmem_rdata, trap_value;
    logic imem_fault, dmem_req, dmem_fault, trap;
    logic [3:0] dmem_byte_mask;
    exception_t trap_cause;

    tcore dut (
        .clk, .rst, .imem_addr, .imem_instr, .imem_fault,
        .dmem_req, .dmem_addr, .dmem_wdata, .dmem_byte_mask, .dmem_rdata, .dmem_fault,
        .trap, .trap_cause, .trap_value
    );

    imem #(.DEPTH_WORDS(2048)) rom (
        .addr(imem_addr), .instr(imem_instr), .fault(imem_fault)
    );
    dmem #(.DEPTH_WORDS(64)) ram (
        .clk, .req(dmem_req), .addr(dmem_addr), .wdata(dmem_wdata),
        .byte_mask(dmem_byte_mask), .rdata(dmem_rdata), .fault(dmem_fault)
    );

    word_t expected_pc;
    word_t expected_regs[NUM_REGS];
    int checks = 0;

    // Sample the bus before the rising edge and architectural state after NBA updates.
    task automatic tick();
        #5 clk = 1;
        #5 clk = 0;
    endtask

    task automatic check_state();
        if (imem_addr !== expected_pc)
            $fatal(1, "PC expected %h, got %h", expected_pc, imem_addr);
        for (int i = 0; i < NUM_REGS; i++) begin
            if (dut.registers.regs[i] !== expected_regs[i])
                $fatal(1, "Step %0d x%0d expected %h, got %h",
                       checks, i, expected_regs[i], dut.registers.regs[i]);
        end
    endtask

    task automatic reset_core();
        rst = 1;
        tick();
        expected_pc = BOOT_ADDR;
        expected_regs = '{default: '0};
        check_state();
        if ({trap, dmem_req, dmem_byte_mask} !== 6'b00_1111) $fatal(1, "Reset outputs");
        rst = 0;
    endtask

    // Supply one instruction at the predicted PC. The DUT fetches through imem.
    // For stores, result is the full expected memory word after the write.
    task automatic step(input word_t instr, input int rd = 0, input word_t result = 0,
                        input word_t delta = 4, input logic req = 0,
                        input logic [3:0] mask = 4'hf);
        rom.mem[expected_pc >> 2] = instr;
        #1;
        checks++;
        if (trap !== 0 || imem_instr !== instr)
            $fatal(1, "PC %h instr %h fetch/trap error cause=%0d", expected_pc, instr, trap_cause);
        if (dmem_req !== req || dmem_byte_mask !== mask || (req && dmem_addr !== 32'h40))
            $fatal(1, "PC %h unexpected bus req=%b mask=%b addr=%h",
                   expected_pc, dmem_req, dmem_byte_mask, dmem_addr);
        tick();
        expected_pc += delta;
        if (rd != 0) expected_regs[rd] = result;
        check_state();
        if (mask != 4'hf && ram.mem[16] !== result)
            $fatal(1, "Store %h expected %h, got %h", instr, result, ram.mem[16]);
    endtask

    // Traps must hold the PC and suppress register writes across consecutive edges.
    task automatic fault_case(input word_t instr, input exception_t cause, input word_t value);
        logic access_fault;
        reset_core();
        if (cause == EXC_INSTR_ACCESS) begin
            step(32'h0000_106f, 0, 0, 4096);  // jal x0, +4096, beyond ROM
        end else begin
            rom.mem[expected_pc >> 2] = instr;
        end
        access_fault = cause == EXC_LOAD_ACCESS || cause == EXC_STORE_ACCESS;
        checks++;
        repeat (2) begin
            #1;
            if (trap !== 1 || trap_cause !== cause || trap_value !== value)
                $fatal(1, "Instr %h expected trap %0d/%h got %b %0d/%h",
                       instr, cause, value, trap, trap_cause, trap_value);
            if (dmem_req !== access_fault || dmem_fault !== access_fault)
                $fatal(1, "Unexpected fault request for %h", instr);
            tick();
            check_state();
        end
    endtask

    initial begin
        reset_core();
        step(32'hff80_0093, 1, -8);  // addi x1,x0,-8
        step(32'h0030_0113, 2, 3);  // addi x2,x0,3
        step(32'h0091_0013);  // addi x0,x2,9
        step(32'h0020_81b3, 3, -5);  // add x3,x1,x2
        step(32'h4020_81b3, 3, -11);  // sub x3,x1,x2
        step(32'h0020_91b3, 3, -64);  // sll x3,x1,x2
        step(32'h0020_a1b3, 3, 1);  // slt x3,x1,x2
        step(32'h0020_b1b3, 3, 0);  // sltu x3,x1,x2
        step(32'h0020_c1b3, 3, -5);  // xor x3,x1,x2
        step(32'h0020_d1b3, 3, 32'h1fff_ffff);  // srl x3,x1,x2
        step(32'h4020_d1b3, 3, -1);  // sra x3,x1,x2
        step(32'h0020_e1b3, 3, -5);  // or x3,x1,x2
        step(32'h0020_f1b3, 3, 0);  // and x3,x1,x2
        step(32'hff90_a193, 3, 1);  // slti x3,x1,-7
        step(32'h0030_b193, 3, 0);  // sltiu x3,x1,3
        step(32'hfff0_c193, 3, 7);  // xori x3,x1,-1
        step(32'h0010_e193, 3, -7);  // ori x3,x1,1
        step(32'h00f0_f193, 3, 8);  // andi x3,x1,15
        step(32'h01f1_1193, 3, 32'h8000_0000);  // slli x3,x2,31
        step(32'h01f0_d193, 3, 1);  // srli x3,x1,31
        step(32'h41f0_d193, 3, -1);  // srai x3,x1,31
        step(32'h0220_81b3, 3, -24);  // mul x3,x1,x2
        step(32'h0210_91b3, 3, 0);  // mulh x3,x1,x1
        step(32'h0210_a1b3, 3, -8);  // mulhsu x3,x1,x1
        step(32'h0210_b1b3, 3, 32'hffff_fff0);  // mulhu x3,x1,x1
        step(32'h8123_4237, 4, 32'h8123_4000);  // lui x4,0x81234
        step(32'h5672_0213, 4, 32'h8123_4567);  // addi x4,x4,0x567
        step(32'h0440_2023, 0, 32'h8123_4567, 4, 1, 4'b0000);  // sw x4,64(x0)
        step(32'h0430_0183, 3, 32'hffff_ff81, 4, 1);  // lb x3,67(x0)
        step(32'h0430_4183, 3, 129, 4, 1);  // lbu x3,67(x0)
        step(32'h0420_1183, 3, 32'hffff_8123, 4, 1);  // lh x3,66(x0)
        step(32'h0420_5183, 3, 32'h8123, 4, 1);  // lhu x3,66(x0)
        step(32'h0410_00a3, 0, 32'h8123_f867, 4, 1, 4'b1101);  // sb x1,65(x0)
        step(32'h0420_0123, 0, 32'h8103_f867, 4, 1, 4'b1011);  // sb x2,66(x0)
        step(32'h0420_0023, 0, 32'h8103_f803, 4, 1, 4'b1110);  // sb x2,64(x0)
        step(32'h0410_01a3, 0, 32'hf803_f803, 4, 1, 4'b0111);  // sb x1,67(x0)
        step(32'h0440_1123, 0, 32'h4567_f803, 4, 1, 4'b0011);  // sh x4,66(x0)
        step(32'h0420_1023, 0, 32'h4567_0003, 4, 1, 4'b1100);  // sh x2,64(x0)
        step(32'h0400_2183, 3, 32'h4567_0003, 4, 1);  // lw x3,64(x0)
        step(32'h0ff0_000f);  // fence
        step(32'h0010_8463, 0, 0, 8);  // beq x1,x1,8
        step(32'hfe20_9ce3, 0, 0, -8);  // bne x1,x2,-8
        step(32'h0020_c463, 0, 0, 8);  // blt x1,x2,8
        step(32'h0020_d463);  // bge x1,x2,8
        step(32'h0020_e463);  // bltu x1,x2,8
        step(32'h0020_f463, 0, 0, 8);  // bgeu x1,x2,8
        step(32'h0000_1297, 5, expected_pc + 4096);  // auipc x5,1
        step(32'h00c0_036f, 6, expected_pc + 4, 12);  // jal x6,12
        step(32'h0013_03e7, 7, expected_pc + 4, -8);  // jalr x7,1(x6)

        fault_case(32'h0000_0073, EXC_ECALL_U, 0);
        fault_case(32'h0010_0073, EXC_BREAKPOINT, BOOT_ADDR);
        fault_case(32'hffff_ffff, EXC_ILLEGAL_INSTR, 32'hffff_ffff);
        fault_case(32'h0020_00ef, EXC_INSTR_MISALIGNED, BOOT_ADDR + 2);  // jal x1, 2
        fault_case(32'h0010_1083, EXC_LOAD_MISALIGNED, 1);  // lh x1, 1(x0)
        fault_case(32'h0400_2123, EXC_STORE_MISALIGNED, 66);  // sw x0, 66(x0)
        fault_case(32'h1000_2083, EXC_LOAD_ACCESS, 256);
        fault_case(32'h1000_2023, EXC_STORE_ACCESS, 256);
        fault_case(0, EXC_INSTR_ACCESS, BOOT_ADDR + 4096);
        if (ram.mem[16] !== 32'h4567_0003) $fatal(1, "Fault corrupted RAM");
        reset_core();
        $display("PASS: %0d TCore checks", checks);
        $finish;
    end
endmodule
