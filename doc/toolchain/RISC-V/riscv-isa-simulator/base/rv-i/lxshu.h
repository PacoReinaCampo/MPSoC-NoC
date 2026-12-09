require_extension(EXT_ZILX);

WRITE_RD(MMU.load<uint16_t>(sext_xlen(RS2 + (RS1 << 1))));
