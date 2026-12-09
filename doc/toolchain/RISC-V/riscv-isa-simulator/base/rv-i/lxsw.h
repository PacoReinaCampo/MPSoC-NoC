require_extension(EXT_ZILX);

WRITE_RD(MMU.load<int32_t>(sext_xlen(RS2 + (RS1 << 2))));
