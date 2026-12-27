# Chapter 8 - The Level Table

By the end of this chapter you will have located kGB's enemy spawn table in ROM and decoded its layout byte for byte.

Boot the ROM and watch the enemies. Level one always drops the same two of them in the same two places; clear it and level two always spawns its pair somewhere new; level three the same. Nothing drifts between runs. That regularity is a tell. The engine is not computing spawn points, it is reading them out of a fixed table in ROM, and a fixed table is one of the easiest things a reverse engineer can find, read and rewrite.

The symbol map names the routine that consumes the table: Load_Level at $0000, with the table itself, LEVELS, immediately after it at $0026. Read the routine first:

```asm
Load_Level::
.Load_Level_Index:
  ld   a, [wLevel]                                    ; load the current level number
  dec  a                                              ; convert to a zero-based index
  add  a, a                                           ; multiply the index by two
  add  a, a                                           ; multiply again for four bytes per level
  ld   e, a                                           ; place the offset low byte
  ld   d, 0                                           ; clear the offset high byte
  ld   hl, LEVELS                                     ; load the level table base
  add  hl, de                                         ; point at the current level row
.Load_Level_Enemy0:
  ld   a, [hl+]                                       ; load enemy 0 X, advance
  ld   [wEnemyX + 0], a                               ; store enemy 0 X
  ld   a, [hl+]                                       ; load enemy 0 Y, advance
  ld   [wEnemyY + 0], a                               ; store enemy 0 Y
.Load_Level_Enemy1:
  ld   a, [hl+]                                       ; load enemy 1 X, advance
  ld   [wEnemyX + 1], a                               ; store enemy 1 X
  ld   a, [hl+]                                       ; load enemy 1 Y, advance
  ld   [wEnemyY + 1], a                               ; store enemy 1 Y
.Load_Level_Alive:
  ld   a, 1                                           ; load the alive flag
  ld   [wEnemyAlive + 0], a                           ; mark enemy 0 alive
  ld   [wEnemyAlive + 1], a                           ; mark enemy 1 alive
.Load_Level_Return:
  ret                                                 ; return to caller
```

The indexing arithmetic is the whole story. The level number in wLevel is one-based, so `dec a` turns level 1 into index 0. Two `add a, a` instructions double the value twice, which is a multiply by four: four bytes per level. That product goes into DE, and `add hl, de` lands HL on the current level's row. Then four `ld a, [hl+]` reads pull the row out in order, each one auto-incrementing HL, and store them as enemy 0's X and Y and enemy 1's X and Y. Finally both alive flags are set to 1. So the table's shape is fixed by the code that reads it: each level is exactly four bytes, enemy 0 X, enemy 0 Y, enemy 1 X, enemy 1 Y.

Now the payoff. Here is the table itself, verbatim:

```asm
LEVELS::
  db   40, 40, 120, 100                               ; level 1 enemy positions
  db   30, 110, 136, 24                               ; level 2 enemy positions
  db   80, 24, 80, 120                                ; level 3 enemy positions
```

Confirm it in the binary. Because this is ROM0, file offset equals address, so the table is twelve bytes starting at offset $0026:

```bash
xxd -s 0x26 -l 12 kgb.gb    # expect 2828 7864 1e6e 8818 5018 5078
```

Decode those bytes: 28 28 78 64 is 40, 40, 120, 100; 1e 6e 88 18 is 30, 110, 136, 24; 50 18 50 78 is 80, 24, 80, 120. Three rows of four, exactly as Load_Level demanded, exactly as the source declares.

## Try it

Rewrite level one's spawns and watch the deterministic demo notice. The four bytes at $0026 are level 1's row; replace 40, 40, 120, 100 with 100, 120, 8, 150:

```python
data = bytearray(open("kgb.gb", "rb").read())
data[0x26] = 100   # enemy 0 X: 40 -> 100
data[0x27] = 120   # enemy 0 Y: 40 -> 120
data[0x28] = 8     # enemy 1 X: 120 -> 8
data[0x29] = 150   # enemy 1 Y: 100 -> 150
open("kgb-level.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-level.gb    # repair the header checksum so PyBoy accepts it
```

Boot kgb-level.gb headless, tick 300 frames, and read the demo digest wResult at $C0B4. On the clean ROM it is $6A; after moving level one's enemies it changes to $E4. The scripted demo plays level one with the enemies you just relocated, so their end-of-demo positions fold into the digest differently. A four-byte edit to a data table you found purely by reading the index arithmetic moves the whole measurement, which is the proof that this table, and nothing cleverer, is where kGB's enemies come from.

---
[<- Previous](chapter-07-collision-detection.md) | [Home](README.md) | [Next ->](chapter-09-state-initialization.md)
