## FORMATS

### Data Formats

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

: OpenRISC 32-Bit - Memory Operands and their Sizes

| **Vector Type**                    | **Sizeof** | **Alignment (Bytes)** | **OpenRISC Equivalent**          |
|:-----------------------------------|:-----------|:----------------------|:---------------------------------|
| `Vector char Vector signed char`   | `8`        | `8`                   | `Vector of signed bytes`         |
| `Vector unsigned char`             | `8`        | `8`                   | `Vector of unsigned bytes`       |
| `Vector short Vector signed short` | `8`        | `8`                   | `Vector of signed halfwords`     |
| `Vector unsigned short`            | `8`        | `8`                   | `Vector of unsigned halfwords`   |
| `Vector [signed] int/long`         | `8`        | `8`                   | `Vector of signed singlewords`   |
| `Vector unsigned int`              | `8`        | `8`                   | `Vector of unsigned singlewords` |
| `Vector float`                     | `8`        | `8`                   | `Vector of single-precisions`    |

: OpenRISC 32-Bit - Vector Types
