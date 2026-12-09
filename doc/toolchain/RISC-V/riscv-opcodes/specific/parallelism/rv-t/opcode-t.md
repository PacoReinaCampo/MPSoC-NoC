## INSTRUCTION OPCODES

| **Extension** | **Name**  | **Variable-Fields** | **Encoding**                       | **Match**    | **Mask**     | **Type** |
|:--------------|:----------|:--------------------|:-----------------------------------|:-------------|:-------------|:---------|
| `rv_t`        | `tbegin`  | `rd`                | `00000000000000000000-----1101011` | `0x0000006b` | `0xfffff07f` | `I`      |
| `rv_t`        | `tcommit` | `none`              | `00000000000000000001000001101011` | `0x0000106b` | `0xffffffff` | `I`      |
| `rv_t`        | `tabort`  | `uimm12`            | `------------00000010000001101011` | `0x0000206b` | `0x000fffff` | `I`      |
| `rv_t`        | `ttest`   | `rd`                | `00000000000000000011-----1101011` | `0x0000306b` | `0xfffff07f` | `I`      |

:RVT - Specific Extension for Transactional Memory Instructions
