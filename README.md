# htif

Spike Host-Target Interface (`tohost` / `fromhost`) for RISC-V syscall/exit and BCD console I/O.

## Registers

| Offset | Name | Description |
| :---: | :---: | :---: |
| 0x00 | `tohost_lo` | Lower 32 bits of 64-bit `tohost` |
| 0x04 | `tohost_hi` | Upper 32 bits (`[63:56]` device, `[55:48]` cmd) |
| 0x08 | `fromhost_lo` | Lower 32 bits of 64-bit `fromhost` |
| 0x0C | `fromhost_hi` | Upper 32 bits of 64-bit `fromhost` |
| 0x10 | `con_tx` | Console TX character / FIFO status |
| 0x14 | `con_rx` | Console RX character / valid |
| 0x18 | `status` | Halted, exit code, TX/RX FIFO flags |

