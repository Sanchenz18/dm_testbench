`define PACK_OUTPUT_CYCLE   'd2
`define DIVI_OUTPUT_CYCLE   'd2
`define UNIT_NUMBER         3


`define EXP32               'b00
`define EXP40               'b01
`define SQRT                'b10


`define VABS16              5'b01110
`define VABS32              5'b01110
`define VABSSUB             5'b00011
// `define VABSSUB32        5'b00011


`define VADDINT3232         5'b01101
`define VADDINTWX16         5'b00010
`define VMPYX               5'b01010

`define VDIV                5'b01111
// `define VDIVSFLP         5'b01111

`define VCONJ               5'b10100
`define CODE2_VCONJ         2'b00

`define VEXP                5'b11101

`define VMOV                5'b10011
// `define VCLR             5'b10011
// `define VMOVI            5'b10011

`define VCOMP               5'b00101
`define VCOMPFP             5'b00110

`define GREATER             2'b01
`define EQUAL               2'b10
`define NOTEQUAL            2'b11

`define CODE2_VCOMPG        2'b01
`define CODE2_VCOMPQ        2'b10
`define CODE2_VCOMPNQ       2'b11

`define VPACK               5'b10100
`define VEXTRACT            5'b10111
`define VCOMPRESS           5'b10111

`define ADDRESS_LIMIT       4
`define WRITE_STEP          32

`define SET_ZERO            'b0

`define ALL_BYTE_WRITE      32'hffff_ffff

`define VADDSUB16           5'b01011
`define VADDSUB20           5'b01011
`define VMACY               5'b01010
`define VMPYXRE             5'b01010
`define VMSUX               5'b01010
`define VSMACX              5'b01011
`define VSMSUX              5'b01011

`define OFFSET8  8
`define OFFSET16 16
`define OFFSET32 32

`define ALWAYS_FF_P_N \
    always_ff @( posedge clk or negedge rst_n )
`define ALWAYS_COMB \
    always_comb
`define ALWAYS_FF_PN_RAM_A \
    always_ff @( posedge clk or negedge RSTNa )
`define ALWAYS_FF_PN_RAM_B \
    always_ff @( posedge clk or negedge RSTNb )
