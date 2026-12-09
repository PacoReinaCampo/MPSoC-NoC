// wtle16 (match 0x32007007, mask 0xfe007fff)
// wtle16: rs2, rs1. Execute on the matrix register bank.
static_assert(vector_handler_bank == 'w');
require_extension(EXT_ZVT16E);
ZVT_LDST(uint16_t, false)
