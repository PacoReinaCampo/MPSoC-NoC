## INSTRUCTION DESCRIPTION

| **Instruction Name**   | **Instruction Description**                                                                                                                   |
|:-----------------------|:----------------------------------------------------------------------------------------------------------------------------------------------|
| `lv.cust1`             | `Reserved for Custom Vector Instructions`                                                                                                     |
| `lv.cust2`             | `Reserved for Custom Vector Instructions`                                                                                                     |
| `lv.cust3`             | `Reserved for Custom Vector Instructions`                                                                                                     |
| `lv.cust4`             | `Reserved for Custom Vector Instructions`                                                                                                     |
| `lv.all_eq.b rD,rA,rB` | `Vector Byte Elements All Equal on 8-bit GPR elements. Replicate the combined predicate across rD.`                                           |
| `lv.all_eq.h rD,rA,rB` | `Vector Half-Word Elements All Equal on 16-bit GPR elements. Replicate the combined predicate across rD.`                                     |
| `lv.all_ge.b rD,rA,rB` | `Vector Byte Elements All Greater Than or Equal To on 8-bit GPR elements. Replicate the combined predicate across rD.`                        |
| `lv.all_ge.h rD,rA,rB` | `Vector Half-Word Elements All Greater Than or Equal To on 16-bit GPR elements. Replicate the combined predicate across rD.`                  |
| `lv.all_gt.b rD,rA,rB` | `Vector Byte Elements All Greater Than on 8-bit GPR elements. Replicate the combined predicate across rD.`                                    |
| `lv.all_gt.h rD,rA,rB` | `Vector Half-Word Elements All Greater Than on 16-bit GPR elements. Replicate the combined predicate across rD.`                              |
| `lv.all_le.b rD,rA,rB` | `Vector Byte Elements All Less Than or Equal To on 8-bit GPR elements. Replicate the combined predicate across rD.`                           |
| `lv.all_le.h rD,rA,rB` | `Vector Half-Word Elements All Less Than or Equal To on 16-bit GPR elements. Replicate the combined predicate across rD.`                     |
| `lv.all_lt.b rD,rA,rB` | `Vector Byte Elements All Less Than on 8-bit GPR elements. Replicate the combined predicate across rD.`                                       |
| `lv.all_lt.h rD,rA,rB` | `Vector Half-Word Elements All Less Than on 16-bit GPR elements. Replicate the combined predicate across rD.`                                 |
| `lv.all_ne.b rD,rA,rB` | `Vector Byte Elements All Not Equal on 8-bit GPR elements. Replicate the combined predicate across rD.`                                       |
| `lv.all_ne.h rD,rA,rB` | `Vector Half-Word Elements All Not Equal on 16-bit GPR elements. Replicate the combined predicate across rD.`                                 |
| `lv.any_eq.b rD,rA,rB` | `Vector Byte Elements Any Equal on 8-bit GPR elements. Replicate the combined predicate across rD.`                                           |
| `lv.any_eq.h rD,rA,rB` | `Vector Half-Word Elements Any Equal on 16-bit GPR elements. Replicate the combined predicate across rD.`                                     |
| `lv.any_ge.b rD,rA,rB` | `Vector Byte Elements Any Greater Than or Equal To on 8-bit GPR elements. Replicate the combined predicate across rD.`                        |
| `lv.any_ge.h rD,rA,rB` | `Vector Half-Word Elements Any Greater Than or Equal To on 16-bit GPR elements. Replicate the combined predicate across rD.`                  |
| `lv.any_gt.b rD,rA,rB` | `Vector Byte Elements Any Greater Than on 8-bit GPR elements. Replicate the combined predicate across rD.`                                    |
| `lv.any_gt.h rD,rA,rB` | `Vector Half-Word Elements Any Greater Than on 16-bit GPR elements. Replicate the combined predicate across rD.`                              |
| `lv.any_le.b rD,rA,rB` | `Vector Byte Elements Any Less Than or Equal To on 8-bit GPR elements. Replicate the combined predicate across rD.`                           |
| `lv.any_le.h rD,rA,rB` | `Vector Half-Word Elements Any Less Than or Equal To on 16-bit GPR elements. Replicate the combined predicate across rD.`                     |
| `lv.any_lt.b rD,rA,rB` | `Vector Byte Elements Any Less Than on 8-bit GPR elements. Replicate the combined predicate across rD.`                                       |
| `lv.any_lt.h rD,rA,rB` | `Vector Half-Word Elements Any Less Than on 16-bit GPR elements. Replicate the combined predicate across rD.`                                 |
| `lv.any_ne.b rD,rA,rB` | `Vector Byte Elements Any Not Equal on 8-bit GPR elements. Replicate the combined predicate across rD.`                                       |
| `lv.any_ne.h rD,rA,rB` | `Vector Half-Word Elements Any Not Equal on 16-bit GPR elements. Replicate the combined predicate across rD.`                                 |
| `lv.add.b rD,rA,rB`    | `Vector Byte Elements Add Signed on 8-bit GPR elements.`                                                                                      |
| `lv.add.h rD,rA,rB`    | `Vector Half-Word Elements Add Signed on 16-bit GPR elements.`                                                                                |
| `lv.adds.b rD,rA,rB`   | `Vector Byte Elements Add Signed Saturated on 8-bit GPR elements.`                                                                            |
| `lv.adds.h rD,rA,rB`   | `Vector Half-Word Elements Add Signed Saturated on 16-bit GPR elements.`                                                                      |
| `lv.addu.b rD,rA,rB`   | `Vector Byte Elements Add Unsigned on 8-bit GPR elements.`                                                                                    |
| `lv.addu.h rD,rA,rB`   | `Vector Half-Word Elements Add Unsigned on 16-bit GPR elements.`                                                                              |
| `lv.addus.b rD,rA,rB`  | `Vector Byte Elements Add Unsigned Saturated on 8-bit GPR elements.`                                                                          |
| `lv.addus.h rD,rA,rB`  | `Vector Half-Word Elements Add Unsigned Saturated on 16-bit GPR elements.`                                                                    |
| `lv.and rD,rA,rB`      | `Apply bitwise AND to the two GPRs over all 64 bits.`                                                                                         |
| `lv.avg.b rD,rA,rB`    | `Vector Byte Elements Average on 8-bit GPR elements. Use an exact unsigned sum before shifting.`                                              |
| `lv.avg.h rD,rA,rB`    | `Vector Half-Word Elements Average on 16-bit GPR elements. Use an exact unsigned sum before shifting.`                                        |
| `lv.cmp_eq.b rD,rA,rB` | `Vector Byte Elements Compare Equal on 8-bit GPR elements. Fill each result element with ones or zeros.`                                      |
| `lv.cmp_eq.h rD,rA,rB` | `Vector Half-Word Elements Compare Equal on 16-bit GPR elements. Fill each result element with ones or zeros.`                                |
| `lv.cmp_ge.b rD,rA,rB` | `Vector Byte Elements Compare Greater Than or Equal To on 8-bit GPR elements. Fill each result element with ones or zeros.`                   |
| `lv.cmp_ge.h rD,rA,rB` | `Vector Half-Word Elements Compare Greater Than or Equal To on 16-bit GPR elements. Fill each result element with ones or zeros.`             |
| `lv.cmp_gt.b rD,rA,rB` | `Vector Byte Elements Compare Greater Than on 8-bit GPR elements. Fill each result element with ones or zeros.`                               |
| `lv.cmp_gt.h rD,rA,rB` | `Vector Half-Word Elements Compare Greater Than on 16-bit GPR elements. Fill each result element with ones or zeros.`                         |
| `lv.cmp_le.b rD,rA,rB` | `Vector Byte Elements Compare Less Than or Equal To on 8-bit GPR elements. Fill each result element with ones or zeros.`                      |
| `lv.cmp_le.h rD,rA,rB` | `Vector Half-Word Elements Compare Less Than or Equal To on 16-bit GPR elements. Fill each result element with ones or zeros.`                |
| `lv.cmp_lt.b rD,rA,rB` | `Vector Byte Elements Compare Less Than on 8-bit GPR elements. Fill each result element with ones or zeros.`                                  |
| `lv.cmp_lt.h rD,rA,rB` | `Vector Half-Word Elements Compare Less Than on 16-bit GPR elements. Fill each result element with ones or zeros.`                            |
| `lv.cmp_ne.b rD,rA,rB` | `Vector Byte Elements Compare Not Equal on 8-bit GPR elements. Fill each result element with ones or zeros.`                                  |
| `lv.cmp_ne.h rD,rA,rB` | `Vector Half-Word Elements Compare Not Equal on 16-bit GPR elements. Fill each result element with ones or zeros.`                            |
| `lv.madds.h rD,rA,rB`  | `The ORVDX64 manual leaves the VMAC accumulator undefined.`                                                                                   |
| `lv.max.b rD,rA,rB`    | `Vector Byte Elements Maximum on 8-bit GPR elements.`                                                                                         |
| `lv.max.h rD,rA,rB`    | `Vector Half-Word Elements Maximum on 16-bit GPR elements.`                                                                                   |
| `lv.merge.b rD,rA,rB`  | `Vector Byte Elements Merge on 8-bit GPR elements. Interleave the low halves in packed order, starting with rB.`                              |
| `lv.merge.h rD,rA,rB`  | `Vector Half-Word Elements Merge on 16-bit GPR elements. Interleave the low halves in packed order, starting with rB.`                        |
| `lv.min.b rD,rA,rB`    | `Vector Byte Elements Minimum on 8-bit GPR elements.`                                                                                         |
| `lv.min.h rD,rA,rB`    | `Vector Half-Word Elements Minimum on 16-bit GPR elements.`                                                                                   |
| `lv.msubs.h rD,rA,rB`  | `The ORVDX64 manual leaves the VMAC accumulator undefined.`                                                                                   |
| `lv.muls.h rD,rA,rB`   | `Vector Half-Word Elements Multiply Signed Saturated on 16-bit GPR elements.`                                                                 |
| `lv.nand rD,rA,rB`     | `Apply bitwise NAND to the two GPRs over all 64 bits.`                                                                                        |
| `lv.nor rD,rA,rB`      | `Apply bitwise NOR to the two GPRs over all 64 bits.`                                                                                         |
| `lv.or rD,rA,rB`       | `Apply bitwise OR to the two GPRs over all 64 bits.`                                                                                          |
| `lv.pack.b rD,rA,rB`   | `Vector Byte Elements Pack on 8-bit GPR elements. Write 4-bit results from rB before those from rA in packed order.`                          |
| `lv.pack.h rD,rA,rB`   | `Vector Half-word Elements Pack on 16-bit GPR elements. Write 8-bit results from rB before those from rA in packed order.`                    |
| `lv.packs.b rD,rA,rB`  | `Vector Byte Elements Pack Signed Saturated on 8-bit GPR elements. Write 4-bit results from rB before those from rA in packed order.`         |
| `lv.packs.h rD,rA,rB`  | `Vector Half-word Elements Pack Signed Saturated on 16-bit GPR elements. Write 8-bit results from rB before those from rA in packed order.`   |
| `lv.packus.b rD,rA,rB` | `Vector Byte Elements Pack Unsigned Saturated on 8-bit GPR elements. Write 4-bit results from rB before those from rA in packed order.`       |
| `lv.packus.h rD,rA,rB` | `Vector Half-word Elements Pack Unsigned Saturated on 16-bit GPR elements. Write 8-bit results from rB before those from rA in packed order.` |
| `lv.perm.n rD,rA,rB`   | `Vector Nibble Elements Permute on 4-bit GPR elements. Read the packed source position selected by the low index bits of rB.`                 |
| `lv.rl.b rD,rA,rB`     | `Vector Byte Elements Rotate Left on 8-bit GPR elements.`                                                                                     |
| `lv.rl.h rD,rA,rB`     | `Vector Half-Word Elements Rotate Left on 16-bit GPR elements.`                                                                               |
| `lv.sll.b rD,rA,rB`    | `Vector Byte Elements Shift Left Logical on 8-bit GPR elements.`                                                                              |
| `lv.sll.h rD,rA,rB`    | `Vector Half-Word Elements Shift Left Logical on 16-bit GPR elements.`                                                                        |
| `lv.sll rD,rA,rB`      | `The ORVDX64 manual leaves the intended element width ambiguous.`                                                                             |
| `lv.srl.b rD,rA,rB`    | `Vector Byte Elements Shift Right Logical on 8-bit GPR elements.`                                                                             |
| `lv.srl.h rD,rA,rB`    | `Vector Half-Word Elements Shift Right Logical on 16-bit GPR elements.`                                                                       |
| `lv.sra.b rD,rA,rB`    | `Vector Byte Elements Shift Right Arithmetic on 8-bit GPR elements.`                                                                          |
| `lv.sra.h rD,rA,rB`    | `Vector Half-Word Elements Shift Right Arithmetic on 16-bit GPR elements.`                                                                    |
| `lv.srl rD,rA,rB`      | `The ORVDX64 manual leaves the intended element width ambiguous.`                                                                             |
| `lv.sub.b rD,rA,rB`    | `Vector Byte Elements Subtract Signed on 8-bit GPR elements.`                                                                                 |
| `lv.sub.h rD,rA,rB`    | `Vector Half-Word Elements Subtract Signed on 16-bit GPR elements.`                                                                           |
| `lv.subs.b rD,rA,rB`   | `Vector Byte Elements Subtract Signed Saturated on 8-bit GPR elements.`                                                                       |
| `lv.subs.h rD,rA,rB`   | `Vector Half-Word Elements Subtract Signed Saturated on 16-bit GPR elements.`                                                                 |
| `lv.subu.b rD,rA,rB`   | `Vector Byte Elements Subtract Unsigned on 8-bit GPR elements.`                                                                               |
| `lv.subu.h rD,rA,rB`   | `Vector Half-Word Elements Subtract Unsigned on 16-bit GPR elements.`                                                                         |
| `lv.subus.b rD,rA,rB`  | `Vector Byte Elements Subtract Unsigned Saturated on 8-bit GPR elements.`                                                                     |
| `lv.subus.h rD,rA,rB`  | `Vector Half-Word Elements Subtract Unsigned Saturated on 16-bit GPR elements.`                                                               |
| `lv.unpack.b rD,rA`    | `Vector Byte Elements Unpack on 8-bit GPR elements. Sign-extend the low 4-bit elements of rA.`                                                |
| `lv.unpack.h rD,rA`    | `Vector Half-Word Elements Unpack on 16-bit GPR elements. Sign-extend the low 8-bit elements of rA.`                                          |
| `lv.xor rD,rA,rB`      | `Apply bitwise XOR to the two GPRs over all 64 bits.`                                                                                         |

: OpenRISC 64-Bit - Vector Instruction Descriptions
