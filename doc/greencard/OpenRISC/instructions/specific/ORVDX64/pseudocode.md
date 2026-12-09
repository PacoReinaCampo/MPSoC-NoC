## INSTRUCTION PSEUDO-CODE

| **Instruction Name**   | **Instruction Pseudo-Code**                                                                                          |
|:-----------------------|:---------------------------------------------------------------------------------------------------------------------|
| `lv.cust1`             | `Reserved for custom instructions`                                                                                   |
| `lv.cust2`             | `Reserved for custom instructions`                                                                                   |
| `lv.cust3`             | `Reserved for custom instructions`                                                                                   |
| `lv.cust4`             | `Reserved for custom instructions`                                                                                   |
| `lv.all_eq.b rD,rA,rB` | `rD <- all(i = 0..7, V(rA,8)[i] == V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                             |
| `lv.all_eq.h rD,rA,rB` | `rD <- all(i = 0..3, V(rA,16)[i] == V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                           |
| `lv.all_ge.b rD,rA,rB` | `rD <- all(i = 0..7, V(rA,8)[i] >= V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                             |
| `lv.all_ge.h rD,rA,rB` | `rD <- all(i = 0..3, V(rA,16)[i] >= V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                           |
| `lv.all_gt.b rD,rA,rB` | `rD <- all(i = 0..7, V(rA,8)[i] > V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                              |
| `lv.all_gt.h rD,rA,rB` | `rD <- all(i = 0..3, V(rA,16)[i] > V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                            |
| `lv.all_le.b rD,rA,rB` | `rD <- all(i = 0..7, V(rA,8)[i] <= V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                             |
| `lv.all_le.h rD,rA,rB` | `rD <- all(i = 0..3, V(rA,16)[i] <= V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                           |
| `lv.all_lt.b rD,rA,rB` | `rD <- all(i = 0..7, V(rA,8)[i] < V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                              |
| `lv.all_lt.h rD,rA,rB` | `rD <- all(i = 0..3, V(rA,16)[i] < V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                            |
| `lv.all_ne.b rD,rA,rB` | `rD <- all(i = 0..7, V(rA,8)[i] != V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                             |
| `lv.all_ne.h rD,rA,rB` | `rD <- all(i = 0..3, V(rA,16)[i] != V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                           |
| `lv.any_eq.b rD,rA,rB` | `rD <- any(i = 0..7, V(rA,8)[i] == V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                             |
| `lv.any_eq.h rD,rA,rB` | `rD <- any(i = 0..3, V(rA,16)[i] == V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                           |
| `lv.any_ge.b rD,rA,rB` | `rD <- any(i = 0..7, V(rA,8)[i] >= V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                             |
| `lv.any_ge.h rD,rA,rB` | `rD <- any(i = 0..3, V(rA,16)[i] >= V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                           |
| `lv.any_gt.b rD,rA,rB` | `rD <- any(i = 0..7, V(rA,8)[i] > V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                              |
| `lv.any_gt.h rD,rA,rB` | `rD <- any(i = 0..3, V(rA,16)[i] > V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                            |
| `lv.any_le.b rD,rA,rB` | `rD <- any(i = 0..7, V(rA,8)[i] <= V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                             |
| `lv.any_le.h rD,rA,rB` | `rD <- any(i = 0..3, V(rA,16)[i] <= V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                           |
| `lv.any_lt.b rD,rA,rB` | `rD <- any(i = 0..7, V(rA,8)[i] < V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                              |
| `lv.any_lt.h rD,rA,rB` | `rD <- any(i = 0..3, V(rA,16)[i] < V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                            |
| `lv.any_ne.b rD,rA,rB` | `rD <- any(i = 0..7, V(rA,8)[i] != V(rB,8)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                             |
| `lv.any_ne.h rD,rA,rB` | `rD <- any(i = 0..3, V(rA,16)[i] != V(rB,16)[i]) ? 0xFFFFFFFFFFFFFFFF : 0`                                           |
| `lv.add.b rD,rA,rB`    | `For i = 0..7, V(rD,8)[i] <- trunc8(V(rA,8)[i] + V(rB,8)[i])`                                                        |
| `lv.add.h rD,rA,rB`    | `For i = 0..3, V(rD,16)[i] <- trunc16(V(rA,16)[i] + V(rB,16)[i])`                                                    |
| `lv.adds.b rD,rA,rB`   | `For i = 0..7, V(rD,8)[i] <- sat8s(signed(V(rA,8)[i]) + signed(V(rB,8)[i]))`                                         |
| `lv.adds.h rD,rA,rB`   | `For i = 0..3, V(rD,16)[i] <- sat16s(signed(V(rA,16)[i]) + signed(V(rB,16)[i]))`                                     |
| `lv.addu.b rD,rA,rB`   | `For i = 0..7, V(rD,8)[i] <- trunc8(V(rA,8)[i] + V(rB,8)[i])`                                                        |
| `lv.addu.h rD,rA,rB`   | `For i = 0..3, V(rD,16)[i] <- trunc16(V(rA,16)[i] + V(rB,16)[i])`                                                    |
| `lv.addus.b rD,rA,rB`  | `For i = 0..7, V(rD,8)[i] <- sat8u(unsigned(V(rA,8)[i]) + unsigned(V(rB,8)[i]))`                                     |
| `lv.addus.h rD,rA,rB`  | `For i = 0..3, V(rD,16)[i] <- sat16u(unsigned(V(rA,16)[i]) + unsigned(V(rB,16)[i]))`                                 |
| `lv.and rD,rA,rB`      | `rD <- rA AND rB`                                                                                                    |
| `lv.avg.b rD,rA,rB`    | `For i = 0..7, V(rD,8)[i] <- (unsigned(V(rA,8)[i]) + unsigned(V(rB,8)[i])) >> 1`                                     |
| `lv.avg.h rD,rA,rB`    | `For i = 0..3, V(rD,16)[i] <- (unsigned(V(rA,16)[i]) + unsigned(V(rB,16)[i])) >> 1`                                  |
| `lv.cmp_eq.b rD,rA,rB` | `For i = 0..7, V(rD,8)[i] <- (V(rA,8)[i] == V(rB,8)[i]) ? 0xFF : 0`                                                  |
| `lv.cmp_eq.h rD,rA,rB` | `For i = 0..3, V(rD,16)[i] <- (V(rA,16)[i] == V(rB,16)[i]) ? 0xFFFF : 0`                                             |
| `lv.cmp_ge.b rD,rA,rB` | `For i = 0..7, V(rD,8)[i] <- (V(rA,8)[i] >= V(rB,8)[i]) ? 0xFF : 0`                                                  |
| `lv.cmp_ge.h rD,rA,rB` | `For i = 0..3, V(rD,16)[i] <- (V(rA,16)[i] >= V(rB,16)[i]) ? 0xFFFF : 0`                                             |
| `lv.cmp_gt.b rD,rA,rB` | `For i = 0..7, V(rD,8)[i] <- (V(rA,8)[i] > V(rB,8)[i]) ? 0xFF : 0`                                                   |
| `lv.cmp_gt.h rD,rA,rB` | `For i = 0..3, V(rD,16)[i] <- (V(rA,16)[i] > V(rB,16)[i]) ? 0xFFFF : 0`                                              |
| `lv.cmp_le.b rD,rA,rB` | `For i = 0..7, V(rD,8)[i] <- (V(rA,8)[i] <= V(rB,8)[i]) ? 0xFF : 0`                                                  |
| `lv.cmp_le.h rD,rA,rB` | `For i = 0..3, V(rD,16)[i] <- (V(rA,16)[i] <= V(rB,16)[i]) ? 0xFFFF : 0`                                             |
| `lv.cmp_lt.b rD,rA,rB` | `For i = 0..7, V(rD,8)[i] <- (V(rA,8)[i] < V(rB,8)[i]) ? 0xFF : 0`                                                   |
| `lv.cmp_lt.h rD,rA,rB` | `For i = 0..3, V(rD,16)[i] <- (V(rA,16)[i] < V(rB,16)[i]) ? 0xFFFF : 0`                                              |
| `lv.cmp_ne.b rD,rA,rB` | `For i = 0..7, V(rD,8)[i] <- (V(rA,8)[i] != V(rB,8)[i]) ? 0xFF : 0`                                                  |
| `lv.cmp_ne.h rD,rA,rB` | `For i = 0..3, V(rD,16)[i] <- (V(rA,16)[i] != V(rB,16)[i]) ? 0xFFFF : 0`                                             |
| `lv.madds.h rD,rA,rB`  | `Operation not fully specified`                                                                                      |
| `lv.max.b rD,rA,rB`    | `For i = 0..7, V(rD,8)[i] <- max(V(rA,8)[i], V(rB,8)[i])`                                                            |
| `lv.max.h rD,rA,rB`    | `For i = 0..3, V(rD,16)[i] <- max(V(rA,16)[i], V(rB,16)[i])`                                                         |
| `lv.merge.b rD,rA,rB`  | `For i = 0..7, p <- i; q <- p / 2; V(rD,8)[i] <- (p % 2 == 0) ? old(rB)[8*q+7:8*q] : old(rA)[8*q+7:8*q]`             |
| `lv.merge.h rD,rA,rB`  | `For i = 0..3, p <- i; q <- p / 2; V(rD,16)[i] <- (p % 2 == 0) ? old(rB)[16*q+15:16*q] : old(rA)[16*q+15:16*q]`      |
| `lv.min.b rD,rA,rB`    | `For i = 0..7, V(rD,8)[i] <- min(V(rA,8)[i], V(rB,8)[i])`                                                            |
| `lv.min.h rD,rA,rB`    | `For i = 0..3, V(rD,16)[i] <- min(V(rA,16)[i], V(rB,16)[i])`                                                         |
| `lv.msubs.h rD,rA,rB`  | `Operation not fully specified`                                                                                      |
| `lv.muls.h rD,rA,rB`   | `For i = 0..3, V(rD,16)[i] <- sat16s(signed(V(rA,16)[i]) * signed(V(rB,16)[i]))`                                     |
| `lv.nand rD,rA,rB`     | `rD <- rA NAND rB`                                                                                                   |
| `lv.nor rD,rA,rB`      | `rD <- rA NOR rB`                                                                                                    |
| `lv.or rD,rA,rB`       | `rD <- rA OR rB`                                                                                                     |
| `lv.pack.b rD,rA,rB`   | `For i = 0..15, p <- i; q <- p % 8; S <- (p < 8) ? old(rB) : old(rA); V(rD,4)[i] <- trunc4(S[8*q+7:8*q])`            |
| `lv.pack.h rD,rA,rB`   | `For i = 0..7, p <- i; q <- p % 4; S <- (p < 4) ? old(rB) : old(rA); V(rD,8)[i] <- trunc8(S[16*q+15:16*q])`          |
| `lv.packs.b rD,rA,rB`  | `For i = 0..15, p <- i; q <- p % 8; S <- (p < 8) ? old(rB) : old(rA); V(rD,4)[i] <- sat4s(signed(S[8*q+7:8*q]))`     |
| `lv.packs.h rD,rA,rB`  | `For i = 0..7, p <- i; q <- p % 4; S <- (p < 4) ? old(rB) : old(rA); V(rD,8)[i] <- sat8s(signed(S[16*q+15:16*q]))`   |
| `lv.packus.b rD,rA,rB` | `For i = 0..15, p <- i; q <- p % 8; S <- (p < 8) ? old(rB) : old(rA); V(rD,4)[i] <- sat4u(unsigned(S[8*q+7:8*q]))`   |
| `lv.packus.h rD,rA,rB` | `For i = 0..7, p <- i; q <- p % 4; S <- (p < 4) ? old(rB) : old(rA); V(rD,8)[i] <- sat8u(unsigned(S[16*q+15:16*q]))` |
| `lv.perm.n rD,rA,rB`   | `For i = 0..15, q <- V(rB,4)[i] AND 15; V(rD,4)[i] <- old(rA)[4*q+3:4*q]`                                            |
| `lv.rl.b rD,rA,rB`     | `For i = 0..7, V(rD,8)[i] <- trunc8(V(rA,8)[i] rl (V(rB,8)[i] AND 7))`                                               |
| `lv.rl.h rD,rA,rB`     | `For i = 0..3, V(rD,16)[i] <- trunc16(V(rA,16)[i] rl (V(rB,16)[i] AND 15))`                                          |
| `lv.sll.b rD,rA,rB`    | `For i = 0..7, V(rD,8)[i] <- trunc8(V(rA,8)[i] << (V(rB,8)[i] AND 7))`                                               |
| `lv.sll.h rD,rA,rB`    | `For i = 0..3, V(rD,16)[i] <- trunc16(V(rA,16)[i] << (V(rB,16)[i] AND 15))`                                          |
| `lv.sll rD,rA,rB`      | `Operation not fully specified`                                                                                      |
| `lv.srl.b rD,rA,rB`    | `For i = 0..7, V(rD,8)[i] <- trunc8(V(rA,8)[i] >> (V(rB,8)[i] AND 7))`                                               |
| `lv.srl.h rD,rA,rB`    | `For i = 0..3, V(rD,16)[i] <- trunc16(V(rA,16)[i] >> (V(rB,16)[i] AND 15))`                                          |
| `lv.sra.b rD,rA,rB`    | `For i = 0..7, V(rD,8)[i] <- trunc8(signed(V(rA,8)[i]) arithmetic >> (V(rB,8)[i] AND 7))`                            |
| `lv.sra.h rD,rA,rB`    | `For i = 0..3, V(rD,16)[i] <- trunc16(signed(V(rA,16)[i]) arithmetic >> (V(rB,16)[i] AND 15))`                       |
| `lv.srl rD,rA,rB`      | `Operation not fully specified`                                                                                      |
| `lv.sub.b rD,rA,rB`    | `For i = 0..7, V(rD,8)[i] <- trunc8(V(rA,8)[i] - V(rB,8)[i])`                                                        |
| `lv.sub.h rD,rA,rB`    | `For i = 0..3, V(rD,16)[i] <- trunc16(V(rA,16)[i] - V(rB,16)[i])`                                                    |
| `lv.subs.b rD,rA,rB`   | `For i = 0..7, V(rD,8)[i] <- sat8s(signed(V(rA,8)[i]) - signed(V(rB,8)[i]))`                                         |
| `lv.subs.h rD,rA,rB`   | `For i = 0..3, V(rD,16)[i] <- sat16s(signed(V(rA,16)[i]) - signed(V(rB,16)[i]))`                                     |
| `lv.subu.b rD,rA,rB`   | `For i = 0..7, V(rD,8)[i] <- trunc8(V(rA,8)[i] - V(rB,8)[i])`                                                        |
| `lv.subu.h rD,rA,rB`   | `For i = 0..3, V(rD,16)[i] <- trunc16(V(rA,16)[i] - V(rB,16)[i])`                                                    |
| `lv.subus.b rD,rA,rB`  | `For i = 0..7, V(rD,8)[i] <- sat8u(unsigned(V(rA,8)[i]) - unsigned(V(rB,8)[i]))`                                     |
| `lv.subus.h rD,rA,rB`  | `For i = 0..3, V(rD,16)[i] <- sat16u(unsigned(V(rA,16)[i]) - unsigned(V(rB,16)[i]))`                                 |
| `lv.unpack.b rD,rA`    | `For i = 0..7, p <- i; V(rD,8)[i] <- exts(old(rA)[4*p+3:4*p])`                                                       |
| `lv.unpack.h rD,rA`    | `For i = 0..3, p <- i; V(rD,16)[i] <- exts(old(rA)[8*p+7:8*p])`                                                      |
| `lv.xor rD,rA,rB`      | `rD <- rA XOR rB`                                                                                                    |

: OpenRISC 64-Bit - Vector Instruction Pseudocode
