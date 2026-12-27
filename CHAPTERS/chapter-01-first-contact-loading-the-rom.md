# Chapter 1 - First Contact: Loading the ROM

By the end of this chapter you can open kgb.gb, confirm its exact size and checksums, and take your first disciplined look at the bytes.

Every reverse-engineering session starts the same way: you get a file, and you treat it as a suspect. Before you read a single instruction you want to know what you are holding. How big is it? Does it even run? What kind of cartridge does it pretend to be? These questions sound trivial, but the answers anchor everything that follows. If your copy of the ROM is a different size or hashes differently from the one this book was written against, every address we cite will drift and nothing will line up.

So the first move is to pin the artifact down. kGB ships as RGBDS assembly, and you rebuild it yourself. That is a gift: a hacking target you can also assemble means you can always regenerate a clean reference to compare your patched copies against. The build is one script.

```bash
MODS="header oam_dma input rng math levels state player enemy bullet game password demo hud video oam tiles main"

mkdir -p build
OBJS=""
for f in $MODS; do
  rgbasm -i src/ -o "build/$f.o" "src/$f.asm"
  OBJS="$OBJS build/$f.o"
done

rgblink -o kgb.gb -n kgb.sym $OBJS
rgbfix -v -p 0xFF kgb.gb
```

Read it from the bottom up, because the bottom is where the forensic detail lives. `rgblink` fuses the assembled object files into kgb.gb and, thanks to `-n kgb.sym`, writes a symbol map beside it. Hold on to that .sym file; it is the single most valuable document you will have, because it tells you the address of every routine and label before you have reversed a single one. Then `rgbfix -v -p 0xFF` stamps the cartridge: it writes the Nintendo boot logo, pads the free space with `0xFF`, and computes the header checksum at `$014D`. That last step matters more than it looks. PyBoy refuses to boot a cartridge whose header checksum is wrong ("Cartridge header checksum mismatch!"), so any time you patch a byte later you must re-run `rgbfix -v` or the emulator will reject your work.

Run `./build.sh` and you get a one-line receipt and two files:

```bash
$ ./build.sh
built kgb.gb: 32768 bytes
$ wc -c kgb.gb
32768 kgb.gb
$ md5 kgb.gb
MD5 (kgb.gb) = f69c00bb7974ffdeabdfa8898d88b195
```

Thirty-two thousand seven hundred sixty-eight bytes, exactly 32 KiB. That number is a fact, not a coincidence. kGB is a ROM-only cartridge with no memory bank controller (MBC0), no cartridge RAM, and no save battery. The whole program fits in a single flat address window, and on this bank there is a property you will lean on constantly: the file offset equals the address. A routine the symbol map lists at `00:0466` lives at byte `0x466` of the file. No bank math, no translation. When you want to patch code, you seek straight to its address.

Take a first peek at the raw bytes to make the file feel real:

```bash
$ xxd -s 0x100 -l 4 kgb.gb
00000100: 00c3 5001                                ..P.
```

Address `$0100` is where the CPU begins after the boot ROM finishes. Those four bytes decode to a `nop` followed by `jp $0150`. You have just found the front door. We walk through it in the next chapter.

## Try it

Confirm your copy is the clean reference this book describes. Build it, hash it, and boot it headless to read the ROM's own self-check digest at `wResult` (`$C0B4`).

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):        # DMG logo ends ~frame 64; 300 is safely past it
    pb.tick()
print("wResult = %02X" % pb.memory[0xC0B4])
pb.stop(save=False)
```

Expected output:

```
wResult = 6A
```

If you see `6A`, your ROM matches ours byte for byte in every way the simulation can feel, and every address in this book will land where we say it does. If you see anything else, rebuild from a clean checkout before going on.

---
[<- Previous](preamble-09-your-toolkit-pyboy-and-mgba.md) | [Home](README.md) | [Next ->](chapter-02-the-header-and-the-entry-point.md)
