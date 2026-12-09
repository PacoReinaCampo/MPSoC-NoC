## INSTRUCTION PSEUDO-CODE

| **Instruction Name** | **Instruction Pseudo-Code**                |
|:---------------------|:-------------------------------------------|
| `lf.add.d rD,rA,rB`  | `rD[63:0] <- rA[63:0] + rB[63:0]`          |
| `lf.add.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] + rB[31:0]`          |
| `lf.cust1.d rA,rB`   | `Reserved for custom instructions`         |
| `lf.cust1.s rA,rB`   | `Reserved for custom instructions`         |
| `lf.div.d rD,rA,rB`  | `rD[63:0] <- rA[63:0] / rB[63:0]`          |
| `lf.div.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] / rB[31:0]`          |
| `lf.ftoi.d rD,rA`    | `rD[63:0] <- ftoi(rA[63:0])`               |
| `lf.ftoi.s rD,rA`    | `rD[31:0] <- ftoi(rA[31:0])`               |
| `lf.itof.d rD,rA`    | `rD[63:0] <- itof(rA[63:0])`               |
| `lf.itof.s rD,rA`    | `rD[31:0] <- itof(rA[31:0])`               |
| `lf.madd.d rD,rA,rB` | `FPMADDHI:FPMADDLO += rA[63:0] * rB[63:0]` |
| `lf.madd.s rD,rA,rB` | `FPMADDHI:FPMADDLO += rA[31:0] * rB[31:0]` |
| `lf.mul.d rD,rA,rB`  | `rD[63:0] <- rA[63:0] * rB[63:0]`          |
| `lf.mul.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] * rB[31:0]`          |
| `lf.rem.d rD,rA,rB`  | `rD[63:0] <- rA[63:0] % rB[63:0]`          |
| `lf.rem.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] % rB[31:0]`          |
| `lf.sfeq.d rA,rB`    | `SR[F] <- rA[63:0] == rB[63:0]`            |
| `lf.sfeq.s rA,rB`    | `SR[F] <- rA[31:0] == rB[31:0]`            |
| `lf.sfge.d rA,rB`    | `SR[F] <- rA[63:0] >= rB[63:0]`            |
| `lf.sfge.s rA,rB`    | `SR[F] <- rA[31:0] >= rB[31:0]`            |
| `lf.sfgt.d rA,rB`    | `SR[F] <- rA[63:0] > rB[63:0]`             |
| `lf.sfgt.s rA,rB`    | `SR[F] <- rA[31:0] > rB[31:0]`             |
| `lf.sfle.d rA,rB`    | `SR[F] <- rA[63:0] <= rB[63:0]`            |
| `lf.sfle.s rA,rB`    | `SR[F] <- rA[31:0] <= rB[31:0]`            |
| `lf.sflt.d rA,rB`    | `SR[F] <- rA[63:0] < rB[63:0]`             |
| `lf.sflt.s rA,rB`    | `SR[F] <- rA[31:0] < rB[31:0]`             |
| `lf.sfne.d rA,rB`    | `SR[F] <- rA[63:0] != rB[63:0]`            |
| `lf.sfne.s rA,rB`    | `SR[F] <- rA[31:0] != rB[31:0]`            |
| `lf.sub.d rD,rA,rB`  | `rD[63:0] <- rA[63:0] - rB[63:0]`          |
| `lf.sub.s rD,rA,rB`  | `rD[31:0] <- rA[31:0] - rB[31:0]`          |

: OpenRISC 64-Bit - Floating-Point Instruction Pseudocode