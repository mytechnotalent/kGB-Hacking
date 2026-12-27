# Preamble 9 - Your Toolkit: PyBoy and mGBA

By the end of this preamble you will be able to script PyBoy to probe memory and drive mGBA to break on live code, the two tools you will use for every dynamic check in this book.

Static tools get you the algorithm; dynamic tools get you the truth. kGB's course uses two emulators, and they answer different questions. PyBoy is for scripted, headless measurement: boot the ROM, run some frames, read memory, print a number. mGBA is for interactive investigation: stop the CPU at an address, step one instruction at a time, watch registers change. Add a hex editor and `rgbfix`, and you have everything the hacking course needs.

## PyBoy: measurement in a script

PyBoy runs the Game Boy entirely in Python with no window, which makes it perfect for automated checks. The pattern is always the same: construct `PyBoy(rom, window="null")`, `tick()` through enough frames to reach stable state, then read `pb.memory[addr]`. One subtlety matters: the DMG boot ROM scrolls its logo first, and cartridge code at $0100 only starts around frame 64, so you tick a safe margin (the course uses 300) before trusting any value.

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):            # boot logo ends ~frame 64; 300 is safe
    pb.tick()
print("wResult  ", hex(pb.memory[0xC0B4]))
print("wSelfTest", pb.memory[0xC0BA])
print("wPlayerX ", pb.memory[0xC0A2])
pb.stop(save=False)
```

That is the whole technique. Point it at any work-RAM address from the memory map, read the byte, and you have ground truth. Because the boot sequence is deterministic, these reads are repeatable to the byte: the demo digest at `wResult` is `$6A` on every clean run, which is exactly why it makes such a good signal when you start patching.

## mGBA: stepping through live code

When you need to see a routine as it executes, not just its result, you reach for mGBA. Launch it with its GDB stub enabled:

```bash
mgba -g kgb.gb
```

The `-g` opens a GDB server you connect to with a debugger. From there you set a breakpoint at a routine's address and watch it hit. Because this is an MBC0 cartridge where file offset equals address, the address you break on is the same number you read in `kgb.sym` and the same offset you see in `xxd`. To stop the instant a password is built, break at `Make_Password`, which the symbol map lists at 00:0043, so you break at $0043. When it hits, you can read the registers (the level sitting in `a`, the key about to be XORed) and single-step through `.Make_Password_Level`, `.Make_Password_Score` and the rest, watching `wPassword` fill in one byte at a time. PyBoy tells you the password came out `3A 5D 7A 8D`; mGBA shows you each byte being written.

## The patch-and-recheck loop

Hacking is edit, rebuild-the-header, remeasure. You patch bytes in `kgb.gb` with a hex editor or a few lines of Python, then you must repair the header checksum or PyBoy will refuse to boot:

```bash
rgbfix -v -p 0xFF kgb.gb
```

Then you boot the patched ROM in PyBoy and read `wResult`. If your patch touched the simulation, the digest moves off `$6A`; if it did not, the digest stays put and you know your change never reached the running game. That loop, patch then re-read the digest, is the backbone of every experiment ahead.

## Try it

The course ships a ready-made PyBoy harness that asserts every golden value at once. Run it against the clean ROM:

```bash
pip install pyboy        # once
python3 test/check.py
```

Expected: a column of `PASS` lines ending in `All checks passed.` Among them you will see `wResult (demo digest) got=106 want=106` (106 is $6A) and `wSelfTest (password) got=1 want=1`. If you would rather probe by hand, run the short script from the PyBoy section above; it should print:

```
wResult   0x6a
wSelfTest 1
wPlayerX  80
```

Those three numbers, the golden digest, the passing password self-test, and the player's start X of 80, confirm your emulator agrees with this book before you change a single byte.

---
[<- Previous](preamble-08-the-code-style-you-will-see.md) | [Home](README.md) | [Next ->](chapter-01-first-contact-loading-the-rom.md)
