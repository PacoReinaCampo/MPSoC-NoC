// mfence_vma (match 0xbc000173, mask 0xfe007fff)
require_extension(EXT_XX);
require_privilege(PRV_M);
RS1;
RS2;
MMU.flush_tlb();
