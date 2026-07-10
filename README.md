# Wrap030
An ever-evolving homebrew 68030 computer

Current Memory Map:

| Address    | Device   | Size/Stride   | Description                                               |
| :---       | :---     | :---          | :---                                                      |
| 0x00000000 | RAM      | 16MB          | Main memory, all of lower 2GB reserved for RAM            |
| 0x80000000 | ROM      | 128kB         | Boot ROM, up to 512kB supported. Overlays 0x0 on reset    |
| 0x80080000 | ACIA     | stride 4      | M6850 ACIA used for bootloader & MultiBASIC supervisor    |
| 0x80180000 | Overlay  | N/A           | Write-only register for disabling startup overlay         |
| 0x80200000 | IDE Cmd  | stride 2      | IDE Command registers                                     |
| 0x80202000 | IDE Ctrl | stride 2      | IDE Control registers                                     |
| 0x80300000 | Com 0    | stride 1      | 16550-compatible UART, no IRQ                             |
| 0x80300008 | Com 1    | stride 1      | 16550-compatible UART, no IRQ                             |
| 0x80300010 | Com 2    | stride 1      | 16550-compatible UART, no IRQ                             |
| 0x80300018 | Com 3    | stride 1      | 16550-compatible UART, no IRQ                             |
| 0x80300020 | Com 4    | stride 1      | 16550-compatible UART, no IRQ                             |
| 0x80300028 | Com 5    | stride 1      | 16550-compatible UART, no IRQ                             |
| 0x80300030 | Com 6    | stride 1      | 16550-compatible UART, no IRQ                             |
| 0x80300038 | Com 7    | stride 1      | 16550-compatible UART, no IRQ                             |
| 0x80f00000 | Timer    | N/A           | Write-only register for timer count, IRQ 4                |
