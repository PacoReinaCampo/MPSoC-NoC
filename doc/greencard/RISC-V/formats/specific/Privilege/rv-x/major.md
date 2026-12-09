## INSTRUCTION MAJORS

| **Extension**  | **Name**          | **Variable-Fields** | **Encoding**                       | **Match**    | **Mask**     | **Major** |
|:---------------|:------------------|:--------------------|:-----------------------------------|:-------------|:-------------|:----------|
| `rv_x`         | `mtrapret`        | `none`              | `10111100000000000000000001110011` | `0xbc000073` | `0xffffffff` | `system`  |
| `rv_xsctr`     | `mctrclr`         | `none`              | `10111100000000000000000011110011` | `0xbc0000f3` | `0xffffffff` | `system`  |
| `rv_x`         | `mfence_vma`      | `rs1, rs2`          | `1011110----------000000101110011` | `0xbc000173` | `0xfe007fff` | `system`  |
| `rv_xvinval`   | `minval_vma`      | `rs1, rs2`          | `1011110----------000000111110011` | `0xbc0001f3` | `0xfe007fff` | `system`  |
| `rv_xvinval`   | `mfence_inval_ir` | `none`              | `10111100000000000000001001110011` | `0xbc000273` | `0xffffffff` | `system`  |
| `rv_xvinval`   | `mfence_w_inval`  | `none`              | `10111100000000000000001011110011` | `0xbc0002f3` | `0xffffffff` | `system`  |
| `rv_xrnmi`     | `mntrapret`       | `none`              | `10111100000000000000001101110011` | `0xbc000373` | `0xffffffff` | `system`  |
| `rv_x`         | `mwait`           | `none`              | `10111100000000000000001111110011` | `0xbc0003f3` | `0xffffffff` | `system`  |
| `rv_x_h`       | `mfence_gvma`     | `rs1, rs2`          | `1011110----------000010001110011` | `0xbc000473` | `0xfe007fff` | `system`  |
| `rv_x_h`       | `mfence_vvma`     | `rs1, rs2`          | `1011110----------000010011110011` | `0xbc0004f3` | `0xfe007fff` | `system`  |
| `rv_xvinval_h` | `minval_gvma`     | `rs1, rs2`          | `1011110----------000010101110011` | `0xbc000573` | `0xfe007fff` | `system`  |
| `rv_xvinval_h` | `minval_vvma`     | `rs1, rs2`          | `1011110----------000010111110011` | `0xbc0005f3` | `0xfe007fff` | `system`  |
| `rv_xsctr`     | `mctrctl`         | `rs1`               | `101111000000-----000011001110011` | `0xbc000673` | `0xfff07fff` | `system`  |

:RVX - Specific Extension for Machine-level Instructions
