// wmsettn (match 0x8800700b, mask 0xfff0707f)
// wmsettn: rs1, rd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_extension(EXT_ZVTBASE);
require_vector_novtype(false);

WRITE_RD(P.VU.msettn(RS1));

VECTOR_END;
