## FORMATS

### Data Formats

| **Type Of Data**         | **Length In Bytes** | **Length In Bits** | **Address[3:0] If Aligned** |
|:-------------------------|:--------------------|:-------------------|:----------------------------|
| `Byte`                   | `1`                 | `8`                | `Xxxx`                      |
| `Halfword (or half)`     | `2`                 | `16`               | `Xxx0`                      |
| `Singleword (or word)`   | `4`                 | `32`               | `Xx00`                      |
| `Doubleword (or double)` | `8`                 | `64`               | `X000`                      |
| `Single precision float` | `4`                 | `32`               | `Xx00`                      |
| `Double precision float` | `8`                 | `64`               | `X000`                      |
| `Matrix of bytes`        | `4`                 | `32`               | `XX00`                      |
| `Matrix of halfwords`    | `4`                 | `32`               | `XX00`                      |

: OpenRISC 32-Bit - Memory Operands and their Sizes

| **Type**         | **C Type**                   | **Sizeof** | **Alignment (Bytes)** | **OpenRISC Equivalent**  |
|:-----------------|:-----------------------------|:-----------|:----------------------|:-------------------------|
| `Integral`       | `char signed char`           | `1`        | `1`                   | `Signed byte`            |
| `Integral`       | `unsigned char`              | `1`        | `1`                   | `Unsigned byte`          |
| `Integral`       | `short signed short`         | `2`        | `2`                   | `Signed halfword`        |
| `Integral`       | `unsigned short`             | `2`        | `2`                   | `Unsigned halfword`      |
| `Integral`       | `[signed] int/long, enum`    | `4`        | `4`                   | `Signed singleword`      |
| `Integral`       | `unsigned int`               | `4`        | `4`                   | `Unsigned singleword`    |
| `Integral`       | `long long signed long long` | `8`        | `4`                   | `Signed doubleword`      |
| `Integral`       | `unsigned long long`         | `8`        | `4`                   | `Unsigned doubleword`    |
| `Pointer`        | `Any-type * Any-type (*) ()` | `4`        | `4`                   | `Unsigned singleword`    |
| `Floating-Point` | `float`                      | `4`        | `4`                   | `Single precision float` |
| `Floating-Point` | `double`                     | `8`        | `4`                   | `Double precision float` |

: OpenRISC 32-Bit - Scalar Types

| **Matrix Type**                    | **Sizeof** | **Alignment (Bytes)** | **OpenRISC Equivalent**                          |
|:-----------------------------------|:-----------|:----------------------|:-------------------------------------------------|
| `Matrix char Matrix signed char`   | `4`        | `4`                   | `Matrix of signed bytes packed in one GPR`       |
| `Matrix unsigned char`             | `4`        | `4`                   | `Matrix of unsigned bytes packed in one GPR`     |
| `Matrix short Matrix signed short` | `4`        | `4`                   | `Matrix of signed halfwords packed in one GPR`   |
| `Matrix unsigned short`            | `4`        | `4`                   | `Matrix of unsigned halfwords packed in one GPR` |

: OpenRISC 32-Bit - Matrix Types

| **Matrix Job Encoding**   | **Sizeof** | **Alignment (Bytes)** | **OpenRISC Equivalent**                                                                                                                     |
|:--------------------------|:-----------|:----------------------|:--------------------------------------------------------------------------------------------------------------------------------------------|
| `Job descriptor header`   | `20`       | `4`                   | `GPR-width fields in target byte order [version=1, buffer count, buffer table address, agent count, agent table address]; agent count is 1` |
| `Matrix buffer record`    | `16`       | `4`                   | `GPR-width fields [base address, element type, rank, shape table address]; types 0=u8, 1=s8, 2=u16, 3=s16, 4=u32, 5=s32, 6=binary32`        |
| `Matrix shape record`     | `8`        | `4`                   | `One record per axis in outer-to-inner order; GPR-width fields [extent, unsigned byte stride]`                                              |
| `Agent record`            | `12`       | `4`                   | `One record; GPR-width fields [entry PC, argument address, completion record address]; argument identifies the data and work region`        |
| `Agent completion record` | `8`        | `4`                   | `GPR-width fields [status, fault code]; status 0=pending, 1=success, 2=fault; fault code is platform-defined and zero on success`           |
| `Job ID`                  | `4`        | `4`                   | `Nonzero GPR-width value scoped to ORWDX and the issuing supervisor context; lw.wait retires a valid ID`                                    |
| `Job status`              | `4`        | `4`                   | `GPR-width value; 0=pending, 1=success, 2=agent fault, 3=invalid ID; a rejected launch returns zero as a job ID`                            |

: OpenRISC 32-Bit - Matrix Job Types

### Instruction Formats

