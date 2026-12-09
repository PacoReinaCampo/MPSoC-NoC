# INSTRUCTION SET ARCHITECTURE

## ARCHITECTURE

| **Item**         | **Description**                                                               |
|:-----------------|:------------------------------------------------------------------------------|
| `l.mnemonic`     | `Identifies an ORBIS32/ORBIS64 instruction`                                   |
| `lf.mnemonic`    | `Identifies an ORFPX16/ORFPX32/ORFPX64/ORFPX128 instruction`                  |
| `lv.mnemonic`    | `Identifies an ORVDX32/ORVDX64 SIMD instruction`                              |
| `lw.mnemonic`    | `Identifies an ORWDX32/ORWDX64 Single-MIMD instruction`                       |
| `ly.mnemonic`    | `Identifies an ORYDX32/ORYDX64 Tensor Multi-MIMD instruction`                 |
| `0x`             | `Indicates a hexadecimal number`                                              |
| `rA`             | `Instruction syntax used to identify a general purpose register`              |
| `REG[FIELD]`     | `Named bit, named field, or high:low bit range in a GPR or SPR`               |
| `X`              | `In certain contexts, this indicates a 'don't care'`                          |
| `N`              | `In certain contexts, this indicates an undefined numerical value`            |
| `Implementation` | `An actual processor implementing the OpenRISC 1000 architecture`             |
| `Unit`           | `Standard or custom coprocessor, typically with SPRs and instructions`        |
| `Exception`      | `Vectored transfer to the supervisor for events such as faults or interrupts` |
| `Privileged`     | `Instruction or register access requiring SR[SM]=1`                           |

: Conventions

## FORMATS

| **Type Of Data**                    | **Length In Bytes** | **Length In Bits** | **Address[3:0] If Aligned** |
|:------------------------------------|:--------------------|:-------------------|:----------------------------|
| `Byte`                              | `1`                 | `8`                | `Xxxx`                      |
| `Halfword (or half)`                | `2`                 | `16`               | `Xxx0`                      |
| `Singleword (or word)`              | `4`                 | `32`               | `Xx00`                      |
| `Doubleword (or double)`            | `8`                 | `64`               | `X000`                      |
| `Single precision float`            | `4`                 | `32`               | `Xx00`                      |
| `Double precision float`            | `8`                 | `64`               | `X000`                      |
| `Vector of bytes`                   | `8`                 | `64`               | `X000`                      |
| `Vector of halfwords`               | `8`                 | `64`               | `X000`                      |
| `Vector of singlewords`             | `8`                 | `64`               | `X000`                      |
| `Vector of single precision floats` | `8`                 | `64`               | `X000`                      |

: Memory Operands and their Sizes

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

: Scalar Types

| **Vector Type**                    | **Sizeof** | **Alignment (Bytes)** | **OpenRISC Equivalent**          |
|:-----------------------------------|:-----------|:----------------------|:---------------------------------|
| `Vector char Vector signed char`   | `8`        | `8`                   | `Vector of signed bytes`         |
| `Vector unsigned char`             | `8`        | `8`                   | `Vector of unsigned bytes`       |
| `Vector short Vector signed short` | `8`        | `8`                   | `Vector of signed halfwords`     |
| `Vector unsigned short`            | `8`        | `8`                   | `Vector of unsigned halfwords`   |
| `Vector [signed] int/long`         | `8`        | `8`                   | `Vector of signed singlewords`   |
| `Vector unsigned int`              | `8`        | `8`                   | `Vector of unsigned singlewords` |
| `Vector float`                     | `8`        | `8`                   | `Vector of single-precisions`    |

: Vector Types

## REGISTERS

| **Group** | **Unit Description**                                    |
|:----------|:--------------------------------------------------------|
| `0`       | `System Control and Status registers`                   |
| `1`       | `Data MMU; unified MMUs share groups 1/2`               |
| `2`       | `Instruction MMU; unified MMUs share groups 1/2`        |
| `3`       | `Data cache; unified caches share groups 3/4`           |
| `4`       | `Instruction cache; shared 3/4 when unified`            |
| `5`       | `MAC unit`                                              |
| `6`       | `Debug unit`                                            |
| `7`       | `Performance counters unit`                             |
| `8`       | `Power Management`                                      |
| `9`       | `Programmable Interrupt Controller`                     |
| `10`      | `Tick Timer`                                            |
| `11`      | `Floating-Point unit`                                   |
| `12-23`   | `Reserved for future use`                               |
| `24-31`   | `Custom units; platform maps UPR[CUP] to Matrix/Tensor` |

: Groups of SPRs

