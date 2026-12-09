## FORMATS

### Data Formats

| **Type Of Data**          | **Length In Bytes** | **Length In Bits** | **Address[3:0] If Aligned** |
|:--------------------------|:--------------------|:-------------------|:----------------------------|
| `Byte`                    | `1`                 | `8`                | `Xxxx`                      |
| `Halfword (or half)`      | `2`                 | `16`               | `Xxx0`                      |
| `Singleword (or word)`    | `4`                 | `32`               | `Xx00`                      |
| `Doubleword (or double)`  | `8`                 | `64`               | `X000`                      |
| `Single precision float`  | `4`                 | `32`               | `Xx00`                      |
| `Double precision float`  | `8`                 | `64`               | `X000`                      |
| `Y job descriptor header` | `40`                | `320`              | `X000`                      |
| `Y tensor buffer record`  | `32`                | `256`              | `X000`                      |
| `Y tensor shape record`   | `16`                | `128`              | `X000`                      |
| `Y agent record`          | `24`                | `192`              | `X000`                      |

: OpenRISC 64-Bit - Memory Operands and their Sizes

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

: OpenRISC 64-Bit - Scalar Types

| **Tensor Type**                    | **Sizeof** | **Alignment (Bytes)** | **OpenRISC Equivalent**                          |
|:-----------------------------------|:-----------|:----------------------|:-------------------------------------------------|
| `Tensor char Tensor signed char`   | `8`        | `8`                   | `Tensor of signed bytes packed in one GPR`       |
| `Tensor unsigned char`             | `8`        | `8`                   | `Tensor of unsigned bytes packed in one GPR`     |
| `Tensor short Tensor signed short` | `8`        | `8`                   | `Tensor of signed halfwords packed in one GPR`   |
| `Tensor unsigned short`            | `8`        | `8`                   | `Tensor of unsigned halfwords packed in one GPR` |

: OpenRISC 64-Bit - Packed Tensor Types

| **Tensor Job Encoding**   | **Sizeof** | **Alignment (Bytes)** | **OpenRISC Equivalent**                                                                                                                                                             |
|:--------------------------|:-----------|:----------------------|:------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `Job descriptor header`   | `40`       | `8`                   | `GPR-width fields in target byte order [version=1, buffer count, buffer table address, agent count, agent table address]; agent count ranges from 1 to the reported agent capacity` |
| `Tensor buffer record`    | `32`       | `8`                   | `GPR-width fields [base address, element type, rank, shape table address]; types 0=u8, 1=s8, 2=u16, 3=s16, 4=u32, 5=s32, 6=binary32`                                                |
| `Tensor shape record`     | `16`       | `8`                   | `One record per axis in outer-to-inner order; GPR-width fields [extent, unsigned byte stride]`                                                                                      |
| `Agent record`            | `24`       | `8`                   | `One per agent; GPR-width fields [entry PC, argument address, completion record address]; argument identifies the data and work region`                                             |
| `Agent completion record` | `16`       | `8`                   | `GPR-width fields [status, fault code]; status 0=pending, 1=success, 2=fault; fault code is platform-defined and zero on success`                                                   |
| `Job ID`                  | `8`        | `8`                   | `Nonzero GPR-width value scoped to ORYDX and the issuing supervisor context; ly.wait retires a valid ID`                                                                            |
| `Job status`              | `8`        | `8`                   | `GPR-width value; 0=pending, 1=success, 2=agent fault, 3=invalid ID; a rejected launch returns zero as a job ID`                                                                    |

: OpenRISC 64-Bit - Tensor Types

### Instruction Formats

