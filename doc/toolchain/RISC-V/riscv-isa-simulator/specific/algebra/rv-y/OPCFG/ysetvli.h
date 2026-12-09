// ysetyli (match 0x0000702b, mask 0x8000707f)
// ysetyli: zimm11, rs1, rd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_vector_novtype(false);
WRITE_RD(P.VU.set_vl(insn.rd(), insn.rs1(), RS1, insn.v_zimm11()));
P.VU.vstart->write_raw(0);
