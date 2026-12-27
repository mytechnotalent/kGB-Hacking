# Preamble 6 - The ROM File and the Cartridge Header

By the end of this preamble you will understand the 32 KiB file on disk, the header that sits at $0100, and the single fact that makes kGB so easy to patch: on this cartridge, file offset equals address.

A Game Boy cartridge is, to you, one file. For kGB that file is `kgb.gb`, and it is exactly 32768 bytes: 0x8000, a flat 32 KiB. There is no compression, no packing and no decryption. The bytes in the file are the bytes the CPU runs.

## Why offset equals address

kGB is an MBC0 cartridge: ROM only, no memory-bank controller, no cartridge RAM, no battery. The Game Boy maps the cartridge straight into its address space at $0000-$7FFF, and because 32 KiB fits there whole, nothing ever gets swapped. That gives you the most useful fact in the entire book: byte N of the file lives at address N when the game runs. A routine the symbol map lists at 00:0043 is at file offset 0x43. You read it with a hex editor and patch it with the same tool, and no address ever shifts under you. Every `xxd` and every byte patch in this course leans on this.

## The header at $0100

Execution does not begin at the start of the file. The CPU starts at $0100, and the first thing it meets is the cartridge header, which is identical in shape on every Game Boy ROM ever pressed. Look at the beginning of it:

```bash
xxd -s 0x100 -l 0x50 kgb.gb
```

```
00000100: 00c3 5001 ceed 6666 cc0d 000b 0373 0083  ..P...ff.....s..
00000110: 000c 000d 0008 111f 8889 000e dccc 6ee6  ..............n.
00000120: dddd d999 bbbb 6763 6e0e eccc dddc 999f  ......gcn.......
00000130: bbb9 333e 0000 0000 0000 0000 0000 0000  ..3>............
00000140: 0000 0000 0000 0000 0000 0000 00e7 a241  ...............A
```

The first four bytes are the entry point: `00` is `nop` and `c3 50 01` is `jp $0150`. The CPU does almost nothing here except hop over the header into the real program at $0150. In the kGB source that is just:

```asm
SECTION "Header", ROM0[$0100]
  nop                                                 ; required no-op before the jump
  jp   Start                                          ; jump to the program start
  ds   $0150 - @, $00                                 ; reserve the rest of the header
```

From $0104 to $0133 sits the Nintendo logo (`ce ed 66 66 ...`), which the DMG boot ROM compares against its own copy before it will run the cartridge. The zeros from $0134 are the blank title field. A few header fields are worth knowing by address: $0147 is the cartridge type, here $00 (ROM only); $0148 is the ROM size, here $00 (32 KiB, no banking); $014D is the header checksum, here $E7; and $014E-$014F hold the global checksum, here $A241 stored high byte first.

## Checksums bite back

Those checksums are not decoration. PyBoy refuses to boot a ROM whose header checksum does not match, printing "Cartridge header checksum mismatch!" and stopping. The moment you patch a byte, you risk invalidating it. The build fixes this for you in one step:

```bash
rgbfix -v -p 0xFF kgb.gb
```

The `-p 0xFF` pads the image to its final size and `-v` validates it and writes the Nintendo logo plus the header checksum. The rule to carry through the whole book: after any byte patch, re-run `rgbfix -v -p 0xFF` before you boot, or the emulator will turn you away.

## Try it

Confirm the shape of the cartridge you are holding.

```bash
wc -c kgb.gb                 # expect: 32768
xxd -s 0x100 -l 4 kgb.gb     # expect: 00c3 5001   (nop; jp $0150)
xxd -s 0x14d -l 1 kgb.gb     # expect: e7          (header checksum)
```

If the size is 32768, the entry reads `00 c3 50 01`, and the header checksum byte is `e7`, you have the clean ROM and every offset in this book will line up with your file. Because offset equals address, that `jp $0150` you see at file offset 0x100 is literally the instruction the CPU runs first.

---
[<- Previous](preamble-05-reading-sm83-assembly.md) | [Home](README.md) | [Next ->](preamble-07-static-vs-dynamic-analysis.md)