| **Group**       | **Register** | **Register Name**       | **User Mode**            | **Supervisor Mode** | **Description**                               |
|:----------------|:-------------|:------------------------|:-------------------------|:--------------------|:----------------------------------------------|
| `0`             | `0`          | `VR`                    | `No access`              | `R`                 | `Version register`                            |
| `0`             | `1`          | `UPR`                   | `No access`              | `R`                 | `Unit Present register`                       |
| `0`             | `2`          | `CPUCFGR`               | `No access`              | `R`                 | `CPU Configuration register`                  |
| `0`             | `3`          | `DMMUCFGR`              | `No access`              | `R`                 | `Data MMU Configuration register`             |
| `0`             | `4`          | `IMMUCFGR`              | `No access`              | `R`                 | `Instruction MMU Configuration register`      |
| `0`             | `5`          | `DCCFGR`                | `No access`              | `R`                 | `Data Cache Configuration register`           |
| `0`             | `6`          | `ICCFGR`                | `No access`              | `R`                 | `Instruction Cache Configuration register`    |
| `0`             | `7`          | `DCFGR`                 | `No access`              | `R`                 | `Debug Configuration register`                |
| `0`             | `8`          | `PCCFGR`                | `--`                     | `R`                 | `Performance Counters Configuration register` |
| `0`             | `9`          | `VR2`                   | `No access`              | `R`                 | `Version register 2`                          |
| `0`             | `10`         | `AVR`                   | `No access`              | `R`                 | `Architecture version register`               |
| `0`             | `11`         | `EVBAR`                 | `No access`              | `R/W`               | `Exception vector base address register`      |
| `0`             | `12`         | `AECR`                  | `No access`              | `R/W`               | `Arithmetic Exception Control Register`       |
| `0`             | `13`         | `AESR`                  | `No access`              | `R/W`               | `Arithmetic Exception Status Register`        |
| `0`             | `16`         | `NPC`                   | `No access`              | `R/W`               | `PC mapped to SPR space (next PC)`            |
| `0`             | `17`         | `SR`                    | `No access`              | `R/W`               | `Supervision register`                        |
| `0`             | `18`         | `PPC`                   | `No access`              | `R`                 | `PC mapped to SPR space (previous PC)`        |
| `0`             | `20`         | `FPCSR`                 | `R/W`                    | `R/W`               | `FP Control Status register`                  |
| `0`             | `21-28`      | `ISR0-ISR7`             | `Implementation-defined` | `R`                 | `Implementation-specific registers`           |
| `0`             | `32-47`      | `EPCR0-EPCR15`          | `R: PCMRx[SUMRA]`        | `R/W`               | `Exception PC registers`                      |
| `0`             | `48-63`      | `EEAR0-EEAR15`          | `R if SR[SUMRA]`         | `R/W`               | `Exception EA registers`                      |
| `0`             | `64-79`      | `ESR0-ESR15`            | `No access`              | `R/W`               | `Exception SR registers`                      |
| `0`             | `128`        | `COREID`                | `No access`              | `R`                 | `Core Identifier Register`                    |
| `0`             | `129`        | `NUMCORES`              | `No access`              | `R`                 | `Number of Cores Register`                    |
| `0`             | `1024-1535`  | `GPR0-GPR511`           | `No access`              | `R/W`               | `GPRs mapped to SPR space`                    |
| `1`             | `0`          | `DMMUCR`                | `No access`              | `R/W`               | `Data MMU Control register`                   |
| `1`             | `1`          | `DMMUPR`                | `No access`              | `R/W`               | `Data MMU Protection Register`                |
| `1`             | `2`          | `DTLBEIR`               | `No access`              | `W`                 | `Data TLB Entry Invalidate register`          |
| `1`             | `4-7`        | `DATBMR0-DATBMR3`       | `No access`              | `R/W`               | `Data ATB Match registers`                    |
| `1`             | `8-11`       | `DATBTR0-DATBTR3`       | `No access`              | `R/W`               | `Data ATB Translate registers`                |
| `1`             | `512-639`    | `DTLBW0MR0-DTLBW0MR127` | `No access`              | `R/W`               | `Data TLB Match registers Way 0`              |
| `1`             | `640-767`    | `DTLBW0TR0-DTLBW0TR127` | `No access`              | `R/W`               | `Data TLB Translate registers Way 0`          |
| `1`             | `768-895`    | `DTLBW1MR0-DTLBW1MR127` | `No access`              | `R/W`               | `Data TLB Match registers Way 1`              |
| `1`             | `896-1023`   | `DTLBW1TR0-DTLBW1TR127` | `No access`              | `R/W`               | `Data TLB Translate registers Way 1`          |
| `1`             | `1024-1151`  | `DTLBW2MR0-DTLBW2MR127` | `No access`              | `R/W`               | `Data TLB Match registers Way 2`              |
| `1`             | `1152-1279`  | `DTLBW2TR0-DTLBW2TR127` | `No access`              | `R/W`               | `Data TLB Translate registers Way 2`          |
| `1`             | `1280-1407`  | `DTLBW3MR0-DTLBW3MR127` | `No access`              | `R/W`               | `Data TLB Match registers Way 3`              |
| `1`             | `1408-1535`  | `DTLBW3TR0-DTLBW3TR127` | `No access`              | `R/W`               | `Data TLB Translate registers Way 3`          |
| `2`             | `0`          | `IMMUCR`                | `No access`              | `R/W`               | `Instruction MMU Control register`            |
| `2`             | `1`          | `IMMUPR`                | `No access`              | `R/W`               | `Instruction MMU Protection Register`         |
| `2`             | `2`          | `ITLBEIR`               | `No access`              | `W`                 | `Instruction TLB Entry Invalidate register`   |
| `2`             | `4-7`        | `IATBMR0-IATBMR3`       | `No access`              | `R/W`               | `Instruction ATB Match registers`             |
| `2`             | `8-11`       | `IATBTR0-IATBTR3`       | `No access`              | `R/W`               | `Instruction ATB Translate registers`         |
| `2`             | `512-639`    | `ITLBW0MR0-ITLBW0MR127` | `No access`              | `R/W`               | `Instruction TLB Match registers Way 0`       |
| `2`             | `640-767`    | `ITLBW0TR0-ITLBW0TR127` | `No access`              | `R/W`               | `Instruction TLB Translate registers Way 0`   |
| `2`             | `768-895`    | `ITLBW1MR0-ITLBW1MR127` | `No access`              | `R/W`               | `Instruction TLB Match registers Way 1`       |
| `2`             | `896-1023`   | `ITLBW1TR0-ITLBW1TR127` | `No access`              | `R/W`               | `Instruction TLB Translate registers Way 1`   |
| `2`             | `1024-1151`  | `ITLBW2MR0-ITLBW2MR127` | `No access`              | `R/W`               | `Instruction TLB Match registers Way 2`       |
| `2`             | `1152-1279`  | `ITLBW2TR0-ITLBW2TR127` | `No access`              | `R/W`               | `Instruction TLB Translate registers Way 2`   |
| `2`             | `1280-1407`  | `ITLBW3MR0-ITLBW3MR127` | `No access`              | `R/W`               | `Instruction TLB Match registers Way 3`       |
| `2`             | `1408-1535`  | `ITLBW3TR0-ITLBW3TR127` | `No access`              | `R/W`               | `Instruction TLB Translate registers Way 3`   |
| `3`             | `0`          | `DCCR`                  | `No access`              | `R/W`               | `DC Control register`                         |
| `3`             | `1`          | `DCBPR`                 | `W`                      | `W`                 | `DC Block Prefetch register`                  |
| `3`             | `2`          | `DCBFR`                 | `W`                      | `W`                 | `DC Block Flush register`                     |
| `3`             | `3`          | `DCBIR`                 | `No access`              | `W`                 | `DC Block Invalidate register`                |
| `3`             | `4`          | `DCBWR`                 | `W`                      | `W`                 | `DC Block Write-back register`                |
| `3`             | `5`          | `DCBLR`                 | `W`                      | `W`                 | `DC Block Lock register`                      |
| `4`             | `0`          | `ICCR`                  | `No access`              | `R/W`               | `IC Control register`                         |
| `4`             | `1`          | `ICBPR`                 | `W`                      | `W`                 | `IC Block Prefetch register`                  |
| `4`             | `2`          | `ICBIR`                 | `No access`              | `W`                 | `IC Block Invalidate register`                |
| `4`             | `3`          | `ICBLR`                 | `W`                      | `W`                 | `IC Block Lock register`                      |
| `5`             | `1`          | `MACLO`                 | `R/W*`                   | `R/W*`              | `MAC Low`                                     |
| `5`             | `2`          | `MACHI`                 | `R/W*`                   | `R/W*`              | `MAC High`                                    |
| `5`             | `3`          | `FPMADDLO`              | `R/W*`                   | `R/W*`              | `Floating-Point MAC Low`                      |
| `5`             | `4`          | `FPMADDHI`              | `R/W*`                   | `R/W*`              | `Floating-Point MAC High`                     |
| `6`             | `0-7`        | `DVR0-DVR7`             | `No access`              | `R/W`               | `Debug Value registers`                       |
| `6`             | `8-15`       | `DCR0-DCR7`             | `No access`              | `R/W`               | `Debug Control registers`                     |
| `6`             | `16`         | `DMR1`                  | `No access`              | `R/W`               | `Debug Mode register 1`                       |
| `6`             | `17`         | `DMR2`                  | `No access`              | `R/W`               | `Debug Mode register 2`                       |
| `6`             | `18-19`      | `DCWR0-DCWR1`           | `No access`              | `R/W`               | `Debug Watchpoint Counter registers`          |
| `6`             | `20`         | `DSR`                   | `No access`              | `R/W`               | `Debug Stop register`                         |
| `6`             | `21`         | `DRR`                   | `No access`              | `R/W`               | `Debug Reason register`                       |
| `7`             | `0-7`        | `PCCR0-PCCR7`           | `R*`                     | `R/W`               | `Performance Counters Count registers`        |
| `7`             | `8-15`       | `PCMR0-PCMR7`           | `No access`              | `R/W`               | `Performance Counters Mode registers`         |
| `8`             | `0`          | `PMR`                   | `No access`              | `R/W`               | `Power Management register`                   |
| `9`             | `0`          | `PICMR`                 | `No access`              | `R/W`               | `PIC Mask register`                           |
| `9`             | `2`          | `PICSR`                 | `No access`              | `R/W`               | `PIC Status register`                         |
| `10`            | `0`          | `TTMR`                  | `No access`              | `R/W`               | `Tick Timer Mode register`                    |
| `10`            | `1`          | `TTCR`                  | `R*`                     | `R/W`               | `Tick Timer Count register`                   |
| `Matrix/Tensor` | `0`          | `Matrix Capabilities`   | `No access`              | `R`                 | `Bits 0=present, 1=muls.h, 15:8=version`      |
| `Matrix/Tensor` | `1`          | `Tensor Version`        | `No access`              | `R`                 | `Zero indicates absence`                      |
| `Matrix/Tensor` | `2`          | `Tensor Agent Count`    | `No access`              | `R`                 | `Number of available agents`                  |

: Special-Purpose Registers

