# Chapter 10 - Player Movement

By the end of this chapter you will have reversed kGB's one-pixel-per-frame movement, its playfield clamp and the facing it records on every step.

Play the game and the controls feel plain: hold a direction and the hero slides one pixel per frame, stops dead at the edges of the field, and faces whichever way you last pushed. Plain behaviour makes for clean disassembly. There should be one routine that reads the buttons, nudges a coordinate, pins it inside a rectangle and writes down a facing, and the symbol map hands it to you: Update_Player at $0535. Read the whole thing:

```asm
Update_Player::
.Update_Player_Right:
  ld   a, [wInput]                                    ; load the input bitmask
  ld   b, a                                           ; keep the input in b
  bit  4, b                                           ; test the right bit (PADF_RIGHT)
  jr   z, .Update_Player_Left                         ; skip if right is not pressed
  ld   a, [wPlayerX]                                  ; load the player X
  cp   a, PLAYER_XMAX                                 ; compare with the right bound
  jr   nc, .Update_Player_Face_Right                  ; do not move past the bound
  inc  a                                              ; move one pixel right
  ld   [wPlayerX], a                                  ; store the player X
.Update_Player_Face_Right:
  ld   a, 3                                           ; load the right facing value
  ld   [wPlayerDir], a                                ; store the player facing
.Update_Player_Left:
  bit  5, b                                           ; test the left bit (PADF_LEFT)
  jr   z, .Update_Player_Up                           ; skip if left is not pressed
  ld   a, [wPlayerX]                                  ; load the player X
  cp   a, PLAYER_XMIN                                 ; compare with the left bound
  jr   c, .Update_Player_Face_Left                    ; do not move past the bound
  jr   z, .Update_Player_Face_Left                    ; do not move past the bound
  dec  a                                              ; move one pixel left
  ld   [wPlayerX], a                                  ; store the player X
.Update_Player_Face_Left:
  ld   a, 2                                           ; load the left facing value
  ld   [wPlayerDir], a                                ; store the player facing
.Update_Player_Up:
  bit  6, b                                           ; test the up bit (PADF_UP)
  jr   z, .Update_Player_Down                         ; skip if up is not pressed
  ld   a, [wPlayerY]                                  ; load the player Y
  cp   a, PLAYER_YMIN                                 ; compare with the top bound
  jr   c, .Update_Player_Face_Up                      ; do not move past the bound
  jr   z, .Update_Player_Face_Up                      ; do not move past the bound
  dec  a                                              ; move one pixel up
  ld   [wPlayerY], a                                  ; store the player Y
.Update_Player_Face_Up:
  ld   a, 1                                           ; load the up facing value
  ld   [wPlayerDir], a                                ; store the player facing
.Update_Player_Down:
  bit  7, b                                           ; test the down bit (PADF_DOWN)
  jr   z, .Update_Player_Return                       ; skip if down is not pressed
  ld   a, [wPlayerY]                                  ; load the player Y
  cp   a, PLAYER_YMAX                                 ; compare with the bottom bound
  jr   nc, .Update_Player_Face_Down                   ; do not move past the bound
  inc  a                                              ; move one pixel down
  ld   [wPlayerY], a                                  ; store the player Y
.Update_Player_Face_Down:
  ld   a, 0                                           ; load the down facing value
  ld   [wPlayerDir], a                                ; store the player facing
.Update_Player_Return:
  ret                                                 ; return to caller
```

The routine reads wInput once and keeps it in B, then handles the four directions as four near-identical blocks. Each block starts with `bit n, b`, testing one button bit: bit 4 is right, bit 5 left, bit 6 up, bit 7 down, exactly the PADF_RIGHT, PADF_LEFT, PADF_UP and PADF_DOWN masks from constants.inc. If the bit is clear, `jr z` skips the whole block, including the facing write, so a direction you are not pressing never touches your heading.

The movement itself is a clamp built from one compare. Look at right: load wPlayerX, `cp a, PLAYER_XMAX`, and `jr nc` to the facing label when the coordinate is at or past the bound, skipping the `inc a`. Down works the same way against PLAYER_YMAX. The low edges are subtly different. Left and up each use two guards, `jr c` and `jr z`, before the `dec a`: carry catches "already below the minimum" and zero catches "exactly at the minimum", so neither axis ever steps below its bound. The bounds come straight from constants.inc: PLAYER_XMIN 8, PLAYER_XMAX 152, PLAYER_YMIN 8, PLAYER_YMAX 128.

One detail the structure reveals: the facing write sits after the clamp, not after the move. Press into a wall and the `inc`/`dec` is skipped, but control still falls through to `ld a, n` / `ld [wPlayerDir], a`. So you turn to face a wall you cannot walk into, and the facing codes are fixed constants: 3 right, 2 left, 1 up, 0 down.

## Try it

The right-edge bound is baked into the routine as an immediate. `cp a, PLAYER_XMAX` assembles to `fe 98` at offset $0540, so the byte `98` (152) at $0541 is the wall. Pull it in to 120:

```python
data = bytearray(open("kgb.gb", "rb").read())
data[0x541] = 120   # right clamp immediate: PLAYER_XMAX 152 -> 120
open("kgb-wall.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-wall.gb
xxd -s 0x540 -l 3 kgb-wall.gb    # expect fe 78 30  (cp 120)
```

The static check is exact: the compare now reads `fe 78`. For the dynamic proof, boot kgb-wall.gb headless, tick 300 frames, and read wResult at $C0B4. It changes from the clean $6A to $5C. The scripted demo walks the hero to the right and the old bound let him reach x = 152; with the wall moved to 120 he stops sooner, his end-of-demo X differs, and that single clamped coordinate folds through into the digest. You have proven that this one compare, and this one immediate, is the right edge of kGB's world.

---
[<- Previous](chapter-09-state-initialization.md) | [Home](README.md) | [Next ->](chapter-11-enemy-ai.md)
