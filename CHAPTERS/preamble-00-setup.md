# Preamble 0 - Setup

By the end of this preamble you will have RGBDS, PyBoy and mGBA installed and a freshly built kgb.gb plus its symbol map sitting on your bench, ready to analyse.

Reverse engineering is a conversation with a program: you ask a question, the machine answers, and you ask a sharper one. To hold that conversation you need three kinds of tool, and kGB is built around exactly three. The first is an assembler, so that when you form a hypothesis about a routine you can change a byte, reassemble, and see whether the behaviour moves. The second is a fast, scriptable emulator that can boot the ROM with no screen attached, so you can probe memory a thousand times without touching a controller. The third is an interactive debugger that can stop the CPU mid-instruction and let you read every register. kGB was written and verified with one specific tool in each slot.

The assembler is RGBDS, the Game Boy toolchain. It is really three programs: rgbasm turns assembly text into object files, rgblink stitches those objects into one ROM image and writes a symbol map, and rgbfix stamps the Nintendo logo and header checksums into the finished file. kGB targets RGBDS v1.0.4 or newer. On macOS:

```bash
brew install rgbds
```

The headless emulator is PyBoy, driven from Python. It can boot a ROM with the display turned off (window="null"), tick forward frame by frame, and hand you any byte of memory as an ordinary integer. That is the backbone of almost every experiment in this book. Install it into your Python with pip:

```bash
pip install pyboy
```

The interactive debugger is mGBA 0.10.5. Launched with its GDB stub (the -g flag), it lets you set breakpoints on the real kGB addresses you find in the symbol map and watch the registers change one step at a time. When a PyBoy probe tells you *what* a routine did, mGBA shows you *how*:

```bash
brew install mgba
```

With the tools in place, build the ROM. You do not strictly need the sources to reverse a binary, but kGB ships with them, and building once gives you two priceless artifacts: kgb.gb, the exact 32768-byte image this book describes, and kgb.sym, the symbol map that labels every routine with the address you will find it at. The build is a single script:

```bash
./build.sh
```

Under the hood build.sh assembles each module, links them in a fixed order, and runs rgbfix. The order is worth a glance, because it is the order the code lands in the ROM:

```bash
MODS="header oam_dma input rng math levels state player enemy bullet game password demo hud video oam tiles main"
# rgbasm each module -> rgblink -o kgb.gb -n kgb.sym -> rgbfix -v -p 0xFF kgb.gb
```

The final rgbfix step matters more than it looks. The flag -p 0xFF pads the image to its full 32 KiB, and -v validates and writes the Nintendo logo together with the header checksum at $014D. PyBoy refuses to boot a ROM whose header checksum is wrong, so the rule you will live by once you start patching is simple: after you change any byte, re-run `rgbfix -v -p 0xFF kgb.gb` before you boot, or the emulator will turn you away.

One structural fact makes kGB a gentle first target, and it is worth fixing in your mind now. The cartridge is 32 KiB and ROM-only (an MBC0 cartridge with no memory-bank controller, no RAM and no battery). Both 16 KiB banks are permanently visible at $0000-$7FFF, so on bank 0 the file offset equals the address. A routine the symbol map lists at 00:0150 lives at byte 0x150 of the file. Nothing ever moves under you.

## Try it

Build the ROM and confirm the two artifacts are what this book expects:

```bash
./build.sh
wc -c kgb.gb                 # expect: 32768
grep -i ' Start$' kgb.sym    # expect: 00:0150 Start
```

A clean build prints "built kgb.gb: 32768 bytes", the size check reports 32768, and the symbol map confirms that Start sits at 00:0150. If all three line up, your toolchain works and every address in this book will match your files.

---
[Home](README.md) | [Next ->](preamble-01-what-is-the-game-boy.md)