| **Register** | **Preserved Across Function Calls** | **Usage**                                 |
|:-------------|:------------------------------------|:------------------------------------------|
| `R31`        | `No`                                | `Temporary register`                      |
| `R30`        | `Yes`                               | `Callee-saved register`                   |
| `R29`        | `No`                                | `Temporary register`                      |
| `R28`        | `Yes`                               | `Callee-saved register`                   |
| `R27`        | `No`                                | `Temporary register`                      |
| `R26`        | `Yes`                               | `Callee-saved register`                   |
| `R25`        | `No`                                | `Temporary register`                      |
| `R24`        | `Yes`                               | `Callee-saved register`                   |
| `R23`        | `No`                                | `Temporary register`                      |
| `R22`        | `Yes`                               | `Callee-saved register`                   |
| `R21`        | `No`                                | `Temporary register`                      |
| `R20`        | `Yes`                               | `Callee-saved register`                   |
| `R19`        | `No`                                | `Temporary register`                      |
| `R18`        | `Yes`                               | `Callee-saved register`                   |
| `R17`        | `No`                                | `Temporary register`                      |
| `R16`        | `Yes`                               | `Callee-saved register`                   |
| `R15`        | `No`                                | `Temporary register`                      |
| `R14`        | `Yes`                               | `Callee-saved register`                   |
| `R13`        | `No`                                | `Temporary register`                      |
| `R12`        | `No`                                | `High half of 64-bit return (32-bit ABI)` |
| `R11`        | `No`                                | `Return value`                            |
| `R10`        | `Yes`                               | `Thread Local Storage`                    |
| `R9`         | `Yes`                               | `LR - Link address register`              |
| `R8`         | `No`                                | `Function parameter word 5`               |
| `R7`         | `No`                                | `Function parameter word 4`               |
| `R6`         | `No`                                | `Function parameter word 3`               |
| `R5`         | `No`                                | `Function parameter word 2`               |
| `R4`         | `No`                                | `Function parameter word 1`               |
| `R3`         | `No`                                | `Function parameter word 0`               |
| `R2`         | `Yes`                               | `FP - Frame pointer (optional)`           |
| `R1`         | `Yes`                               | `SP - Stack pointer`                      |
| `R0`         | `No`                                | `Fixed to zero`                           |

: General-Purpose Registers

| **Register** | **Preserved Across Function Calls** | **Usage**                                                                                             |
|:-------------|:------------------------------------|:------------------------------------------------------------------------------------------------------|
| `V0-V31`     | `As for GPRs`                       | `Vn aliases Rn; 32-bit GPR, 4-bit elements, shape 8, V(r,4)[i] uses bits [4*p+3:4*p] with p = i`      |
| `V0-V31`     | `As for GPRs`                       | `Vn aliases Rn; 32-bit GPR, 8-bit elements, shape 4, V(r,8)[i] uses bits [8*p+7:8*p] with p = i`      |
| `V0-V31`     | `As for GPRs`                       | `Vn aliases Rn; 32-bit GPR, 16-bit elements, shape 2, V(r,16)[i] uses bits [16*p+15:16*p] with p = i` |

: OpenRISC 32-Bit - Vector Registers (SIMD)

| **Register** | **Preserved Across Function Calls** | **Usage**                                                                                             |
|:-------------|:------------------------------------|:------------------------------------------------------------------------------------------------------|
| `V0-V31`     | `As for GPRs`                       | `Vn aliases Rn; 64-bit GPR, 4-bit elements, shape 16, V(r,4)[i] uses bits [4*p+3:4*p] with p = i`     |
| `V0-V31`     | `As for GPRs`                       | `Vn aliases Rn; 64-bit GPR, 8-bit elements, shape 8, V(r,8)[i] uses bits [8*p+7:8*p] with p = i`      |
| `V0-V31`     | `As for GPRs`                       | `Vn aliases Rn; 64-bit GPR, 16-bit elements, shape 4, V(r,16)[i] uses bits [16*p+15:16*p] with p = i` |
| `V0-V31`     | `As for GPRs`                       | `Vn aliases Rn; 64-bit GPR, 32-bit elements, shape 2, V(r,32)[i] uses bits [32*p+31:32*p] with p = i` |
| `V0-V31`     | `As for GPRs`                       | `Vn aliases Rn; 64-bit GPR, 64-bit elements, shape 1, V(r,64)[i] uses bits [64*p+63:64*p] with p = i` |

: OpenRISC 64-Bit - Vector Registers (SIMD)

| **Register** | **Preserved Across Function Calls** | **Usage**                                                                                                          |
|:-------------|:------------------------------------|:-------------------------------------------------------------------------------------------------------------------|
| `W0-W31`     | `As for GPRs`                       | `Wn aliases Rn; 32-bit GPR, 4-bit elements, shape 2 x 4, W(r,4)[i][j] uses bits [4*p+3:4*p] with p = i*4 + j`      |
| `W0-W31`     | `As for GPRs`                       | `Wn aliases Rn; 32-bit GPR, 8-bit elements, shape 2 x 2, W(r,8)[i][j] uses bits [8*p+7:8*p] with p = i*2 + j`      |
| `W0-W31`     | `As for GPRs`                       | `Wn aliases Rn; 32-bit GPR, 16-bit elements, shape 1 x 2, W(r,16)[i][j] uses bits [16*p+15:16*p] with p = i*2 + j` |

: OpenRISC 32-Bit - Matrix Registers (Single-MIMD)

| **Register** | **Preserved Across Function Calls** | **Usage**                                                                                                          |
|:-------------|:------------------------------------|:-------------------------------------------------------------------------------------------------------------------|
| `W0-W31`     | `As for GPRs`                       | `Wn aliases Rn; 64-bit GPR, 4-bit elements, shape 4 x 4, W(r,4)[i][j] uses bits [4*p+3:4*p] with p = i*4 + j`      |
| `W0-W31`     | `As for GPRs`                       | `Wn aliases Rn; 64-bit GPR, 8-bit elements, shape 2 x 4, W(r,8)[i][j] uses bits [8*p+7:8*p] with p = i*4 + j`      |
| `W0-W31`     | `As for GPRs`                       | `Wn aliases Rn; 64-bit GPR, 16-bit elements, shape 2 x 2, W(r,16)[i][j] uses bits [16*p+15:16*p] with p = i*2 + j` |

: OpenRISC 64-Bit - Matrix Registers (Single-MIMD)

| **Register**               | **Preserved Across Function Calls** | **Usage**                                                                                                                         |
|:---------------------------|:------------------------------------|:----------------------------------------------------------------------------------------------------------------------------------|
| `Tensor Supervisor GPRs`   | `As for GPRs`                       | `Tensor uses 32-bit rA for the descriptor address or job ID and rD for the returned ID or status`                                 |
| `Tensor Agent PC and GPRs` | `Per-agent program ABI`             | `Each agent starts at its own entry PC with its argument address in r3 and independent architectural state`                       |
| `Tensor Shared Memory`     | `Owned by submitting context`       | `Keep buffers and records mapped until wait; launch publishes prior stores and wait acquires stores from all stopped agents`      |
| `Y0-Y31`                   | `As for GPRs`                       | `Yn aliases Rn; 32-bit GPR, 4-bit elements, shape 2 x 2 x 2, Y(r,4)[i][j][k] uses bits [4*p+3:4*p] with p = (i*2 + j)*2 + k`      |
| `Y0-Y31`                   | `As for GPRs`                       | `Yn aliases Rn; 32-bit GPR, 8-bit elements, shape 2 x 1 x 2, Y(r,8)[i][j][k] uses bits [8*p+7:8*p] with p = (i*1 + j)*2 + k`      |
| `Y0-Y31`                   | `As for GPRs`                       | `Yn aliases Rn; 32-bit GPR, 16-bit elements, shape 1 x 1 x 2, Y(r,16)[i][j][k] uses bits [16*p+15:16*p] with p = (i*1 + j)*2 + k` |

: OpenRISC 32-Bit - Tensor Registers and State (Multi-MIMD)

