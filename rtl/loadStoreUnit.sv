import isa_pkg::*;
import tcore_pkg::*;

module loadStoreUnit ( //little endian
    input mem_size_t            mem_size,
    input logic                 load_unsigned,
    input logic      [XLEN-1:0] addr,
    input logic      [XLEN-1:0] store_data,
    input logic      [XLEN-1:0] mem_rdata,

    output logic [XLEN-1:0] mem_addr,
    output logic [XLEN-1:0] load_data,
    output logic [XLEN-1:0] mem_wdata,
    output logic [     3:0] byte_mask,  // Active-low. Lane 0 is the least significant byte.
    output logic misaligned // we ensure we are accessing a single word and not 2
);

    logic [ 7:0] selected_byte;
    logic [15:0] selected_half;

    logic [ 1:0] byte_offset;

    assign byte_offset = addr[1:0];
    assign mem_addr    = {addr[XLEN-1:2], 2'b00};

    // Keep the request independent of the memory response.
    always_comb begin
        misaligned = 1'b0;
        byte_mask  = '1;
        mem_wdata  = '0;

        case (mem_size)
            MEM_BYTE: begin
                byte_mask = ~(4'b0001 << byte_offset);
                mem_wdata = {4{store_data[7:0]}};
            end
            MEM_HALF: begin
                byte_mask  = byte_offset[1] ? 4'b0011 : 4'b1100;
                mem_wdata  = {2{store_data[15:0]}};
                misaligned = byte_offset[0];
            end
            MEM_WORD: begin
                byte_mask  = 4'b0000;
                mem_wdata  = store_data;
                misaligned = (byte_offset != 2'b00);
            end
            default: misaligned = 1'b1;
        endcase
    end

    assign selected_byte = mem_rdata[8*byte_offset+:8];
    assign selected_half = byte_offset[1] ? mem_rdata[31:16] : mem_rdata[15:0];

    always_comb begin
        case (mem_size)
            MEM_BYTE: load_data = {{24{!load_unsigned && selected_byte[7]}}, selected_byte};
            MEM_HALF: load_data = {{16{!load_unsigned && selected_half[15]}}, selected_half};
            MEM_WORD: load_data = mem_rdata;
            default:  load_data = '0;
        endcase
    end

endmodule
