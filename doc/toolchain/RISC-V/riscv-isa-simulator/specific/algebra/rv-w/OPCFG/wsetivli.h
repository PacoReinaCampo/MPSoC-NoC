// wsetiwli (match 0xc000700b, mask 0xc000707f)
// wsetiwli: zimm10, zimm5, rd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_vector_novtype(false);
WRITE_RD(P.VU.set_vl(insn.rd(), -1, insn.rs1(), insn.v_zimm10()));
P.VU.vstart->write_raw(0);