| **Register**               | **Preserved Across Function Calls** | **Usage**                                                                                                                         |
|:---------------------------|:------------------------------------|:----------------------------------------------------------------------------------------------------------------------------------|
| `Tensor Supervisor GPRs`   | `As for GPRs`                       | `Tensor uses 64-bit rA for the descriptor address or job ID and rD for the returned ID or status`                                 |
| `Tensor Agent PC and GPRs` | `Per-agent program ABI`             | `Each agent starts at its own entry PC with its argument address in r3 and independent architectural state`                       |
| `Tensor Shared Memory`     | `Owned by submitting context`       | `Keep buffers and records mapped until wait; launch publishes prior stores and wait acquires stores from all stopped agents`      |
| `Y0-Y31`                   | `As for GPRs`                       | `Yn aliases Rn; 64-bit GPR, 4-bit elements, shape 2 x 4 x 2, Y(r,4)[i][j][k] uses bits [4*p+3:4*p] with p = (i*4 + j)*2 + k`      |
| `Y0-Y31`                   | `As for GPRs`                       | `Yn aliases Rn; 64-bit GPR, 8-bit elements, shape 2 x 2 x 2, Y(r,8)[i][j][k] uses bits [8*p+7:8*p] with p = (i*2 + j)*2 + k`      |
| `Y0-Y31`                   | `As for GPRs`                       | `Yn aliases Rn; 64-bit GPR, 16-bit elements, shape 2 x 1 x 2, Y(r,16)[i][j][k] uses bits [16*p+15:16*p] with p = (i*1 + j)*2 + k` |

: OpenRISC 64-Bit - Tensor Registers and State (Multi-MIMD)

## INSTRUCTIONS

| **Class** | **Description**                                                                |
|:----------|:-------------------------------------------------------------------------------|
| `I`       | `Instructions in class I must always be implemented for an advertised profile` |
| `II`      | `Optional instructions selected by the implementation`                         |

: OpenRISC 1000 Instruction Classes

