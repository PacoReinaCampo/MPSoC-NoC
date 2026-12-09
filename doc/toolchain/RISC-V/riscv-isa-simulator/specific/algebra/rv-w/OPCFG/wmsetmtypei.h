// wmsetmtypei (match 0x8840700b, mask 0xee7e707f)
// wmsetmtypei: altfmt, wsew, mtwiden, rd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require(insn.rd() == 0);
require_extension(EXT_ZVTBASE);
require_vector_novtype(false);

reg_t mtype = insn.rs1() & 0x3;
reg_t vtype = insn.i_imm() & 0x118;

P.VU.msetmtype(mtype, vtype);

VECTOR_END;
