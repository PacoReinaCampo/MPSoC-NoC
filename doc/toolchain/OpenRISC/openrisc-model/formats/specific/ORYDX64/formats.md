## FORMATS

### Data Formats

| **Type Of Data**          | **Length In Bytes** | **Length In Bits** | **Address[3:0] If Aligned** |
|:--------------------------|:--------------------|:-------------------|:----------------------------|
| `Byte`                    | `1`                 | `8`                | `Xxxx`                      |
| `Halfword (or half)`      | `2`                 | `16`               | `Xxx0`                      |
| `Singleword (or word)`    | `4`                 | `32`               | `Xx00`                      |
| `Doubleword (or double)`  | `8`                 | `64`               | `X000`                      |
| `Single precision float`  | `4`                 | `32`               | `Xx00`                      |
| `Double precision float`  | `8`                 | `64`               | `X000`                      |
| `Y job descriptor header` | `40`                | `320`              | `X000`                      |
| `Y tensor buffer record`  | `32`                | `256`              | `X000`                      |
| `Y tensor shape record`   | `16`                | `128`              | `X000`                      |
| `Y agent record`          | `24`                | `192`              | `X000`                      |

: OpenRISC 64-Bit - Memory Operands and their Sizes

| **Tensor Job Encoding**   | **Sizeof** | **Alignment (Bytes)** | **OpenRISC Equivalent**                                                                                                                                                             |
|:--------------------------|:-----------|:----------------------|:------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `Job descriptor header`   | `40`       | `8`                   | `GPR-width fields in target byte order [version=1, buffer count, buffer table address, agent count, agent table address]; agent count ranges from 1 to the reported agent capacity` |
| `Tensor buffer record`    | `32`       | `8`                   | `GPR-width fields [base address, element type, rank, shape table address]; types 0=u8, 1=s8, 2=u16, 3=s16, 4=u32, 5=s32, 6=binary32`                                                |
| `Tensor shape record`     | `16`       | `8`                   | `One record per axis in outer-to-inner order; GPR-width fields [extent, unsigned byte stride]`                                                                                      |
| `Agent record`            | `24`       | `8`                   | `One per agent; GPR-width fields [entry PC, argument address, completion record address]; argument identifies the data and work region`                                             |
| `Agent completion record` | `16`       | `8`                   | `GPR-width fields [status, fault code]; status 0=pending, 1=success, 2=fault; fault code is platform-defined and zero on success`                                                   |
| `Job ID`                  | `8`        | `8`                   | `Nonzero GPR-width value scoped to ORYDX and the issuing supervisor context; ly.wait retires a valid ID`                                                                            |
| `Job status`              | `8`        | `8`                   | `GPR-width value; 0=pending, 1=success, 2=agent fault, 3=invalid ID; a rejected launch returns zero as a job ID`                                                                    |

: OpenRISC 64-Bit - Tensor Types
