// ytle16 (match 0x32007007, mask 0xfe007fff)
// ytle16: rs2, rs1. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_extension(EXT_ZVT16E);
ZVT_LDST(uint16_t, false)
