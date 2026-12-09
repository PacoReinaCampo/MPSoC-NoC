## INSTRUCTION PSEUDO-CODE

| **Instruction Name**   | **Instruction Pseudo-Code**                                                                                                             |
|:-----------------------|:----------------------------------------------------------------------------------------------------------------------------------------|
| `lw.launch rD,rA`      | `if D=0 then illegal; rD <- release_dispatch_single(snapshot(rA))`                                                                      |
| `lw.poll rD,rA`        | `rD <- status(old(rA))`                                                                                                                 |
| `lw.wait rD,rA`        | `rD <- wait_acquire_retire(rA) if valid(rA) else 3`                                                                                     |
| `lw.all_eq.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..3, W(rA,8)[i][j] == W(rB,8)[i][j]) ? 0xFFFFFFFFFFFFFFFF : 0`                                                |
| `lw.all_eq.h rD,rA,rB` | `rD <- all(i = 0..1, j = 0..1, W(rA,16)[i][j] == W(rB,16)[i][j]) ? 0xFFFFFFFFFFFFFFFF : 0`                                              |
| `lw.all_ge.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..3, signed(W(rA,8)[i][j]) >= signed(W(rB,8)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                                |
| `lw.all_ge.h rD,rA,rB` | `rD <- all(i = 0..1, j = 0..1, signed(W(rA,16)[i][j]) >= signed(W(rB,16)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                              |
| `lw.all_gt.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..3, signed(W(rA,8)[i][j]) > signed(W(rB,8)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                                 |
| `lw.all_gt.h rD,rA,rB` | `rD <- all(i = 0..1, j = 0..1, signed(W(rA,16)[i][j]) > signed(W(rB,16)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                               |
| `lw.all_le.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..3, signed(W(rA,8)[i][j]) <= signed(W(rB,8)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                                |
| `lw.all_le.h rD,rA,rB` | `rD <- all(i = 0..1, j = 0..1, signed(W(rA,16)[i][j]) <= signed(W(rB,16)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                              |
| `lw.all_lt.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..3, signed(W(rA,8)[i][j]) < signed(W(rB,8)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                                 |
| `lw.all_lt.h rD,rA,rB` | `rD <- all(i = 0..1, j = 0..1, signed(W(rA,16)[i][j]) < signed(W(rB,16)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                               |
| `lw.all_ne.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..3, W(rA,8)[i][j] != W(rB,8)[i][j]) ? 0xFFFFFFFFFFFFFFFF : 0`                                                |
| `lw.all_ne.h rD,rA,rB` | `rD <- all(i = 0..1, j = 0..1, W(rA,16)[i][j] != W(rB,16)[i][j]) ? 0xFFFFFFFFFFFFFFFF : 0`                                              |
| `lw.any_eq.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..3, W(rA,8)[i][j] == W(rB,8)[i][j]) ? 0xFFFFFFFFFFFFFFFF : 0`                                                |
| `lw.any_eq.h rD,rA,rB` | `rD <- any(i = 0..1, j = 0..1, W(rA,16)[i][j] == W(rB,16)[i][j]) ? 0xFFFFFFFFFFFFFFFF : 0`                                              |
| `lw.any_ge.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..3, signed(W(rA,8)[i][j]) >= signed(W(rB,8)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                                |
| `lw.any_ge.h rD,rA,rB` | `rD <- any(i = 0..1, j = 0..1, signed(W(rA,16)[i][j]) >= signed(W(rB,16)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                              |
| `lw.any_gt.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..3, signed(W(rA,8)[i][j]) > signed(W(rB,8)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                                 |
| `lw.any_gt.h rD,rA,rB` | `rD <- any(i = 0..1, j = 0..1, signed(W(rA,16)[i][j]) > signed(W(rB,16)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                               |
| `lw.any_le.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..3, signed(W(rA,8)[i][j]) <= signed(W(rB,8)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                                |
| `lw.any_le.h rD,rA,rB` | `rD <- any(i = 0..1, j = 0..1, signed(W(rA,16)[i][j]) <= signed(W(rB,16)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                              |
| `lw.any_lt.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..3, signed(W(rA,8)[i][j]) < signed(W(rB,8)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                                 |
| `lw.any_lt.h rD,rA,rB` | `rD <- any(i = 0..1, j = 0..1, signed(W(rA,16)[i][j]) < signed(W(rB,16)[i][j])) ? 0xFFFFFFFFFFFFFFFF : 0`                               |
| `lw.any_ne.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..3, W(rA,8)[i][j] != W(rB,8)[i][j]) ? 0xFFFFFFFFFFFFFFFF : 0`                                                |
| `lw.any_ne.h rD,rA,rB` | `rD <- any(i = 0..1, j = 0..1, W(rA,16)[i][j] != W(rB,16)[i][j]) ? 0xFFFFFFFFFFFFFFFF : 0`                                              |
| `lw.add.b rD,rA,rB`    | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- trunc8(W(rA,8)[i][j] + W(rB,8)[i][j])`                                                        |
| `lw.add.h rD,rA,rB`    | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- trunc16(W(rA,16)[i][j] + W(rB,16)[i][j])`                                                    |
| `lw.adds.b rD,rA,rB`   | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- sat8s(signed(W(rA,8)[i][j]) + signed(W(rB,8)[i][j]))`                                         |
| `lw.adds.h rD,rA,rB`   | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- sat16s(signed(W(rA,16)[i][j]) + signed(W(rB,16)[i][j]))`                                     |
| `lw.addu.b rD,rA,rB`   | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- trunc8(W(rA,8)[i][j] + W(rB,8)[i][j])`                                                        |
| `lw.addu.h rD,rA,rB`   | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- trunc16(W(rA,16)[i][j] + W(rB,16)[i][j])`                                                    |
| `lw.addus.b rD,rA,rB`  | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- sat8u(unsigned(W(rA,8)[i][j]) + unsigned(W(rB,8)[i][j]))`                                     |
| `lw.addus.h rD,rA,rB`  | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- sat16u(unsigned(W(rA,16)[i][j]) + unsigned(W(rB,16)[i][j]))`                                 |
| `lw.and rD,rA,rB`      | `rD <- rA AND rB`                                                                                                                       |
| `lw.avg.b rD,rA,rB`    | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- (unsigned(W(rA,8)[i][j]) + unsigned(W(rB,8)[i][j])) >> 1`                                     |
| `lw.avg.h rD,rA,rB`    | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- (unsigned(W(rA,16)[i][j]) + unsigned(W(rB,16)[i][j])) >> 1`                                  |
| `lw.cmp_eq.b rD,rA,rB` | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- (W(rA,8)[i][j] == W(rB,8)[i][j]) ? 0xFF : 0`                                                  |
| `lw.cmp_eq.h rD,rA,rB` | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- (W(rA,16)[i][j] == W(rB,16)[i][j]) ? 0xFFFF : 0`                                             |
| `lw.cmp_ge.b rD,rA,rB` | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- (signed(W(rA,8)[i][j]) >= signed(W(rB,8)[i][j])) ? 0xFF : 0`                                  |
| `lw.cmp_ge.h rD,rA,rB` | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- (signed(W(rA,16)[i][j]) >= signed(W(rB,16)[i][j])) ? 0xFFFF : 0`                             |
| `lw.cmp_gt.b rD,rA,rB` | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- (signed(W(rA,8)[i][j]) > signed(W(rB,8)[i][j])) ? 0xFF : 0`                                   |
| `lw.cmp_gt.h rD,rA,rB` | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- (signed(W(rA,16)[i][j]) > signed(W(rB,16)[i][j])) ? 0xFFFF : 0`                              |
| `lw.cmp_le.b rD,rA,rB` | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- (signed(W(rA,8)[i][j]) <= signed(W(rB,8)[i][j])) ? 0xFF : 0`                                  |
| `lw.cmp_le.h rD,rA,rB` | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- (signed(W(rA,16)[i][j]) <= signed(W(rB,16)[i][j])) ? 0xFFFF : 0`                             |
| `lw.cmp_lt.b rD,rA,rB` | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- (signed(W(rA,8)[i][j]) < signed(W(rB,8)[i][j])) ? 0xFF : 0`                                   |
| `lw.cmp_lt.h rD,rA,rB` | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- (signed(W(rA,16)[i][j]) < signed(W(rB,16)[i][j])) ? 0xFFFF : 0`                              |
| `lw.cmp_ne.b rD,rA,rB` | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- (W(rA,8)[i][j] != W(rB,8)[i][j]) ? 0xFF : 0`                                                  |
| `lw.cmp_ne.h rD,rA,rB` | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- (W(rA,16)[i][j] != W(rB,16)[i][j]) ? 0xFFFF : 0`                                             |
| `lw.madds.h rD,rA,rB`  | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- sat16s(signed(old(W(rD,16)[i][j])) + signed(W(rA,16)[i][j]) * signed(W(rB,16)[i][j]))`       |
| `lw.max.b rD,rA,rB`    | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- max(signed(W(rA,8)[i][j]), signed(W(rB,8)[i][j]))`                                            |
| `lw.max.h rD,rA,rB`    | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- max(signed(W(rA,16)[i][j]), signed(W(rB,16)[i][j]))`                                         |
| `lw.merge.b rD,rA,rB`  | `For i = 0..1, j = 0..3, p <- i*4 + j; q <- p / 2; W(rD,8)[i][j] <- (p % 2 == 0) ? old(rB)[8*q+7:8*q] : old(rA)[8*q+7:8*q]`             |
| `lw.merge.h rD,rA,rB`  | `For i = 0..1, j = 0..1, p <- i*2 + j; q <- p / 2; W(rD,16)[i][j] <- (p % 2 == 0) ? old(rB)[16*q+15:16*q] : old(rA)[16*q+15:16*q]`      |
| `lw.min.b rD,rA,rB`    | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- min(signed(W(rA,8)[i][j]), signed(W(rB,8)[i][j]))`                                            |
| `lw.min.h rD,rA,rB`    | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- min(signed(W(rA,16)[i][j]), signed(W(rB,16)[i][j]))`                                         |
| `lw.msubs.h rD,rA,rB`  | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- sat16s(signed(old(W(rD,16)[i][j])) - signed(W(rA,16)[i][j]) * signed(W(rB,16)[i][j]))`       |
| `lw.muls.h rD,rA,rB`   | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- sat16s(signed(W(rA,16)[i][j]) * signed(W(rB,16)[i][j]))`                                     |
| `lw.nand rD,rA,rB`     | `rD <- rA NAND rB`                                                                                                                      |
| `lw.nor rD,rA,rB`      | `rD <- rA NOR rB`                                                                                                                       |
| `lw.or rD,rA,rB`       | `rD <- rA OR rB`                                                                                                                        |
| `lw.pack.b rD,rA,rB`   | `For i = 0..3, j = 0..3, p <- i*4 + j; q <- p % 8; S <- (p < 8) ? old(rB) : old(rA); W(rD,4)[i][j] <- trunc4(S[8*q+7:8*q])`             |
| `lw.pack.h rD,rA,rB`   | `For i = 0..1, j = 0..3, p <- i*4 + j; q <- p % 4; S <- (p < 4) ? old(rB) : old(rA); W(rD,8)[i][j] <- trunc8(S[16*q+15:16*q])`          |
| `lw.packs.b rD,rA,rB`  | `For i = 0..3, j = 0..3, p <- i*4 + j; q <- p % 8; S <- (p < 8) ? old(rB) : old(rA); W(rD,4)[i][j] <- sat4s(signed(S[8*q+7:8*q]))`      |
| `lw.packs.h rD,rA,rB`  | `For i = 0..1, j = 0..3, p <- i*4 + j; q <- p % 4; S <- (p < 4) ? old(rB) : old(rA); W(rD,8)[i][j] <- sat8s(signed(S[16*q+15:16*q]))`   |
| `lw.packus.b rD,rA,rB` | `For i = 0..3, j = 0..3, p <- i*4 + j; q <- p % 8; S <- (p < 8) ? old(rB) : old(rA); W(rD,4)[i][j] <- sat4u(unsigned(S[8*q+7:8*q]))`    |
| `lw.packus.h rD,rA,rB` | `For i = 0..1, j = 0..3, p <- i*4 + j; q <- p % 4; S <- (p < 4) ? old(rB) : old(rA); W(rD,8)[i][j] <- sat8u(unsigned(S[16*q+15:16*q]))` |
| `lw.perm.n rD,rA,rB`   | `For i = 0..3, j = 0..3, q <- W(rB,4)[i][j] AND 15; W(rD,4)[i][j] <- old(rA)[4*q+3:4*q]`                                                |
| `lw.rl.b rD,rA,rB`     | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- trunc8(W(rA,8)[i][j] rl (W(rB,8)[i][j] AND 7))`                                               |
| `lw.rl.h rD,rA,rB`     | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- trunc16(W(rA,16)[i][j] rl (W(rB,16)[i][j] AND 15))`                                          |
| `lw.sll.b rD,rA,rB`    | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- trunc8(W(rA,8)[i][j] << (W(rB,8)[i][j] AND 7))`                                               |
| `lw.sll.h rD,rA,rB`    | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- trunc16(W(rA,16)[i][j] << (W(rB,16)[i][j] AND 15))`                                          |
| `lw.sll rD,rA,rB`      | `rD <- trunc64(rA << (rB AND 63))`                                                                                                      |
| `lw.srl.b rD,rA,rB`    | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- trunc8(W(rA,8)[i][j] >> (W(rB,8)[i][j] AND 7))`                                               |
| `lw.srl.h rD,rA,rB`    | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- trunc16(W(rA,16)[i][j] >> (W(rB,16)[i][j] AND 15))`                                          |
| `lw.sra.b rD,rA,rB`    | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- trunc8(signed(W(rA,8)[i][j]) arithmetic >> (W(rB,8)[i][j] AND 7))`                            |
| `lw.sra.h rD,rA,rB`    | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- trunc16(signed(W(rA,16)[i][j]) arithmetic >> (W(rB,16)[i][j] AND 15))`                       |
| `lw.srl rD,rA,rB`      | `rD <- trunc64(rA >> (rB AND 63))`                                                                                                      |
| `lw.sub.b rD,rA,rB`    | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- trunc8(W(rA,8)[i][j] - W(rB,8)[i][j])`                                                        |
| `lw.sub.h rD,rA,rB`    | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- trunc16(W(rA,16)[i][j] - W(rB,16)[i][j])`                                                    |
| `lw.subs.b rD,rA,rB`   | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- sat8s(signed(W(rA,8)[i][j]) - signed(W(rB,8)[i][j]))`                                         |
| `lw.subs.h rD,rA,rB`   | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- sat16s(signed(W(rA,16)[i][j]) - signed(W(rB,16)[i][j]))`                                     |
| `lw.subu.b rD,rA,rB`   | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- trunc8(W(rA,8)[i][j] - W(rB,8)[i][j])`                                                        |
| `lw.subu.h rD,rA,rB`   | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- trunc16(W(rA,16)[i][j] - W(rB,16)[i][j])`                                                    |
| `lw.subus.b rD,rA,rB`  | `For i = 0..1, j = 0..3, W(rD,8)[i][j] <- sat8u(unsigned(W(rA,8)[i][j]) - unsigned(W(rB,8)[i][j]))`                                     |
| `lw.subus.h rD,rA,rB`  | `For i = 0..1, j = 0..1, W(rD,16)[i][j] <- sat16u(unsigned(W(rA,16)[i][j]) - unsigned(W(rB,16)[i][j]))`                                 |
| `lw.unpack.b rD,rA`    | `For i = 0..1, j = 0..3, p <- i*4 + j; W(rD,8)[i][j] <- exts(old(rA)[4*p+3:4*p])`                                                       |
| `lw.unpack.h rD,rA`    | `For i = 0..1, j = 0..1, p <- i*2 + j; W(rD,16)[i][j] <- exts(old(rA)[8*p+7:8*p])`                                                      |
| `lw.xor rD,rA,rB`      | `rD <- rA XOR rB`                                                                                                                       |
| `lw.cust1`             | `Reserved for custom instructions`                                                                                                      |
| `lw.cust2`             | `Reserved for custom instructions`                                                                                                      |
| `lw.cust3`             | `Reserved for custom instructions`                                                                                                      |
| `lw.cust4`             | `Reserved for custom instructions`                                                                                                      |

: OpenRISC 64-Bit - Matrix Instruction Pseudocode
