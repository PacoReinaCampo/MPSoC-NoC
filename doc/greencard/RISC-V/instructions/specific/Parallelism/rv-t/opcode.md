## INSTRUCTION OPCODES

| **Extension** | **Name**  | **Variable-Fields** | **Encoding**                       | **Match**    | **Mask**     |
|:--------------|:----------|:--------------------|:-----------------------------------|:-------------|:-------------|
| `rv_t`        | `tbegin`  | `rd`                | `00000000000000000000-----1101011` | `0x0000006b` | `0xfffff07f` |
| `rv_t`        | `tcommit` | `none`              | `00000000000000000001000001101011` | `0x0000106b` | `0xffffffff` |
| `rv_t`        | `tabort`  | `uimm12`            | `------------00000010000001101011` | `0x0000206b` | `0x000fffff` |
| `rv_t`        | `ttest`   | `rd`                | `00000000000000000011-----1101011` | `0x0000306b` | `0xfffff07f` |

:RVT - Specific Extension for Transactional Memory Instructions
