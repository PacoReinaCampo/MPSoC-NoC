## INSTRUCTION FULL-NAMES

| **Extension**  | **Name**          | **Variable-Fields** | **Full-Name**                                             |
|:---------------|:------------------|:--------------------|:----------------------------------------------------------|
| `rv_x`         | `mtrapret`        | `none`              | `Machine Trap Return`                                     |
| `rv_xsctr`     | `mctrclr`         | `none`              | `Machine Control Transfer Record Clear`                   |
| `rv_x`         | `mfence_vma`      | `rs1, rs2`          | `Machine Supervisor Address Translation Fence`            |
| `rv_xvinval`   | `minval_vma`      | `rs1, rs2`          | `Machine Supervisor Address Translation Invalidation`     |
| `rv_xvinval`   | `mfence_inval_ir` | `none`              | `Machine Fence Invalidation Before Implicit Reads`        |
| `rv_xvinval`   | `mfence_w_inval`  | `none`              | `Machine Fence Writes Before Invalidation`                |
| `rv_xrnmi`     | `mntrapret`       | `none`              | `Machine Non-Maskable Interrupt Trap Return`              |
| `rv_x`         | `mwait`           | `none`              | `Machine Wait for Event`                                  |
| `rv_x_h`       | `mfence_gvma`     | `rs1, rs2`          | `Machine Guest-Physical Address Translation Fence`        |
| `rv_x_h`       | `mfence_vvma`     | `rs1, rs2`          | `Machine Guest-Virtual Address Translation Fence`         |
| `rv_xvinval_h` | `minval_gvma`     | `rs1, rs2`          | `Machine Guest-Physical Address Translation Invalidation` |
| `rv_xvinval_h` | `minval_vvma`     | `rs1, rs2`          | `Machine Guest-Virtual Address Translation Invalidation`  |
| `rv_xsctr`     | `mctrctl`         | `rs1`               | `Machine Control Transfer Record Control`                 |

:RVX - Specific Extension for Machine-level Instructions
