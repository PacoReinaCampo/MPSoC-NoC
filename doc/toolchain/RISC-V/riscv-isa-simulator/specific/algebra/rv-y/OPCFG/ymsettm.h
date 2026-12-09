// ymsettm (match 0x8810702b, mask 0xfff0707f)
// ymsettm: rs1, rd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_extension(EXT_ZVTBASE);
require_vector_novtype(false);
require(P.VU.widen);

WRITE_RD(P.VU.msettm(RS1));

VECTOR_END;
