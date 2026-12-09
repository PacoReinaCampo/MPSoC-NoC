// mfence_vvma (match 0xbc0004f3, mask 0xfe007fff)
require_extension(EXT_XX);
require_privilege(PRV_M);
require_extension('H');
RS1;
RS2;
MMU.flush_tlb();
