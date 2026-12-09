## INSTRUCTION PRIVILEGE

| **Extension**  | **Name**          | **Privilege** |
|:---------------|:------------------|:--------------|
| `rv_x`         | `mtrapret`        | `M`           |
| `rv_xsctr`     | `mctrclr`         | `M`           |
| `rv_x`         | `mfence_vma`      | `M`           |
| `rv_xvinval`   | `minval_vma`      | `M`           |
| `rv_xvinval`   | `mfence_inval_ir` | `M`           |
| `rv_xvinval`   | `mfence_w_inval`  | `M`           |
| `rv_xrnmi`     | `mntrapret`       | `M`           |
| `rv_x`         | `mwait`           | `M`           |
| `rv_x_h`       | `mfence_gvma`     | `M`           |
| `rv_x_h`       | `mfence_vvma`     | `M`           |
| `rv_xvinval_h` | `minval_gvma`     | `M`           |
| `rv_xvinval_h` | `minval_vvma`     | `M`           |
| `rv_xsctr`     | `mctrctl`         | `M`           |

:RVX - Specific Extension for Machine-level Instructions
