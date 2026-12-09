## EXCEPTIONS

| **Type**                   | **Exception**                    |
|:---------------------------|:---------------------------------|
| `Asynchronous/nonmaskable` | `Bus Error, Reset`               |
| `Asynchronous/maskable`    | `External Interrupt, Tick Timer` |
| `Synchronous/precise`      | `Instruction-caused exceptions`  |
| `Synchronous/imprecise`    | `None`                           |

: OpenRISC 64-Bit - Exception Classes

| **Exception Type**       | **Vector Offset** | **Causal Conditions**                                                                         |
|:-------------------------|:------------------|:----------------------------------------------------------------------------------------------|
| `Reset`                  | `0x100`           | `Caused by software or hardware reset`                                                        |
| `Bus Error`              | `0x200`           | `Implementation-specific bus fault or invalid physical address`                               |
| `Data Page Fault`        | `0x300`           | `No matching PTE found in page tables or page protection violation for load/store operations` |
| `Instruction Page Fault` | `0x400`           | `No matching PTE found in page tables or page protection violation for instruction fetch`     |
| `Tick Timer`             | `0x500`           | `Tick timer interrupt asserted`                                                               |
| `Alignment`              | `0x600`           | `Load/store access to naturally not aligned location`                                         |
| `Illegal Instruction`    | `0x700`           | `Illegal instruction in the instruction stream`                                               |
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

: OpenRISC 64-Bit - Exception Types and Causal Conditions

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

: OpenRISC 64-Bit - Values of EPCR and EEAR After Exception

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

: OpenRISC 64-Bit - Hardware Exceptions and Signals