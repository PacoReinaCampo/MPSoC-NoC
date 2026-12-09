// yfsgnj_yf (match 0x2000502b, mask 0xfc00707f)
// yfsgnj.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfsgnj vd, vs2, vs1
VI_VFP_VF_LOOP
({
  vd = fsgnj16(vs2.v, rs1.v, false, false);
},
{
  vd = fsgnj32(vs2.v, rs1.v, false, false);
},
{
  vd = fsgnj64(vs2.v, rs1.v, false, false);
})
