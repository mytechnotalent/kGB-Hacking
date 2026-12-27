# Appendix 4 - The Game Boy Memory Map

By the end of this appendix you will be able to place any address kGB uses into the Game Boy's sixteen-bit memory map and know what lives there.

The SM83 has a sixteen-bit address bus, so the whole machine is one flat space from `$0000` to `$FFFF`. Everything is memory-mapped: the cartridge ROM, video memory, work RAM, the sprite table, the hardware registers. Reverse engineering kGB means knowing which region an address belongs to, because that tells you whether you are looking at code you can patch, state you can watch, or a register you can poke.

## The whole address space

| Range | Size | Region | kGB use |
|---|---|---|---|
| `$0000`-`$7FFF` | 32 KiB | Cartridge ROM | the entire game; MBC0, one fixed bank |
| `$8000`-`$9FFF` | 8 KiB | VRAM | tiles at `$8000`, BG map at `$9800` |
| `$A000`-`$BFFF` | 8 KiB | External (cart) RAM | none (ROM-only cartridge) |
| `$C000`-`$DFFF` | 8 KiB | Work RAM (WRAM) | all game state (see below) |
| `$E000`-`$FDFF` | 7.5 KiB | Echo of WRAM | unused; do not rely on it |
| `$FE00`-`$FE9F` | 160 B | OAM | sprite attributes, filled by DMA |
| `$FEA0`-`$FEFF` | 96 B | Unusable | not used |
| `$FF00`-`$FF7F` | 128 B | I/O registers | joypad, LCD, DMA, interrupts |
| `$FF80`-`$FFFE` | 127 B | High RAM (HRAM) | OAM DMA routine, stack top |
| `$FFFF` | 1 B | Interrupt enable | `rIE` |

## Cartridge ROM ($0000-$7FFF)

kGB is a 32 KiB ROM-only cartridge, so the ROM fills `$0000`-`$7FFF` as a single fixed bank; there is no bank switching to track. Because bank 0 maps one-to-one onto the file, a ROM address is also a file offset, which is how you locate code to patch. Three fixed addresses anchor the layout: the VBlank interrupt vector at `$0040` (`jp VBlank_Handler`), the entry point at `$0100` (`nop` then `jp Start`), and the header filled by rgbfix from `$0104` to `$014F`. Code proper begins at `$0150` with `Start`. Read the exact routine addresses from `kgb.sym`; for example `Make_Password` sits at `00:0043` and `Start` at `00:0150`.

## VRAM ($8000-$9FFF)

Video RAM holds tile patterns and the background map. kGB loads its tiles at `$8000`: game tiles 0-3 (blank, player, enemy, bullet) and font tiles 16-29 ('0'-'9', 'L', 'S', 'H', blank). The background tile map starts at `$9800`; kGB draws its HUD on row 0 there, so `$9800` holds the 'L' tile (index 26), `$9801` the level digit, and so on. VRAM is only safely written while the LCD is off or during VBlank, which is why `Start` blanks the screen before `Load_Tiles`.

## Work RAM ($C000-$DFFF)

All of kGB's mutable state lives in the first page of WRAM, from `constants.inc`:

| Address | Symbol | Bytes | Meaning |
|---|---|---|---|
| `$C000` | `wShadowOAM` | 160 | shadow OAM, DMA'd to `$FE00` each VBlank |
| `$C0A0` | `wInput` | 1 | current buttons, active-high |
| `$C0A1` | `wPrevInput` | 1 | previous frame buttons (edge detection) |
| `$C0A2` | `wPlayerX` | 1 | player X (8..152) |
| `$C0A3` | `wPlayerY` | 1 | player Y (8..128) |
| `$C0A4` | `wPlayerDir` | 1 | facing: 0 down 1 up 2 left 3 right |
| `$C0A5` | `wRNG` | 2 | RNG state, little-endian (seed `$ACE1`) |
| `$C0A7` | `wHealth` | 1 | player health (starts 100) |
| `$C0A8` | `wScore` | 1 | enemies killed |
| `$C0A9` | `wLevel` | 1 | current level (1..3) |
| `$C0AA` | `wEnemyX` | 2 | enemy X, one byte each |
| `$C0AC` | `wEnemyY` | 2 | enemy Y |
| `$C0AE` | `wEnemyAlive` | 2 | 1 = alive, 0 = dead |
| `$C0B0` | `wBulletX` | 1 | bullet X |
| `$C0B1` | `wBulletY` | 1 | bullet Y |
| `$C0B2` | `wBulletDir` | 1 | bullet direction |
| `$C0B3` | `wBulletActive` | 1 | 1 = in flight |
| `$C0B4` | `wResult` | 1 | demo self-check digest |
| `$C0B5` | `wMode` | 1 | 0 playing, 1 won, 2 lost |
| `$C0B6` | `wPassword` | 4 | P0 P1 P2 P3 |
| `$C0BA` | `wSelfTest` | 1 | password round-trip result |

These are the addresses you read in PyBoy to watch the game think. `wResult` at `$C0B4` is the deterministic demo digest (`$6A` on a clean ROM); `wSelfTest` at `$C0BA` is the password self-test (`1` on a clean ROM).

## OAM ($FE00-$FE9F)

Object attribute memory holds up to 40 sprites, four bytes each: Y, X, tile, flags. kGB never writes OAM directly; it builds the 160-byte shadow copy at `wShadowOAM` and DMAs it across each VBlank. Sprite 0 is the player, 1 and 2 the enemies, 3 the bullet; positions are stored with the hardware's `+16` Y and `+8` X offsets, and hidden entries are zeroed.

## I/O, HRAM and IE ($FF00-$FFFF)

The I/O page holds the hardware registers of Appendix 2. HRAM (`$FF80`-`$FFFE`) is a small scratch RAM that stays accessible during OAM DMA, so kGB copies its DMA routine there (`hOAMDMA` = `$FF80`) and sets the stack pointer to `$FFFE`, the top of HRAM, at boot. `$FFFF` is the interrupt-enable register `rIE`.

## Try it

Walk the map in one probe. Boot headless and read one address from each live region:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
print("ROM  $0100:", hex(pb.memory[0x0100]))   # 0x00, the entry nop
print("VRAM $9800:", pb.memory[0x9800])         # 26, the HUD 'L' tile
print("WRAM $C0A9:", pb.memory[0xC0A9])         # 1, the level
print("IO   $FF40:", hex(pb.memory[0xFF40]))    # 0x93, LCDC
```

Four reads, four regions, four confirmations that the map above is real.

---
[<- Previous](appendix-3-the-rgbds-toolchain-reference.md) | [Home](README.md) | [Next ->](appendix-5-analysis-with-pyboy.md)
