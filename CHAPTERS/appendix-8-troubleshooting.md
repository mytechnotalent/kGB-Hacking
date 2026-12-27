# Appendix 8 - Troubleshooting

By the end of this appendix you will recognise the common build, patch and analysis failures and know the one fix each one needs.

Reverse engineering kGB is a tight loop of build, patch, run. Most of the ways it goes wrong are a handful of recurring problems with known fixes. This appendix is the checklist to reach for when something does not behave.

## The ROM will not boot in PyBoy

Symptom: PyBoy prints "Cartridge header checksum mismatch!" and refuses the ROM. Cause: you changed a byte in `kgb.gb` by hand and did not re-fix the header. The header carries a checksum at `$014D` that emulators verify. Fix: run `rgbfix -v -p 0xFF kgb.gb` (or your patched copy) after every manual edit. The rule is patch, fix, then test, in that order, every time.

## The build fails to assemble

Symptom: `rgbasm` reports an error and no `.o` file appears. Usual causes: an unknown symbol (you referenced a constant that is not in `constants.inc` or `hardware.inc`), or a missing include so the `-i src/` path cannot find `hardware.inc`. Fix: build through `build.sh`, which passes `-i src/` and assembles every module in order; do not call `rgbasm` on a single file by hand without the include path. Read the first error only; later ones are usually fallout.

## The link fails or addresses look wrong

Symptom: `rgblink` errors, or routines are not where you expected in `kgb.sym`. Remember the module link order from `build.sh`: header, oam_dma, input, rng, math, levels, state, player, enemy, bullet, game, password, demo, hud, video, oam, tiles, main. The order does not change behaviour but it does fix where each routine lands, so a routine's address can move when a module before it changes size. Fix: never hardcode an address from memory or from an old listing; read it fresh from the `kgb.sym` you just built. File offset equals address on this ROM, so a stale address means you patch the wrong byte.

## The ROM is the wrong size

Symptom: `kgb.gb` is not 32768 bytes. A clean build prints `built kgb.gb: 32768 bytes`. Cause: the `-p 0xFF` pad was skipped, so the ROM was not padded to its full 32 KiB. Fix: `rgbfix -v -p 0xFF kgb.gb`.

## The demo crashes or the LCD never turns on

Symptom: after a change, the screen stays blank and `wResult` never settles (or the CPU runs off into low memory). The classic cause inside `Run_Demo` is forgetting that the `Update_*` routines clobber HL and DE. The demo must push and pop the script pointer (HL) and the current (input, count) pair (DE) around those calls; omit the save/restore and the demo walks into garbage and crashes. Fix: keep the `push de` / `push hl` before the `Update_*` block and the matching `pop hl` / `pop de` after it, exactly as `demo.asm` has them.

## The digest did not change after a patch

Symptom: you patched a byte but `wResult` is still `$6A`. This is information, not a failure: the byte you changed does not affect the demo simulation. The digest folds in level, score, health, player position, the first enemy's position and the RNG state, so only changes that reach those move it. Fix: if you expected a change, you patched the wrong thing; verify the address against `kgb.sym` and confirm the byte is on a code or data path the demo exercises. Known-good sanity checks: reseeding the RNG to `$1234` gives `$3E`, and editing level 1's spawn table (40, 40, 120, 100 -> 100, 120, 8, 150) gives `$E4`.

## The digest changed when you did not expect it to

Symptom: `wResult` moved after a change you thought was cosmetic. The digest is sensitive to any shift in the simulation, including moving code that changes timing-independent state or data the demo reads. Fix: if you only meant to rename or reformat, confirm you did not alter an instruction, a constant or a table byte. A moved digest always means the run ended in a different state.

## wSelfTest reads 0

Symptom: `$C0BA` is `0` instead of `1`. The password self-test built a password for level 2, score 5, health 77, clobbered the state, then validated and decoded it and checked the values came back. A `0` means the round trip failed. Fix: you have changed `Make_Password`, `Check_Password`, a `PW_KEY`, or the keys disagree between encode and decode. The encoder and decoder must use the same four keys (`$3B`, `$5D`, `$1E`, `$7C`).

## PyBoy cannot read memory / wrong API

Symptom: `pb.memory[addr]` raises on an older PyBoy. Fix: fall back to `pb.get_memory_value(addr)`; the harness wraps both. Also make sure you ticked at least ~240 frames (the harness uses 300) before reading, or you are sampling state from before cartridge code has run.

## Try it

Deliberately trip the header check, then recover, so you recognise it instantly next time:

```python
data = bytearray(open("kgb.gb", "rb").read())
data[0x14D] ^= 0xFF                      # corrupt the header checksum
open("kgb-broken.gb", "wb").write(data)
```

Boot `kgb-broken.gb` in PyBoy and you get the mismatch message. Run `rgbfix -v -p 0xFF kgb-broken.gb` and it boots again. That one message and its one fix will account for most "it suddenly stopped working" moments.

---
[<- Previous](appendix-7-the-code-style.md) | [Home](README.md) | [Next ->](appendix-9-glossary.md)
