# Chapter 19 - The HUD, Font and On-Screen Text

By the end of this chapter you will know how kGB turns three numbers into the "L1 S000 H100" bar across the top of the screen: where the font lives, how glyphs map to tile indices, and how a byte is split into decimal digits.

kGB has no text engine and no character encoding. It draws its status bar the way the hardware wants: by writing tile indices into the background map. The whole display reduces to a handful of tiles and a tiny decimal printer. Three routines in `src/hud.asm` do the work, and the symbol map lists them at `00:01B8` (`Load_Font`), `00:01CA` (`Print_Dec3`) and `00:01F0` (`Draw_HUD`).

Start with the font. The game's own sprites, in `src/tiles.asm`, are tiles 0 through 3 (blank, player, enemy, bullet) loaded to VRAM `$8000` by `Load_Tiles`. The HUD glyphs sit above them:

```asm
Load_Font::
.Load_Font_Init:
  ld   hl, FontData                                   ; load the font source address
  ld   de, $8000 + 16 * 16                            ; load the VRAM destination (tile 16)
  ld   bc, FontData_End - FontData                    ; load the number of bytes to copy
```

The destination is `$8000 + 16 * 16`: sixteen bytes per 2bpp tile, so this is tile index 16. The font is fourteen glyphs starting there, and `FontData` in the same file spells out the order with its comments: `'0'` through `'9'` land on tiles 16 to 25, then `'L'` is tile 26, `'S'` tile 27, `'H'` tile 28, and a blank is tile 29. That mapping is the key to reading the display: a digit `n` is always tile `16 + n`, and the three labels are 26, 27, 28.

Now the decimal printer, which is how a raw byte like 100 becomes three tiles:

```asm
Print_Dec3::
.Print_Dec3_Hundreds:
  ld   b, 0                                           ; clear the hundreds counter
.Print_Dec3_Hundreds_Loop:
  cp   a, 100                                         ; compare with one hundred
  jr   c, .Print_Dec3_Hundreds_Done                   ; stop when below one hundred
  sub  a, 100                                         ; remove one hundred
  inc  b                                              ; count a hundred
  jr   .Print_Dec3_Hundreds_Loop                      ; keep counting hundreds
.Print_Dec3_Hundreds_Done:
  push af                                             ; save the remainder
  ld   a, b                                           ; load the hundreds count
  add  a, 16                                          ; convert to a digit tile
  ld   [hl+], a                                       ; write the hundreds digit
  pop  af                                             ; restore the remainder
```

There is no divide instruction on the SM83, so `Print_Dec3` extracts each digit by repeated subtraction: subtract 100 until the value drops below 100, counting the subtractions in `b`; that count is the hundreds digit. It then does the same with 10 for the tens, and whatever remains is the ones. Each digit is turned into a tile with `add a, 16`, the same `16 + n` rule, and written with `ld [hl+], a` so `hl` walks across three consecutive background cells.

`Draw_HUD` ties it together, writing labels and numbers onto the top background row at `$9800`:

```asm
Draw_HUD::
.Draw_HUD_Level:
  ld   hl, $9800                                      ; top-left background cell
  ld   a, 26                                          ; 'L' label tile
  ld   [hl], a                                        ; write the level label
  ld   hl, $9801                                      ; next cell
  ld   a, [wLevel]                                    ; load the level
  add  a, 16                                          ; convert to a digit tile
  ld   [hl], a                                        ; write the level digit
.Draw_HUD_Score:
  ld   hl, $9803                                      ; score label cell
  ld   a, 27                                          ; 'S' label tile
  ld   [hl], a                                        ; write the score label
  ld   a, [wScore]                                    ; load the score
  ld   hl, $9804                                      ; score digits cell
  call Print_Dec3                                     ; print the score
.Draw_HUD_Health:
  ld   hl, $9808                                      ; health label cell
  ld   a, 28                                          ; 'H' label tile
  ld   [hl], a                                        ; write the health label
  ld   a, [wHealth]                                   ; load the health
  ld   hl, $9809                                      ; health digits cell
  call Print_Dec3                                     ; print the health
  ret                                                 ; return to caller
```

The layout is fixed: cell `$9800` is the `'L'` label, `$9801` the one-digit level, `$9803` the `'S'` label, `$9804` through `$9806` the three score digits, `$9808` the `'H'` label and `$9809` through `$980B` the three health digits. The level is drawn as a single `16 + n` tile because it never exceeds 3; score and health go through `Print_Dec3`.

## Try it

Read the status bar straight out of the background map. Boot the clean ROM and dump twelve cells from `$9800`:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
print([pb.memory[0x9800 + i] for i in range(12)])
pb.stop(save=False)
```

Expected: `[26, 17, 0, 27, 16, 16, 16, 0, 28, 17, 16, 16]`. Decode it with the rules above: 26 is `'L'`, 17 is `16 + 1` so level 1; 0 is the blank gap; 27 is `'S'`, then `16, 16, 16` is `000`; blank; 28 is `'H'`, then `17, 16, 16` is `100`. That is "L1 S000 H100", the exact bar on screen.

Now rewrite a label. The `'L'` tile is assembled as an immediate inside `Draw_HUD`; `ld a, 26` is the two bytes `3E 1A` at file offset `$1F0`, so the `$1A` (26) is at `$1F4`. Change it to `$1C` (28, the `'H'` glyph):

```python
data = bytearray(open("kgb.gb", "rb").read())
assert data[0x1F4] == 0x1A          # ld a, 26  ('L')
data[0x1F4] = 0x1C                  # draw tile 28 ('H') instead
open("kgb-label.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-label.gb
```

Boot `kgb-label.gb` and read `$9800`: it now holds `28` instead of `26`, so the bar reads "H1 S000 H100". One immediate chose which glyph labels the level, and you just changed it. As always, re-run `rgbfix -v` so the patched cartridge passes its header checksum.

---
[<- Previous](chapter-18-patch-rewriting-the-level-table.md) | [Home](README.md) | [Next ->](chapter-20-a-complete-map-of-kgb.md)
