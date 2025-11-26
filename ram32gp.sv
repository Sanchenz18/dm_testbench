`include "define.sv"
import mem_pkg::*;

module ram32gp #(
    parameter RAM_WIDTH  = 256,
    parameter RAM_DEEPTH = 32
) (
    input  logic         clk,

    // Channel A
    input  mode_e        WRDSLa,  // 2-bit write mode, 32bit or 64bit
    // 00 -> 32 | 01 -> 64

    input  logic         RSTNa,
    input  logic         CSa,
    input  logic         WRa,
    input  ram_wide_t    DINa,    // 31x8bit input data
    input  ram_deep_t    ADDRa,   // 32bit address
    output ram_vs_o_t    DOUTa,   // 4x64bit vector source

    // Channel B
    input  logic         RSTNb,
    input  logic         CSb,
    input  logic         WRb,
    input  ram_wide_t    DINb,    // 256bit input data
    input  ram_deep_t    ADDRb,   // 32bit address
    output ram_wide_t    DOUTb    // 31x8bit width
);
    localparam GEN_LOOP = 32;
    // localparam WRDSLb = 2'b0;  // B32 in b channel
    mode_e WRDSLb;

    // Address Mapping
    ram_adr_t mem_adr_a;  // depth address, ADDRa MSB 27
    ram_adr_t mem_adr_b;  // 
    ram_csa_t mem_csa_a;  // chip select address of A, ADDRa LSB 5
    ram_csa_t mem_csa_b;  // 

    // Controls
    ////////
    // Signals For A
    ram_wide_t blk_din_a           ;
    uint       blk_cs_a            ;  // chip select
    uint       blk_csw_a           ;  // chip select of write
    uint       blk_adr_a [31:0]    ;  // deepth address of 32 blocks
    ////////
    // Signals For B
    ram_wide_t blk_din_b           ;
    uint       blk_cs_b            ;  // chip select
    uint       blk_csw_b           ;  // chip select of write
    uint       blk_adr_b [31:0]    ;  // deepth address of all blocks
    ////////
    // Overflow Handler
    uint       hadlr_csa_a         ;  // cs address exception handler
    uint       hadlr_csa_b         ;  // enable ADDR+1

    ram_wide_t blk_d_o_a,DOUTa_r   ;  // connect block ram directly
    ram_wide_t blk_d_o_b,DOUTb_r   ;  // tempory register

    assign WRDSLb = B32;  // B32 in b channel

    ////////
    // STAGE 1
    // Main > blk_csw_a  > blk_csw_b
    //      > blk_adr_a  > blk_adr_b
    //      > blk_din_a  > blk_din_b

    ////////
    // Channel A
    assign mem_csa_a = ADDRa[ 4:0];
    assign mem_adr_a = ADDRa[31:5];

    assign hadlr_csa_a  = is_out_bound(WRDSLa,mem_csa_a)
                        ? gen_overf_mask(WRDSLa,mem_csa_a)
                        : 'b0
                        ;
    assign blk_csw_a    = is_out_bound(WRDSLa,mem_csa_a)
                        ? gen_overf_mask(WRDSLa,mem_csa_a)
                        : gen_cs_mask(WRDSLa,mem_csa_a)
                        ;
    assign blk_adr_a[0] = mem_adr_a;  // frist address

    generate
        for (genvar i=1;i<GEN_LOOP;i++) begin : calc_blk_cs_a
            assign blk_adr_a[i] = (hadlr_csa_a[i] )
                                ? {5'b0,(mem_adr_a + 'd1)}
                                : {5'b0,(mem_adr_a      )}
                                ;
        end
    endgenerate

    assign blk_cs_a = {32{CSa}} & blk_csw_a;
    assign blk_din_a = gen_blk_d_io(IN,DINa,mem_csa_a);

    ////////
    // Channel B
    assign mem_csa_b = ADDRb[ 4:0];
    assign mem_adr_b = ADDRb[31:5];

    assign hadlr_csa_b  = is_out_bound(WRDSLa,mem_csa_b)
                        ? gen_overf_mask(WRDSLa,mem_csa_b)
                        : 'b0
                        ;
    assign blk_csw_b    = is_out_bound(WRDSLa,mem_csa_b)
                        ? gen_overf_mask(WRDSLa,mem_csa_b)
                        : gen_cs_mask(WRDSLa,mem_csa_b)
                        ;
    assign blk_adr_b[0] = mem_adr_b;  // frist address

    generate
        for (genvar j=1;j<GEN_LOOP;j++) begin : calc_blk_cs_b
            assign blk_adr_b[j] = (hadlr_csa_b[j] )
                                ? (mem_adr_b + 'd1)
                                : (mem_adr_b      )
                                ;
        end
    endgenerate

    assign blk_cs_b = {32{CSb}} & blk_csw_b;
    assign blk_din_b = gen_blk_d_io(IN,DINb,mem_csa_b);

    ////////
    // STAGE 2
    // Main > blk_d_o_a  > blk_d_o_b
    //      > DOUTa      > DOUTb

    assign DOUTa_r= gen_blk_d_io(OUT,blk_d_o_a,mem_csa_a);
    assign DOUTb_r= gen_blk_d_io(OUT,blk_d_o_b,mem_csa_b);

    // Concatenate output data from all blocks
    `ALWAYS_FF_PN_RAM_A begin : output_channel_a
        if (!RSTNa) DOUTa <= 'b0;
        else        DOUTa <= DOUTa_r;
    end

    `ALWAYS_FF_PN_RAM_B begin : output_channel_b
        if (!RSTNb) DOUTb <= 'b0;
        else        DOUTb <= DOUTb_r;
    end

    ////////
    // Instantiate 8 RAM Chunks
    generate
        for (genvar i=0;i<GEN_LOOP;i++) begin : gen_ram_blocks
            ram8_block #(
                .RAM_WIDTH  (8 ),
                .RAM_DEEPTH (32)
            ) u_ram_block (
                .clk    (clk),
                
                .RSTNa  ( RSTNa        ),
                .CSa    ( blk_cs_a[i]  ),
                .WRa    ( WRa          ),
                .DINa   ( blk_din_a[i] ),
                .ADDRa  ( blk_adr_a[i] ),
                .DOUTa  ( blk_d_o_a[i] ),
                
                .RSTNb  ( RSTNb        ),
                .CSb    ( blk_cs_b[i]  ),
                .WRb    ( WRb          ),
                .DINb   ( blk_din_b[i] ),
                .ADDRb  ( blk_adr_b[i] ),
                .DOUTb  ( blk_d_o_b[i] )
            );
        end
    endgenerate

endmodule
