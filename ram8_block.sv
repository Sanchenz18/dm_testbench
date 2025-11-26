`include "define.sv"
import mem_pkg::*;

module ram8_block #(
    parameter RAM_WIDTH  = 8 ,
    parameter RAM_DEEPTH = 32
) (
    input  logic         clk,

    ////////
    // Signals For A
    input  logic        RSTNa,
    input  logic          CSa,
    input  logic          WRa,
    input  blk_wdth_t    DINa,
    input  blk_dpth_t   ADDRa,
    output blk_wdth_t   DOUTa,

    ////////
    // Signals For B
    input  logic        RSTNb,
    input  logic          CSb,
    input  logic          WRb,
    input  blk_wdth_t    DINb,
    input  blk_dpth_t   ADDRb,
    output blk_wdth_t   DOUTb
);

    // Accessiable memory main body
    blk_aiody_t mem_aiody [RAM_DETH-1:0];

    // Write control signals
    logic       wena,wenb    ;
    logic       conflect_w   ;
    logic       wa_vld,wb_vld;
    blk_queue_t wque_a       ;  // enable Wa after Wb, when conflected

    assign wena = CSa & WRa;
    assign wenb = CSb & WRb;

    // Conflect detection
    assign conflect_w = wena & wenb & (ADDRa==ADDRb);

    assign wa_vld = wque_a[0];
    assign wb_vld = wenb;

    assign non_cflc = ~WRa;

    `ALWAYS_FF_PN_RAM_A begin : write_queue_a
        if (!RSTNa) wque_a <= 2'b0;
        else if (conflect_w)
             wque_a <= {wena,1'b0};
        else wque_a <= non_cflc ? {1'b0,wque_a[1]} : {1'b0,wena};
             // secend clk shifft queue right, or assign non-conflect condition
    end

    // Priority scheme: Port B > Port A (delayed in conflict)
        // - Port B writes immediately
        // - Port A writes in next cycle (via wque_a)
    `ALWAYS_COMB begin : write_channel

        // Port A write (with conflict resolution)
        if (wa_vld) mem_aiody[ADDRa] = DINa;

        // Port B write (higher priority, can be overrided by A)
        if (wb_vld) mem_aiody[ADDRb] = DINb;

        // for Ram write logic, else's not recommended
    end

    // output control
    assign DOUTa = (CSa & ~WRa) ? mem_aiody[ADDRa] : 'b0;
    assign DOUTb = (CSb & ~WRb) ? mem_aiody[ADDRb] : 'b0;
    
endmodule
