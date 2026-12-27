#!/usr/bin/env python3
"""
check.py - automated verification harness for kGB.

Boots the built ROM headless in PyBoy and asserts every golden value the
courses rely on. Exit code 0 means all checks passed. Run after building:

    ./build.sh && python3 test/check.py

Requires: pyboy  (pip install pyboy)
"""
import sys

try:
    from pyboy import PyBoy
except ImportError:
    print("pyboy is not installed. Run: pip install pyboy")
    sys.exit(2)

ROM = "kgb.gb"
BOOT_FRAMES = 300  # DMG boot logo ends ~frame 64; 300 is safe


def read(pb, addr):
    try:
        return pb.memory[addr]
    except Exception:
        return pb.get_memory_value(addr)


def make_password(level, score, health):
    k0, k1, k2, k3 = 0x3B, 0x5D, 0x1E, 0x7C
    p0 = level ^ k0
    p1 = score ^ k1
    p2 = health ^ k2
    p3 = (p0 + p1 + p2 + k3) & 0xFF
    return [p0, p1, p2, p3]


def boot(rom=ROM, frames=BOOT_FRAMES):
    pb = PyBoy(rom, window="null")
    for _ in range(frames):
        pb.tick()
    return pb


def main():
    fails = []

    def expect(name, got, want):
        ok = got == want
        print(("  PASS " if ok else "  FAIL ") + "%-22s got=%s want=%s" %
              (name, got, want))
        if not ok:
            fails.append(name)

    pb = boot()

    # --- hardware state after Start ---
    expect("LCDC", read(pb, 0xFF40), 0x93)
    expect("BGP", read(pb, 0xFF47), 0xE4)
    expect("OBP0", read(pb, 0xFF48), 0xE4)
    expect("IE", read(pb, 0xFFFF), 0x01)

    # --- initial game state ---
    expect("wPlayerX", read(pb, 0xC0A2), 80)
    expect("wPlayerY", read(pb, 0xC0A3), 72)
    expect("wHealth", read(pb, 0xC0A7), 100)
    expect("wScore", read(pb, 0xC0A8), 0)
    expect("wLevel", read(pb, 0xC0A9), 1)

    # --- self-checks baked into the ROM ---
    expect("wSelfTest (password)", read(pb, 0xC0BA), 1)
    expect("wResult (demo digest)", read(pb, 0xC0B4), 0x6A)

    # --- live password equals the reference encoder (new-game values) ---
    live_pw = [read(pb, 0xC0B6 + i) for i in range(4)]
    expect("password 1/0/100", live_pw, make_password(1, 0, 100))

    # --- HUD rendered onto the background ---
    expect("HUD 'L' tile", read(pb, 0x9800), 26)
    expect("HUD level digit", read(pb, 0x9801), 17)   # '1' -> tile 16+1
    expect("HUD 'S' tile", read(pb, 0x9803), 27)
    expect("HUD 'H' tile", read(pb, 0x9808), 28)

    pb.stop(save=False)

    # --- determinism: two boots agree on the digest ---
    a = read(boot(), 0xC0B4)
    b = read(boot(), 0xC0B4)
    expect("demo determinism", a, b)

    print()
    if fails:
        print("FAILED: " + ", ".join(fails))
        sys.exit(1)
    print("All checks passed.")
    sys.exit(0)


if __name__ == "__main__":
    main()
