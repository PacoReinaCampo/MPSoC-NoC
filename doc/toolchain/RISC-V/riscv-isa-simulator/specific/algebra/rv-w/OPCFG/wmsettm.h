// wmsettm (match 0x8810700b, mask 0xfff0707f)
// wmsettm: rs1, rd. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_extension(EXT_ZVTBASE);
require_vector_novtype(false);
require(P.VU.widen);

WRITE_RD(P.VU.msettm(RS1));

VECTOR_END;
