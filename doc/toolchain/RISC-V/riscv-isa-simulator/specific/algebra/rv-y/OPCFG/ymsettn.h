// ymsettn (match 0x8800702b, mask 0xfff0707f)
// ymsettn: rs1, rd. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_extension(EXT_ZVTBASE);
require_vector_novtype(false);

WRITE_RD(P.VU.msettn(RS1));

VECTOR_END;
