require_extension('D');
require_extension(EXT_ZFA);
require_fp;
uint64_t a = FRS1_D.v;

uint32_t sign = signF64UI(a);
uint32_t exp  = expF64UI(a);
uint64_t frac = fracF64UI(a);

bool inexact = false;
bool invalid = false;

if (exp == 0) {
  inexact = (frac != 0);
  frac = 0;
} else if (exp == 0x7ff) {

  invalid = true;
  frac = 0;
} else {
  int true_exp = exp - 1023;
  int shift = true_exp - 52;


  frac |= 1ull << 52;


  if (shift >= 64) {

    frac = 0;
  } else  if ((shift >= 0) && (shift < 64)) {

    frac <<= shift;
  } else if ((shift > -64) && (shift < 0)) {

    inexact = (frac << (64 + shift)) != 0;
    frac >>= -shift;
  } else {

    frac = 0;
    inexact = true;
  }


  if (true_exp > 31 || frac > (sign ? 0x80000000ull : 0x7fffffff)) {

    invalid = true;
    inexact = false;
  }


  if (sign) {
    frac = -frac;
  }
}

WRITE_RD(sext32(frac));
raise_fp_exceptions((inexact ? softfloat_flag_inexact : 0) |
		    (invalid ? softfloat_flag_invalid : 0));
