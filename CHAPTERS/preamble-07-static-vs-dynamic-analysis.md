# Preamble 7 - Static vs Dynamic Analysis

By the end of this preamble you will know the two ways to study a ROM: reading its code at rest and watching it run, and which to reach for when.

Reverse engineering has two gears. Static analysis is reading the program as it sits on disk: the bytes, the disassembly, the symbol map, the data tables. Dynamic analysis is watching the program run: booting it in an emulator and reading the live values in memory, or stopping it mid-instruction to inspect registers. Good RE is a conversation between the two. You form a hypothesis by reading, then you confirm it by running, or the surprise you see while running sends you back to read.

## What static analysis tells you

Static analysis is complete and repeatable. The whole program is in front of you, every path at once, and nothing changes while you look. With kGB you can open `kgb.gb` and `kgb.sym` and read the password encoder `Make_Password` at 00:0043 straight through:

```asm
  ld   a, [wLevel]                                    ; load the level
  xor  a, PW_KEY0                                     ; obfuscate with the level key
  ld   [wPassword + 0], a                             ; store password byte 0
```

From the bytes alone you learn the algorithm: the level is XORed with the key $3B and stored as the first password byte. You can read the keys ($3B, $5D, $1E, $7C), the checksum, and the whole decode routine `Check_Password` at 00:0065, without ever running the game. What static analysis cannot easily tell you is which branches actually get taken in practice, and what the real values in work RAM are at any given moment. For that you have to run it.

## What dynamic analysis tells you

Dynamic analysis shows you ground truth: the actual numbers the game computes. Reading `Make_Password` tells you how a password is built; booting the ROM and reading `wPassword` at $C0B6 tells you the password itself. On a clean boot those four bytes are `3A 5D 7A 8D` (level 1, score 0, health 100), which you can confirm against the algorithm you read statically: 1 XOR $3B is $3A, 0 XOR $5D is $5D, 100 XOR $1E is $7A, and the checksum of those plus $7C lands on $8D. Static predicted it; dynamic confirmed it.

Dynamic analysis is also how you watch a single branch resolve. Reading tells you `Check_Password` sets carry on a good checksum and clears it on a bad one; a debugger lets you feed it a password and watch the flag.

## The demo digest: measurement you can trust

kGB gives you an unusually sharp dynamic signal. At boot it runs a scripted, deterministic demo and folds the end state into a one-byte digest at `wResult` ($C0B4). On the clean ROM that digest is `$6A`, every single run. It is sensitive to any change in the simulation: patch a byte that affects movement, collision or the RNG, re-run, and the digest moves off $6A. That turns a vague question ("did my patch change anything?") into a one-byte yes-or-no. You will use it constantly: read the code statically to find what to patch, apply the patch, then let the digest tell you dynamically whether the patch reached the running game.

## Which gear, when

Start static when you want the algorithm, the full set of cases, or an address to patch. It is free, fast and never lies about what the code says. Go dynamic when you want the real value, when static leaves a branch ambiguous, or when you need to prove that a change actually took effect. Neither replaces the other: the strongest claims in this book are the ones where a static reading and a dynamic probe agree.

## Try it

Prove to yourself that static and dynamic agree on the new-game password. First read the keys statically:

```bash
xxd -s 0x47 -l 1 kgb.gb      # PW_KEY0 immediate inside Make_Password, expect: 3b
```

Then read the live password dynamically with PyBoy (install once with `pip install pyboy`):

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):        # DMG boot logo ends ~frame 64; 300 is safe
    pb.tick()
print([hex(pb.memory[0xC0B6 + i]) for i in range(4)])
print(hex(pb.memory[0xC0B4]))   # the demo digest
pb.stop(save=False)
```

Expected output:

```
['0x3a', '0x5d', '0x7a', '0x8d']
0x6a
```

The password bytes match what the static algorithm predicts from keys $3B/$5D/$1E/$7C, and the digest is the golden `$6A`. Two gears, one answer.

---
[<- Previous](preamble-06-the-rom-file-and-the-cartridge-header.md) | [Home](README.md) | [Next ->](preamble-08-the-code-style-you-will-see.md)