| **Opcode** | **Instruction**                    | **Mnemonic** | **Function**                                           | **Class** |
|:-----------|:-----------------------------------|:-------------|:-------------------------------------------------------|:----------|
| `0x00`     | `000000NNNNNNNNNNNNNNNNNNNNNNNNNN` | `l.j`        | `Jump`                                                 | `I`       |
| `0x01`     | `000001NNNNNNNNNNNNNNNNNNNNNNNNNN` | `l.jal`      | `Jump and Link`                                        | `I`       |
| `0x02`     | `000010DDDDDNNNNNNNNNNNNNNNNNNNNN` | `l.adrp`     | `Compute Instruction Relative Address`                 | `II`      |
| `0x03`     | `000011NNNNNNNNNNNNNNNNNNNNNNNNNN` | `l.bnf`      | `Branch if No Flag`                                    | `I`       |
| `0x04`     | `000100NNNNNNNNNNNNNNNNNNNNNNNNNN` | `l.bf`       | `Branch if Flag`                                       | `I`       |
| `0x05`     | `00010101--------KKKKKKKKKKKKKKKK` | `l.nop`      | `No Operation`                                         | `I`       |
| `0x06`     | `000110DDDDD----0KKKKKKKKKKKKKKKK` | `l.movhi`    | `Move Immediate High`                                  | `I`       |
| `0x06`     | `000110DDDDD----10000000000000000` | `l.macrc`    | `MAC Read and Clear`                                   | `II`      |
| `0x08`     | `0010000000000000KKKKKKKKKKKKKKKK` | `l.sys`      | `System Call`                                          | `I`       |
| `0x08`     | `0010000100000000KKKKKKKKKKKKKKKK` | `l.trap`     | `Trap`                                                 | `II`      |
| `0x08`     | `00100010000000000000000000000000` | `l.msync`    | `Memory Synchronization`                               | `II`      |
| `0x08`     | `00100010100000000000000000000000` | `l.psync`    | `Pipeline Synchronization`                             | `II`      |
| `0x08`     | `00100011000000000000000000000000` | `l.csync`    | `Context Synchronization`                              | `II`      |
| `0x09`     | `001001--------------------------` | `l.rfe`      | `Return From Exception`                                | `I`       |
| `0x11`     | `010001----------BBBBB-----------` | `l.jr`       | `Jump Register`                                        | `I`       |
| `0x12`     | `010010----------BBBBB-----------` | `l.jalr`     | `Jump and Link Register`                               | `I`       |
| `0x13`     | `010011-----AAAAAIIIIIIIIIIIIIIII` | `l.maci`     | `Multiply Immediate Signed and Accumulate`             | `I`       |
| `0x1A`     | `011010DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.lf`       | `Load Single Float Word with NaN Boxing`               | `I`       |
| `0x1B`     | `011011DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.lwa`      | `Load Single Word Atomic`                              | `I`       |
| `0x1C`     | `011100--------------------------` | `l.cust1`    | `Reserved for ORBIS32/64 Custom Instructions`          | `I`       |
| `0x1D`     | `011101--------------------------` | `l.cust2`    | `Reserved for ORBIS32/64 Custom Instructions`          | `I`       |
| `0x1E`     | `011110--------------------------` | `l.cust3`    | `Reserved for ORBIS32/64 Custom Instructions`          | `I`       |
| `0x1F`     | `011111--------------------------` | `l.cust4`    | `Reserved for ORBIS32/64 Custom Instructions`          | `I`       |
| `0x20`     | `100000DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.ld`       | `Load Double Word`                                     | `I`       |
| `0x21`     | `100001DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.lwz`      | `Load Single Word and Extend with Zero`                | `I`       |
| `0x22`     | `100010DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.lws`      | `Load Single Word and Extend with Sign`                | `I`       |
| `0x23`     | `100011DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.lbz`      | `Load Byte and Extend with Zero`                       | `I`       |
| `0x24`     | `100100DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.lbs`      | `Load Byte and Extend with Sign`                       | `I`       |
| `0x25`     | `100101DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.lhz`      | `Load Half Word and Extend with Zero`                  | `I`       |
| `0x26`     | `100110DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.lhs`      | `Load Half Word and Extend with Sign`                  | `I`       |
| `0x27`     | `100111DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.addi`     | `Add Immediate Signed`                                 | `I`       |
| `0x28`     | `101000DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.addic`    | `Add Immediate Signed and Carry`                       | `I`       |
| `0x29`     | `101001DDDDDAAAAAKKKKKKKKKKKKKKKK` | `l.andi`     | `And with Immediate Half Word`                         | `I`       |
| `0x2A`     | `101010DDDDDAAAAAKKKKKKKKKKKKKKKK` | `l.ori`      | `Or with Immediate Half Word`                          | `I`       |
| `0x2B`     | `101011DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.xori`     | `Exclusive Or with Immediate Half Word`                | `I`       |
| `0x2C`     | `101100DDDDDAAAAAIIIIIIIIIIIIIIII` | `l.muli`     | `Multiply Immediate Signed`                            | `II`      |
| `0x2D`     | `101101DDDDDAAAAAKKKKKKKKKKKKKKKK` | `l.mfspr`    | `Move From Special-Purpose Register`                   | `I`       |
| `0x2E`     | `101110DDDDDAAAAA--------00LLLLLL` | `l.slli`     | `Shift Left Logical with Immediate`                    | `I`       |
| `0x2E`     | `101110DDDDDAAAAA--------01LLLLLL` | `l.srli`     | `Shift Right Logical with Immediate`                   | `I`       |
| `0x2E`     | `101110DDDDDAAAAA--------10LLLLLL` | `l.srai`     | `Shift Right Arithmetic with Immediate`                | `I`       |
| `0x2E`     | `101110DDDDDAAAAA--------11LLLLLL` | `l.rori`     | `Rotate Right with Immediate`                          | `II`      |
| `0x2F`     | `10111100000AAAAAIIIIIIIIIIIIIIII` | `l.sfeqi`    | `Set Flag if Equal Immediate`                          | `I`       |
| `0x2F`     | `10111100001AAAAAIIIIIIIIIIIIIIII` | `l.sfnei`    | `Set Flag if Not Equal Immediate`                      | `I`       |
| `0x2F`     | `10111100010AAAAAIIIIIIIIIIIIIIII` | `l.sfgtui`   | `Set Flag if Greater Than Immediate Unsigned`          | `I`       |
| `0x2F`     | `10111100011AAAAAIIIIIIIIIIIIIIII` | `l.sfgeui`   | `Set Flag if Greater or Equal Than Immediate Unsigned` | `I`       |
| `0x2F`     | `10111100100AAAAAIIIIIIIIIIIIIIII` | `l.sfltui`   | `Set Flag if Less Than Immediate Unsigned`             | `I`       |
| `0x2F`     | `10111100101AAAAAIIIIIIIIIIIIIIII` | `l.sfleui`   | `Set Flag if Less or Equal Than Immediate Unsigned`    | `I`       |
| `0x2F`     | `10111101010AAAAAIIIIIIIIIIIIIIII` | `l.sfgtsi`   | `Set Flag if Greater Than Immediate Signed`            | `I`       |
| `0x2F`     | `10111101011AAAAAIIIIIIIIIIIIIIII` | `l.sfgesi`   | `Set Flag if Greater or Equal Than Immediate Signed`   | `I`       |
| `0x2F`     | `10111101100AAAAAIIIIIIIIIIIIIIII` | `l.sfltsi`   | `Set Flag if Less Than Immediate Signed`               | `I`       |
| `0x2F`     | `10111101101AAAAAIIIIIIIIIIIIIIII` | `l.sflesi`   | `Set Flag if Less or Equal Than Immediate Signed`      | `I`       |
| `0x30`     | `110000KKKKKAAAAABBBBBKKKKKKKKKKK` | `l.mtspr`    | `Move To Special-Purpose Register`                     | `I`       |
| `0x31`     | `110001-----AAAAABBBBB-------0001` | `l.mac`      | `Multiply Signed and Accumulate`                       | `II`      |
| `0x31`     | `110001-----AAAAABBBBB-------0011` | `l.macu`     | `Multiply Unsigned and Accumulate`                     | `II`      |
| `0x31`     | `110001-----AAAAABBBBB-------0010` | `l.msb`      | `Multiply Signed and Subtract`                         | `II`      |
| `0x31`     | `110001-----AAAAABBBBB-------0100` | `l.msbu`     | `Multiply Unsigned and Subtract`                       | `II`      |
| `0x33`     | `110011IIIIIAAAAABBBBBIIIIIIIIIII` | `l.swa`      | `Store Single Word Atomic`                             | `II`      |
| `0x35`     | `110101IIIIIAAAAABBBBBIIIIIIIIIII` | `l.sw`       | `Store Single Word`                                    | `I`       |
| `0x36`     | `110110IIIIIAAAAABBBBBIIIIIIIIIII` | `l.sb`       | `Store Byte`                                           | `I`       |
| `0x37`     | `110111IIIIIAAAAABBBBBIIIIIIIIIII` | `l.sh`       | `Store Half Word`                                      | `I`       |
| `0x38`     | `111000DDDDDAAAAA------0000--1100` | `l.exths`    | `Extend Half Word with Sign`                           | `II`      |
| `0x38`     | `111000DDDDDAAAAA------0000--1101` | `l.extws`    | `Extend Word with Sign`                                | `II`      |
| `0x38`     | `111000DDDDDAAAAA------0001--1100` | `l.extbs`    | `Extend Byte with Sign`                                | `II`      |
| `0x38`     | `111000DDDDDAAAAA------0001--1101` | `l.extwz`    | `Extend Word with Zero`                                | `II`      |
| `0x38`     | `111000DDDDDAAAAA------0010--1100` | `l.exthz`    | `Extend Half Word with Zero`                           | `II`      |
| `0x38`     | `111000DDDDDAAAAA------0011--1100` | `l.extbz`    | `Extend Byte with Zero`                                | `II`      |
| `0x38`     | `111000DDDDDAAAAABBBBB-00----0000` | `l.add`      | `Add Signed`                                           | `I`       |
| `0x38`     | `111000DDDDDAAAAABBBBB-00----0001` | `l.addc`     | `Add Signed and Carry`                                 | `I`       |
| `0x38`     | `111000DDDDDAAAAABBBBB-00----0010` | `l.sub`      | `Subtract Signed`                                      | `I`       |
| `0x38`     | `111000DDDDDAAAAABBBBB-00----0011` | `l.and`      | `And`                                                  | `I`       |
| `0x38`     | `111000DDDDDAAAAABBBBB-00----0100` | `l.or`       | `Or`                                                   | `I`       |
| `0x38`     | `111000DDDDDAAAAABBBBB-00----0101` | `l.xor`      | `Exclusive Or`                                         | `I`       |
| `0x38`     | `111000DDDDDAAAAABBBBB-00----1110` | `l.cmov`     | `Conditional Move`                                     | `II`      |
| `0x38`     | `111000DDDDDAAAAA------00----1111` | `l.ff1`      | `Find First 1`                                         | `II`      |
| `0x38`     | `111000DDDDDAAAAABBBBB-0000--1000` | `l.sll`      | `Shift Left Logical`                                   | `I`       |
| `0x38`     | `111000DDDDDAAAAABBBBB-0001--1000` | `l.srl`      | `Shift Right Logical`                                  | `I`       |
| `0x38`     | `111000DDDDDAAAAABBBBB-0010--1000` | `l.sra`      | `Shift Right Arithmetic`                               | `I`       |
| `0x38`     | `111000DDDDDAAAAABBBBB-0011--1000` | `l.ror`      | `Rotate Right`                                         | `II`      |
| `0x38`     | `111000DDDDDAAAAA------01----1111` | `l.fl1`      | `Find Last 1`                                          | `II`      |
| `0x38`     | `111000DDDDDAAAAABBBBB-11----0110` | `l.mul`      | `Multiply Signed`                                      | `II`      |
| `0x38`     | `111000-----AAAAABBBBB-11----0111` | `l.muld`     | `Multiply Signed to Double`                            | `II`      |
| `0x38`     | `111000DDDDDAAAAABBBBB-11----1001` | `l.div`      | `Divide Signed`                                        | `II`      |
| `0x38`     | `111000DDDDDAAAAABBBBB-11----1010` | `l.divu`     | `Divide Unsigned`                                      | `II`      |
| `0x38`     | `111000DDDDDAAAAABBBBB-11----1011` | `l.mulu`     | `Multiply Unsigned`                                    | `II`      |
| `0x38`     | `111000-----AAAAABBBBB-11----1100` | `l.muldu`    | `Multiply Unsigned to Double`                          | `II`      |
| `0x39`     | `11100100000AAAAABBBBB-----------` | `l.sfeq`     | `Set Flag if Equal`                                    | `I`       |
| `0x39`     | `11100100001AAAAABBBBB-----------` | `l.sfne`     | `Set Flag if Not Equal`                                | `I`       |
| `0x39`     | `11100100010AAAAABBBBB-----------` | `l.sfgtu`    | `Set Flag if Greater Than Unsigned`                    | `I`       |
| `0x39`     | `11100100011AAAAABBBBB-----------` | `l.sfgeu`    | `Set Flag if Greater or Equal Than Unsigned`           | `I`       |
| `0x39`     | `11100100100AAAAABBBBB-----------` | `l.sfltu`    | `Set Flag if Less Than Unsigned`                       | `I`       |
| `0x39`     | `11100100101AAAAABBBBB-----------` | `l.sfleu`    | `Set Flag if Less or Equal Than Unsigned`              | `I`       |
| `0x39`     | `11100101010AAAAABBBBB-----------` | `l.sfgts`    | `Set Flag if Greater Than Signed`                      | `I`       |
| `0x39`     | `11100101011AAAAABBBBB-----------` | `l.sfges`    | `Set Flag if Greater or Equal Than Signed`             | `I`       |
| `0x39`     | `11100101100AAAAABBBBB-----------` | `l.sflts`    | `Set Flag if Less Than Signed`                         | `I`       |
| `0x39`     | `11100101101AAAAABBBBB-----------` | `l.sfles`    | `Set Flag if Less or Equal Than Signed`                | `I`       |
| `0x3C`     | `111100DDDDDAAAAABBBBBLLLLLLKKKKK` | `l.cust5`    | `Private Matrix Single-MIMD opcode`                    | `II`      |
| `0x3D`     | `111101--------------------------` | `l.cust6`    | `Private Tensor Multi-MIMD opcode`                     | `II`      |
| `0x3E`     | `111110--------------------------` | `l.cust7`    | `Reserved for ORBIS32/64 Custom Instructions`          | `II`      |
| `0x3F`     | `111111--------------------------` | `l.cust8`    | `Reserved for ORBIS32/64 Custom Instructions`          | `II`      |

