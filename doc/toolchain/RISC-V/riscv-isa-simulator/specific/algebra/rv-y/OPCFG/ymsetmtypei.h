// ymsetmtypei (match 0x8840702b, mask 0xee7e707f)
// ymsetmtypei: altfmt, ysew, mtwiden, rd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require(insn.rd() == 0);
require_extension(EXT_ZVTBASE);
require_vector_novtype(false);

reg_t mtype = insn.rs1() & 0x3;
reg_t vtype = insn.i_imm() & 0x118;

P.VU.msetmtype(mtype, vtype);

VECTOR_END;
