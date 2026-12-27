# Preamble 2 - Binary and Hexadecimal

By the end of this preamble you will be able to read the raw bytes of a ROM fluently: bits, bytes, hexadecimal, and the twos-complement trick that lets one byte hold a negative number.

Everything in kGB is bytes. The code is bytes, the graphics are bytes, the player's health is a byte, and the password that unlocks a level is four bytes. To reverse the ROM you have to read those bytes the way the CPU does, and that means getting comfortable with three ways of writing the same thing: binary, hexadecimal and decimal.

A bit is a single yes-or-no, a 0 or a 1. The SM83 groups eight bits into a byte, and a byte can therefore hold 2 to the 8th, or 256, distinct values: 0 through 255. The rightmost bit is worth 1, the next worth 2, then 4, 8, 16, 32, 64, and the leftmost worth 128. Add up the places where the bit is set and you have the value. The byte %01000000 has only the 64s bit set, so it is 64. kGB writes button masks exactly this way; in constants.inc the up direction is defined as a single bit:

```asm
DEF PADF_UP       EQU %01000000                        ; d-pad up pressed
DEF PADF_DOWN     EQU %10000000                        ; d-pad down pressed
DEF PADF_A        EQU %00000001                        ; A button pressed
```

The % prefix is how RGBDS writes a binary literal. Each button owns one bit, so the input byte is really eight independent flags packed together, and testing "is up pressed?" means testing "is the 64s bit set?" You will take these apart bit by bit when you reach the joypad handler.

Writing eight bits out every time is tedious, so bytes are almost always written in hexadecimal: base 16, with digits 0-9 then A-F standing for 10-15. The beauty of hex is that one hex digit is exactly four bits, a nibble, so a byte is always exactly two hex digits. The high nibble is the left four bits, the low nibble the right four. %01000000 splits into %0100 and %0000, which is 4 and 0, so it is $40. RGBDS marks hexadecimal with a $ prefix; the same value in Python or C is written 0x40. kGB's password keys are hex constants:

```asm
DEF PW_KEY0       EQU $3B                               ; password obfuscation key for level
DEF PW_KEY1       EQU $5D                               ; password obfuscation key for score
DEF PW_KEY2       EQU $1E                               ; password obfuscation key for health
```

Once you can flip between the three bases in your head, the ROM stops being noise and starts being text.

One operation deserves early attention because kGB leans on it: XOR, exclusive-or. XOR compares two values bit by bit and sets each output bit to 1 only where the inputs differ. Its magic property is that it undoes itself: XOR a value with a key, then XOR the result with the same key, and you are back where you started. That is precisely how kGB obscures its passwords. The first password byte is the level number XORed with the key $3B, and decoding reverses it with the same XOR. For a new game at level 1 that gives 1 XOR $3B, and the result is the leading byte of the famous new-game password $3A.

Finally, negative numbers. A byte has no minus sign, so how does the player move left, or a bullet travel in a negative direction? The answer is twos complement, a convention where the top bit doubles as a sign. Values $00-$7F read as 0-127, and values $80-$FF read as -128 to -1. Under this scheme $FF is -1, because adding 1 to it wraps a byte back to $00. The same bits mean 255 if you choose to read them as unsigned and -1 if you read them as signed; the CPU does not care which, only you do. This is why a relative jump can reach backwards and why a small subtraction from health behaves sanely at the boundaries. When you disassemble kGB you will constantly decide, from context, whether a byte is a count, a flag field, or a signed step.

## Try it

Decode the first byte of kGB's new-game password by hand, in the same XOR the ROM performs:

```python
level = 1
PW_KEY0 = 0x3B
p0 = level ^ PW_KEY0
print(hex(p0))        # expect: 0x3a
```

Expect 0x3a. That matches the first byte of the verified new-game password $3A $5D $7A $8D. You have reproduced one step of the ROM's own encoding with nothing but an XOR, confirming that you can read and manipulate its bytes the way the SM83 does.

---
[<- Previous](preamble-01-what-is-the-game-boy.md) | [Home](README.md) | [Next ->](preamble-03-the-sharp-sm83-cpu.md)