: ORBIS32, ORBIS64 Instructions

| **Opcode** | **Instruction**                    | **Mnemonic** | **Function**                                                                     | **Class** |
|:-----------|:-----------------------------------|:-------------|:---------------------------------------------------------------------------------|:----------|
| `0x32`     | `110010-----AAAAABBBBB---00001000` | `lf.sfeq.s`  | `Set Flag if Equal Floating-Point Single-Precision`                              | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00001001` | `lf.sfne.s`  | `Set Flag if Not Equal Floating-Point Single-Precision`                          | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00001010` | `lf.sfgt.s`  | `Set Flag if Greater Than Floating-Point Single-Precision`                       | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00001011` | `lf.sfge.s`  | `Set Flag if Greater or Equal Than Floating-Point Single-Precision`              | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00001100` | `lf.sflt.s`  | `Set Flag if Less Than Floating-Point Single-Precision`                          | `I`       |
| `0x32`     | `110010-----AAAAABBBBB---00001101` | `lf.sfle.s`  | `Set Flag if Less or Equal Than Floating-Point Single-Precision`                 | `I`       |
| `0x32`     | `110010-----AAAAABBBBB-OO00011000` | `lf.sfeq.d`  | `Set Flag if Equal Floating-Point Double-Precision`                              | `I`       |
| `0x32`     | `110010-----AAAAABBBBB-OO00011001` | `lf.sfne.d`  | `Set Flag if Not Equal Floating-Point Double-Precision`                          | `I`       |
| `0x32`     | `110010-----AAAAABBBBB-OO00011010` | `lf.sfgt.d`  | `Set Flag if Greater Than Floating-Point Double-Precision`                       | `I`       |
| `0x32`     | `110010-----AAAAABBBBB-OO00011011` | `lf.sfge.d`  | `Set Flag if Greater or Equal Than Floating-Point Double-Precision`              | `I`       |
| `0x32`     | `110010-----AAAAABBBBB-OO00011100` | `lf.sflt.d`  | `Set Flag if Less Than Floating-Point Double-Precision`                          | `I`       |
| `0x32`     | `110010-----AAAAABBBBB-OO00011101` | `lf.sfle.d`  | `Set Flag if Less or Equal Than Floating-Point Double-Precision`                 | `I`       |
| `0x32`     | `110010-----AAAAABBBBB---00101000` | `lf.sfueq.s` | `Set Flag if Unordered or Equal Floating-Point Single-Precision`                 | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00101001` | `lf.sfune.s` | `Set Flag if Unordered or Not Equal Floating-Point Single-Precision`             | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00101010` | `lf.sfugt.s` | `Set Flag if Unordered or Greater Than Floating-Point Single-Precision`          | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00101011` | `lf.sfuge.s` | `Set Flag if Unordered or Greater Than or Equal Floating-Point Single-Precision` | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00101100` | `lf.sfult.s` | `Set Flag if Unordered or Less Than Floating-Point Single-Precision`             | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00101101` | `lf.sfule.s` | `Set Flag if Unordered or Less Than or Equal Floating-Point Single-Precision`    | `II`      |
| `0x32`     | `110010-----AAAAABBBBB---00101110` | `lf.sfun.s`  | `Set Flag if Unordered Floating-Point Single-Precision`                          | `II`      |
| `0x32`     | `110010-----AAAAABBBBBO--00110100` | `lf.stod.d`  | `Convert Single-precision Floating-Point Number To Double-precision`             | `II`      |
| `0x32`     | `110010-----AAAAABBBBB-O-00110101` | `lf.dtos.d`  | `Convert Double-precision Floating-Point Number to Single-precision`             | `II`      |
| `0x32`     | `110010-----AAAAABBBBB-OO00111000` | `lf.sfueq.d` | `Set Flag if Unordered or Equal Floating-Point Double-Precision`                 | `II`      |
| `0x32`     | `110010-----AAAAABBBBB-OO00111001` | `lf.sfune.d` | `Set Flag if Unordered or Not Equal Floating-Point Double-Precision`             | `II`      |
| `0x32`     | `110010-----AAAAABBBBB-OO00111010` | `lf.sfugt.d` | `Set Flag if Unordered or Greater Than Floating-Point Double-Precision`          | `II`      |
| `0x32`     | `110010-----AAAAABBBBB-OO00111011` | `lf.sfuge.d` | `Set Flag if Unordered or Greater Than or Equal Floating-Point Double-Precision` | `II`      |
| `0x32`     | `110010-----AAAAABBBBB-OO00111100` | `lf.sfult.d` | `Set Flag if Unordered or Less Than Floating-Point Double-Precision`             | `II`      |
| `0x32`     | `110010-----AAAAABBBBB-OO00111101` | `lf.sfule.d` | `Set Flag if Unordered or Less Than or Equal Floating-Point Double-Precision`    | `II`      |
| `0x32`     | `110010-----AAAAABBBBB-OO00111110` | `lf.sfun.d`  | `Set Flag if Unordered Floating-Point Double-Precision`                          | `II`      |
| `0x32`     | `110010-----AAAAABBBBBOOO1101----` | `lf.cust1.s` | `Reserved for ORFPX32 Custom Instructions`                                       | `II`      |
| `0x32`     | `110010-----AAAAABBBBBOOO1110----` | `lf.cust1.d` | `Reserved for ORFPX64 Custom Instructions`                                       | `II`      |
| `0x32`     | `110010DDDDDAAAAA00000---00000100` | `lf.itof.s`  | `Integer To Floating-Point Single-Precision`                                     | `I`       |
| `0x32`     | `110010DDDDDAAAAA00000---00000101` | `lf.ftoi.s`  | `Floating-Point Single-Precision To Integer`                                     | `I`       |
| `0x32`     | `110010DDDDDAAAAA00000OO-00010100` | `lf.itof.d`  | `Integer To Floating-Point Double-Precision`                                     | `I`       |
| `0x32`     | `110010DDDDDAAAAA00000OO-00010101` | `lf.ftoi.d`  | `Floating-Point Double-Precision To Integer`                                     | `I`       |
| `0x32`     | `110010DDDDDAAAAABBBBB---00000000` | `lf.add.s`   | `Add Floating-Point Single-Precision`                                            | `I`       |
| `0x32`     | `110010DDDDDAAAAABBBBB---00000001` | `lf.sub.s`   | `Subtract Floating-Point Single-Precision`                                       | `I`       |
| `0x32`     | `110010DDDDDAAAAABBBBB---00000010` | `lf.mul.s`   | `Multiply Floating-Point Single-Precision`                                       | `I`       |
| `0x32`     | `110010DDDDDAAAAABBBBB---00000011` | `lf.div.s`   | `Divide Floating-Point Single-Precision`                                         | `II`      |
| `0x32`     | `110010DDDDDAAAAABBBBB---00000111` | `lf.madd.s`  | `Multiply and Add Floating-Point Single-Precision`                               | `II`      |
| `0x32`     | `110010DDDDDAAAAABBBBBOOO00010000` | `lf.add.d`   | `Add Floating-Point Double-Precision`                                            | `I`       |
| `0x32`     | `110010DDDDDAAAAABBBBBOOO00010001` | `lf.sub.d`   | `Subtract Floating-Point Double-Precision`                                       | `I`       |
| `0x32`     | `110010DDDDDAAAAABBBBBOOO00010010` | `lf.mul.d`   | `Multiply Floating-Point Double-Precision`                                       | `II`      |
| `0x32`     | `110010DDDDDAAAAABBBBBOOO00010011` | `lf.div.d`   | `Divide Floating-Point Double-Precision`                                         | `II`      |
| `0x32`     | `110010DDDDDAAAAABBBBBOOO00010111` | `lf.madd.d`  | `Multiply and Add Floating-Point Double-Precision`                               | `II`      |

: ORFPX16, ORFPX32, ORFPX64, ORFPX128 Instructions

| **Opcode** | **Instruction**                    | **Mnemonic**  | **Function**                                                   | **Class** |
|:-----------|:-----------------------------------|:--------------|:---------------------------------------------------------------|:----------|
| `0x0A`     | `001010------------------1100----` | `lv.cust1`    | `Reserved for Custom Vector Instructions`                      | `II`      |
| `0x0A`     | `001010------------------1101----` | `lv.cust2`    | `Reserved for Custom Vector Instructions`                      | `II`      |
| `0x0A`     | `001010------------------1110----` | `lv.cust3`    | `Reserved for Custom Vector Instructions`                      | `II`      |
| `0x0A`     | `001010------------------1111----` | `lv.cust4`    | `Reserved for Custom Vector Instructions`                      | `II`      |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00010000` | `lv.all_eq.b` | `Vector Byte Elements All Equal`                               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00010001` | `lv.all_eq.h` | `Vector Half-Word Elements All Equal`                          | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00010010` | `lv.all_ge.b` | `Vector Byte Elements All Greater Than or Equal To`            | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00010011` | `lv.all_ge.h` | `Vector Half-Word Elements All Greater Than or Equal To`       | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00010100` | `lv.all_gt.b` | `Vector Byte Elements All Greater Than`                        | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00010101` | `lv.all_gt.h` | `Vector Half-Word Elements All Greater Than`                   | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00010110` | `lv.all_le.b` | `Vector Byte Elements All Less Than or Equal To`               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00010111` | `lv.all_le.h` | `Vector Half-Word Elements All Less Than or Equal To`          | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00011000` | `lv.all_lt.b` | `Vector Byte Elements All Less Than`                           | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00011001` | `lv.all_lt.h` | `Vector Half-Word Elements All Less Than`                      | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00011010` | `lv.all_ne.b` | `Vector Byte Elements All Not Equal`                           | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00011011` | `lv.all_ne.h` | `Vector Half-Word Elements All Not Equal`                      | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00100000` | `lv.any_eq.b` | `Vector Byte Elements Any Equal`                               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00100001` | `lv.any_eq.h` | `Vector Half-Word Elements Any Equal`                          | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00100010` | `lv.any_ge.b` | `Vector Byte Elements Any Greater Than or Equal To`            | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00100011` | `lv.any_ge.h` | `Vector Half-Word Elements Any Greater Than or Equal To`       | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00100100` | `lv.any_gt.b` | `Vector Byte Elements Any Greater Than`                        | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00100101` | `lv.any_gt.h` | `Vector Half-Word Elements Any Greater Than`                   | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00100110` | `lv.any_le.b` | `Vector Byte Elements Any Less Than or Equal To`               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00100111` | `lv.any_le.h` | `Vector Half-Word Elements Any Less Than or Equal To`          | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00101000` | `lv.any_lt.b` | `Vector Byte Elements Any Less Than`                           | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00101001` | `lv.any_lt.h` | `Vector Half-Word Elements Any Less Than`                      | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00101010` | `lv.any_ne.b` | `Vector Byte Elements Any Not Equal`                           | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00101011` | `lv.any_ne.h` | `Vector Half-Word Elements Any Not Equal`                      | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00110000` | `lv.add.b`    | `Vector Byte Elements Add Signed`                              | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00110001` | `lv.add.h`    | `Vector Half-Word Elements Add Signed`                         | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00110010` | `lv.adds.b`   | `Vector Byte Elements Add Signed Saturated`                    | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00110011` | `lv.adds.h`   | `Vector Half-Word Elements Add Signed Saturated`               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00110100` | `lv.addu.b`   | `Vector Byte Elements Add Unsigned`                            | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00110101` | `lv.addu.h`   | `Vector Half-Word Elements Add Unsigned`                       | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00110110` | `lv.addus.b`  | `Vector Byte Elements Add Unsigned Saturated`                  | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00110111` | `lv.addus.h`  | `Vector Half-Word Elements Add Unsigned Saturated`             | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00111000` | `lv.and`      | `Vector And`                                                   | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00111001` | `lv.avg.b`    | `Vector Byte Elements Average`                                 | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---00111010` | `lv.avg.h`    | `Vector Half-Word Elements Average`                            | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01000000` | `lv.cmp_eq.b` | `Vector Byte Elements Compare Equal`                           | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01000001` | `lv.cmp_eq.h` | `Vector Half-Word Elements Compare Equal`                      | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01000010` | `lv.cmp_ge.b` | `Vector Byte Elements Compare Greater Than or Equal To`        | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01000011` | `lv.cmp_ge.h` | `Vector Half-Word Elements Compare Greater Than or Equal To`   | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01000100` | `lv.cmp_gt.b` | `Vector Byte Elements Compare Greater Than`                    | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01000101` | `lv.cmp_gt.h` | `Vector Half-Word Elements Compare Greater Than`               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01000110` | `lv.cmp_le.b` | `Vector Byte Elements Compare Less Than or Equal To`           | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01000111` | `lv.cmp_le.h` | `Vector Half-Word Elements Compare Less Than or Equal To`      | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01001000` | `lv.cmp_lt.b` | `Vector Byte Elements Compare Less Than`                       | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01001001` | `lv.cmp_lt.h` | `Vector Half-Word Elements Compare Less Than`                  | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01001010` | `lv.cmp_ne.b` | `Vector Byte Elements Compare Not Equal`                       | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01001011` | `lv.cmp_ne.h` | `Vector Half-Word Elements Compare Not Equal`                  | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01010100` | `lv.madds.h`  | `Vector Half-Word Elements Multiply Add Signed Saturated`      | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01010101` | `lv.max.b`    | `Vector Byte Elements Maximum`                                 | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01010110` | `lv.max.h`    | `Vector Half-Word Elements Maximum`                            | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01010111` | `lv.merge.b`  | `Vector Byte Elements Merge`                                   | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01011000` | `lv.merge.h`  | `Vector Half-Word Elements Merge`                              | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01011001` | `lv.min.b`    | `Vector Byte Elements Minimum`                                 | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01011010` | `lv.min.h`    | `Vector Half-Word Elements Minimum`                            | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01011011` | `lv.msubs.h`  | `Vector Half-Word Elements Multiply Subtract Signed Saturated` | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01011100` | `lv.muls.h`   | `Vector Half-Word Elements Multiply Signed Saturated`          | `II`      |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01011101` | `lv.nand`     | `Vector Not And`                                               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01011110` | `lv.nor`      | `Vector Not Or`                                                | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01011111` | `lv.or`       | `Vector Or`                                                    | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01100000` | `lv.pack.b`   | `Vector Byte Elements Pack`                                    | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01100001` | `lv.pack.h`   | `Vector Half-word Elements Pack`                               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01100010` | `lv.packs.b`  | `Vector Byte Elements Pack Signed Saturated`                   | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01100011` | `lv.packs.h`  | `Vector Half-word Elements Pack Signed Saturated`              | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01100100` | `lv.packus.b` | `Vector Byte Elements Pack Unsigned Saturated`                 | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01100101` | `lv.packus.h` | `Vector Half-word Elements Pack Unsigned Saturated`            | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01100110` | `lv.perm.n`   | `Vector Nibble Elements Permute`                               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01100111` | `lv.rl.b`     | `Vector Byte Elements Rotate Left`                             | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01101000` | `lv.rl.h`     | `Vector Half-Word Elements Rotate Left`                        | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01101001` | `lv.sll.b`    | `Vector Byte Elements Shift Left Logical`                      | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01101010` | `lv.sll.h`    | `Vector Half-Word Elements Shift Left Logical`                 | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01101011` | `lv.sll`      | `Vector Shift Left Logical`                                    | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01101100` | `lv.srl.b`    | `Vector Byte Elements Shift Right Logical`                     | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01101101` | `lv.srl.h`    | `Vector Half-Word Elements Shift Right Logical`                | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01101110` | `lv.sra.b`    | `Vector Byte Elements Shift Right Arithmetic`                  | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01101111` | `lv.sra.h`    | `Vector Half-Word Elements Shift Right Arithmetic`             | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01110000` | `lv.srl`      | `Vector Shift Right Logical`                                   | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01110001` | `lv.sub.b`    | `Vector Byte Elements Subtract Signed`                         | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01110010` | `lv.sub.h`    | `Vector Half-Word Elements Subtract Signed`                    | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01110011` | `lv.subs.b`   | `Vector Byte Elements Subtract Signed Saturated`               | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01110100` | `lv.subs.h`   | `Vector Half-Word Elements Subtract Signed Saturated`          | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01110101` | `lv.subu.b`   | `Vector Byte Elements Subtract Unsigned`                       | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01110110` | `lv.subu.h`   | `Vector Half-Word Elements Subtract Unsigned`                  | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01110111` | `lv.subus.b`  | `Vector Byte Elements Subtract Unsigned Saturated`             | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01111000` | `lv.subus.h`  | `Vector Half-Word Elements Subtract Unsigned Saturated`        | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01111001` | `lv.unpack.b` | `Vector Byte Elements Unpack`                                  | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01111010` | `lv.unpack.h` | `Vector Half-Word Elements Unpack`                             | `I`       |
| `0x0A`     | `001010DDDDDAAAAABBBBB---01111011` | `lv.xor`      | `Vector Exclusive Or`                                          | `I`       |

: ORVDX32, ORVDX64 Instructions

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

: ORWDX32, ORWDX64 Instructions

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

: ORYDX32, ORYDX64 Instructions

## EXCEPTIONS

| **Type**                   | **Exception**                    |
|:---------------------------|:---------------------------------|
| `Asynchronous/nonmaskable` | `Bus Error, Reset`               |
| `Asynchronous/maskable`    | `External Interrupt, Tick Timer` |
| `Synchronous/precise`      | `Instruction-caused exceptions`  |
| `Synchronous/imprecise`    | `None`                           |

: Exception Classes

| **Exception Type**       | **Vector Offset** | **Causal Conditions**                                                                         |
|:-------------------------|:------------------|:----------------------------------------------------------------------------------------------|
| `Reset`                  | `0x100`           | `Caused by software or hardware reset`                                                        |
| `Bus Error`              | `0x200`           | `Implementation-specific bus fault or invalid physical address`                               |
| `Data Page Fault`        | `0x300`           | `No matching PTE found in page tables or page protection violation for load/store operations` |
| `Instruction Page Fault` | `0x400`           | `No matching PTE found in page tables or page protection violation for instruction fetch`     |
| `Tick Timer`             | `0x500`           | `Tick timer interrupt asserted`                                                               |
| `Alignment`              | `0x600`           | `Load/store access to naturally not aligned location`                                         |
| `Illegal Instruction`    | `0x700`           | `Invalid, unavailable, or disallowed instruction, including private Matrix/Tensor encodings`  |
| `External Interrupt`     | `0x800`           | `External interrupt asserted`                                                                 |
| `D-TLB Miss`             | `0x900`           | `No matching entry in DTLB (DTLB miss)`                                                       |
| `I-TLB Miss`             | `0xA00`           | `No matching entry in ITLB (ITLB miss)`                                                       |
| `Range`                  | `0xB00`           | `Enabled SR flag, missing GPR on a reduced GPR file, or SR[CID] overflow at exception entry`  |
| `System Call`            | `0xC00`           | `System call initiated by software`                                                           |
| `Floating-Point`         | `0xD00`           | `Floating-point status flag set with FPCSR[FPEE] enabled`                                     |
| `Trap`                   | `0xE00`           | `Caused by the l.trap instruction or by debug unit`                                           |
| `Reserved`               | `0xF00 - 0x1400`  | `Reserved for future use`                                                                     |
| `Reserved`               | `0x1500 - 0x1800` | `Reserved for implementation-specific exceptions`                                             |
| `Reserved`               | `0x1900 - 0x1F00` | `Reserved for custom exceptions`                                                              |

: Exception Types and Causal Conditions

| **Exception**             | **Priority** | **EPCR (No Delay Slot)**                       | **EPCR (Delay Slot)**                                                      | **EEAR**                       |
|:--------------------------|:-------------|:-----------------------------------------------|:---------------------------------------------------------------------------|:-------------------------------|
| `Reset`                   | `1`          | `No exception PC saved`                        | `No exception PC saved`                                                    | `No exception address saved`   |
| `I-TLB Miss`              | `2`          | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Instruction fetch virtual EA` |
| `Instruction Page Fault`  | `3`          | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Instruction fetch virtual EA` |
| `Bus Error (instruction)` | `4`          | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Load/store/fetch virtual EA`  |
| `Illegal Instruction`     | `5`          | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Instruction fetch virtual EA` |
| `Alignment`               | `6`          | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Load/store virtual EA`        |
| `D-TLB Miss`              | `7`          | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Load/store virtual EA`        |
| `System Call`             | `7`          | `Address of next not executed instruction`     | `Address of just executed jump instruction`                                | `Unchanged`                    |
| `Trap`                    | `7`          | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Unchanged`                    |
| `Data Page Fault`         | `8`          | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Load/store virtual EA`        |
| `Bus Error (data)`        | `9`          | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Load/store/fetch virtual EA`  |
| `Range`                   | `10`         | `Address of instruction that caused exception` | `Address of jump instruction before the instruction that caused exception` | `Unchanged`                    |
| `Floating-Point`          | `11`         | `Address of next not executed instruction`     | `Address of just executed jump instruction`                                | `Unchanged`                    |
| `Tick Timer`              | `12`         | `Address of next not executed instruction`     | `Address of just executed jump instruction`                                | `Unchanged`                    |
| `External Interrupt`      | `12`         | `Address of next not executed instruction`     | `Address of just executed jump instruction`                                | `Unchanged`                    |

