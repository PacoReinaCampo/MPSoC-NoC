// wmsetmtype (match 0x8400700b, mask 0xfe00707f)
// wmsetmtype: rs2, rs1, rd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require(insn.rd() == 0);
require_extension(EXT_ZVTBASE);
require_vector_novtype(false);

P.VU.msetmtype(RS1, RS2);

VECTOR_END;