| **Opcode** | **Instruction**                    | **Mnemonic**  | **Function**                                                   | **Class** |
|:-----------|:-----------------------------------|:--------------|:---------------------------------------------------------------|:----------|
| `0x3D`     | `111101DDDDDAAAAA0000000000000000` | `ly.launch`   | `Start a Multi-MIMD job from a descriptor`                     | `I`       |
| `0x3D`     | `111101DDDDDAAAAA0000000000000001` | `ly.poll`     | `Read Multi-MIMD job status`                                   | `I`       |
| `0x3D`     | `111101DDDDDAAAAA0000000000000010` | `ly.wait`     | `Wait for and collect a Multi-MIMD job`                        | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000010000` | `ly.all_eq.b` | `Tensor Byte Elements All Equal`                               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000010001` | `ly.all_eq.h` | `Tensor Half-Word Elements All Equal`                          | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000010010` | `ly.all_ge.b` | `Tensor Byte Elements All Greater Than or Equal To`            | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000010011` | `ly.all_ge.h` | `Tensor Half-Word Elements All Greater Than or Equal To`       | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000010100` | `ly.all_gt.b` | `Tensor Byte Elements All Greater Than`                        | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000010101` | `ly.all_gt.h` | `Tensor Half-Word Elements All Greater Than`                   | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000010110` | `ly.all_le.b` | `Tensor Byte Elements All Less Than or Equal To`               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000010111` | `ly.all_le.h` | `Tensor Half-Word Elements All Less Than or Equal To`          | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000011000` | `ly.all_lt.b` | `Tensor Byte Elements All Less Than`                           | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000011001` | `ly.all_lt.h` | `Tensor Half-Word Elements All Less Than`                      | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000011010` | `ly.all_ne.b` | `Tensor Byte Elements All Not Equal`                           | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000011011` | `ly.all_ne.h` | `Tensor Half-Word Elements All Not Equal`                      | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000100000` | `ly.any_eq.b` | `Tensor Byte Elements Any Equal`                               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000100001` | `ly.any_eq.h` | `Tensor Half-Word Elements Any Equal`                          | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000100010` | `ly.any_ge.b` | `Tensor Byte Elements Any Greater Than or Equal To`            | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000100011` | `ly.any_ge.h` | `Tensor Half-Word Elements Any Greater Than or Equal To`       | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000100100` | `ly.any_gt.b` | `Tensor Byte Elements Any Greater Than`                        | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000100101` | `ly.any_gt.h` | `Tensor Half-Word Elements Any Greater Than`                   | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000100110` | `ly.any_le.b` | `Tensor Byte Elements Any Less Than or Equal To`               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000100111` | `ly.any_le.h` | `Tensor Half-Word Elements Any Less Than or Equal To`          | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000101000` | `ly.any_lt.b` | `Tensor Byte Elements Any Less Than`                           | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000101001` | `ly.any_lt.h` | `Tensor Half-Word Elements Any Less Than`                      | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000101010` | `ly.any_ne.b` | `Tensor Byte Elements Any Not Equal`                           | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000101011` | `ly.any_ne.h` | `Tensor Half-Word Elements Any Not Equal`                      | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000110000` | `ly.add.b`    | `Tensor Byte Elements Add Signed`                              | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000110001` | `ly.add.h`    | `Tensor Half-Word Elements Add Signed`                         | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000110010` | `ly.adds.b`   | `Tensor Byte Elements Add Signed Saturated`                    | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000110011` | `ly.adds.h`   | `Tensor Half-Word Elements Add Signed Saturated`               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000110100` | `ly.addu.b`   | `Tensor Byte Elements Add Unsigned`                            | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000110101` | `ly.addu.h`   | `Tensor Half-Word Elements Add Unsigned`                       | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000110110` | `ly.addus.b`  | `Tensor Byte Elements Add Unsigned Saturated`                  | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000110111` | `ly.addus.h`  | `Tensor Half-Word Elements Add Unsigned Saturated`             | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000111000` | `ly.and`      | `Tensor And`                                                   | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000111001` | `ly.avg.b`    | `Tensor Byte Elements Average`                                 | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00000111010` | `ly.avg.h`    | `Tensor Half-Word Elements Average`                            | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001000000` | `ly.cmp_eq.b` | `Tensor Byte Elements Compare Equal`                           | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001000001` | `ly.cmp_eq.h` | `Tensor Half-Word Elements Compare Equal`                      | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001000010` | `ly.cmp_ge.b` | `Tensor Byte Elements Compare Greater Than or Equal To`        | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001000011` | `ly.cmp_ge.h` | `Tensor Half-Word Elements Compare Greater Than or Equal To`   | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001000100` | `ly.cmp_gt.b` | `Tensor Byte Elements Compare Greater Than`                    | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001000101` | `ly.cmp_gt.h` | `Tensor Half-Word Elements Compare Greater Than`               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001000110` | `ly.cmp_le.b` | `Tensor Byte Elements Compare Less Than or Equal To`           | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001000111` | `ly.cmp_le.h` | `Tensor Half-Word Elements Compare Less Than or Equal To`      | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001001000` | `ly.cmp_lt.b` | `Tensor Byte Elements Compare Less Than`                       | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001001001` | `ly.cmp_lt.h` | `Tensor Half-Word Elements Compare Less Than`                  | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001001010` | `ly.cmp_ne.b` | `Tensor Byte Elements Compare Not Equal`                       | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001001011` | `ly.cmp_ne.h` | `Tensor Half-Word Elements Compare Not Equal`                  | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001010100` | `ly.madds.h`  | `Tensor Half-Word Elements Multiply Add Signed Saturated`      | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001010101` | `ly.max.b`    | `Tensor Byte Elements Maximum (signed)`                        | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001010110` | `ly.max.h`    | `Tensor Half-Word Elements Maximum (signed)`                   | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001010111` | `ly.merge.b`  | `Tensor Byte Elements Merge`                                   | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001011000` | `ly.merge.h`  | `Tensor Half-Word Elements Merge`                              | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001011001` | `ly.min.b`    | `Tensor Byte Elements Minimum (signed)`                        | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001011010` | `ly.min.h`    | `Tensor Half-Word Elements Minimum (signed)`                   | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001011011` | `ly.msubs.h`  | `Tensor Half-Word Elements Multiply Subtract Signed Saturated` | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001011100` | `ly.muls.h`   | `Tensor Half-Word Elements Multiply Signed Saturated`          | `II`      |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001011101` | `ly.nand`     | `Tensor Not And`                                               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001011110` | `ly.nor`      | `Tensor Not Or`                                                | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001011111` | `ly.or`       | `Tensor Or`                                                    | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001100000` | `ly.pack.b`   | `Tensor Byte Elements Pack`                                    | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001100001` | `ly.pack.h`   | `Tensor Half-word Elements Pack`                               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001100010` | `ly.packs.b`  | `Tensor Byte Elements Pack Signed Saturated`                   | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001100011` | `ly.packs.h`  | `Tensor Half-word Elements Pack Signed Saturated`              | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001100100` | `ly.packus.b` | `Tensor Byte Elements Pack Unsigned Saturated`                 | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001100101` | `ly.packus.h` | `Tensor Half-word Elements Pack Unsigned Saturated`            | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001100110` | `ly.perm.n`   | `Tensor Nibble Elements Permute`                               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001100111` | `ly.rl.b`     | `Tensor Byte Elements Rotate Left`                             | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001101000` | `ly.rl.h`     | `Tensor Half-Word Elements Rotate Left`                        | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001101001` | `ly.sll.b`    | `Tensor Byte Elements Shift Left Logical`                      | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001101010` | `ly.sll.h`    | `Tensor Half-Word Elements Shift Left Logical`                 | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001101011` | `ly.sll`      | `Tensor Shift Left Logical`                                    | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001101100` | `ly.srl.b`    | `Tensor Byte Elements Shift Right Logical`                     | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001101101` | `ly.srl.h`    | `Tensor Half-Word Elements Shift Right Logical`                | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001101110` | `ly.sra.b`    | `Tensor Byte Elements Shift Right Arithmetic`                  | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001101111` | `ly.sra.h`    | `Tensor Half-Word Elements Shift Right Arithmetic`             | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001110000` | `ly.srl`      | `Tensor Shift Right Logical`                                   | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001110001` | `ly.sub.b`    | `Tensor Byte Elements Subtract Signed`                         | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001110010` | `ly.sub.h`    | `Tensor Half-Word Elements Subtract Signed`                    | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001110011` | `ly.subs.b`   | `Tensor Byte Elements Subtract Signed Saturated`               | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001110100` | `ly.subs.h`   | `Tensor Half-Word Elements Subtract Signed Saturated`          | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001110101` | `ly.subu.b`   | `Tensor Byte Elements Subtract Unsigned`                       | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001110110` | `ly.subu.h`   | `Tensor Half-Word Elements Subtract Unsigned`                  | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001110111` | `ly.subus.b`  | `Tensor Byte Elements Subtract Unsigned Saturated`             | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001111000` | `ly.subus.h`  | `Tensor Half-Word Elements Subtract Unsigned Saturated`        | `I`       |
| `0x3D`     | `111101DDDDDAAAAA0000000001111001` | `ly.unpack.b` | `Tensor Byte Elements Unpack`                                  | `I`       |
| `0x3D`     | `111101DDDDDAAAAA0000000001111010` | `ly.unpack.h` | `Tensor Half-Word Elements Unpack`                             | `I`       |
| `0x3D`     | `111101DDDDDAAAAABBBBB00001111011` | `ly.xor`      | `Tensor Exclusive Or`                                          | `I`       |
| `0x3D`     | `111101------------------1100----` | `ly.cust1`    | `Reserved for Custom Tensor Instructions`                      | `II`      |
| `0x3D`     | `111101------------------1101----` | `ly.cust2`    | `Reserved for Custom Tensor Instructions`                      | `II`      |
| `0x3D`     | `111101------------------1110----` | `ly.cust3`    | `Reserved for Custom Tensor Instructions`                      | `II`      |
| `0x3D`     | `111101------------------1111----` | `ly.cust4`    | `Reserved for Custom Tensor Instructions`                      | `II`      |

: OpenRISC 64-Bit - Tensor Instruction Formats