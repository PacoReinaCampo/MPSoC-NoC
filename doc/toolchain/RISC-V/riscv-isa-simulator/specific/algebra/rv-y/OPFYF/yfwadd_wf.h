// yfwadd_wide_yf (match 0xd000502b, mask 0xfc00707f)
// yfwadd.wide.yf: ym, ys2, rs1, yd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
VI_VFP_WF_LOOP_WIDE
({
  vd = f32_add(vs2, rs1);
},
{
  vd = f64_add(vs2, rs1);
})
