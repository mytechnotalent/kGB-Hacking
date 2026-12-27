![image](https://github.com/mytechnotalent/kGB-Hacking/blob/main/kGB-Hacking.png?raw=true)

## FREE Reverse Engineering Self-Study Course [HERE](https://github.com/mytechnotalent/Reverse-Engineering-Tutorial)

<br>

# kGB Hacking

A FREE comprehensive step-by-step course on reverse engineering kGB: a complete Game Boy action game written in Sharp SM83 assembly. You will load the 32 KiB ROM, map its memory, trace its game loop, reverse its RNG, enemy AI, bullet and scoring systems, crack and forge its password-and-checksum save system, use its built-in deterministic self-check as a measurement tool, and patch its bytes for infinite health and rewritten levels -- building a complete annotated map of the cartridge along the way.

<br>

# FREE Book [Read Online](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/README.md)

<br>

# Required Skills

Students need only curiosity and patience. Everything else is taught from the ground up:

- **Command Line Interface (CLI):** navigating directories and running a build script and Python.

  - Training Link [HERE](https://www.freecodecamp.org/news/command-line-commands-cli-tutorial)

- **Binary and Hexadecimal:** bits, bytes and twos complement. Covered in Preamble 2.

- **SM83 Assembly:** the Game Boy's instruction set. Covered in the preambles and used throughout.

<br>

# Development Environment Setup

Everything installs natively. No VM is required.

### macOS

```
brew install rgbds mgba
python3 -m pip install pyboy
```

### Linux

Install **RGBDS** (<https://rgbds.gbdev.io>), **mGBA** (<https://mgba.io>) and PyBoy:

```
python3 -m pip install pyboy
```

### Windows

Install RGBDS and mGBA from their release pages, and PyBoy with `pip install pyboy`. The build script runs under Git Bash or WSL.

Full setup instructions: [Preamble 0 - Setup](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-00-setup.md).

<br>

# Datasheets & References

This repository builds everything from first principles. The reference appendices collect what you need:

- **SM83 instruction set** (see CHAPTERS/appendix-1-sm83-instruction-reference.md)

- **Game Boy hardware registers** (see CHAPTERS/appendix-2-hardware-register-reference.md)

- **The Game Boy memory map** (see CHAPTERS/appendix-4-the-game-boy-memory-map.md)

- **Pan Docs**, the community hardware reference (<https://gbdev.io/pandocs/>)

The book's reference appendices live in [CHAPTERS/](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/README.md).

<br>

# Syllabus

## Preambles - Reverse Engineering Foundations

- **Preamble 0 - Setup** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-00-setup.md) to read.
- **Preamble 1 - What Is the Game Boy?** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-01-what-is-the-game-boy.md) to read.
- **Preamble 2 - Binary and Hexadecimal** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-02-binary-and-hexadecimal.md) to read.
- **Preamble 3 - The Sharp SM83 CPU** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-03-the-sharp-sm83-cpu.md) to read.
- **Preamble 4 - The Memory Map** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-04-the-memory-map.md) to read.
- **Preamble 5 - Reading SM83 Assembly** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-05-reading-sm83-assembly.md) to read.
- **Preamble 6 - The ROM File and the Cartridge Header** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-06-the-rom-file-and-the-cartridge-header.md) to read.
- **Preamble 7 - Static vs Dynamic Analysis** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-07-static-vs-dynamic-analysis.md) to read.
- **Preamble 8 - The Code Style You Will See** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-08-the-code-style-you-will-see.md) to read.
- **Preamble 9 - Your Toolkit: PyBoy and mGBA** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/preamble-09-your-toolkit-pyboy-and-mgba.md) to read.

## Chapters - Reversing kGB

- **Chapter 1 - First Contact: Loading the ROM** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-01-first-contact-loading-the-rom.md) to read.
- **Chapter 2 - The Header and the Entry Point** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-02-the-header-and-the-entry-point.md) to read.
- **Chapter 3 - Mapping WRAM** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-03-mapping-wram.md) to read.
- **Chapter 4 - Finding the Game Loop** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-04-finding-the-game-loop.md) to read.
- **Chapter 5 - The Joypad Handler** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-05-the-joypad-handler.md) to read.
- **Chapter 6 - The RNG** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-06-the-rng.md) to read.
- **Chapter 7 - Collision Detection** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-07-collision-detection.md) to read.
- **Chapter 8 - The Level Table** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-08-the-level-table.md) to read.
- **Chapter 9 - State Initialization** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-09-state-initialization.md) to read.
- **Chapter 10 - Player Movement** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-10-player-movement.md) to read.
- **Chapter 11 - Enemy AI** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-11-enemy-ai.md) to read.
- **Chapter 12 - Bullets and Scoring** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-12-bullets-and-scoring.md) to read.
- **Chapter 13 - Win and Lose Logic** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-13-win-and-lose-logic.md) to read.
- **Chapter 14 - Cracking the Password System** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-14-cracking-the-password-system.md) to read.
- **Chapter 15 - Forging a Valid Password** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-15-forging-a-valid-password.md) to read.
- **Chapter 16 - The Demo Self-Check as a Measurement Tool** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-16-the-demo-self-check-as-a-measurement-tool.md) to read.
- **Chapter 17 - Patch: Infinite Health** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-17-patch-infinite-health.md) to read.
- **Chapter 18 - Patch: Rewriting the Level Table** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-18-patch-rewriting-the-level-table.md) to read.
- **Chapter 19 - The HUD, Font and On-Screen Text** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-19-the-hud-font-and-on-screen-text.md) to read.
- **Chapter 20 - A Complete Map of kGB** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/chapter-20-a-complete-map-of-kgb.md) to read.

## Appendices

- **Appendix 1 - SM83 Instruction Reference** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-1-sm83-instruction-reference.md) to read.
- **Appendix 2 - Hardware Register Reference** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-2-hardware-register-reference.md) to read.
- **Appendix 3 - The RGBDS Toolchain Reference** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-3-the-rgbds-toolchain-reference.md) to read.
- **Appendix 4 - The Game Boy Memory Map** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-4-the-game-boy-memory-map.md) to read.
- **Appendix 5 - Analysis with PyBoy** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-5-analysis-with-pyboy.md) to read.
- **Appendix 6 - Debugging with mGBA** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-6-debugging-with-mgba.md) to read.
- **Appendix 7 - The Code Style** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-7-the-code-style.md) to read.
- **Appendix 8 - Troubleshooting** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-8-troubleshooting.md) to read.
- **Appendix 9 - Glossary** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-9-glossary.md) to read.
- **Appendix 10 - Sources** -> Click [HERE](https://github.com/mytechnotalent/kGB-Hacking/blob/main/CHAPTERS/appendix-10-sources.md) to read.

<br>

# Credits

The kGB game and this book are by Kevin Thomas.

<br>

# License

[MIT](https://github.com/mytechnotalent/kGB-Hacking/blob/main/LICENSE)
