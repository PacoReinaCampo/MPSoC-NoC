// wsetwl (match 0x8000700b, mask 0xfe00707f)
// wsetwl: rs2, rs1, rd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_vector_novtype(false);
WRITE_RD(P.VU.set_vl(insn.rd(), insn.rs1(), RS1, RS2));
P.VU.vstart->write_raw(0);