| **Opcode** | **Instruction**                    | **Mnemonic**  | **Function**                                                   | **Class** |
|:-----------|:-----------------------------------|:--------------|:---------------------------------------------------------------|:----------|
| `0x3C`     | `111100DDDDDAAAAA0000000000000000` | `lw.launch`   | `Start a Single-MIMD job from a descriptor`                    | `I`       |
| `0x3C`     | `111100DDDDDAAAAA0000000000000001` | `lw.poll`     | `Read Single-MIMD job status`                                  | `I`       |
| `0x3C`     | `111100DDDDDAAAAA0000000000000010` | `lw.wait`     | `Wait for and collect a Single-MIMD job`                       | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000010000` | `lw.all_eq.b` | `Matrix Byte Elements All Equal`                               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000010001` | `lw.all_eq.h` | `Matrix Half-Word Elements All Equal`                          | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000010010` | `lw.all_ge.b` | `Matrix Byte Elements All Greater Than or Equal To`            | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000010011` | `lw.all_ge.h` | `Matrix Half-Word Elements All Greater Than or Equal To`       | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000010100` | `lw.all_gt.b` | `Matrix Byte Elements All Greater Than`                        | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000010101` | `lw.all_gt.h` | `Matrix Half-Word Elements All Greater Than`                   | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000010110` | `lw.all_le.b` | `Matrix Byte Elements All Less Than or Equal To`               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000010111` | `lw.all_le.h` | `Matrix Half-Word Elements All Less Than or Equal To`          | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000011000` | `lw.all_lt.b` | `Matrix Byte Elements All Less Than`                           | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000011001` | `lw.all_lt.h` | `Matrix Half-Word Elements All Less Than`                      | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000011010` | `lw.all_ne.b` | `Matrix Byte Elements All Not Equal`                           | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000011011` | `lw.all_ne.h` | `Matrix Half-Word Elements All Not Equal`                      | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000100000` | `lw.any_eq.b` | `Matrix Byte Elements Any Equal`                               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000100001` | `lw.any_eq.h` | `Matrix Half-Word Elements Any Equal`                          | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000100010` | `lw.any_ge.b` | `Matrix Byte Elements Any Greater Than or Equal To`            | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000100011` | `lw.any_ge.h` | `Matrix Half-Word Elements Any Greater Than or Equal To`       | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000100100` | `lw.any_gt.b` | `Matrix Byte Elements Any Greater Than`                        | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000100101` | `lw.any_gt.h` | `Matrix Half-Word Elements Any Greater Than`                   | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000100110` | `lw.any_le.b` | `Matrix Byte Elements Any Less Than or Equal To`               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000100111` | `lw.any_le.h` | `Matrix Half-Word Elements Any Less Than or Equal To`          | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000101000` | `lw.any_lt.b` | `Matrix Byte Elements Any Less Than`                           | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000101001` | `lw.any_lt.h` | `Matrix Half-Word Elements Any Less Than`                      | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000101010` | `lw.any_ne.b` | `Matrix Byte Elements Any Not Equal`                           | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000101011` | `lw.any_ne.h` | `Matrix Half-Word Elements Any Not Equal`                      | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000110000` | `lw.add.b`    | `Matrix Byte Elements Add Signed`                              | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000110001` | `lw.add.h`    | `Matrix Half-Word Elements Add Signed`                         | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000110010` | `lw.adds.b`   | `Matrix Byte Elements Add Signed Saturated`                    | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000110011` | `lw.adds.h`   | `Matrix Half-Word Elements Add Signed Saturated`               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000110100` | `lw.addu.b`   | `Matrix Byte Elements Add Unsigned`                            | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000110101` | `lw.addu.h`   | `Matrix Half-Word Elements Add Unsigned`                       | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000110110` | `lw.addus.b`  | `Matrix Byte Elements Add Unsigned Saturated`                  | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000110111` | `lw.addus.h`  | `Matrix Half-Word Elements Add Unsigned Saturated`             | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000111000` | `lw.and`      | `Matrix And`                                                   | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000111001` | `lw.avg.b`    | `Matrix Byte Elements Average`                                 | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00000111010` | `lw.avg.h`    | `Matrix Half-Word Elements Average`                            | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001000000` | `lw.cmp_eq.b` | `Matrix Byte Elements Compare Equal`                           | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001000001` | `lw.cmp_eq.h` | `Matrix Half-Word Elements Compare Equal`                      | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001000010` | `lw.cmp_ge.b` | `Matrix Byte Elements Compare Greater Than or Equal To`        | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001000011` | `lw.cmp_ge.h` | `Matrix Half-Word Elements Compare Greater Than or Equal To`   | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001000100` | `lw.cmp_gt.b` | `Matrix Byte Elements Compare Greater Than`                    | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001000101` | `lw.cmp_gt.h` | `Matrix Half-Word Elements Compare Greater Than`               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001000110` | `lw.cmp_le.b` | `Matrix Byte Elements Compare Less Than or Equal To`           | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001000111` | `lw.cmp_le.h` | `Matrix Half-Word Elements Compare Less Than or Equal To`      | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001001000` | `lw.cmp_lt.b` | `Matrix Byte Elements Compare Less Than`                       | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001001001` | `lw.cmp_lt.h` | `Matrix Half-Word Elements Compare Less Than`                  | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001001010` | `lw.cmp_ne.b` | `Matrix Byte Elements Compare Not Equal`                       | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001001011` | `lw.cmp_ne.h` | `Matrix Half-Word Elements Compare Not Equal`                  | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001010100` | `lw.madds.h`  | `Matrix Half-Word Elements Multiply Add Signed Saturated`      | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001010101` | `lw.max.b`    | `Matrix Byte Elements Maximum (signed)`                        | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001010110` | `lw.max.h`    | `Matrix Half-Word Elements Maximum (signed)`                   | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001010111` | `lw.merge.b`  | `Matrix Byte Elements Merge`                                   | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001011000` | `lw.merge.h`  | `Matrix Half-Word Elements Merge`                              | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001011001` | `lw.min.b`    | `Matrix Byte Elements Minimum (signed)`                        | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001011010` | `lw.min.h`    | `Matrix Half-Word Elements Minimum (signed)`                   | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001011011` | `lw.msubs.h`  | `Matrix Half-Word Elements Multiply Subtract Signed Saturated` | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001011100` | `lw.muls.h`   | `Matrix Half-Word Elements Multiply Signed Saturated`          | `II`      |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001011101` | `lw.nand`     | `Matrix Not And`                                               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001011110` | `lw.nor`      | `Matrix Not Or`                                                | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001011111` | `lw.or`       | `Matrix Or`                                                    | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001100000` | `lw.pack.b`   | `Matrix Byte Elements Pack`                                    | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001100001` | `lw.pack.h`   | `Matrix Half-word Elements Pack`                               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001100010` | `lw.packs.b`  | `Matrix Byte Elements Pack Signed Saturated`                   | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001100011` | `lw.packs.h`  | `Matrix Half-word Elements Pack Signed Saturated`              | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001100100` | `lw.packus.b` | `Matrix Byte Elements Pack Unsigned Saturated`                 | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001100101` | `lw.packus.h` | `Matrix Half-word Elements Pack Unsigned Saturated`            | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001100110` | `lw.perm.n`   | `Matrix Nibble Elements Permute`                               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001100111` | `lw.rl.b`     | `Matrix Byte Elements Rotate Left`                             | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001101000` | `lw.rl.h`     | `Matrix Half-Word Elements Rotate Left`                        | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001101001` | `lw.sll.b`    | `Matrix Byte Elements Shift Left Logical`                      | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001101010` | `lw.sll.h`    | `Matrix Half-Word Elements Shift Left Logical`                 | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001101011` | `lw.sll`      | `Matrix Shift Left Logical`                                    | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001101100` | `lw.srl.b`    | `Matrix Byte Elements Shift Right Logical`                     | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001101101` | `lw.srl.h`    | `Matrix Half-Word Elements Shift Right Logical`                | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001101110` | `lw.sra.b`    | `Matrix Byte Elements Shift Right Arithmetic`                  | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001101111` | `lw.sra.h`    | `Matrix Half-Word Elements Shift Right Arithmetic`             | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001110000` | `lw.srl`      | `Matrix Shift Right Logical`                                   | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001110001` | `lw.sub.b`    | `Matrix Byte Elements Subtract Signed`                         | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001110010` | `lw.sub.h`    | `Matrix Half-Word Elements Subtract Signed`                    | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001110011` | `lw.subs.b`   | `Matrix Byte Elements Subtract Signed Saturated`               | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001110100` | `lw.subs.h`   | `Matrix Half-Word Elements Subtract Signed Saturated`          | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001110101` | `lw.subu.b`   | `Matrix Byte Elements Subtract Unsigned`                       | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001110110` | `lw.subu.h`   | `Matrix Half-Word Elements Subtract Unsigned`                  | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001110111` | `lw.subus.b`  | `Matrix Byte Elements Subtract Unsigned Saturated`             | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001111000` | `lw.subus.h`  | `Matrix Half-Word Elements Subtract Unsigned Saturated`        | `I`       |
| `0x3C`     | `111100DDDDDAAAAA0000000001111001` | `lw.unpack.b` | `Matrix Byte Elements Unpack`                                  | `I`       |
| `0x3C`     | `111100DDDDDAAAAA0000000001111010` | `lw.unpack.h` | `Matrix Half-Word Elements Unpack`                             | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBB00001111011` | `lw.xor`      | `Matrix Exclusive Or`                                          | `I`       |
| `0x3C`     | `111100------------------1100----` | `lw.cust1`    | `Reserved for Custom Matrix Instructions`                      | `II`      |
| `0x3C`     | `111100------------------1101----` | `lw.cust2`    | `Reserved for Custom Matrix Instructions`                      | `II`      |
| `0x3C`     | `111100------------------1110----` | `lw.cust3`    | `Reserved for Custom Matrix Instructions`                      | `II`      |
| `0x3C`     | `111100------------------1111----` | `lw.cust4`    | `Reserved for Custom Matrix Instructions`                      | `II`      |

: OpenRISC 32-Bit - Matrix Instruction Formats