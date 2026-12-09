// ytle8 (match 0x12007007, mask 0xfe007fff)
// ytle8: rs2, rs1. Execute on the tensor register bank.
static_assert(vector_handler_bank == 'y');
require_extension(EXT_ZVT8E);
ZVT_LDST(uint8_t, false)
