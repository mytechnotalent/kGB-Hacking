# Appendix 2 - Hardware Register Reference

By the end of this appendix you will know every I/O register kGB touches, what each bit means, and the exact values the ROM leaves behind after boot.

The Game Boy exposes its hardware as a block of memory-mapped registers from `$FF00` to `$FF7F`, plus the interrupt-enable byte at `$FFFF`. Writing a byte there is how software talks to the LCD, the joypad and the DMA engine. Because the block lives on the `$FF00` page, the SM83's one-byte `ldh` form reaches it cheaply, and every register access in kGB is an `ldh`. kGB's `hardware.inc` defines only the registers it actually uses; this appendix walks that list.

A powerful fact for a reverse engineer: these registers have known, stable values after `Start` finishes. The check harness asserts them, so they are golden. After boot `rLCDC` is `$93`, `rBGP` and `rOBP0` are both `$E4`, and `rIE` is `$01`. If a patch of yours changes one of these, you have changed the machine's visible configuration, and the harness will tell you.

## The registers kGB uses

| Name | Address | Role |
|---|---|---|
| `rP1` | `$FF00` | joypad: select a key group, read the lines |
| `rDIV` | `$FF04` | free-running divider counter |
| `rIF` | `$FF0F` | interrupt flags (pending requests) |
| `rLCDC` | `$FF40` | LCD control |
| `rSTAT` | `$FF41` | LCD status |
| `rSCY` | `$FF42` | background scroll Y |
| `rSCX` | `$FF43` | background scroll X |
| `rLY` | `$FF44` | current scanline (read-only) |
| `rDMA` | `$FF46` | start OAM DMA |
| `rBGP` | `$FF47` | background palette |
| `rOBP0` | `$FF48` | object palette 0 |
| `rOBP1` | `$FF49` | object palette 1 |
| `rIE` | `$FFFF` | interrupt enable |

## rLCDC ($FF40) - LCD control

Each bit switches a part of the display engine. kGB defines four of them in `hardware.inc`:

- bit 7 `LCDCF_ON` (`%10000000`): master LCD on
- bit 4 `LCDCF_BG8000` (`%00010000`): BG/window tile data is read from `$8000` (unsigned tile indices) rather than `$8800`
- bit 1 `LCDCF_OBJON` (`%00000010`): objects (sprites) are drawn
- bit 0 `LCDCF_BGON` (`%00000001`): the background is drawn

The golden post-boot value is `$93` = `%10010011`: LCD on, tile data at `$8000`, objects on, background on. That is bits 7, 4, 1 and 0 set, which is exactly `LCDCF_ON | LCDCF_BG8000 | LCDCF_OBJON | LCDCF_BGON`. kGB turns the LCD fully off during setup (`LCD_Off` writes `0`) so it can safely load VRAM, then writes this value in `LCD_On`. Choosing tile data at `$8000` is why the tile indices you see (player 1, enemy 2, bullet 3, font 16-29) are plain unsigned numbers.

## rBGP, rOBP0, rOBP1 ($FF47-$FF49) - palettes

A palette packs four two-bit shades into one byte: bits 1-0 are colour 0, bits 3-2 colour 1, bits 5-4 colour 2, bits 7-6 colour 3. On the DMG shade 0 is lightest and 3 is darkest. The golden value `$E4` = `%11100100` is the identity mapping: colour 0 -> shade 0, 1 -> 1, 2 -> 2, 3 -> 3. kGB programs `rBGP` and `rOBP0` to `$E4` in `Init_Palettes`; it leaves `rOBP1` unused because every sprite draws from object palette 0.

## rP1 ($FF00) - joypad

The joypad is multiplexed. You write a selection bit to choose a group, then read the low four lines. kGB's bit names come from `hardware.inc`: `P1F_DPAD` (`%00100000`) selects the d-pad, `P1F_BUTTONS` (`%00010000`) selects A/B/Select/Start, and `P1F_NONE` (`%00110000`) deselects both. The lines read active-low: a pressed key is a 0. `Read_Input` inverts them with `cpl` so the stored mask in `wInput` is active-high, and reads the register several times after selecting a group to let the lines settle. The resulting mask uses the `PADF_*` bits from `constants.inc` (for example `PADF_A` = `%00000001`, `PADF_DOWN` = `%10000000`).

## rDMA ($FF46) - OAM DMA

Writing the high byte of a page to `rDMA` copies 160 bytes from that page into OAM (`$FE00`). kGB keeps a shadow copy of OAM at `wShadowOAM` (`$C000`) and starts the transfer by writing `HIGH(wShadowOAM)` = `$C0`. The CPU cannot touch the bus normally during the transfer, so the routine that does it runs from HRAM (see `Install_OAMDMA`) and spins a short wait loop until it finishes.

## rIE ($FFFF) and rIF ($FF0F) - interrupts

`rIE` enables individual interrupt sources; `rIF` flags which ones are pending. kGB uses one source: `IEF_VBLANK` (bit 0, `%00000001`). `Start` writes `$01` to `rIE` and clears `rIF`, so the golden `rIE` value is `$01`: VBlank only. Each VBlank the CPU jumps to the handler at the `$0040` vector, which performs the OAM DMA and returns with `reti`.

## rSTAT, rLY, rSCY, rSCX, rDIV

`rLY` reports the scanline the display is drawing; `Wait_VBlank` reads it and loops until it reaches the VBlank region, so VRAM writes happen safely. `rSTAT` reports LCD mode. `rSCY` and `rSCX` scroll the background; kGB leaves them at `0` because the playfield does not scroll. `rDIV` is a counter that increments on its own; kGB does not seed randomness from it (the RNG is a fixed seed), so it plays no role in the game's determinism.

## Try it

Confirm the golden display configuration yourself. Boot the ROM headless in PyBoy, tick 300 frames, and read the registers:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
print(hex(pb.memory[0xFF40]), hex(pb.memory[0xFF47]), hex(pb.memory[0xFFFF]))
```

You should see `0x93 0xe4 0x1`: LCDC, BGP and IE exactly as this appendix describes. Flip `LCDCF_OBJON` off in `LCD_On` and rebuild, and LCDC becomes `$91` while the sprites vanish, proving which bit draws them.

---
[<- Previous](appendix-1-sm83-instruction-reference.md) | [Home](README.md) | [Next ->](appendix-3-the-rgbds-toolchain-reference.md)
