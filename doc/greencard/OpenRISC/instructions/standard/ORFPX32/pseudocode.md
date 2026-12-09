## INSTRUCTION PSEUDO-CODE

| **Instruction Name** | **Instruction Pseudo-Code**                |
|:---------------------|:-------------------------------------------|
| `lf.add.d rD,rA,rB`  | `64-bit implementation only`               |
| `lf.add.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] + rB[31:0]`          |
| `lf.cust1.d rA,rB`   | `Reserved for custom instructions`         |
| `lf.cust1.s rA,rB`   | `Reserved for custom instructions`         |
| `lf.div.d rD,rA,rB`  | `64-bit implementation only`               |
| `lf.div.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] / rB[31:0]`          |
| `lf.ftoi.d rD,rA`    | `64-bit implementation only`               |
| `lf.ftoi.s rD,rA`    | `rD[31:0] <- ftoi(rA[31:0])`               |
| `lf.itof.d rD,rA`    | `64-bit implementation only`               |
| `lf.itof.s rD,rA`    | `rD[31:0] <- itof(rA[31:0])`               |
| `lf.madd.d rD,rA,rB` | `64-bit implementation only`               |
| `lf.madd.s rD,rA,rB` | `FPMADDHI:FPMADDLO += rA[31:0] * rB[31:0]` |
| `lf.mul.d rD,rA,rB`  | `64-bit implementation only`               |
| `lf.mul.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] * rB[31:0]`          |
| `lf.rem.d rD,rA,rB`  | `64-bit implementation only`               |
| `lf.rem.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] % rB[31:0]`          |
| `lf.sfeq.d rA,rB`    | `64-bit implementation only`               |
| `lf.sfeq.s rA,rB`    | `SR[F] <- rA[31:0] == rB[31:0]`            |
| `lf.sfge.d rA,rB`    | `64-bit implementation only`               |
| `lf.sfge.s rA,rB`    | `SR[F] <- rA[31:0] >= rB[31:0]`            |
| `lf.sfgt.d rA,rB`    | `64-bit implementation only`               |
| `lf.sfgt.s rA,rB`    | `SR[F] <- rA[31:0] > rB[31:0]`             |
| `lf.sfle.d rA,rB`    | `64-bit implementation only`               |
| `lf.sfle.s rA,rB`    | `SR[F] <- rA[31:0] <= rB[31:0]`            |
| `lf.sflt.d rA,rB`    | `64-bit implementation only`               |
| `lf.sflt.s rA,rB`    | `SR[F] <- rA[31:0] < rB[31:0]`             |
| `lf.sfne.d rA,rB`    | `64-bit implementation only`               |
| `lf.sfne.s rA,rB`    | `SR[F] <- rA[31:0] != rB[31:0]`            |
| `lf.sub.d rD,rA,rB`  | `64-bit implementation only`               |
| `lf.sub.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] - rB[31:0]`          |

: OpenRISC 32-Bit - Floating-Point Instruction Pseudocode