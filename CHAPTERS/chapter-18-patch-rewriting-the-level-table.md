# Chapter 18 - Patch: Rewriting the Level Table

By the end of this chapter you will have moved kGB's enemies to new spawn points by editing raw ROM bytes, and watched the demo digest jump to confirm your edit reached the simulation.

kGB's levels are pure data. There is no scripting, just a small table of enemy start positions that `Load_Level` copies into work RAM. Reach that table and you redesign every encounter without writing a line of code. The symbol map puts `LEVELS` at `00:0026`, and the loader at `00:0000` shows how the table is laid out. From `src/levels.asm`:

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

The indexing tells you the row stride. `wLevel` is 1-based, so `dec a` makes it zero-based, and `add a, a` twice multiplies by four: four bytes per level. Then the loop reads four bytes in order, enemy 0 X, enemy 0 Y, enemy 1 X, enemy 1 Y, and stores them. So each level is exactly those four bytes. The table itself follows:

```asm
LEVELS::
  db   40, 40, 120, 100                               ; level 1 enemy positions
  db   30, 110, 136, 24                               ; level 2 enemy positions
  db   80, 24, 80, 120                                ; level 3 enemy positions
```

Twelve bytes, three rows. Confirm they are really at `$26` by dumping the ROM (on bank 0 the offset equals the address):

```bash
xxd -s 0x26 -l 12 kgb.gb
# 00000026: 2828 7864 1e6e 8818 5018 5078   ((xd.n..P.Px
```

Read it off: `28 28 78 64` is 40, 40, 120, 100, level 1. `1E 6E 88 18` is 30, 110, 136, 24, level 2. `50 18 50 78` is 80, 24, 80, 120, level 3. The source and the bytes agree exactly, so level 1's four spawn bytes occupy offsets `$26` through `$29`.

## Try it

Rewrite level 1's spawns. This is the exact edit the measurement chapter promised would move the digest: change `40, 40, 120, 100` to `100, 120, 8, 150`.

```python
data = bytearray(open("kgb.gb", "rb").read())
assert data[0x26:0x2A] == bytes([40, 40, 120, 100])   # level 1 spawns
data[0x26:0x2A] = bytes([100, 120, 8, 150])            # new enemy start positions
open("kgb-level.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-level.gb
```

Boot `kgb-level.gb` and read `wResult` at `$C0B4`. The clean ROM sits at `$6A`; with the new level 1 spawns it reads `$E4`. The reason follows straight from Chapter 16: the demo plays level 1, so moving where enemy 0 starts changes its position every frame of the run, and `Compute_Result` folds enemy 0's coordinates and the RNG-driven walk into the digest. Unlike the infinite-health patch, this edit lands squarely in the simulated path, so the meter moves and tells you so with one byte. And do not skip `rgbfix -v`: the four changed bytes invalidate the header checksum at `$014D`, which PyBoy will reject until `rgbfix` recomputes it.

---
[<- Previous](chapter-17-patch-infinite-health.md) | [Home](README.md) | [Next ->](chapter-19-the-hud-font-and-on-screen-text.md)
