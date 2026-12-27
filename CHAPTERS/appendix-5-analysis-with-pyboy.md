# Appendix 5 - Analysis with PyBoy

By the end of this appendix you will be able to script PyBoy to boot kGB headless, read its memory, and run automated experiments that confirm or kill a hypothesis.

PyBoy is a Game Boy emulator you drive from Python. For reverse engineering it is ideal: it boots a ROM with no window, runs as fast as the CPU allows, and lets you read any address as a plain array index. That turns a question about the ROM ("does this byte change the outcome?") into a short script with a yes-or-no answer. Install it with `pip install pyboy`.

## Booting headless

The pattern every probe starts with: construct `PyBoy` with `window="null"` so nothing is drawn, then tick frames. The DMG boot ROM scrolls its logo first; cartridge code at `$0100` does not run until frame 64, so you must tick well past that before reading stable state. kGB's harness ticks 300 frames to be safe:

```python
from pyboy import PyBoy

def boot(rom="kgb.gb", frames=300):
    pb = PyBoy(rom, window="null")
    for _ in range(frames):
        pb.tick()
    return pb

pb = boot()
```

## Reading memory

Once booted, `pb.memory[addr]` returns the byte at any address. (Older PyBoy builds use `pb.get_memory_value(addr)`; wrap both if you want to be portable.) Every WRAM address from Appendix 4 is now readable. Read the initial game state:

```python
print("level ", pb.memory[0xC0A9])   # 1
print("score ", pb.memory[0xC0A8])   # 0
print("health", pb.memory[0xC0A7])   # 100
print("playerX", pb.memory[0xC0A2])  # 80
print("playerY", pb.memory[0xC0A3])  # 72
```

These are kGB's golden new-game values: level 1, score 0, health 100, player at (80, 72).

## The two self-checks

kGB bakes two measurements into the ROM, and reading them is the backbone of analysis. `wSelfTest` at `$C0BA` is `1` when the password routines round-trip correctly. `wResult` at `$C0B4` is the demo digest: at boot the game replays a fixed input script through the real game loop with the LCD off, then folds the end state into one byte. On a clean ROM it is `$6A`, and it is fully deterministic:

```python
pb = boot()
print("selftest", pb.memory[0xC0BA])  # 1
print("digest  ", hex(pb.memory[0xC0B4]))  # 0x6a

# determinism: two boots agree
print(boot().memory[0xC0B4] == boot().memory[0xC0B4])  # True
```

The digest is sensitive to anything that moves the simulation. That is what makes it a measuring instrument: patch a byte that matters and the digest moves; patch a byte that does not and it stays `$6A`.

## A reference encoder

To check that the ROM's live password matches what the algorithm should produce, reimplement the encoder in Python from the keys in `constants.inc` (`PW_KEY0` = `$3B`, `PW_KEY1` = `$5D`, `PW_KEY2` = `$1E`, `PW_KEY3` = `$7C`):

```python
def make_password(level, score, health):
    k0, k1, k2, k3 = 0x3B, 0x5D, 0x1E, 0x7C
    p0 = level ^ k0
    p1 = score ^ k1
    p2 = health ^ k2
    p3 = (p0 + p1 + p2 + k3) & 0xFF
    return [p0, p1, p2, p3]

pb = boot()
live = [pb.memory[0xC0B6 + i] for i in range(4)]
print(live, make_password(1, 0, 100))   # both [0x3a, 0x5d, 0x7a, 0x8d]
```

The new-game password is `3A 5D 7A 8D`, and your model agrees with the ROM. Now you can forge: any (P0, P1, P2) with P3 = (P0 + P1 + P2 + `$7C`) & `$FF` is accepted.

## Patch-and-measure

The strongest experiment pairs a byte patch with the digest. Patch the file, re-run `rgbfix` (PyBoy rejects a bad header checksum), boot the patched ROM, read `$C0B4`:

```python
import subprocess
data = bytearray(open("kgb.gb", "rb").read())
# ... change a byte that affects the simulation ...
open("kgb-test.gb", "wb").write(data)
subprocess.run(["rgbfix", "-v", "-p", "0xFF", "kgb-test.gb"], check=True)
print(hex(boot("kgb-test.gb").memory[0xC0B4]))
```

Two known results anchor this method. Reseeding the RNG from `$ACE1` to `$1234` moves the digest from `$6A` to `$3E`. Editing level 1's enemy spawn table (40, 40, 120, 100 -> 100, 120, 8, 150) moves it to `$E4`. Find the seed bytes by locating `Init_RNG` in `kgb.sym` (its two `ld a, n8` immediates are the seed low and high bytes) and the spawn table by locating `LEVELS`; file offset equals address on this ROM.

## Try it

Reproduce the digest and prove its determinism in one go:

```python
digests = [boot().memory[0xC0B4] for _ in range(3)]
assert digests == [0x6A, 0x6A, 0x6A], digests
print("stable:", [hex(d) for d in digests])
```

Three boots, the same `0x6a` every time. The ROM has no entropy you do not control, which is exactly why a single changed byte is measurable.

---
[<- Previous](appendix-4-the-game-boy-memory-map.md) | [Home](README.md) | [Next ->](appendix-6-debugging-with-mgba.md)
