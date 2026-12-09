## INSTRUCTION PSEUDO-CODE

| **Instruction Name**   | **Instruction Pseudo-Code**                                                                                                                                  |
|:-----------------------|:-------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `ly.launch rD,rA`      | `if D=0 then illegal; rD <- release_dispatch(snapshot(rA))`                                                                                                  |
| `ly.poll rD,rA`        | `rD <- status(old(rA))`                                                                                                                                      |
| `ly.wait rD,rA`        | `rD <- wait_acquire_retire(rA) if valid(rA) else 3`                                                                                                          |
| `ly.all_eq.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..0, k = 0..1, Y(rA,8)[i][j][k] == Y(rB,8)[i][j][k]) ? 0xFFFFFFFF : 0`                                                             |
| `ly.all_eq.h rD,rA,rB` | `rD <- all(i = 0..0, j = 0..0, k = 0..1, Y(rA,16)[i][j][k] == Y(rB,16)[i][j][k]) ? 0xFFFFFFFF : 0`                                                           |
| `ly.all_ge.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..0, k = 0..1, signed(Y(rA,8)[i][j][k]) >= signed(Y(rB,8)[i][j][k])) ? 0xFFFFFFFF : 0`                                             |
| `ly.all_ge.h rD,rA,rB` | `rD <- all(i = 0..0, j = 0..0, k = 0..1, signed(Y(rA,16)[i][j][k]) >= signed(Y(rB,16)[i][j][k])) ? 0xFFFFFFFF : 0`                                           |
| `ly.all_gt.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..0, k = 0..1, signed(Y(rA,8)[i][j][k]) > signed(Y(rB,8)[i][j][k])) ? 0xFFFFFFFF : 0`                                              |
| `ly.all_gt.h rD,rA,rB` | `rD <- all(i = 0..0, j = 0..0, k = 0..1, signed(Y(rA,16)[i][j][k]) > signed(Y(rB,16)[i][j][k])) ? 0xFFFFFFFF : 0`                                            |
| `ly.all_le.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..0, k = 0..1, signed(Y(rA,8)[i][j][k]) <= signed(Y(rB,8)[i][j][k])) ? 0xFFFFFFFF : 0`                                             |
| `ly.all_le.h rD,rA,rB` | `rD <- all(i = 0..0, j = 0..0, k = 0..1, signed(Y(rA,16)[i][j][k]) <= signed(Y(rB,16)[i][j][k])) ? 0xFFFFFFFF : 0`                                           |
| `ly.all_lt.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..0, k = 0..1, signed(Y(rA,8)[i][j][k]) < signed(Y(rB,8)[i][j][k])) ? 0xFFFFFFFF : 0`                                              |
| `ly.all_lt.h rD,rA,rB` | `rD <- all(i = 0..0, j = 0..0, k = 0..1, signed(Y(rA,16)[i][j][k]) < signed(Y(rB,16)[i][j][k])) ? 0xFFFFFFFF : 0`                                            |
| `ly.all_ne.b rD,rA,rB` | `rD <- all(i = 0..1, j = 0..0, k = 0..1, Y(rA,8)[i][j][k] != Y(rB,8)[i][j][k]) ? 0xFFFFFFFF : 0`                                                             |
| `ly.all_ne.h rD,rA,rB` | `rD <- all(i = 0..0, j = 0..0, k = 0..1, Y(rA,16)[i][j][k] != Y(rB,16)[i][j][k]) ? 0xFFFFFFFF : 0`                                                           |
| `ly.any_eq.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..0, k = 0..1, Y(rA,8)[i][j][k] == Y(rB,8)[i][j][k]) ? 0xFFFFFFFF : 0`                                                             |
| `ly.any_eq.h rD,rA,rB` | `rD <- any(i = 0..0, j = 0..0, k = 0..1, Y(rA,16)[i][j][k] == Y(rB,16)[i][j][k]) ? 0xFFFFFFFF : 0`                                                           |
| `ly.any_ge.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..0, k = 0..1, signed(Y(rA,8)[i][j][k]) >= signed(Y(rB,8)[i][j][k])) ? 0xFFFFFFFF : 0`                                             |
| `ly.any_ge.h rD,rA,rB` | `rD <- any(i = 0..0, j = 0..0, k = 0..1, signed(Y(rA,16)[i][j][k]) >= signed(Y(rB,16)[i][j][k])) ? 0xFFFFFFFF : 0`                                           |
| `ly.any_gt.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..0, k = 0..1, signed(Y(rA,8)[i][j][k]) > signed(Y(rB,8)[i][j][k])) ? 0xFFFFFFFF : 0`                                              |
| `ly.any_gt.h rD,rA,rB` | `rD <- any(i = 0..0, j = 0..0, k = 0..1, signed(Y(rA,16)[i][j][k]) > signed(Y(rB,16)[i][j][k])) ? 0xFFFFFFFF : 0`                                            |
| `ly.any_le.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..0, k = 0..1, signed(Y(rA,8)[i][j][k]) <= signed(Y(rB,8)[i][j][k])) ? 0xFFFFFFFF : 0`                                             |
| `ly.any_le.h rD,rA,rB` | `rD <- any(i = 0..0, j = 0..0, k = 0..1, signed(Y(rA,16)[i][j][k]) <= signed(Y(rB,16)[i][j][k])) ? 0xFFFFFFFF : 0`                                           |
| `ly.any_lt.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..0, k = 0..1, signed(Y(rA,8)[i][j][k]) < signed(Y(rB,8)[i][j][k])) ? 0xFFFFFFFF : 0`                                              |
| `ly.any_lt.h rD,rA,rB` | `rD <- any(i = 0..0, j = 0..0, k = 0..1, signed(Y(rA,16)[i][j][k]) < signed(Y(rB,16)[i][j][k])) ? 0xFFFFFFFF : 0`                                            |
| `ly.any_ne.b rD,rA,rB` | `rD <- any(i = 0..1, j = 0..0, k = 0..1, Y(rA,8)[i][j][k] != Y(rB,8)[i][j][k]) ? 0xFFFFFFFF : 0`                                                             |
| `ly.any_ne.h rD,rA,rB` | `rD <- any(i = 0..0, j = 0..0, k = 0..1, Y(rA,16)[i][j][k] != Y(rB,16)[i][j][k]) ? 0xFFFFFFFF : 0`                                                           |
| `ly.add.b rD,rA,rB`    | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- trunc8(Y(rA,8)[i][j][k] + Y(rB,8)[i][j][k])`                                                          |
| `ly.add.h rD,rA,rB`    | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- trunc16(Y(rA,16)[i][j][k] + Y(rB,16)[i][j][k])`                                                      |
| `ly.adds.b rD,rA,rB`   | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- sat8s(signed(Y(rA,8)[i][j][k]) + signed(Y(rB,8)[i][j][k]))`                                           |
| `ly.adds.h rD,rA,rB`   | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- sat16s(signed(Y(rA,16)[i][j][k]) + signed(Y(rB,16)[i][j][k]))`                                       |
| `ly.addu.b rD,rA,rB`   | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- trunc8(Y(rA,8)[i][j][k] + Y(rB,8)[i][j][k])`                                                          |
| `ly.addu.h rD,rA,rB`   | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- trunc16(Y(rA,16)[i][j][k] + Y(rB,16)[i][j][k])`                                                      |
| `ly.addus.b rD,rA,rB`  | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- sat8u(unsigned(Y(rA,8)[i][j][k]) + unsigned(Y(rB,8)[i][j][k]))`                                       |
| `ly.addus.h rD,rA,rB`  | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- sat16u(unsigned(Y(rA,16)[i][j][k]) + unsigned(Y(rB,16)[i][j][k]))`                                   |
| `ly.and rD,rA,rB`      | `rD <- rA AND rB`                                                                                                                                            |
| `ly.avg.b rD,rA,rB`    | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- (unsigned(Y(rA,8)[i][j][k]) + unsigned(Y(rB,8)[i][j][k])) >> 1`                                       |
| `ly.avg.h rD,rA,rB`    | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- (unsigned(Y(rA,16)[i][j][k]) + unsigned(Y(rB,16)[i][j][k])) >> 1`                                    |
| `ly.cmp_eq.b rD,rA,rB` | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- (Y(rA,8)[i][j][k] == Y(rB,8)[i][j][k]) ? 0xFF : 0`                                                    |
| `ly.cmp_eq.h rD,rA,rB` | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- (Y(rA,16)[i][j][k] == Y(rB,16)[i][j][k]) ? 0xFFFF : 0`                                               |
| `ly.cmp_ge.b rD,rA,rB` | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- (signed(Y(rA,8)[i][j][k]) >= signed(Y(rB,8)[i][j][k])) ? 0xFF : 0`                                    |
| `ly.cmp_ge.h rD,rA,rB` | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- (signed(Y(rA,16)[i][j][k]) >= signed(Y(rB,16)[i][j][k])) ? 0xFFFF : 0`                               |
| `ly.cmp_gt.b rD,rA,rB` | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- (signed(Y(rA,8)[i][j][k]) > signed(Y(rB,8)[i][j][k])) ? 0xFF : 0`                                     |
| `ly.cmp_gt.h rD,rA,rB` | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- (signed(Y(rA,16)[i][j][k]) > signed(Y(rB,16)[i][j][k])) ? 0xFFFF : 0`                                |
| `ly.cmp_le.b rD,rA,rB` | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- (signed(Y(rA,8)[i][j][k]) <= signed(Y(rB,8)[i][j][k])) ? 0xFF : 0`                                    |
| `ly.cmp_le.h rD,rA,rB` | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- (signed(Y(rA,16)[i][j][k]) <= signed(Y(rB,16)[i][j][k])) ? 0xFFFF : 0`                               |
| `ly.cmp_lt.b rD,rA,rB` | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- (signed(Y(rA,8)[i][j][k]) < signed(Y(rB,8)[i][j][k])) ? 0xFF : 0`                                     |
| `ly.cmp_lt.h rD,rA,rB` | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- (signed(Y(rA,16)[i][j][k]) < signed(Y(rB,16)[i][j][k])) ? 0xFFFF : 0`                                |
| `ly.cmp_ne.b rD,rA,rB` | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- (Y(rA,8)[i][j][k] != Y(rB,8)[i][j][k]) ? 0xFF : 0`                                                    |
| `ly.cmp_ne.h rD,rA,rB` | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- (Y(rA,16)[i][j][k] != Y(rB,16)[i][j][k]) ? 0xFFFF : 0`                                               |
| `ly.madds.h rD,rA,rB`  | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- sat16s(signed(old(Y(rD,16)[i][j][k])) + signed(Y(rA,16)[i][j][k]) * signed(Y(rB,16)[i][j][k]))`      |
| `ly.max.b rD,rA,rB`    | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- max(signed(Y(rA,8)[i][j][k]), signed(Y(rB,8)[i][j][k]))`                                              |
| `ly.max.h rD,rA,rB`    | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- max(signed(Y(rA,16)[i][j][k]), signed(Y(rB,16)[i][j][k]))`                                           |
| `ly.merge.b rD,rA,rB`  | `For i = 0..1, j = 0..0, k = 0..1, p <- (i*1 + j)*2 + k; q <- p / 2; Y(rD,8)[i][j][k] <- (p % 2 == 0) ? old(rB)[8*q+7:8*q] : old(rA)[8*q+7:8*q]`             |
| `ly.merge.h rD,rA,rB`  | `For i = 0..0, j = 0..0, k = 0..1, p <- (i*1 + j)*2 + k; q <- p / 2; Y(rD,16)[i][j][k] <- (p % 2 == 0) ? old(rB)[16*q+15:16*q] : old(rA)[16*q+15:16*q]`      |
| `ly.min.b rD,rA,rB`    | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- min(signed(Y(rA,8)[i][j][k]), signed(Y(rB,8)[i][j][k]))`                                              |
| `ly.min.h rD,rA,rB`    | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- min(signed(Y(rA,16)[i][j][k]), signed(Y(rB,16)[i][j][k]))`                                           |
| `ly.msubs.h rD,rA,rB`  | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- sat16s(signed(old(Y(rD,16)[i][j][k])) - signed(Y(rA,16)[i][j][k]) * signed(Y(rB,16)[i][j][k]))`      |
| `ly.muls.h rD,rA,rB`   | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- sat16s(signed(Y(rA,16)[i][j][k]) * signed(Y(rB,16)[i][j][k]))`                                       |
| `ly.nand rD,rA,rB`     | `rD <- rA NAND rB`                                                                                                                                           |
| `ly.nor rD,rA,rB`      | `rD <- rA NOR rB`                                                                                                                                            |
| `ly.or rD,rA,rB`       | `rD <- rA OR rB`                                                                                                                                             |
| `ly.pack.b rD,rA,rB`   | `For i = 0..1, j = 0..1, k = 0..1, p <- (i*2 + j)*2 + k; q <- p % 4; S <- (p < 4) ? old(rB) : old(rA); Y(rD,4)[i][j][k] <- trunc4(S[8*q+7:8*q])`             |
| `ly.pack.h rD,rA,rB`   | `For i = 0..1, j = 0..0, k = 0..1, p <- (i*1 + j)*2 + k; q <- p % 2; S <- (p < 2) ? old(rB) : old(rA); Y(rD,8)[i][j][k] <- trunc8(S[16*q+15:16*q])`          |
| `ly.packs.b rD,rA,rB`  | `For i = 0..1, j = 0..1, k = 0..1, p <- (i*2 + j)*2 + k; q <- p % 4; S <- (p < 4) ? old(rB) : old(rA); Y(rD,4)[i][j][k] <- sat4s(signed(S[8*q+7:8*q]))`      |
| `ly.packs.h rD,rA,rB`  | `For i = 0..1, j = 0..0, k = 0..1, p <- (i*1 + j)*2 + k; q <- p % 2; S <- (p < 2) ? old(rB) : old(rA); Y(rD,8)[i][j][k] <- sat8s(signed(S[16*q+15:16*q]))`   |
| `ly.packus.b rD,rA,rB` | `For i = 0..1, j = 0..1, k = 0..1, p <- (i*2 + j)*2 + k; q <- p % 4; S <- (p < 4) ? old(rB) : old(rA); Y(rD,4)[i][j][k] <- sat4u(unsigned(S[8*q+7:8*q]))`    |
| `ly.packus.h rD,rA,rB` | `For i = 0..1, j = 0..0, k = 0..1, p <- (i*1 + j)*2 + k; q <- p % 2; S <- (p < 2) ? old(rB) : old(rA); Y(rD,8)[i][j][k] <- sat8u(unsigned(S[16*q+15:16*q]))` |
| `ly.perm.n rD,rA,rB`   | `For i = 0..1, j = 0..1, k = 0..1, q <- Y(rB,4)[i][j][k] AND 7; Y(rD,4)[i][j][k] <- old(rA)[4*q+3:4*q]`                                                      |
| `ly.rl.b rD,rA,rB`     | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- trunc8(Y(rA,8)[i][j][k] rl (Y(rB,8)[i][j][k] AND 7))`                                                 |
| `ly.rl.h rD,rA,rB`     | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- trunc16(Y(rA,16)[i][j][k] rl (Y(rB,16)[i][j][k] AND 15))`                                            |
| `ly.sll.b rD,rA,rB`    | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- trunc8(Y(rA,8)[i][j][k] << (Y(rB,8)[i][j][k] AND 7))`                                                 |
| `ly.sll.h rD,rA,rB`    | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- trunc16(Y(rA,16)[i][j][k] << (Y(rB,16)[i][j][k] AND 15))`                                            |
| `ly.sll rD,rA,rB`      | `rD <- trunc32(rA << (rB AND 31))`                                                                                                                           |
| `ly.srl.b rD,rA,rB`    | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- trunc8(Y(rA,8)[i][j][k] >> (Y(rB,8)[i][j][k] AND 7))`                                                 |
| `ly.srl.h rD,rA,rB`    | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- trunc16(Y(rA,16)[i][j][k] >> (Y(rB,16)[i][j][k] AND 15))`                                            |
| `ly.sra.b rD,rA,rB`    | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- trunc8(signed(Y(rA,8)[i][j][k]) arithmetic >> (Y(rB,8)[i][j][k] AND 7))`                              |
| `ly.sra.h rD,rA,rB`    | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- trunc16(signed(Y(rA,16)[i][j][k]) arithmetic >> (Y(rB,16)[i][j][k] AND 15))`                         |
| `ly.srl rD,rA,rB`      | `rD <- trunc32(rA >> (rB AND 31))`                                                                                                                           |
| `ly.sub.b rD,rA,rB`    | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- trunc8(Y(rA,8)[i][j][k] - Y(rB,8)[i][j][k])`                                                          |
| `ly.sub.h rD,rA,rB`    | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- trunc16(Y(rA,16)[i][j][k] - Y(rB,16)[i][j][k])`                                                      |
| `ly.subs.b rD,rA,rB`   | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- sat8s(signed(Y(rA,8)[i][j][k]) - signed(Y(rB,8)[i][j][k]))`                                           |
| `ly.subs.h rD,rA,rB`   | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- sat16s(signed(Y(rA,16)[i][j][k]) - signed(Y(rB,16)[i][j][k]))`                                       |
| `ly.subu.b rD,rA,rB`   | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- trunc8(Y(rA,8)[i][j][k] - Y(rB,8)[i][j][k])`                                                          |
| `ly.subu.h rD,rA,rB`   | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- trunc16(Y(rA,16)[i][j][k] - Y(rB,16)[i][j][k])`                                                      |
| `ly.subus.b rD,rA,rB`  | `For i = 0..1, j = 0..0, k = 0..1, Y(rD,8)[i][j][k] <- sat8u(unsigned(Y(rA,8)[i][j][k]) - unsigned(Y(rB,8)[i][j][k]))`                                       |
| `ly.subus.h rD,rA,rB`  | `For i = 0..0, j = 0..0, k = 0..1, Y(rD,16)[i][j][k] <- sat16u(unsigned(Y(rA,16)[i][j][k]) - unsigned(Y(rB,16)[i][j][k]))`                                   |
| `ly.unpack.b rD,rA`    | `For i = 0..1, j = 0..0, k = 0..1, p <- (i*1 + j)*2 + k; Y(rD,8)[i][j][k] <- exts(old(rA)[4*p+3:4*p])`                                                       |
| `ly.unpack.h rD,rA`    | `For i = 0..0, j = 0..0, k = 0..1, p <- (i*1 + j)*2 + k; Y(rD,16)[i][j][k] <- exts(old(rA)[8*p+7:8*p])`                                                      |
| `ly.xor rD,rA,rB`      | `rD <- rA XOR rB`                                                                                                                                            |
| `ly.cust1`             | `Reserved for custom instructions`                                                                                                                           |
| `ly.cust2`             | `Reserved for custom instructions`                                                                                                                           |
| `ly.cust3`             | `Reserved for custom instructions`                                                                                                                           |
| `ly.cust4`             | `Reserved for custom instructions`                                                                                                                           |

: OpenRISC 32-Bit - Tensor Instruction Pseudocode