: Values of EPCR and EEAR After Exception

| **Exception Type**       | **Vector Offset[11:0]** | **Signal** | **Example**                                             |
|:-------------------------|:------------------------|:-----------|:--------------------------------------------------------|
| `Reset`                  | `0x100`                 | `None`     | `Reset`                                                 |
| `Bus Error`              | `0x200`                 | `SIGBUS`   | `Unexisting physical location, bus parity error`        |
| `Data Page Fault`        | `0x300`                 | `SIGSEGV`  | `Unmapped data location or protection violation`        |
| `Instruction Page Fault` | `0x400`                 | `SIGSEGV`  | `Unmapped instruction location or protection violation` |
| `Tick Timer Interrupt`   | `0x500`                 | `None`     | `Process scheduling`                                    |
| `Alignment`              | `0x600`                 | `SIGBUS`   | `Unaligned data`                                        |
| `Illegal Instruction`    | `0x700`                 | `SIGILL`   | `Illegal/unimplemented instruction`                     |
| `External Interrupt`     | `0x800`                 | `None`     | `Device has asserted an interrupt`                      |
| `D-TLB Miss`             | `0x900`                 | `None`     | `DTLB software reload needed`                           |
| `I-TLB Miss`             | `0xA00`                 | `None`     | `ITLB software reload needed`                           |
| `Range`                  | `0xB00`                 | `SIGSEGV`  | `Arithmetic overflow`                                   |
| `System Call`            | `0xC00`                 | `None`     | `Instruction l.sys`                                     |
| `Trap`                   | `0xE00`                 | `SIGTRAP`  | `Instruction l.trap or debug unit exception`            |

: Hardware Exceptions and Signals