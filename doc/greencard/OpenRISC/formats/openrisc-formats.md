# INSTRUCTION SET ARCHITECTURE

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

| **Matrix Type**                    | **Sizeof**               | **Alignment (Bytes)**    | **OpenRISC Equivalent**                          |
|:-----------------------------------|:-------------------------|:-------------------------|:-------------------------------------------------|
| `Matrix char Matrix signed char`   | `4 (32-bit), 8 (64-bit)` | `4 (32-bit), 8 (64-bit)` | `Matrix of signed bytes packed in one GPR`       |
| `Matrix unsigned char`             | `4 (32-bit), 8 (64-bit)` | `4 (32-bit), 8 (64-bit)` | `Matrix of unsigned bytes packed in one GPR`     |
| `Matrix short Matrix signed short` | `4 (32-bit), 8 (64-bit)` | `4 (32-bit), 8 (64-bit)` | `Matrix of signed halfwords packed in one GPR`   |
| `Matrix unsigned short`            | `4 (32-bit), 8 (64-bit)` | `4 (32-bit), 8 (64-bit)` | `Matrix of unsigned halfwords packed in one GPR` |

: Matrix Types

| **Tensor Job Encoding**   | **Sizeof**                 | **Alignment (Bytes)**    | **OpenRISC Equivalent**                                                                                                                                                             |
|:--------------------------|:---------------------------|:-------------------------|:------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `Job descriptor header`   | `20 (32-bit), 40 (64-bit)` | `4 (32-bit), 8 (64-bit)` | `GPR-width fields in target byte order [version=1, buffer count, buffer table address, agent count, agent table address]; agent count ranges from 1 to the reported agent capacity` |
| `Tensor buffer record`    | `16 (32-bit), 32 (64-bit)` | `4 (32-bit), 8 (64-bit)` | `GPR-width fields [base address, element type, rank, shape table address]; types 0=u8, 1=s8, 2=u16, 3=s16, 4=u32, 5=s32, 6=binary32`                                                |
| `Tensor shape record`     | `8 (32-bit), 16 (64-bit)`  | `4 (32-bit), 8 (64-bit)` | `One record per axis in outer-to-inner order; GPR-width fields [extent, unsigned byte stride]`                                                                                      |
| `Agent record`            | `12 (32-bit), 24 (64-bit)` | `4 (32-bit), 8 (64-bit)` | `One per agent; GPR-width fields [entry PC, argument address, completion record address]; argument identifies the data and work region`                                             |
| `Agent completion record` | `8 (32-bit), 16 (64-bit)`  | `4 (32-bit), 8 (64-bit)` | `GPR-width fields [status, fault code]; status 0=pending, 1=success, 2=fault; fault code is platform-defined and zero on success`                                                   |
| `Job ID`                  | `4 (32-bit), 8 (64-bit)`   | `4 (32-bit), 8 (64-bit)` | `Nonzero GPR-width value scoped to the issuing supervisor context; wait retires a valid ID`                                                                                         |
| `Job status`              | `4 (32-bit), 8 (64-bit)`   | `4 (32-bit), 8 (64-bit)` | `GPR-width value; 0=pending, 1=success, 2=agent fault, 3=invalid ID; a rejected launch returns zero as a job ID`                                                                    |

: Tensor Types