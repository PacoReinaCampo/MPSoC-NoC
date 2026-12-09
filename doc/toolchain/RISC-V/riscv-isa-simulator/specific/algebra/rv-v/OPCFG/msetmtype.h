require_extension(EXT_ZVTBASE);
if (p->get_isa().extension_enabled(EXT_XW) || p->get_isa().extension_enabled(EXT_XY))
  require(insn.rd() == 0);
require_vector_novtype(false);

P.VU.msetmtype(RS1, RS2);

VECTOR_END;
