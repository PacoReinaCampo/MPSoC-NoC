// ycpop_m (match 0x4008202b, mask 0xfc0ff07f)
// ycpop.m: ym, ys2, rd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require(P.VU.vsew >= e8 && P.VU.vsew <= e64);
require_vector(true);
reg_t vl = P.VU.vl->read();
reg_t rs2_num = insn.rs2();
require(P.VU.vstart->read() == 0);
reg_t popcount = 0;
for (reg_t i=P.VU.vstart->read(); i<vl; ++i) {
  bool vs2_bit = P.VU.mask_elt(rs2_num, i);
  popcount += vs2_bit && (insn.v_vm() || P.VU.mask_elt(0, i));
}
WRITE_RD(popcount);
