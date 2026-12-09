require_extension(EXT_ZILX);
require_rv64;

WRITE_RD(MMU.load<int64_t>(RS2 + (zext32(RS1) << 3)));
