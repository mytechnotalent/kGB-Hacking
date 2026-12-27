# Chapter 14 - Cracking the Password System

By the end of this chapter you will have recovered kGB's four password keys, its encode formula and its checksum straight from the code, and confirmed them against the live password the ROM builds at boot.

kGB has no save battery. The cartridge is ROM-only, so the game carries your progress between sessions the way a thousand 8-bit games did: with a password. Boot the ROM, read work RAM, and four bytes are already sitting there. At `wPassword` (`$C0B6`) the clean ROM holds `3A 5D 7A 8D`. That is the new-game password for level 1, score 0, health 100. Our job is to work out exactly how those four bytes are made, well enough to make our own.

The symbol map points straight at the machinery: `Make_Password` at `00:0043` builds a password, `Check_Password` at `00:0065` validates one. Start with the builder. Read it in full:

```asm
Make_Password::
.Make_Password_Level:
  ld   a, [wLevel]                                    ; load the level
  xor  a, PW_KEY0                                     ; obfuscate with the level key
  ld   [wPassword + 0], a                             ; store password byte 0
  ld   c, a                                           ; start the running sum
.Make_Password_Score:
  ld   a, [wScore]                                    ; load the score
  xor  a, PW_KEY1                                     ; obfuscate with the score key
  ld   [wPassword + 1], a                             ; store password byte 1
  add  a, c                                           ; add to the running sum
  ld   c, a                                           ; keep the running sum
.Make_Password_Health:
  ld   a, [wHealth]                                   ; load the health
  xor  a, PW_KEY2                                     ; obfuscate with the health key
  ld   [wPassword + 2], a                             ; store password byte 2
  add  a, c                                           ; add to the running sum
.Make_Password_Checksum:
  add  a, PW_KEY3                                     ; add the checksum key
  ld   [wPassword + 3], a                             ; store the checksum byte
  ret                                                 ; return to caller
```

Three state variables go in, four password bytes come out. The first three bytes are each a game value exclusive-ored with a key: byte 0 is the level XOR `PW_KEY0`, byte 1 the score XOR `PW_KEY1`, byte 2 the health XOR `PW_KEY2`. XOR is its own inverse, so the same key that hides a value recovers it. These are the classic "obfuscation" keys, and `constants.inc` names their values: `PW_KEY0 = $3B`, `PW_KEY1 = $5D`, `PW_KEY2 = $1E`.

The fourth byte is the interesting one. Watch the `c` register: it accumulates a running sum of the three encoded bytes as each is stored. After byte 2 is added, the code runs `add a, PW_KEY3` and stores the result as byte 3. That is a checksum: byte 3 equals (byte0 + byte1 + byte2 + `PW_KEY3`) AND `$FF`, the AND being free because the accumulator is a single 8-bit register that wraps on its own. The fourth key is `PW_KEY3 = $7C`.

So the whole scheme, pulled out of the code, is four lines:

```
P0 = level  XOR $3B
P1 = score  XOR $5D
P2 = health XOR $1E
P3 = (P0 + P1 + P2 + $7C) AND $FF
```

Test it by hand against the boot password. Level 1: 1 XOR `$3B` = `$3A`. Score 0: 0 XOR `$5D` = `$5D`. Health 100 (`$64`): `$64` XOR `$1E` = `$7A`. Checksum: `$3A + $5D + $7A + $7C` = `$18D`, and `$18D` AND `$FF` = `$8D`. That is `3A 5D 7A 8D`, exactly the four bytes in work RAM. The formula is correct.

`Check_Password` at `00:0065` is the mirror. It recomputes the same sum over bytes 0 through 2 plus `PW_KEY3`, compares it against the stored byte 3, and only if they match does it XOR the first three bytes back through the same keys into `wLevel`, `wScore` and `wHealth`, setting carry to report success. A wrong checksum clears carry and the password is refused. We dissect that validator and abuse it in the next chapter.

## Try it

Confirm the live password without touching the code. Boot the clean ROM and read the four bytes the game built for itself:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
pw = [pb.memory[0xC0B6 + i] for i in range(4)]
print(" ".join("%02X" % b for b in pw))   # -> 3A 5D 7A 8D
pb.stop(save=False)
```

Expected output: `3A 5D 7A 8D`. Now recompute those bytes with the four keys you recovered (`$3B`, `$5D`, `$1E`, `$7C`) for level 1, score 0, health 100. They match to the byte. You have cracked the encoder: given any progress you can predict the password, and given any password you can read the progress back out.

---
[<- Previous](chapter-13-win-and-lose-logic.md) | [Home](README.md) | [Next ->](chapter-15-forging-a-valid-password.md)
