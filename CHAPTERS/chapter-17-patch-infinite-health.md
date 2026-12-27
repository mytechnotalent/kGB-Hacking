# Chapter 17 - Patch: Infinite Health

By the end of this chapter you will have found the single instruction that drains the player's health, patched it out, and proved god mode with a live contact test.

Health in kGB starts at 100 and only ever goes down, one point at a time, when an enemy touches you. One subtraction somewhere is the whole damage system. Find it and neutralise it and the player becomes invulnerable. The enemy code is the obvious place to look, and the symbol map hands us a label named for exactly this: `Update_One_Enemy.Update_One_Enemy_Damage` at `00:051C`. Read the tail of `Update_One_Enemy` in `src/enemy.asm`:

```asm
.Update_One_Enemy_Contact:
  ld   b, 0                                           ; clear the index high byte
  ld   hl, wEnemyX                                    ; point at the enemy X array
  add  hl, bc                                         ; index the current enemy
  ld   d, [hl]                                        ; load the enemy X into d
  ld   hl, wEnemyY                                    ; point at the enemy Y array
  add  hl, bc                                         ; index the current enemy
  ld   e, [hl]                                        ; load the enemy Y into e
  ld   b, d                                           ; first box X is the enemy X
  ld   c, e                                           ; first box Y is the enemy Y
  ld   a, [wPlayerX]                                  ; load the player X
  ld   d, a                                           ; second box X is the player X
  ld   a, [wPlayerY]                                  ; load the player Y
  ld   e, a                                           ; second box Y is the player Y
  call Boxes_Overlap                                  ; test enemy-player contact
  ret  nc                                             ; return when there is no contact
.Update_One_Enemy_Damage:
  ld   a, [wHealth]                                   ; load the player health
  and  a, a                                           ; test whether health is zero
  ret  z                                              ; return when already at zero
  dec  a                                              ; remove one health
  ld   [wHealth], a                                   ; store the player health
  ret                                                 ; return to caller
```

The contact block feeds the enemy and player boxes to `Boxes_Overlap` and bails with `ret nc` when they do not touch. Only on contact does control reach `.Update_One_Enemy_Damage`, and that block is tiny: load `wHealth`, return early if it is already zero, otherwise `dec a` and store it back. The entire damage model is the one instruction `dec a`. Turn that decrement into nothing and health is loaded and written back unchanged forever.

We can patch it without reassembling because `dec a` is a single opcode, `$3D`, and the SM83 no-op `nop` is `$00`. Find the byte. The damage block begins at `.Update_One_Enemy_Damage` (`00:051C`), and on bank 0 the file offset equals the address. Dump ten bytes from `$51C`:

```bash
xxd -s 0x51C -l 10 kgb.gb
# 0000051c: faa7 c0a7 c83d eaa7 c0c9   .....=....
```

Decode it against the source: `fa a7 c0` is `ld a, [wHealth]`, `a7` is `and a, a`, `c8` is `ret z`, then `3d` is `dec a`, `ea a7 c0` is `ld [wHealth], a`, and `c9` is `ret`. The decrement sits at `$51C + 5 = $521`. That one byte is the target.

## Try it

Patch the decrement to a no-op and re-fix the header:

```python
data = bytearray(open("kgb.gb", "rb").read())
assert data[0x521] == 0x3D          # dec a
data[0x521] = 0x00                  # nop: health is loaded and stored unchanged
open("kgb-godmode.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-godmode.gb
```

Now measure it, and notice something instructive: the demo digest at `$C0B4` reads `$6A` on both the clean ROM and `kgb-godmode.gb`. The patch did not move the meter. That is not a failure; it is the meter telling the truth. The scripted demo keeps the player firing and moving, and the enemies never actually land a hit during the run, so the `dec a` you removed was never executed. The digest only reflects code paths the demo exercises, and this one it does not.

So prove the patch where it lives: in contact. This probe boots each ROM, pins both enemies on top of the player and marks them alive for ninety frames of the live game loop, then reads `wHealth` at `$C0A7`:

```python
from pyboy import PyBoy

def drain(rom):
    pb = PyBoy(rom, window="null")
    for _ in range(300):
        pb.tick()
    px, py = pb.memory[0xC0A2], pb.memory[0xC0A3]
    for _ in range(90):
        pb.memory[0xC0AA] = px; pb.memory[0xC0AB] = px   # enemy X [0],[1]
        pb.memory[0xC0AC] = py; pb.memory[0xC0AD] = py   # enemy Y [0],[1]
        pb.memory[0xC0AE] = 1;  pb.memory[0xC0AF] = 1    # both alive
        pb.tick()
    h = pb.memory[0xC0A7]
    pb.stop(save=False)
    return h

print("clean:   ", drain("kgb.gb"))          # -> 0
print("godmode: ", drain("kgb-godmode.gb"))  # -> 100
```

On the clean ROM the enemies sitting on the player drain health to `0`. On `kgb-godmode.gb` it holds at `100` no matter how long they touch. The single byte at `$521` was the whole damage system, and it is gone. Remember the lesson as much as the patch: a digest that does not move means your change did not reach the simulated run, not that it did nothing.

---
[<- Previous](chapter-16-the-demo-self-check-as-a-measurement-tool.md) | [Home](README.md) | [Next ->](chapter-18-patch-rewriting-the-level-table.md)
