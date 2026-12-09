// yfirst_m (match 0x4008a02b, mask 0xfc0ff07f)
// yfirst.m: ym, ys2, rd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require(P.VU.vsew >= e8 && P.VU.vsew <= e64);
require_vector(true);
reg_t vl = P.VU.vl->read();
reg_t rs2_num = insn.rs2();
require(P.VU.vstart->read() == 0);
reg_t pos = -1;
for (reg_t i=P.VU.vstart->read(); i < vl; ++i) {
  VI_LOOP_ELEMENT_SKIP()

  if (P.VU.mask_elt(rs2_num, i)) {
    pos = i;
    break;
  }
}
WRITE_RD(pos);
