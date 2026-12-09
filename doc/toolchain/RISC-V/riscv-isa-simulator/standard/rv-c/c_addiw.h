require_rv64;
require_extension(EXT_ZCA);
require(insn.rvc_rd() != 0);
WRITE_RD(sext32(RVC_RS1 + insn.rvc_imm()));
