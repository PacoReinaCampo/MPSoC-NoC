// ysetyl (match 0x8000702b, mask 0xfe00707f)
// ysetyl: rs2, rs1, rd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_vector_novtype(false);
WRITE_RD(P.VU.set_vl(insn.rd(), insn.rs1(), RS1, RS2));
P.VU.vstart->write_raw(0);
