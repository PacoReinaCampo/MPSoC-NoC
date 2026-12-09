# INSTRUCTION SET ARCHITECTURE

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

: OpenRISC 64-Bit - Conventions