// wdiv_wx (match 0x8400600b, mask 0xfc00707f)
// wdiv.wx: wm, ws2, rs1, wd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
VI_VX_LOOP
({
  if (rs1 == 0)
    vd = -1;
  else if (vs2 == (INT64_MIN >> (64 - sew)) && rs1 == -1)
    vd = vs2;
  else
    vd = vs2 / rs1;
})
