# INSTRUCTION SET ARCHITECTURE

## SPECIAL-PURPOSE REGISTERS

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

## GENERAL-PURPOSE REGISTERS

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
