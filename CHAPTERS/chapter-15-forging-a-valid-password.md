# Chapter 15 - Forging a Valid Password

By the end of this chapter you will build a password the ROM has never seen and prove that its own `Check_Password` routine accepts it and decodes it to the progress you chose.

In the last chapter you recovered the encoder. Forging is the moment that knowledge pays off: if you can produce the four bytes `Make_Password` would have produced for a chosen level, score and health, then `Check_Password` cannot tell your password from a legitimate one. There is no signature, no secret beyond the four keys, and you already have all four.

The test harness ships the reference encoder. It lives in `test/check.py` as `make_password`, and it is the exact formula from Chapter 14 written in Python:

```python
def make_password(level, score, health):
    k0, k1, k2, k3 = 0x3B, 0x5D, 0x1E, 0x7C
    p0 = level ^ k0
    p1 = score ^ k1
    p2 = health ^ k2
    p3 = (p0 + p1 + p2 + k3) & 0xFF
    return [p0, p1, p2, p3]
```

Run it for a few targets and you get forged passwords ready to use: `make_password(2, 5, 77)` returns `39 58 53 60`; `make_password(3, 6, 90)` returns `38 5B 44 53`; `make_password(3, 2, 40)` returns `38 5F 36 49`. Each is a valid password for progress the clean ROM would never hand you on a new game.

Why does the ROM accept these? Look again at how `Check_Password` decides, from `src/password.asm`:

```asm
.Check_Password_Sum:
  ld   a, [wPassword + 0]                             ; load password byte 0
  ld   c, a                                           ; start the running sum
  ld   a, [wPassword + 1]                             ; load password byte 1
  add  a, c                                           ; add to the running sum
  ld   c, a                                           ; keep the running sum
  ld   a, [wPassword + 2]                             ; load password byte 2
  add  a, c                                           ; add to the running sum
  add  a, PW_KEY3                                     ; add the checksum key
  ld   b, a                                           ; keep the expected checksum
.Check_Password_Compare:
  ld   a, [wPassword + 3]                             ; load the stored checksum
  cp   a, b                                           ; compare with the expected checksum
  jr   nz, .Check_Password_Fail                       ; reject on mismatch
```

The only gate is that comparison. The validator recomputes `(P0 + P1 + P2 + $7C) AND $FF` and demands it equal `P3`. Satisfy that one equation and the `jr nz` is not taken; control falls into `.Check_Password_Decode`, which XORs the first three bytes back through `PW_KEY0`, `PW_KEY1` and `PW_KEY2` into `wLevel`, `wScore` and `wHealth` and sets carry. So any `(P0, P1, P2)` you like is legal as long as you append the matching checksum. That is the entire forging rule.

The ROM already vouches for the round trip. `Verify_Password` at `00:0097` builds a password for level 2 / score 5 / health 77, wipes the state, runs `Check_Password`, confirms the decoded values came back unchanged, and stores the outcome in `wSelfTest`. On the clean ROM `wSelfTest` reads `1`: the encoder and validator agree, which is exactly the property a forger relies on.

## Try it

Prove acceptance directly by feeding a forged password into the ROM and calling `Check_Password` yourself. This probe injects the four bytes, clears the decoded state so a success can only come from the password, then sets `PC` to the validator and reads the carry flag it returns:

```python
from pyboy import PyBoy

def check_password(pw):
    pb = PyBoy("kgb.gb", window="null")
    for _ in range(300):
        pb.tick()
    for i, b in enumerate(pw):
        pb.memory[0xC0B6 + i] = b          # inject the four password bytes
    pb.memory[0xC0A9] = 0                  # clobber level
    pb.memory[0xC0A8] = 0                  # clobber score
    pb.memory[0xC0A7] = 0                  # clobber health
    seen = {}
    def at_return(ctx):
        seen["F"] = pb.register_file.F
        seen["level"]  = pb.memory[0xC0A9]
        seen["score"]  = pb.memory[0xC0A8]
        seen["health"] = pb.memory[0xC0A7]
    pb.hook_register(0, 0x0000, at_return, None)
    rf = pb.register_file
    sp = rf.SP - 2
    pb.memory[sp] = 0x00                    # push return address 0x0000
    pb.memory[sp + 1] = 0x00
    rf.SP = sp
    rf.F = 0                                # clear carry before the call
    rf.PC = 0x0065                          # Check_Password
    for _ in range(4):
        pb.tick()
        if "F" in seen:
            break
    carry = bool(seen["F"] & 0x10)          # F bit 4 is the carry flag
    pb.stop(save=False)
    return carry, seen["level"], seen["score"], seen["health"]

print(check_password([0x39, 0x58, 0x53, 0x60]))   # -> (True, 2, 5, 77)
print(check_password([0x39, 0x58, 0x53, 0x61]))    # -> (False, 0, 0, 0)
```

The forged `39 58 53 60` returns `(True, 2, 5, 77)`: carry set, and the state decoded to level 2, score 5, health 77, the progress you asked `make_password` to encode. Change the checksum byte by one to `39 58 53 61` and the routine returns `(False, 0, 0, 0)`: carry clear, state untouched. One byte is the difference between a password the ROM trusts completely and one it throws away.

---
[<- Previous](chapter-14-cracking-the-password-system.md) | [Home](README.md) | [Next ->](chapter-16-the-demo-self-check-as-a-measurement-tool.md)
