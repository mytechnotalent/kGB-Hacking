# Appendix 3 - The RGBDS Toolchain Reference

By the end of this appendix you will be able to rebuild kGB from source and patch the finished ROM, using the same three RGBDS tools that produced it.

kGB is written in assembly for RGBDS, the de facto Game Boy toolchain. You need it for two things: rebuilding the ROM after you change the source, and fixing the header after you patch a byte. Install it on macOS with `brew install rgbds`; kGB targets v1.0.4 or newer. The toolchain is three programs run in sequence, and `build.sh` wires them together.

## rgbasm - the assembler

`rgbasm` turns one `.asm` file into one object file. kGB has one module per concern (`rng.asm`, `password.asm`, `demo.asm` and so on) plus two include files, `hardware.inc` and `constants.inc`, that define register and game addresses. The `-i src/` flag tells the assembler where to find includes, and `-o` names the output:

```bash
rgbasm -i src/ -o build/rng.o src/rng.asm
```

`build.sh` runs this once per module. A few directives you will meet reading the source: `SECTION` places code in the address space (`SECTION "Main", ROM0[$0150]` pins the main code at `$0150`); `DEF name EQU value` makes a compile-time constant (every `PW_KEY`, every register, every WRAM address); `db`, `dw` and `ds` emit bytes, words and reserved space (the `LEVELS` and `DEMO` tables are `db` lists, and the header pads itself with `ds $0150 - @, $00`). A label ending in `::` is exported into the symbol map; a label beginning with `.` is local to the routine.

## rgblink - the linker

`rgblink` combines the object files into the final ROM and writes a symbol map. kGB links every module in a deliberate order and asks for a map with `-n`:

```bash
rgblink -o kgb.gb -n kgb.sym build/header.o build/oam_dma.o ... build/main.o
```

The module order in `build.sh` is: header, oam_dma, input, rng, math, levels, state, player, enemy, bullet, game, password, demo, hud, video, oam, tiles, main. The linker resolves cross-references, so the order does not change behaviour, but it does fix where each routine lands in the ROM. That is why you always read addresses from the freshly generated `kgb.sym` rather than assuming them: move a module and the offsets after it shift.

The symbol map is your treasure map. Each line is `BB:AAAA Name`, the bank and the address. For example `00:0043 Make_Password` and `00:0466 Compute_Result`. Open `kgb.sym` whenever you need to find a routine to break on or patch.

## rgbfix - the header fixer

A raw linked ROM has an empty cartridge header: no Nintendo logo and no checksums. `rgbfix` fills them in:

```bash
rgbfix -v -p 0xFF kgb.gb
```

`-v` validates and writes the logo and both header checksums; `-p 0xFF` pads the ROM up to its full size with `$FF`. The result is `kgb.gb`, exactly 32768 bytes, a 32 KiB ROM-only (MBC0) cartridge with no RAM and no battery.

This step matters enormously to a patcher. The header holds a checksum over the title area (at `$014D`) that emulators verify. PyBoy rejects a bad one outright with "Cartridge header checksum mismatch!". So any time you change a byte in the ROM by hand, you must re-run `rgbfix -v -p 0xFF` afterward, or the ROM will not boot. Patch, fix, then test.

## File offset equals address

kGB is a single-bank ROM-only cartridge, so bank 0 maps one-to-one onto the file: the byte at ROM address `$0043` is at file offset `0x43`. A symbol at `00:0043` in `kgb.sym` is at file offset `0x43` on disk. This is the lever the whole hacking course turns on: read a routine's address from the symbol map, seek to that offset in the file, and you are looking at the exact bytes the CPU runs. For example `Make_Password` at `00:0043` is at file offset `0x43`.

## The full build

`build.sh` is the canonical recipe, and `make` wraps it:

```bash
./build.sh          # assemble every module, link, fix; prints the byte count
make                # the same, via the Makefile
make test           # build then run the PyBoy check harness
make clean          # remove build/, kgb.gb and kgb.sym
```

A clean build prints `built kgb.gb: 32768 bytes`.

## Try it

Rebuild from source and confirm the size, then make a one-byte patch and fix it:

```bash
./build.sh
wc -c kgb.gb                     # 32768
```

```python
data = bytearray(open("kgb.gb", "rb").read())
data[0x43] = data[0x43] ^ 0xFF   # corrupt the first byte of Make_Password
open("kgb-bad.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-bad.gb     # without this, PyBoy refuses to boot
```

The patched ROM now boots (the header is valid again) but its behaviour has moved, which is the whole loop of ROM hacking: locate, patch, fix, test. Restore the clean `kgb.gb` with `./build.sh` when you are done.

---
[<- Previous](appendix-2-hardware-register-reference.md) | [Home](README.md) | [Next ->](appendix-4-the-game-boy-memory-map.md)
