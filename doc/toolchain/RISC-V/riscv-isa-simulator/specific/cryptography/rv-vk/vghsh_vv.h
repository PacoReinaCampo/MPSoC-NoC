#include "zvk_ext_macros.h"

const uint32_t EGS = 4;

require_zvkg;
require(P.VU.vsew == 32);
require_egw_fits(128);
require(P.VU.vl->read() % EGS == 0);
VI_CHECK_SSS(true)

VI_ZVK_VD_VS1_VS2_EGU32x4_NOVM_LOOP(
  {},
  {
    EGU32x4_t Y = vd;
    EGU32x4_t X = vs1;
    EGU32x4_t H = vs2;

    EGU32x4_BREV8(H);
    EGU32x4_t Z = {};


    EGU32x4_t S;
    EGU32x4_XOR(S, Y, X);
    EGU32x4_BREV8(S);

    for (int bit = 0; bit < 128; bit++) {
      if (EGU32x4_ISSET(S, bit)) {
        EGU32x4_XOREQ(Z, H);
      }

      const bool reduce = EGU32x4_ISSET(H, 127);
      EGU32x4_LSHIFT(H);
      if (reduce) {
        H[0] ^= 0x87;
      }
    }
    EGU32x4_BREV8(Z);
    vd = Z;
  }
);
