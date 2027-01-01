"""Reference fixtures transcribed from SWIM_REQUIREMENTS_TRACEABILITY.md.
Standalone host-side checks; not a test of RTL or independent scan verification.
Run with python3 verification/apple_parameter_reference.py.
"""
THEORETICAL = bytes.fromhex("18 41 2C 29 19 19 2B 17 2F 2C 1A 19 97 1B 57 3B")
REAL_WORLD = bytes.fromhex("18 41 2A 2A 1B 1B 2B 1B 2C 2C 1C 1C 97 1B 57 3B")
LEGACY = bytes.fromhex("18 41 2E 2E 18 18 1B 1B 2F 2F 19 19 97 1B 57 3B")

def correction(byte):
    if not 0 <= byte <= 255:
        raise ValueError("expected byte")
    return byte if byte <= 192 else byte - 256

def main():
    assert len(THEORETICAL) == len(REAL_WORLD) == len(LEGACY) == 16
    # Seven matching positions: CSLS also matches.
    assert [i for i, (a, b) in enumerate(zip(REAL_WORLD, LEGACY)) if a == b] == [0, 1, 7, 12, 13, 14, 15]
    for byte, expected in [(0, 0), (127, 127), (128, 128), (192, 192),
                           (193, -63), (241, -15), (255, -1)]:
        assert correction(byte) == expected
    assert (correction(241) + correction(37)) / 2 == 11
    assert sorted(map(correction, range(256))) == list(range(-63, 193))
    print("Apple reference fixture self-checks passed (not RTL verification)")

if __name__ == "__main__":
    main()
