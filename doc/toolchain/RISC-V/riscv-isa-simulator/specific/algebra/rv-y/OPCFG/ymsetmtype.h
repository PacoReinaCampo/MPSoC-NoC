// ymsetmtype (match 0x8400702b, mask 0xfe00707f)
// ymsetmtype: rs2, rs1, rd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require(insn.rd() == 0);
require_extension(EXT_ZVTBASE);
require_vector_novtype(false);

P.VU.msetmtype(RS1, RS2);

VECTOR_END;
