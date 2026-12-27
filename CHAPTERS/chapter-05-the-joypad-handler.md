# Chapter 5 - The Joypad Handler

By the end of this chapter you can reverse how raw `P1` reads become the single active-high input byte the rest of the game trusts.

The Game Boy's joypad is one of its most confusing pieces of hardware for a reverser, because the register lies to you twice. It is read through a single port, `rP1` at `$FF00`, but that port multiplexes two groups of keys, and the bits it returns are active-low: a pressed key reads as 0, a released key as 1. Any game that wants a clean "1 means pressed" bitmask has to do real work, and watching exactly how a game untangles `P1` tells you a lot about its author's habits. In Chapter 4 you saw the loop call `Read_Input` first thing each frame. The symbol map puts it at `00:00D8 Read_Input`. Here it is in full:

```asm
Read_Input::
.Read_Input_Select_Dpad:
  ld   a, P1F_DPAD                                    ; select the d-pad group
  ldh  [rP1], a                                       ; write the selection to the joypad register
.Read_Input_Read_Dpad:
  ldh  a, [rP1]                                       ; dummy read to let the lines settle
  ldh  a, [rP1]                                       ; read the d-pad lines
  cpl                                                 ; invert so a pressed key reads as 1
  and  $0F                                            ; keep the four d-pad bits
  swap a                                              ; move the d-pad bits to the high nibble
  ld   b, a                                           ; save the d-pad bits
.Read_Input_Select_Buttons:
  ld   a, P1F_BUTTONS                                 ; select the button group
  ldh  [rP1], a                                       ; write the selection to the joypad register
.Read_Input_Read_Buttons:
  ldh  a, [rP1]                                       ; dummy read to let the lines settle
  ldh  a, [rP1]                                       ; dummy read to let the lines settle
  ldh  a, [rP1]                                       ; dummy read to let the lines settle
  ldh  a, [rP1]                                       ; read the button lines
  cpl                                                 ; invert so a pressed key reads as 1
  and  $0F                                            ; keep the four button bits
  or   b                                              ; combine with the d-pad bits
  ld   [wInput], a                                    ; store the combined bitmask
.Read_Input_Deselect:
  ld   a, P1F_NONE                                    ; deselect both groups
  ldh  [rP1], a                                       ; write the deselection to the joypad register
.Read_Input_Return:
  ret                                                 ; return to caller
```

The routine reads the two key groups in turn. To pick a group you write a selection byte to `rP1`: `P1F_DPAD` is `%00100000` (`$20`, pulling the P14 line low to expose the directions) and `P1F_BUTTONS` is `%00010000` (`$10`, pulling P15 low to expose A, B, Select, Start). The first block writes `$20`, then reads `rP1`. Notice it reads twice in a row and discards the first value. That is not a mistake; the joypad lines are slow to settle after you switch groups, so the first read can be stale. kGB reads once to let the hardware settle and once for real, and for the button group it reads four times to be extra safe before the meaningful fifth. Seeing redundant reads of `$FF00` in a disassembly is a reliable tell that you are looking at a joypad routine.

Now the bit surgery. After the real d-pad read, `cpl` complements the accumulator, flipping active-low into active-high so a pressed key becomes 1. `and $0F` masks off everything but the low four bits, the only ones that carry key data. Then `swap a` exchanges the nibbles, moving those four d-pad bits up into the high nibble, and `ld b, a` parks the result. The button block does the same inversion and mask but leaves its four bits in the low nibble, then `or b` fuses the two halves into one byte. The layout that falls out is the whole point: the high nibble holds the directions and the low nibble holds the face buttons. That is exactly the `PADF` constant map the rest of the game uses: `PADF_A` `$01`, `PADF_B` `$02`, `PADF_SELECT` `$04`, `PADF_START` `$08` in the low nibble, and `PADF_RIGHT` `$10`, `PADF_LEFT` `$20`, `PADF_UP` `$40`, `PADF_DOWN` `$80` in the high nibble.

The combined byte lands in `wInput` at `$C0A0`, the variable you labelled in Chapter 3. Finally the routine writes `P1F_NONE` (`%00110000`, `$30`) to deselect both groups and returns. From here on, every other routine can simply test a bit of `wInput`: hold Right and bit 4 is set, press A and bit 0 is set, with no knowledge of the hardware's active-low quirk.

## Try it

Confirm the active-high layout by injecting a button and reading `wInput` back. PyBoy's button API drives the same `P1` hardware `Read_Input` samples, so pressing Right should light bit 4 (`$10`). Tick a frame so the loop runs `Read_Input`:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
pb.button_press("right")
pb.tick()                       # one frame: Read_Input samples the pad
print("wInput = %02X" % pb.memory[0xC0A0])
pb.button_release("right")
pb.stop(save=False)
```

Expected result: `wInput` has bit 4 set, i.e. the value AND `$10` is non-zero (you will typically read `wInput = 10`). Right lives in the high nibble exactly as the `swap` placed it, and the active-high convention holds: a pressed key reads as 1.

---
[<- Previous](chapter-04-finding-the-game-loop.md) | [Home](README.md) | [Next ->](chapter-06-the-rng.md)
