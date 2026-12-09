// minval_gvma (match 0xbc000573, mask 0xfe007fff)
require_extension(EXT_XX);
require_privilege(PRV_M);
require_extension('H');
RS1;
RS2;
MMU.flush_tlb();
