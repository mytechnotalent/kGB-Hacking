# Appendix 9 - Glossary

By the end of this appendix you will have a one-stop reference for every term the book uses, each defined as it applies to kGB.

**active-high / active-low.** A signal convention. kGB's joypad lines read active-low (a pressed key is `0`); `Read_Input` inverts them with `cpl` so `wInput` is active-high (a pressed key is `1`).

**bank.** A switchable slice of cartridge ROM. kGB is ROM-only (MBC0) with a single fixed bank, so there is no switching and bank 0 maps one-to-one onto the file.

**carry flag (C).** A CPU flag set by a carry or borrow, and used by kGB as a boolean return: `scf` for true, `or a, a` for false.

**checksum.** A byte derived from other bytes to detect change. kGB's password checksum is `(P0 + P1 + P2 + $7C) AND $FF`, stored as the fourth password byte.

**DMG.** The original Game Boy (Dot Matrix Game). kGB targets the DMG hardware.

**digest.** The one-byte summary of the demo's end state at `wResult` (`$C0B4`); `$6A` on a clean ROM. See self-check.

**edge detection.** Acting on a button the moment it is pressed, not while held, by comparing `wInput` with `wPrevInput`. kGB fires a bullet only on a fresh A press this way.

**file offset.** A byte's position in the ROM file. On kGB file offset equals ROM address, so a symbol at `00:0043` is at file offset `0x43`.

**Galois LFSR.** The linear-feedback shift register kGB uses for its RNG: a 16-bit state advanced with tap polynomial `0xB400`, period 65535, seeded with `$ACE1`.

**golden value.** A verified constant the courses assert against, for example `wResult = $6A` or the new-game password `3A 5D 7A 8D`.

**half-carry (H).** A CPU flag for a carry out of bit 3; used by the hardware's decimal-adjust logic, which kGB does not use directly.

**header.** The cartridge metadata from `$0104` to `$014F`, including the Nintendo logo and the checksum at `$014D`, written by `rgbfix`.

**HRAM.** High RAM, `$FF80`-`$FFFE`. Accessible during OAM DMA, so kGB runs its DMA routine there (`hOAMDMA` = `$FF80`) and puts the stack top at `$FFFE`.

**interrupt.** A hardware event that diverts the CPU to a fixed vector. kGB enables only VBlank (`IEF_VBLANK`, bit 0), vectored at `$0040`.

**LFSR.** Linear-feedback shift register. See Galois LFSR.

**little-endian.** Low byte stored first. kGB's 16-bit RNG state at `wRNG` is little-endian, so `$ACE1` is stored as `E1` then `AC`.

**MBC0.** A cartridge with no memory bank controller: 32 KiB of ROM, no RAM, no battery. kGB's cartridge type.

**mGBA.** A cycle-accurate Game Boy emulator with a debugger and a GDB stub, used here for breakpoints and stepping. kGB is developed against 0.10.5.

**nibble.** Four bits, half a byte. `Read_Input` uses `swap` to move the d-pad bits into the high nibble of `wInput`.

**OAM.** Object attribute memory, `$FE00`-`$FE9F`: up to 40 sprites, four bytes each. kGB writes it only via DMA.

**OAM DMA.** A hardware copy of 160 bytes into OAM, started by writing a page number to `rDMA` (`$FF46`). kGB copies `wShadowOAM` across each VBlank.

**PyBoy.** A scriptable Game Boy emulator driven from Python, used here for headless boots and memory probes.

**RGBDS.** The Game Boy assembler toolchain: `rgbasm`, `rgblink`, `rgbfix`. kGB targets v1.0.4+.

**ROM0.** The RGBDS section type for fixed bank-0 cartridge ROM.

**self-check.** Logic baked into the ROM that measures its own behaviour: `wSelfTest` (password round trip, `1` on a clean ROM) and `wResult` (the demo digest).

**shadow OAM.** kGB's working copy of OAM in WRAM at `wShadowOAM` (`$C000`), DMA'd to real OAM each frame.

**SM83.** The Game Boy's CPU, a Sharp eight-bit core in the Z80/8080 family. kGB runs on it.

**sprite.** A movable object drawn from OAM. kGB uses four: player, two enemies, bullet.

**tap polynomial.** The feedback pattern of an LFSR. kGB's is `0xB400`.

**tile.** An 8x8 pixel graphic in VRAM. kGB's game tiles are 0-3; font tiles are 16-29.

**two's complement.** The signed-number encoding; kGB negates with `cpl` then `inc a` to take absolute values in `Boxes_Overlap`.

**VBlank.** The vertical-blank period when the LCD is not drawing and VRAM/OAM are safe to touch. kGB does its per-frame work here.

**VRAM.** Video RAM, `$8000`-`$9FFF`: tile patterns and the background map (HUD at `$9800`).

**WRAM.** Work RAM, `$C000`-`$DFFF`: all of kGB's mutable state lives in its first page.

**xorshift.** A family of shift-and-xor random generators. kGB's generator is a Galois LFSR rather than a plain xorshift; see Galois LFSR.

## Try it

Pick any three terms above, find each one in the source, and confirm the definition against the code:

```bash
grep -n "PW_KEY3" src/constants.inc    # the checksum key, $7C
grep -n "0xB400\|B4" src/rng.asm        # the tap polynomial
grep -n "wShadowOAM" src/constants.inc  # shadow OAM at $C000
```

Every term in this glossary is grounded in a byte of the real ROM; the grep is how you keep a glossary honest.

---
[<- Previous](appendix-8-troubleshooting.md) | [Home](README.md) | [Next ->](appendix-10-sources.md)
