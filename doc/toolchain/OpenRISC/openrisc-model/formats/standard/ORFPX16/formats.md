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

: OpenRISC 32-Bit - Scalar Types
