require_extension(EXT_ZVTBASE);
if (p->get_isa().extension_enabled(EXT_XW) || p->get_isa().extension_enabled(EXT_XY))
  require(insn.rd() == 0);
require_vector_novtype(false);

reg_t mtype = insn.rs1() & 0x3;
reg_t vtype = insn.i_imm() & 0x118;

P.VU.msetmtype(mtype, vtype);

VECTOR_END;
