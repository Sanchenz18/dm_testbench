// mem_pkg.sv

package mem_pkg;

  parameter RAM_DETH = 32;
  // single block ram data type defines
  typedef logic [RAM_DETH-1:0] blk_dpth_t ;
  typedef logic [7:0]          blk_wdth_t ;
  typedef reg   [7:0]          blk_aiody_t;
  typedef logic [1:0]          blk_queue_t;

  // ram32gp data type defines
  typedef logic [RAM_DETH-1:0] ram_deep_t ;
  typedef logic [31:0][7:0]    ram_wide_t ;
  typedef logic [3:0][63:0]    ram_vs_o_t ;
  typedef logic      [31:0]    ram_write_t;

  typedef logic      [26:0]    ram_adr_t  ;
  typedef logic      [ 4:0]    ram_csa_t  ;

  typedef enum logic [1:0] {
    B32,
    B64
  } mode_e;

  parameter B32_OUTLINE = 28;
  parameter B64_OUTLINE = 24;

  typedef logic [38:0] cs_msk_t;
  typedef logic [4:0]  cs_idx_t;

  typedef logic [31:0] uint;

  function automatic uint gen_overf_mask(
    mode_e mode, cs_idx_t idx
  );
    cs_msk_t a = gen_cs_mask(mode,idx);
    uint     b = (mode==B64) 
               ? {a[31:8],a[38:32]}
               : {a[31:5],a[34:32]}
               ;
    return b;
  endfunction

  function automatic cs_msk_t gen_cs_mask(
    mode_e mode, cs_idx_t idx
  );
    uint a = 4 * (mode + 1);
    return ((1 << a) - 1) << idx;
  endfunction

  function automatic uint gen_adr_bias(
    mode_e mode, cs_idx_t idx
  );
    return is_out_bound(mode,idx) ? gen_overf_mask(mode,idx) : 'b0;
  endfunction

  typedef enum logic {
    OUT, IN
    } IN_OUT_t;

  function automatic ram_wide_t gen_blk_d_io(
    IN_OUT_t io,
    ram_wide_t din,
    cs_idx_t idx
  );
    ram_wide_t a = din << (8 * idx);
    ram_wide_t b = din >> (8 * idx);
    return io ? a : b;
    // return din << (8 * idx);
  endfunction

  function automatic logic is_out_bound(
    mode_e mode, cs_idx_t idx
  );
    return mode ? (idx > B64_OUTLINE) : (idx > B32_OUTLINE);
  endfunction

endpackage
