// yfsgnjx_yf (match 0x2800502b, mask 0xfc00707f)
// yfsgnjx.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
// vfsgnx
VI_VFP_VF_LOOP
({
  vd = fsgnj16(vs2.v, rs1.v, false, true);
},
{
  vd = fsgnj32(vs2.v, rs1.v, false, true);
},
{
  vd = fsgnj64(vs2.v, rs1.v, false, true);
})
